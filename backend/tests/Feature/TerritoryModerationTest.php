<?php

namespace Tests\Feature;

use App\Models\ModerationJournal;
use App\Models\Mosque;
use App\Models\MosqueIdentity;
use App\Models\MosqueReport;
use App\Models\User;
use App\Notifications\NewModerationItem;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Notification;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

final class TerritoryModerationTest extends TestCase
{
    use RefreshDatabase;

    public function test_assignment_is_admin_only_audited_and_cleared_on_role_change(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);
        $mod = User::factory()->create(['role' => 'moderator']);
        $this->actingAs($mod)->get(route('territories.index'))->assertForbidden();
        $this->post(route('territories.store'), ['city' => 'Ouidah', 'country' => 'Bénin'])->assertForbidden();
        $this->actingAs($admin)->post(route('territories.store'), ['city' => 'Ouidah', 'country' => 'Bénin'])->assertRedirect();
        $this->post(route('territories.store'), ['city' => 'OUIDAH', 'country' => 'Benin'])->assertSessionHasErrors('city');
        $key = MosqueIdentity::territory('Bénin', 'Ouidah');
        $payload = ['previous' => $mod->territory_key, 'territory' => $key, 'reason' => 'Équipe locale'];
        $this->patch(route('territories.assign', $mod), $payload)->assertRedirect(route('access.show', $mod));
        $this->patch(route('territories.assign', $mod), $payload)->assertSessionHasErrors('territory');
        $this->get(route('access.show', $mod))->assertOk()->assertSee('Équipe locale');
        $this->assertDatabaseCount('territory_changes', 1);
        $this->patch(route('access.update', $mod), ['role' => 'contributor', 'previous_role' => 'moderator', 'reason' => 'Fin de mission'])->assertRedirect();
        $this->assertNull($mod->refresh()->territory_key);
        $this->assertDatabaseCount('territory_changes', 2);
    }

    public function test_files_indicators_private_photos_events_decisions_and_alerts_are_scoped(): void
    {
        Notification::fake();
        $admin = User::factory()->create(['role' => 'admin']);
        $mod = User::factory()->create(['role' => 'moderator']);
        $author = User::factory()->create();
        foreach (['Cotonou', 'Ouidah'] as $city) {
            $proposal = $author->contributions()->create(['name' => "Proposition $city", 'city' => $city, 'country' => 'Bénin', 'latitude' => 6.3, 'longitude' => 2.4]);
            $place = Mosque::factory()->create(['city' => $city, 'name' => "Fiche $city"]);
            $report = MosqueReport::create(['user_id' => $author->id, 'mosque_id' => $place->id, 'reason' => 'other', 'status' => 'pending']);
            ModerationJournal::proposal($proposal->refresh());
        }
        $this->actingAs($mod)->get(route('moderation.home'))->assertViewHas('proposals', 1)->assertViewHas('reports', 1)->assertViewHas('published', 1);
        $this->get(route('proposals.index'))->assertSee('Proposition Cotonou')->assertDontSee('Proposition Ouidah');
        $this->get(route('reports.index'))->assertSee('Fiche Cotonou')->assertDontSee('Fiche Ouidah');
        foreach (['proposals.show' => [$proposal->id], 'proposals.photo' => [$proposal->id, 1], 'reports.show' => [$report->id], 'journal.show' => ['proposal', $proposal->id]] as $route => $args) {
            $this->get(route($route, $args))->assertNotFound();
        }
        $this->get(route('journal.index'))->assertViewHas('items', fn ($items) => $items->total() === 1);
        $this->actingAs($admin)->get(route('moderation.home'))->assertViewHas('proposals', 2);
        Sanctum::actingAs($mod);
        $base = '/api/v1/moderation';
        $this->getJson("$base/contributions")->assertJsonCount(1, 'data');
        $this->getJson("$base/reports")->assertJsonCount(1, 'data');
        $this->getJson("$base/contributions/$proposal->id/matches")->assertNotFound();
        $this->patchJson("$base/contributions/$proposal->id", ['revision' => 1, 'status' => 'rejected', 'moderator_note' => 'Test'])->assertNotFound();
        $this->patchJson("$base/reports/$report->id", ['status' => 'resolved', 'moderator_note' => 'Test'])->assertNotFound();
        $this->patchJson("$base/mosques/$place->id/withdraw", ['reason' => 'Fermeture'])->assertNotFound();
        $this->assertSame('published', $place->refresh()->publication_status);
        $this->assertSame('pending', $report->refresh()->status);
        $this->assertSame('pending', $proposal->refresh()->status);
        $this->assertFalse((new NewModerationItem('Signalement', 'report:1', $proposal->territory_key))->shouldSend($mod, 'mail'));
        $this->assertTrue((new NewModerationItem('Signalement', 'report:1', $mod->territory_key))->shouldSend($mod, 'mail'));
        $mod->territory_key = null;
        $mod->save();
        $this->getJson("$base/contributions")->assertJsonCount(0, 'data');
    }
}
