<?php

namespace Tests\Feature;

use App\Models\Mosque;
use App\Models\PrayerObservation;
use App\Models\User;
use App\Notifications\NewModerationItem;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Notification;
use Tests\TestCase;

class PrayerObservationTest extends TestCase
{
    use RefreshDatabase;

    public function test_contributor_suggests_and_moderator_verifies_each_answer_independently(): void
    {
        Notification::fake();
        $user = User::factory()->create();
        $admin = User::factory()->create(['role' => 'admin']);
        $mod = User::factory()->create(['role' => 'moderator']);
        $place = Mosque::factory()->create(['city' => 'Porto-Novo', 'latitude' => 6.49, 'longitude' => 2.62]);
        $url = "/api/v1/mosques/{$place->id}";
        $answers = ['prayer' => ['jumuah' => 'yes', 'women_space' => 'yes', 'women_entrance' => 'Portail côté cour', 'ablutions' => 'no']];
        $this->postJson("$url/prayer", $answers)->assertUnauthorized();
        $this->getJson($url)->assertJsonCount(0, 'data.prayer');
        $this->actingAs($user)->postJson("$url/prayer", $answers)->assertAccepted();
        $this->postJson("$url/prayer", $answers)->assertConflict();
        Notification::assertSentTo($admin, NewModerationItem::class);
        $this->getJson('/api/v1/mosques?jumuah=1')->assertJsonCount(0, 'data');
        $jumuah = PrayerObservation::where('feature', 'jumuah')->sole();
        $this->actingAs($mod, 'web')->post(route('prayer.decide', [$jumuah->id, 'verified']))->assertNotFound();
        $this->actingAs($admin, 'web')->get(route('prayer.index'))->assertOk()->assertSee('Portail côté cour');
        foreach (PrayerObservation::all() as $item) {
            $this->post(route('prayer.decide', [$item->id, 'verified']))->assertRedirect();
        }
        $this->post(route('prayer.decide', [$jumuah->id, 'verified']))->assertConflict();
        $this->getJson($url)->assertJsonPath('data.prayer.jumuah.available', true)
            ->assertJsonPath('data.prayer.ablutions.available', false)
            ->assertJsonPath('data.prayer.women_space.entrance', 'Portail côté cour')
            ->assertJsonPath('data.prayer.jumuah.verified_on', today()->toDateString());
        $this->postJson('/api/v1/mosques/nearby', ['latitude' => 6.49, 'longitude' => 2.62, 'jumuah' => '1', 'women_space' => '1'])->assertOk()->assertJsonPath('data.0.id', $place->id);
        $this->getJson('/api/v1/mosques?jumuah=1&ablutions=1')->assertJsonCount(0, 'data');
        $this->postJson('/api/v1/mosques/area', ['north' => 7, 'south' => 6, 'east' => 3, 'west' => 2, 'jumuah' => '1'])->assertOk()->assertJsonCount(1, 'data');
    }

    public function test_rejection_stale_updates_and_invalid_combinations(): void
    {
        Notification::fake();
        $admin = User::factory()->create(['role' => 'admin']);
        $place = Mosque::factory()->create();
        $url = "/api/v1/mosques/{$place->id}/prayer";
        foreach ([[], ['women_space' => 'no', 'women_entrance' => 'Rue'], ['jumuah' => 'sometimes'], ['private' => 'x']] as $input) {
            $this->actingAs($admin, 'web')->postJson($url, ['prayer' => $input])->assertUnprocessable();
        }
        foreach (['yes', 'no'] as $value) {
            $this->actingAs(User::factory()->create())->postJson($url, ['prayer' => ['jumuah' => $value]])->assertAccepted();
        }
        [$one,$two] = PrayerObservation::orderBy('id')->get()->all();
        $this->actingAs($admin, 'web')->post(route('prayer.decide', [$two->id, 'verified']))->assertRedirect();
        $this->post(route('prayer.decide', [$one->id, 'verified']))->assertConflict();
        $this->post(route('prayer.decide', [$one->id, 'rejected']))->assertRedirect();
        $this->postJson($url, ['prayer' => ['jumuah' => 'yes']])->assertAccepted();
        $this->post(route('prayer.decide', [PrayerObservation::max('id'), 'verified']))->assertRedirect();
        $this->assertSame('superseded', $two->fresh()->status);
        $this->getJson('/api/v1/mosques?jumuah=1')->assertJsonCount(1, 'data');
    }

    public function test_new_place_publishes_only_proposed_answers_after_review(): void
    {
        Notification::fake();
        $admin = User::factory()->create(['role' => 'admin']);
        $id = $this->actingAs(User::factory()->create())->postJson('/api/v1/contributions', [
            'name' => 'Lieu de recette', 'city' => 'Cotonou', 'country' => 'Bénin', 'latitude' => 6.4, 'longitude' => 2.4, 'visibility' => 'anonymous', 'prayer' => ['jumuah' => 'yes', 'ablutions' => 'no'],
        ])->assertAccepted()->json('data.id');
        $this->assertDatabaseCount('prayer_observations', 0);
        $this->actingAs($admin, 'web')->get(route('proposals.show', $id))->assertOk()->assertSee('Ablutions sur place');
        $this->post(route('proposals.show', $id).'/decision', ['revision' => 1, 'status' => 'published'])->assertRedirectToRoute('proposals.index');
        $this->assertDatabaseCount('prayer_observations', 2);
        $this->getJson('/api/v1/mosques/'.Mosque::sole()->id)->assertJsonMissingPath('data.prayer.women_space')->assertJsonPath('data.prayer.ablutions.available', false);
    }
}
