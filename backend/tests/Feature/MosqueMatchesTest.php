<?php

namespace Tests\Feature;

use App\Models\Mosque;
use App\Models\MosqueContribution;
use App\Models\User;
use App\Notifications\ContributionStatusChanged;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Notification;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class MosqueMatchesTest extends TestCase
{
    use RefreshDatabase;

    private MosqueContribution $item;

    private User $author;

    private string $url;

    protected function setUp(): void
    {
        parent::setUp();
        Notification::fake();
        $this->author = User::factory()->create();
        $this->item = $this->author->contributions()->create([
            'name' => 'Mosquée du Marché', 'address' => 'Rue 12, Zongo', 'city' => 'Cotonou', 'country' => 'Bénin',
            'latitude' => 6.37, 'longitude' => 2.42, 'visibility' => 'anonymous', 'status' => 'pending',
        ]);
        $this->url = '/api/v1/moderation/contributions/'.$this->item->id;
        Sanctum::actingAs(User::factory()->create(['role' => 'moderator']));
    }

    public function test_moderator_can_publish_two_namesakes_after_checking_each_candidate(): void
    {
        $far = Mosque::factory()->create(['name' => $this->item->name, 'latitude' => 6.4, 'longitude' => 2.42]);
        $near = Mosque::factory()->create(['name' => 'MOSQUEE DU-MARCHE', 'address' => 'rue 12 ZONGO', 'latitude' => 6.3702, 'longitude' => 2.42]);
        $street = Mosque::factory()->create(['address' => 'Rue 12 Zongo', 'latitude' => 6.38, 'longitude' => 2.42]);
        Mosque::factory()->create(['name' => $this->item->name, 'latitude' => 6.37, 'longitude' => 2.42, 'publication_status' => 'archived']);
        Mosque::factory()->create(['name' => $this->item->name, 'city' => 'Porto-Novo', 'latitude' => 6.5, 'longitude' => 2.6]);
        $this->getJson($this->url.'/matches')->assertOk()->assertJsonCount(3, 'matches')
            ->assertJsonPath('matches.0.id', $near->id)->assertJsonPath('matches.0.nearby', true)
            ->assertJsonPath('matches.0.distance_m', 22)->assertJsonPath('matches.0.same_name', true)
            ->assertJsonPath('matches.0.same_address', true)->assertJsonPath('matches.1.id', $street->id)
            ->assertJsonPath('matches.1.same_name', false)->assertJsonPath('matches.2.nearby', false)
            ->assertJsonMissingPath('matches.0.description');
        $this->patchJson($this->url, ['status' => 'published', 'distinct_from' => [$street->id, $near->id, $far->id]])->assertOk();
        $place = Mosque::where('mosque_contribution_id', $this->item->id)->sole();
        $this->assertSame([$far->id, $near->id, $street->id], $place->distinct_from);
        $this->getJson('/api/v1/mosques/'.$place->id)->assertOk()->assertJsonMissingPath('data.distinct_from');
        $this->getJson($this->url.'/matches')->assertConflict();
        Notification::assertSentToTimes($this->author, ContributionStatusChanged::class, 1);
    }

    public function test_stale_or_forged_confirmation_cannot_bypass_review(): void
    {
        $first = Mosque::factory()->create(['latitude' => 6.37, 'longitude' => 2.42]);
        $this->getJson($this->url.'/matches')->assertJsonCount(1, 'matches');
        $next = Mosque::factory()->create(['latitude' => 6.3701, 'longitude' => 2.42]);
        foreach ([[], [$first->id], [$first->id, $next->id, 999]] as $ids) {
            $this->patchJson($this->url, ['status' => 'published', 'distinct_from' => $ids])->assertConflict()->assertJsonCount(2, 'matches');
        }
        $this->patchJson($this->url, ['status' => 'published', 'distinct_from' => [$first->id, $first->id]])->assertUnprocessable();
        $this->assertSame('pending', $this->item->fresh()->status);
        Notification::assertNothingSent();
        $this->patchJson($this->url, ['status' => 'rejected', 'moderator_note' => 'Lieu déjà référencé'])->assertOk();
        $this->assertDatabaseCount('mosques', 2);
        Sanctum::actingAs($this->author);
        $this->getJson($this->url.'/matches')->assertForbidden();
        $this->patchJson($this->url, ['status' => 'published', 'distinct_from' => [$first->id, $next->id]])->assertForbidden();
    }

    public function test_cross_border_proximity_and_missing_addresses(): void
    {
        $this->item->update(['address' => null, 'longitude' => 179.9999]);
        Mosque::factory()->create(['address' => null, 'latitude' => 6.37, 'longitude' => -179.9999, 'country' => 'Autre pays']);
        Mosque::factory()->create(['address' => null, 'latitude' => 6.38, 'longitude' => 179.9999]);
        $this->getJson($this->url.'/matches')->assertOk()->assertJsonCount(1, 'matches')->assertJsonPath('matches.0.same_address', false);
    }
}
