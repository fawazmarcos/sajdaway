<?php

namespace Tests\Feature;

use App\Models\Mosque;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class WalkingRouteTest extends TestCase
{
    use RefreshDatabase;

    private array $origin = ['latitude' => 6.371, 'longitude' => 2.39];

    public function test_walk_uses_published_entrance_and_global_provider_budget(): void
    {
        $mosque = Mosque::factory()->create(['latitude' => 6.3703, 'longitude' => 2.3912]);
        Http::fake(['*' => Http::response(['code' => 'Ok', 'routes' => [['geometry' => ['coordinates' => [[2.39, 6.371], [2.3912, 6.3703]]], 'distance' => 359.5, 'duration' => 287.4]], 'waypoints' => [[], ['distance' => 26]]])]);
        $url = "/api/v1/mosques/{$mosque->id}/walking-route";
        $this->postJson($url, $this->origin)->assertOk()->assertJsonPath('entrance_gap', 26)->assertJsonPath('meters', 359.5);
        Http::assertSent(fn ($request) => str_contains($request->url(), '/routed-foot/route/v1/foot/2.39000,6.37100;2.39120,6.37030'));
        $this->postJson($url, $this->origin)->assertStatus(429);
        Http::assertSentCount(1);
    }

    public function test_invalid_origin_and_archived_place_never_request_a_route(): void
    {
        Http::fake();
        $mosque = Mosque::factory()->create();
        $url = "/api/v1/mosques/{$mosque->id}/walking-route";
        $this->postJson($url, ['latitude' => 95, 'longitude' => 0])->assertUnprocessable();
        $mosque->update(['publication_status' => 'archived']);
        $this->postJson($url, $this->origin)->assertNotFound();
        Http::assertNothingSent();
    }

    public function test_no_route_is_recoverable(): void
    {
        Http::fake(['*' => Http::response(['code' => 'NoRoute'], 400)]);
        $id = Mosque::factory()->create()->id;
        $this->postJson("/api/v1/mosques/$id/walking-route", $this->origin)->assertUnprocessable();
    }

    public function test_router_outage_is_reported_without_disclosing_provider_request(): void
    {
        Http::fake(['*' => Http::response('Unavailable', 503)]);
        $id = Mosque::factory()->create()->id;
        $this->postJson("/api/v1/mosques/$id/walking-route", $this->origin)->assertServiceUnavailable()->assertDontSee('2.39000');
    }
}
