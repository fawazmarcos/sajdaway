<?php

namespace Tests\Feature;

use App\Models\ContributionWorkflow;
use App\Models\Mosque;
use App\Models\MosqueReport;
use App\Models\User;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Schema;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ModerationJournalTest extends TestCase
{
    use RefreshDatabase;

    private User $actor;

    private User $author;

    protected function setUp(): void
    {
        parent::setUp();
        Notification::fake();
        $this->actor = User::factory()->create(['role' => 'moderator']);
        $this->author = User::factory()->create();
    }

    private function report(): MosqueReport
    {
        return MosqueReport::create(['user_id' => $this->author->id, 'mosque_id' => Mosque::factory()->create()->id,
            'status' => 'pending', 'reason' => 'other', 'details' => 'TEXTE_DECLARANT']);
    }

    public function test_successive_revisions_keep_their_decisions_and_link_the_published_place(): void
    {
        $this->freezeSecond();
        $workflow = app(ContributionWorkflow::class);
        $fields = ['name' => 'Zongo', 'city' => 'Cotonou', 'country' => 'Bénin', 'latitude' => 6.37, 'longitude' => 2.42, 'visibility' => 'anonymous'];
        $item = $workflow->submit($this->author, $fields, []);
        $this->actingAs($this->actor);
        $url = route('proposals.decide', $item);
        $this->post($url, ['revision' => 1, 'status' => 'needs_correction', 'moderator_note' => 'Précisez la rue'])->assertRedirect();
        $workflow->submit($this->author, $fields + ['address' => 'Rue 3'], [], $item->id, 1);
        $this->post($url, ['revision' => 1, 'status' => 'published'])->assertConflict();
        $this->post($url, ['revision' => 2, 'status' => 'published'])->assertRedirect();
        $place = Mosque::sole();
        $workflow->withdraw($place, $this->actor, 'Lieu fermé');
        $this->assertDatabaseCount('moderation_events', 4);
        $this->get(route('journal.show', ['proposal', $item->id]))->assertOk()
            ->assertSeeInOrder(['Dépôt initial', 'Correction demandée', 'Précisez la rue', 'Correction reçue', 'Publication validée'])
            ->assertDontSee($this->author->email)->assertSee(route('journal.show', ['mosque', $place->id]));
        $this->get(route('journal.show', ['mosque', $place->id]))->assertOk()
            ->assertSeeInOrder(['Publication validée', 'Fiche retirée', 'Lieu fermé']);
    }

    public function test_withdrawal_is_one_event_and_notes_are_only_on_protected_timeline(): void
    {
        $report = $this->report();
        $url = route('journal.show', ['report', $report->id]);
        $this->get($url)->assertRedirectToRoute('login');
        $this->actingAs($this->author)->get($url)->assertRedirectToRoute('login');
        $this->actingAs($this->actor)->post(route('reports.decide', $report), [
            'status' => 'resolved', 'withdrawal' => 'mosque', 'confirm' => '1',
            'moderator_note' => '<b>SECRET</b>', 'reporter_reply' => 'Merci pour le signalement',
        ])->assertRedirect();
        $this->assertDatabaseCount('moderation_events', 1);
        $this->get(route('journal.index'))->assertOk()->assertSee('Fiche retirée')->assertDontSee('SECRET')->assertDontSee('Merci pour');
        $this->get($url)->assertOk()->assertHeader('Cache-Control', 'no-store, private')
            ->assertSee('<b>SECRET</b>')->assertDontSee('<b>SECRET</b>', false)->assertSee('Merci pour le signalement')
            ->assertDontSee('TEXTE_DECLARANT');
        $this->delete($url)->assertMethodNotAllowed();
    }

    public function test_api_decision_is_recorded_and_mobile_history_keeps_internal_note_private(): void
    {
        $report = $this->report();
        Sanctum::actingAs($this->actor);
        $this->patchJson("/api/v1/moderation/reports/$report->id", ['status' => 'dismissed', 'moderator_note' => 'Interne'])->assertOk();
        $this->assertDatabaseHas('moderation_events', ['kind' => 'report', 'case_id' => $report->id, 'actor_id' => $this->actor->id, 'action' => 'dismissed']);
        Sanctum::actingAs($this->author);
        $this->getJson('/api/v1/reports/mine')->assertDontSee('Interne');
    }

    public function test_benin_midnight_pagination_and_combined_filters(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);
        $row = ['kind' => 'report', 'actor_id' => $this->actor->id, 'action' => 'resolved', 'occurred_at' => '2026-12-08 23:00:00'];
        for ($i = 1; $i <= 21; $i++) {
            DB::table('moderation_events')->insert(['case_id' => $i] + $row);
        }
        foreach ([['occurred_at' => '2026-12-08 22:59:59'], ['occurred_at' => '2026-12-09 23:00:00'], ['actor_id' => $admin->id], ['action' => 'dismissed']] as $override) {
            DB::table('moderation_events')->insert(['case_id' => 22] + $override + $row);
        }
        $this->actingAs($admin);
        $url = route('journal.index')."?actor={$this->actor->id}&action=resolved&from=2026-12-09&until=2026-12-09";
        $this->get($url)->assertOk()->assertViewHas('items', fn ($items) => $items->total() === 21 && $items->count() === 20)->assertSee('Suivante');
        $this->get($url.'&number=2')->assertViewHas('items', fn ($items) => $items->total() === 1);
        $this->get('/moderation/journal?from=2026-12-10&until=2026-12-09')->assertSessionHasErrors('until');
        $this->get('/moderation/journal?actor[]=1')->assertSessionHasErrors('actor');
    }

    public function test_journal_rejects_updates_and_deletions_in_the_database(): void
    {
        $this->report()->decide($this->actor, 'resolved', 'Initial', null);
        $special = DB::getDriverName() === 'pgsql' ? 'truncate' : 'replace';
        foreach (['update', 'delete', $special] as $operation) {
            DB::beginTransaction();
            try {
                $query = DB::table('moderation_events');
                match ($operation) {
                    'update' => $query->update(['note' => 'Altéré']),
                    'delete' => $query->delete(),
                    'truncate' => DB::statement('TRUNCATE moderation_events'),
                    'replace' => DB::statement('INSERT OR REPLACE INTO moderation_events SELECT * FROM moderation_events'),
                };
                $this->fail('Mutation acceptée');
            } catch (QueryException $e) {
                $this->assertStringContainsString('Immutable moderation journal', $e->getMessage());
            } finally {
                DB::rollBack();
            }
        }
        $this->assertDatabaseHas('moderation_events', ['note' => 'Initial']);
    }

    public function test_migration_restores_known_events_without_inventing_reviews_or_counting_a_withdrawal_twice(): void
    {
        $migration = require database_path('migrations/2026_12_09_235000_create_moderation_events_table.php');
        $migration->down();
        $report = $this->report();
        $report->forceFill(['status' => 'resolved', 'withdrawal' => 'mosque', 'reviewed_at' => now(), 'reviewed_by' => $this->actor->id])->save();
        $report->mosque->forceFill(['publication_status' => 'archived', 'withdrawn_at' => now(), 'withdrawn_by' => $this->actor->id])->save();
        $this->report();
        $item = $this->author->contributions()->create(['name' => 'Test', 'latitude' => 6.37, 'longitude' => 2.42, 'status' => 'pending']);
        DB::table('contribution_corrections')->insert(['mosque_contribution_id' => $item->id, 'revision' => 1,
            'reviewed_at' => now()->subHour(), 'resubmitted_at' => now(), 'moderator_note' => 'Ancienne décision']);
        $migration->up();
        $this->assertDatabaseCount('moderation_events', 3);
        $this->assertDatabaseHas('moderation_events', ['action' => 'needs_correction', 'note' => 'Ancienne décision', 'actor_id' => null, 'imported' => true]);
        $this->assertDatabaseHas('moderation_events', ['action' => 'resubmitted', 'revision' => 2, 'imported' => true]);
        $this->assertDatabaseHas('moderation_events', ['kind' => 'report', 'case_id' => $report->id, 'action' => 'withdraw_mosque', 'imported' => true]);
    }

    public function test_failed_journal_insert_rolls_back_the_decision_and_notification(): void
    {
        $report = $this->report();
        DB::beginTransaction();
        try {
            Schema::rename('moderation_events', 'unavailable_events');
            try {
                $report->decide($this->actor, 'resolved', 'Vérifié', null);
                $this->fail('Décision sans journal');
            } catch (QueryException) {
                $this->assertSame('pending', $report->refresh()->status);
            }
        } finally {
            DB::rollBack();
        }
        Notification::assertNothingSent();
    }
}
