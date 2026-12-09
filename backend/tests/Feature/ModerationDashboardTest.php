<?php

namespace Tests\Feature;

use App\Models\Mosque;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Tests\TestCase;

class ModerationDashboardTest extends TestCase
{
    use RefreshDatabase;

    public function test_empty_dashboard_is_private_and_does_not_fabricate_activity(): void
    {
        $this->actingAs(User::factory()->create(['role' => 'moderator']))->get('/moderation')
            ->assertOk()->assertViewHas('published', 0)->assertViewHas('reports', 0)->assertViewHas('proposals', 0)
            ->assertSee('Aucun dossier en attente')->assertSee('Aucun nouveau dépôt')
            ->assertHeader('Cache-Control', 'no-store, private');
    }

    public function test_current_queue_uses_last_resubmission_but_deposits_use_original_local_calendar_day(): void
    {
        $this->travelTo(now()->setDate(2026, 12, 9)->setTime(10, 0));
        $author = User::factory()->create();
        $place = Mosque::factory()->create();
        Mosque::factory()->create(['publication_status' => 'archived']);
        $fields = ['user_id' => $author->id, 'name' => 'Lieu', 'latitude' => 6.37, 'longitude' => 2.42, 'moderator_note' => 'SECRET'];
        $id = DB::table('mosque_contributions')->insertGetId($fields + ['revision' => 3, 'created_at' => '2026-12-02 22:59:59']);
        foreach ([1 => '2026-12-04 10:00:00', 2 => '2026-12-09 09:00:00'] as $revision => $at) {
            DB::table('contribution_corrections')->insert(['mosque_contribution_id' => $id, 'revision' => $revision, 'resubmitted_at' => $at]);
        }
        DB::table('mosque_contributions')->insert($fields + ['status' => 'needs_correction', 'created_at' => '2026-12-02 23:00:00', 'reviewed_at' => '2026-12-04 10:00:00']);
        $report = ['mosque_id' => $place->id, 'reason' => 'other', 'details' => 'SECRET', 'user_id' => $author->id];
        DB::table('mosque_reports')->insert($report + ['created_at' => '2026-12-08 22:59:59']);
        DB::table('mosque_reports')->insert($report + ['created_at' => '2026-12-08 23:00:00', 'status' => 'resolved', 'reviewed_at' => '2026-12-09 09:30:00']);
        $page = $this->actingAs(User::factory()->create(['role' => 'admin']))->get('/moderation')
            ->assertOk()->assertViewHas('published', 1)->assertViewHas('proposals', 1)->assertViewHas('reports', 1)
            ->assertDontSee($author->email)->assertDontSee('SECRET')->assertSee('Correction reçue');
        $this->assertSame(['Signalement', 'Proposition'], array_column($page->viewData('oldest'), 'label'));
        $this->assertSame('10:00', $page->viewData('oldest')[1]['date']->format('H:i'));
        $this->assertSame('Signalement résolu', $page->viewData('recent')[0]['action']);
        $this->assertSame([1, 0, 0, 0, 0, 0, 0], array_column($page->viewData('days'), 'proposal'));
        $this->assertSame([0, 0, 0, 0, 0, 1, 1], array_column($page->viewData('days'), 'report'));
    }

    public function test_lists_are_bounded_but_counts_are_not(): void
    {
        $this->freezeSecond();
        $place = Mosque::factory()->create();
        for ($i = 1; $i <= 10; $i++) {
            DB::table('mosque_reports')->insert(['mosque_id' => $place->id, 'reason' => 'other', 'created_at' => now()->subHours($i)]);
        }
        $page = $this->actingAs(User::factory()->create(['role' => 'moderator']))->get('/moderation')
            ->assertOk()->assertViewHas('reports', 10);
        $this->assertCount(5, $page->viewData('oldest'));
        $this->assertCount(6, $page->viewData('recent'));
        $this->assertTrue($page->viewData('oldest')[0]['date']->equalTo(now()->subHours(10)->startOfSecond()));
    }

    public function test_failed_query_does_not_display_false_zeroes(): void
    {
        DB::beginTransaction();
        Schema::rename('mosque_reports', 'offline_reports');
        try {
            $this->actingAs(User::factory()->create(['role' => 'moderator']))->get('/moderation')
                ->assertStatus(503)->assertSee('indisponibles')->assertSee('Actualiser')->assertDontSee('Mosquées publiées');
        } finally {
            DB::rollBack();
        }
    }
}
