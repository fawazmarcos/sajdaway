<?php

namespace Tests\Feature;

use App\Models\Mosque;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MosquePaginationTest extends TestCase
{
    use RefreshDatabase;

    private const URL = '/api/v1/mosques';

    private const AREA = ['north' => 7, 'south' => 6, 'west' => 2, 'east' => 3];

    public function test_city_picker_excludes_unpublished_places_and_distinguishes_countries(): void
    {
        Mosque::factory()->count(2)->create();
        Mosque::factory()->create(['country' => 'Autre']);
        Mosque::factory()->create(['city' => 'Cotonou Est']);
        Mosque::factory()->create(['city' => 'Cotonou Nord', 'publication_status' => 'pending']);
        $this->getJson(self::URL.'/cities?search=Coto')->assertOk()->assertJsonCount(3, 'data')->assertJsonMissing(['city' => 'Cotonou Nord']);
        $this->getJson(self::URL.'?'.http_build_query(['city' => 'Cotonou', 'country' => 'Bénin']))->assertOk()->assertJsonCount(2, 'data');
    }

    public function test_default_pages_traverse_a_large_directory_with_identical_names(): void
    {
        $expected = Mosque::factory()->count(103)->create(['name' => 'Mosquée du Marché'])->modelKeys();
        $params = [];
        $ids = [];
        foreach ([20, 20, 20, 20, 20, 3] as $size) {
            $page = $this->getJson(self::URL.'?'.http_build_query($params))->assertOk()->assertJsonCount($size, 'data');
            array_push($ids, ...array_column($page->json('data'), 'id'));
            $params['cursor'] = $page->json('meta.next_cursor');
        }
        $this->assertNull($params['cursor']);
        $this->assertSame($expected, $ids);
    }

    public function test_cursor_survives_deletion_and_new_earlier_records(): void
    {
        foreach (['A', 'B', 'C', 'D'] as $name) {
            Mosque::factory()->create(compact('name'));
        }
        $one = $this->getJson(self::URL.'?per_page=2')->assertOk()->assertJsonCount(2, 'data');
        Mosque::where('name', 'A')->delete();
        Mosque::factory()->create(['name' => 'AB']);
        $two = $this->getJson(self::URL.'?per_page=2&cursor='.$one->json('meta.next_cursor'))->assertOk()->assertJsonPath('meta.next_cursor', null);
        $this->assertSame(['C', 'D'], array_column($two->json('data'), 'name'));
    }

    public function test_tied_distances_have_no_duplicates_or_gaps(): void
    {
        $origin = ['latitude' => 6.37, 'longitude' => 2.42];
        $ids = Mosque::factory()->count(5)->create($origin)->modelKeys();
        $params = $origin + ['per_page' => 2];
        $seen = [];
        for ($i = 0; $i < 3; $i++) {
            $page = $this->postJson(self::URL.'/nearby', $params)->assertOk();
            array_push($seen, ...array_column($page->json('data'), 'id'));
            $params['cursor'] = $page->json('meta.next_cursor');
        }
        $this->assertNull($params['cursor']);
        $this->assertSame($ids, $seen);
    }

    public function test_area_includes_edges_and_handles_date_line(): void
    {
        Mosque::factory()->create(['latitude' => 6, 'longitude' => 2, 'name' => 'Limite']);
        Mosque::factory()->create(['latitude' => 6, 'longitude' => 2, 'publication_status' => 'pending']);
        foreach ([179, -179] as $lng) {
            Mosque::factory()->create(['latitude' => 6, 'longitude' => $lng]);
        }
        $this->postJson(self::URL.'/area', self::AREA)->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.name', 'Limite');
        $this->postJson(self::URL.'/area', ['west' => 170, 'east' => -170] + self::AREA)->assertOk()->assertJsonCount(2, 'data');
    }

    public function test_invalid_search_inputs_are_rejected(): void
    {
        foreach ([['north' => 5], ['west' => 181], ['cursor' => 'invalid'], ['per_page' => 51], ['latitude' => 6, 'longitude' => 2]] as $bad) {
            $this->postJson(self::URL.'/area', $bad + self::AREA)->assertUnprocessable();
        }
        $this->postJson(self::URL.'/area', [])->assertUnprocessable();
    }
}
