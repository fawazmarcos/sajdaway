<?php

namespace Tests\Feature;

use App\Models\Mosque;
use App\Models\MosqueReport;
use App\Models\User;
use App\Notifications\ReportReviewed;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Notification;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ReportHistoryTest extends TestCase
{
    use RefreshDatabase;

    private const MINE = '/api/v1/reports/mine';

    private User $author;

    private User $moderator;

    private Mosque $place;

    protected function setUp(): void
    {
        parent::setUp();
        Notification::fake();
        $this->author = User::factory()->create();
        $this->moderator = User::factory()->create(['role' => 'moderator']);
        $this->place = Mosque::factory()->create();
    }

    private function report(array $values = []): MosqueReport
    {
        return MosqueReport::create($values + [
            'user_id' => $this->author->id, 'mosque_id' => $this->place->id, 'reason' => 'other', 'details' => 'Texte confidentiel', 'status' => 'pending',
        ]);
    }

    public function test_history_is_private_and_uses_a_stable_cursor(): void
    {
        $this->getJson(self::MINE)->assertUnauthorized();
        $first = $this->report(['status' => 'dismissed', 'moderator_note' => 'Ancienne note privée']);
        for ($i = 0; $i < 20; $i++) {
            $this->report(['status' => 'resolved']);
        }
        Sanctum::actingAs($this->moderator);
        $this->getJson(self::MINE.'?user_id='.$this->author->id)->assertOk()->assertJsonCount(0, 'data');
        Sanctum::actingAs($this->author);
        $page = $this->getJson(self::MINE)->assertOk()->assertJsonCount(20, 'data')->assertJsonMissingPath('data.0.user_id');
        $this->assertStringContainsString('no-store', $page->headers->get('Cache-Control'));
        $this->report();
        $this->getJson(self::MINE.'?before_id='.$page->json('next_before_id'))->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.id', $first->id)->assertJsonPath('data.0.reply', null)
            ->assertDontSee('Ancienne note')->assertJsonPath('next_before_id', null);
        $this->getJson(self::MINE.'?before_id=0')->assertUnprocessable();
    }

    public function test_photo_number_disappears_after_removal_and_private_place_data_stays_hidden(): void
    {
        $source = $this->author->contributions()->create(['name' => 'Mosquée', 'latitude' => 6.37, 'longitude' => 2.42, 'status' => 'published']);
        $this->place->mosque_contribution_id = $source->id;
        $this->place->save();
        foreach ([1, 2] as $n) {
            $photo = $source->photos()->create(['path' => "private/$n", 'mime_type' => 'image/jpeg', 'size' => 500, 'status' => 'published']);
        }
        $this->report(['photo_id' => $photo->id]);
        Sanctum::actingAs($this->author);
        $this->getJson(self::MINE)->assertOk()->assertJsonPath('data.0.target', 'photo')->assertJsonPath('data.0.photo_number', 2)->assertDontSee('private/');
        $photo->update(['status' => 'archived']);
        $this->getJson(self::MINE)->assertJsonPath('data.0.photo_number', null);
        $this->place->update(['publication_status' => 'archived']);
        $this->getJson(self::MINE)->assertJsonPath('data.0.mosque', null)->assertDontSee($this->place->name);
    }

    public function test_only_the_reporter_receives_the_final_decision_once(): void
    {
        $report = $this->report();
        $url = "/api/v1/moderation/reports/$report->id";
        $body = ['status' => 'resolved', 'moderator_note' => 'Note interne', 'reporter_reply' => 'Entrée corrigée'];
        Sanctum::actingAs($this->moderator);
        $this->patchJson($url, ['reporter_reply' => str_repeat('é', 2001)] + $body)->assertJsonValidationErrors('reporter_reply');
        $this->patchJson($url, $body)->assertOk();
        $this->patchJson($url, $body)->assertConflict();
        Notification::assertSentToTimes($this->author, ReportReviewed::class, 1);
        Notification::assertNotSentTo($this->moderator, ReportReviewed::class);
        $mail = Notification::sent($this->author, ReportReviewed::class)->sole()->toMail($this->author);
        $text = implode(' ', $mail->introLines);
        $this->assertStringContainsString('résolu', $text);
        foreach (['Note interne', 'Texte confidentiel', 'Entrée corrigée'] as $private) {
            $this->assertStringNotContainsString($private, $text);
        }
        Sanctum::actingAs($this->author);
        $this->getJson(self::MINE)->assertJsonPath('data.0.reply', 'Entrée corrigée')->assertJsonPath('data.0.status', 'resolved')
            ->assertJsonMissingPath('data.0.reviewed_by')->assertDontSee('Note interne');
    }

    public function test_rollback_and_missing_author_do_not_send_mail(): void
    {
        $report = $this->report();
        DB::beginTransaction();
        try {
            $report->decide($this->moderator, 'dismissed', 'Note', null);
        } finally {
            DB::rollBack();
        }
        $this->assertSame('pending', $report->fresh()->status);
        $this->author->delete();
        $report->refresh()->decide($this->moderator, 'dismissed', 'Note', null);
        Notification::assertNothingSent();
    }
}
