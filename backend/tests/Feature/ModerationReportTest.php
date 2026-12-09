<?php

namespace Tests\Feature;

use App\Models\Mosque;
use App\Models\MosqueContribution;
use App\Models\MosqueReport;
use App\Models\User;
use App\Notifications\ReportReviewed;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ModerationReportTest extends TestCase
{
    use RefreshDatabase;

    private User $author;

    private User $operator;

    private MosqueContribution $source;

    private Mosque $place;

    private string $api;

    private const DECISION = ['status' => 'resolved', 'moderator_note' => 'NOTE_INTERNE', 'reporter_reply' => 'Réponse privée'];

    private const REMOVE = ['confirm' => '1'] + self::DECISION;

    protected function setUp(): void
    {
        parent::setUp();
        Notification::fake();
        Storage::fake('local');
        $this->author = User::factory()->create();
        $this->operator = User::factory()->create(['role' => 'moderator']);
        $this->source = User::factory()->create()->contributions()->create([
            'name' => 'Centre', 'latitude' => 6.37, 'longitude' => 2.42, 'status' => 'published',
        ]);
        $this->place = Mosque::factory()->create(['name' => 'Marché', 'mosque_contribution_id' => $this->source->id]);
        $this->api = "/api/v1/mosques/{$this->place->id}";
    }

    private function photo(?MosqueContribution $source = null): int
    {
        $path = UploadedFile::fake()->image('photo.png', 16, 16)->store('photos', 'local');

        return ($source ?? $this->source)->photos()->create([
            'path' => $path, 'size' => Storage::disk('local')->size($path), 'mime_type' => 'image/png', 'status' => 'published',
        ])->id;
    }

    private function report(?int $photo = null, string $reason = 'other'): MosqueReport
    {
        return MosqueReport::create(['user_id' => $this->author->id, 'mosque_id' => $this->place->id, 'photo_id' => $photo,
            'reason' => $reason, 'details' => '<em>Précision privée</em>', 'status' => 'pending']);
    }

    public function test_photo_withdrawal_preserves_place_and_other_photo_and_updates_mobile_views(): void
    {
        $first = $this->photo();
        $other = $this->photo();
        $report = $this->report($first);
        $this->getJson("$this->api/photos/$first")->assertOk();
        $this->actingAs($this->operator)->get(route('reports.show', $report))->assertOk()
            ->assertSee("$this->api/photos/$first")->assertDontSee("$this->api/photos/$other")
            ->assertSee($report->details)->assertDontSee($report->details, false)->assertDontSee($this->author->email);
        $this->post(route('reports.decide', $report), self::REMOVE + ['withdrawal' => 'photo'])->assertRedirectToRoute('reports.index');
        $this->getJson("$this->api/photos/$first")->assertNotFound();
        $this->getJson("$this->api/photos/$other")->assertOk();
        $this->getJson($this->api)->assertOk()->assertJsonPath('data.photo_ids', [$other])->assertDontSee('NOTE_INTERNE');
        $this->assertDatabaseHas('mosque_reports', ['id' => $report->id, 'withdrawal' => 'photo', 'reviewed_by' => $this->operator->id]);
        Notification::assertSentToTimes($this->author, ReportReviewed::class, 1);
        Sanctum::actingAs($this->author);
        $this->getJson('/api/v1/reports/mine')->assertJsonPath('data.0.reply', 'Réponse privée')
            ->assertJsonPath('data.0.photo_number', null)->assertJsonPath('data.0.status', 'resolved')->assertDontSee('NOTE_INTERNE');
        Sanctum::actingAs($this->source->contributor);
        $this->getJson('/api/v1/contributions/mine')->assertJsonPath('data.0.photos_count', 1);
    }

    public function test_whole_place_withdrawal_is_justified_and_stale_report_cannot_withdraw_again(): void
    {
        $photo = $this->photo();
        $first = $this->report();
        $other = $this->report($photo);
        $this->actingAs($this->operator)->post(route('reports.decide', $first), self::REMOVE + ['withdrawal' => 'mosque'])->assertRedirectToRoute('reports.index');
        $this->assertDatabaseHas('mosques', ['id' => $this->place->id, 'withdrawn_by' => $this->operator->id, 'withdrawal_reason' => 'NOTE_INTERNE']);
        $this->getJson($this->api)->assertNotFound();
        $this->getJson("$this->api/photos/$photo")->assertNotFound();
        $this->get(route('reports.show', $other))->assertSee('plus disponible')->assertDontSee('name="withdrawal"', false);
        $this->post(route('reports.decide', $other), self::REMOVE + ['withdrawal' => 'photo'])->assertConflict();
        $this->assertSame('pending', $other->refresh()->status);
        Notification::assertSentToTimes($this->author, ReportReviewed::class, 1);
        $this->post(route('reports.decide', $other), self::DECISION)->assertRedirectToRoute('reports.index');
        Sanctum::actingAs($this->author);
        $this->getJson('/api/v1/reports/mine')->assertJsonPath('data.0.mosque', null)->assertDontSee('NOTE_INTERNE');
    }

    public function test_invalid_requests_cannot_redirect_or_escalate_a_withdrawal(): void
    {
        $photo = $this->photo();
        $url = route('reports.decide', $this->report($photo));
        $this->actingAs($this->operator);
        $this->post($url, ['status' => 'resolved'])->assertSessionHasErrors('moderator_note');
        foreach (['photo', 'mosque'] as $target) {
            $this->post($url, self::DECISION + ['withdrawal' => $target])->assertSessionHasErrors('confirm');
        }
        $this->post($url, ['status' => 'dismissed', 'withdrawal' => 'photo'] + self::REMOVE)->assertSessionHasErrors('withdrawal');
        $this->post($url, ['photo_id' => 999, 'mosque_id' => 999] + self::REMOVE)->assertSessionHasErrors(['photo_id', 'mosque_id']);
        $this->post($url, ['withdrawal' => 'mosque'] + self::REMOVE)->assertConflict();
        $foreign = $this->source->replicate();
        $foreign->save();
        $wrong = $this->report($this->photo($foreign));
        $this->post(route('reports.decide', $wrong), ['withdrawal' => 'photo'] + self::REMOVE)->assertConflict();
        $this->assertSame(2, MosqueReport::where('status', 'pending')->count());
        $this->assertSame('published', $this->place->refresh()->publication_status);
        Notification::assertNothingSent();
    }

    public function test_dismissal_and_replay_leave_the_photo_visible_and_notify_once(): void
    {
        $photo = $this->photo();
        $item = $this->report($photo);
        $url = route('reports.decide', $item);
        $this->actingAs($this->operator)->post($url, ['status' => 'dismissed'] + self::DECISION)->assertRedirectToRoute('reports.index');
        $this->actingAs(User::factory()->create(['role' => 'admin']))->post($url, ['withdrawal' => 'photo'] + self::REMOVE)->assertConflict();
        $this->get(route('reports.show', $item))->assertConflict();
        $this->getJson("$this->api/photos/$photo")->assertOk();
        $this->assertSame('dismissed', $item->refresh()->status);
        Notification::assertSentToTimes($this->author, ReportReviewed::class, 1);
    }

    public function test_pending_queue_is_filtered_paginated_and_redacted(): void
    {
        $item = $this->report($this->photo(), 'duplicate');
        $this->report(null, 'closed');
        for ($i = 0; $i < 15; $i++) {
            $copy = $item->replicate();
            $copy->user_id = null;
            $copy->save();
        }
        $url = route('reports.index');
        $this->actingAs($this->operator)->get("$url?q=March&target=photo&reason=duplicate")->assertOk()
            ->assertViewHas('items', fn ($items) => $items->count() === 15 && $items->total() === 16)
            ->assertSee('Suivante')->assertDontSee('Précision privée')->assertDontSee($this->author->email);
        $this->get("$url?q=$item->id")->assertViewHas('items', fn ($items) => $items->total() === 1);
        $this->get("$url?target=invalid")->assertSessionHasErrors('target');
        $this->post(route('reports.decide', $item), self::DECISION);
        $this->get("$url?q=$item->id")->assertSee('Aucun résultat');
    }

    public function test_guest_contributor_and_forged_form_cannot_decide(): void
    {
        $item = $this->report();
        $url = route('reports.decide', $item);
        $this->get(route('reports.show', $item))->assertRedirectToRoute('login');
        $this->actingAs($this->author)->post($url, self::DECISION)->assertRedirectToRoute('login');
        $this->app['env'] = 'local';
        $this->actingAs($this->operator)->post($url, self::DECISION)->assertStatus(419);
        $this->assertSame('pending', $item->refresh()->status);
        Notification::assertNothingSent();
    }
}
