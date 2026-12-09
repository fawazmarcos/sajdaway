<?php

namespace Tests\Feature;

use App\Models\Mosque;
use App\Models\MosqueContribution;
use App\Models\User;
use App\Notifications\NewModerationItem;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Notification;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ReportTargetTest extends TestCase
{
    use RefreshDatabase;

    private User $author;

    private User $moderator;

    private Mosque $place;

    private MosqueContribution $source;

    private string $url;

    protected function setUp(): void
    {
        parent::setUp();
        Notification::fake();
        $this->author = User::factory()->create();
        $this->moderator = User::factory()->create(['role' => 'moderator']);
        $this->source = $this->author->contributions()->create([
            'name' => 'Centre', 'city' => 'Cotonou', 'country' => 'Bénin', 'latitude' => 6.37, 'longitude' => 2.42, 'status' => 'published',
        ]);
        $this->place = Mosque::factory()->create(['mosque_contribution_id' => $this->source->id]);
        $this->url = "/api/v1/mosques/{$this->place->id}/reports";
    }

    private function photo(string $status = 'published'): int
    {
        return $this->source->photos()->create(['path' => uniqid('private/'), 'mime_type' => 'image/jpeg', 'size' => 512, 'status' => $status])->id;
    }

    public function test_all_six_reasons_and_unicode_boundaries(): void
    {
        $this->postJson($this->url, ['reason' => 'other'])->assertUnauthorized();
        Sanctum::actingAs($this->author);
        foreach (['closed', 'duplicate', 'wrong_location', 'incorrect_information', 'inappropriate_content', 'other'] as $reason) {
            $this->postJson($this->url, ['reason' => $reason, 'details' => str_repeat('é', 2000)])
                ->assertAccepted()->assertJsonPath('data.reason', $reason)->assertJsonPath('data.photo_id', null);
        }
        $this->postJson($this->url, ['reason' => 'fake'])->assertJsonValidationErrors('reason');
        $this->postJson($this->url, ['reason' => 'other', 'details' => str_repeat('é', 2001)])->assertJsonValidationErrors('details');
        $this->postJson($this->url, ['reason' => 'other', 'photo_id' => true])->assertJsonValidationErrors('photo_id');
        $this->assertDatabaseCount('mosque_reports', 6);
    }

    public function test_unavailable_or_foreign_targets_never_notify(): void
    {
        Sanctum::actingAs($this->author);
        $id = $this->photo();
        $payload = ['reason' => 'other', 'photo_id' => $id];
        $this->postJson($this->url, ['reason' => 'closed', 'photo_id' => $id])->assertJsonValidationErrors('reason');
        $other = Mosque::factory()->create();
        $this->postJson("/api/v1/mosques/$other->id/reports", $payload)->assertNotFound();
        foreach ([$this->photo('pending'), $this->photo('archived'), 999999] as $hidden) {
            $this->postJson($this->url, ['photo_id' => $hidden] + $payload)->assertNotFound();
        }
        $this->source->update(['status' => 'pending']);
        $this->postJson($this->url, $payload)->assertNotFound();
        $this->place->update(['publication_status' => 'archived']);
        $this->postJson($this->url, ['reason' => 'closed'])->assertNotFound();
        $this->assertDatabaseCount('mosque_reports', 0);
        Notification::assertNothingSent();
    }

    public function test_one_pending_report_per_account_target_and_reason_until_decision(): void
    {
        Sanctum::actingAs($this->author);
        $id = $this->photo();
        $payload = ['reason' => 'inappropriate_content', 'photo_id' => $id, 'details' => 'Visage visible'];
        $report = $this->postJson($this->url, $payload + ['status' => 'resolved', 'user_id' => $this->moderator->id])
            ->assertAccepted()->assertJsonPath('data.photo_id', $id)->assertJsonPath('data.status', 'pending')->json('data.id');
        $this->postJson($this->url, ['details' => 'Autre texte'] + $payload)->assertConflict();
        Notification::assertSentToTimes($this->moderator, NewModerationItem::class, 1);
        $this->postJson($this->url, ['photo_id' => $this->photo()] + $payload)->assertAccepted();
        $this->postJson($this->url, ['reason' => $payload['reason']])->assertAccepted();
        $this->postJson($this->url, ['reason' => $payload['reason']])->assertConflict();
        Sanctum::actingAs(User::factory()->create());
        $this->postJson($this->url, $payload)->assertAccepted();
        Sanctum::actingAs($this->moderator);
        $queue = '/api/v1/moderation/reports';
        $this->getJson($queue)->assertOk()->assertJsonPath('data.0.photo_id', $id)->assertJsonMissingPath('data.0.user_id')->assertDontSee('private/');
        $this->patchJson("$queue/$report", ['status' => 'resolved', 'moderator_note' => 'Vérifié'])->assertOk();
        Sanctum::actingAs($this->author);
        $this->postJson($this->url, $payload)->assertAccepted();
        $this->assertDatabaseCount('mosque_reports', 5);
    }

    public function test_rate_limit_applies_even_to_retries(): void
    {
        Sanctum::actingAs($this->author);
        $body = ['reason' => 'other'];
        $this->postJson($this->url, $body)->assertAccepted();
        for ($i = 1; $i < 10; $i++) {
            $this->postJson($this->url, $body)->assertConflict();
        }
        $this->postJson($this->url, $body)->assertTooManyRequests();
        Notification::assertSentToTimes($this->moderator, NewModerationItem::class, 1);
    }
}
