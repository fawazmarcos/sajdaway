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
}
