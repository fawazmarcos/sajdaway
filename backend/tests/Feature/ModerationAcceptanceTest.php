<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Notification;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ModerationAcceptanceTest extends TestCase
{
    use RefreshDatabase;

    private const BASE = '/api/v1/moderation';

    public function test_both_queues_require_moderation_rights_before_validating_pages(): void
    {
        $member = User::factory()->create();
        $moderator = User::factory()->create(['role' => 'moderator']);
        $queues = [self::BASE.'/contributions', self::BASE.'/reports'];
        foreach ($queues as $url) {
            $this->getJson($url)->assertUnauthorized();
        }
        Sanctum::actingAs($member);
        foreach ($queues as $url) {
            $this->getJson($url.'?page=0')->assertForbidden();
        }
        Sanctum::actingAs($moderator);
        foreach ($queues as $url) {
            foreach (['page=0', 'page[]=1', 'page=1000001', 'page=1.5'] as $query) {
                $this->getJson($url.'?'.$query)->assertUnprocessable()->assertJsonValidationErrors('page');
            }
        }
    }

    public function test_pending_page_and_decision_do_not_disclose_private_fields(): void
    {
        Notification::fake();
        $this->freezeTime();
        $author = User::factory()->create();
        Sanctum::actingAs(User::factory()->create(['role' => 'moderator']));
        $ids = [];
        for ($i = 0; $i < 26; $i++) {
            $ids[] = $author->contributions()->create([
                'name' => 'Zongo '.$i, 'city' => 'Cotonou', 'country' => 'Bénin',
                'latitude' => 6.365, 'longitude' => 2.425, 'status' => 'pending',
            ])->id;
        }
        $url = self::BASE.'/contributions';
        $page = $this->getJson($url)->assertOk()->assertJsonCount(25, 'data');
        $this->assertSame(array_slice(array_reverse($ids), 0, 25), array_column($page->json('data'), 'id'));
        $this->getJson($url.'?page=2')->assertJsonCount(1, 'data')->assertJsonPath('data.0.id', $ids[0]);
        $decision = $this->patchJson($url.'/'.$ids[25], [
            'revision' => 1, 'status' => 'rejected', 'moderator_note' => 'Adresse à revoir.',
        ])->assertOk()->assertJsonPath('data.status', 'rejected');
        foreach ([$page, $decision] as $response) {
            $this->assertTrue($response->headers->hasCacheControlDirective('no-store'));
            foreach (['user_id', 'reviewed_by', 'moderator_note'] as $field) {
                $response->assertDontSee('"'.$field.'"', false);
            }
        }
        $this->getJson($url)->assertJsonCount(25, 'data')->assertJsonPath('next_page_url', null)->assertJsonMissing(['id' => $ids[25]]);
    }

    public function test_invalid_identifiers_never_reach_model_binding(): void
    {
        Sanctum::actingAs(User::factory()->create(['role' => 'moderator']));
        foreach (['1.0', '1e0', '-1', '01', str_repeat('9', 40)] as $id) {
            $this->patchJson(self::BASE."/contributions/$id")->assertNotFound();
            $this->patchJson(self::BASE."/mosques/$id/withdraw")->assertNotFound();
            $this->getJson(self::BASE."/contributions/$id/matches")->assertNotFound();
            $this->postJson("/api/v1/contributions/$id/correct")->assertNotFound();
            $this->getJson("/api/v1/mosques/1/photos/$id")->assertNotFound();
        }
    }
}
