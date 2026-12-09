<?php

namespace Tests\Feature;

use App\Models\Mosque;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MosqueApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_public_search_returns_only_published_mosques(): void
    {
        Mosque::factory()->create(['name' => 'Mosquée publiée', 'publication_status' => 'published']);
        Mosque::factory()->create(['name' => 'Mosquée en attente', 'publication_status' => 'pending']);

        $this->getJson('/api/v1/mosques')->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Mosquée publiée');
    }

    public function test_search_can_filter_by_radius(): void
    {
        Mosque::factory()->create(['name' => 'Proche', 'latitude' => 6.3703, 'longitude' => 2.3912]);
        Mosque::factory()->create(['name' => 'Loin', 'latitude' => 6.8, 'longitude' => 2.7]);

        $this->getJson('/api/v1/mosques?latitude=6.3703&longitude=2.3912&radius_km=5')
            ->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.name', 'Proche');
    }

    public function test_unpublished_mosque_is_not_publicly_accessible(): void
    {
        $mosque = Mosque::factory()->create(['publication_status' => 'pending']);
        $this->getJson('/api/v1/mosques/'.$mosque->id)->assertNotFound();
    }

    public function test_nearby_orders_before_rounding_and_combines_all_filters(): void
    {
        $origin = ['latitude' => 6.37, 'longitude' => 2.42];
        foreach (['Far' => 6.378, 'Near' => 6.371, 'Outside' => 6.38, 'Hidden' => 6.37, 'Other' => 6.37] as $name => $lat) {
            Mosque::factory()->create(['name' => $name, 'latitude' => $lat, 'longitude' => 2.42, 'address' => 'Zongo', 'city' => $name === 'Other' ? 'Porto-Novo' : 'Cotonou', 'publication_status' => $name === 'Hidden' ? 'pending' : 'published']);
        }
        Mosque::factory()->create($origin + ['name' => 'Excluded', 'address' => 'Centre']);
        $this->postJson('/api/v1/mosques/nearby', $origin + ['search' => 'Zongo', 'city' => 'Cotonou', 'radius_km' => 1])
            ->assertOk()->assertJsonCount(2, 'data')->assertJsonPath('data.0.name', 'Near')
            ->assertJsonPath('data.0.distance_km', 0.11)->assertJsonPath('data.1.distance_km', 0.89);
    }

    public function test_entrance_review_filters_before_rounding_without_exposing_private_candidates(): void
    {
        $origin = ['latitude' => 6.37, 'longitude' => 2.42];
        foreach (['pending', 'archived'] as $status) {
            Mosque::factory()->create($origin + ['publication_status' => $status]);
        }
        // About 101 m. Rounding to 0.10 km before filtering would include it.
        Mosque::factory()->create(['latitude' => 6.37091, 'longitude' => 2.42]);
        $params = $origin + ['radius_km' => 0.1, 'per_page' => 5];
        $this->postJson('/api/v1/mosques/nearby', $params)->assertOk()->assertJsonCount(0, 'data');
        $near = Mosque::factory()->create(['latitude' => 6.37089, 'longitude' => 2.42]);
        $exact = Mosque::factory()->create($origin);
        $this->postJson('/api/v1/mosques/nearby', $params)->assertOk()
            ->assertJsonCount(2, 'data')->assertJsonPath('data.0.id', $exact->id)
            ->assertJsonPath('data.1.id', $near->id);
    }

    public function test_nearby_requires_a_valid_position_and_radius(): void
    {
        foreach ([[], ['latitude' => 0], ['longitude' => 0], ['latitude' => 91, 'longitude' => 0], ['latitude' => 0, 'longitude' => 181], ['latitude' => 0, 'longitude' => 0, 'radius_km' => 51]] as $input) {
            $this->postJson('/api/v1/mosques/nearby', $input)->assertUnprocessable();
        }
    }

    public function test_nearby_preserves_candidates_at_the_date_line_and_poles(): void
    {
        Mosque::factory()->create(['latitude' => 0, 'longitude' => -179.999]);
        Mosque::factory()->create(['latitude' => 89.999, 'longitude' => -150]);
        foreach ([[0, 179.999], [89.999, 30]] as [$lat,$lng]) {
            $this->postJson('/api/v1/mosques/nearby', ['latitude' => $lat, 'longitude' => $lng, 'radius_km' => 1])->assertOk()->assertJsonCount(1, 'data');
        }
    }
}
