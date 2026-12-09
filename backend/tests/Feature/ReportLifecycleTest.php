<?php

namespace Tests\Feature;

use App\Models\Mosque;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Mail;
use Tests\TestCase;

class ReportLifecycleTest extends TestCase
{
    use RefreshDatabase;

    private const MINE = '/api/v1/reports/mine';

    private const QUEUE = '/api/v1/moderation/reports';

    private function bearer(string $token): void
    {
        // Each request must resolve the bearer afresh, even within one test process.
        Auth::forgetGuards();
        $this->withToken($token);
    }

    public function test_place_and_photo_decisions_reach_only_the_author(): void
    {
        config(['mail.default' => 'array', 'queue.default' => 'sync']);
        $author = User::factory()->create();
        $moderator = User::factory()->create(['role' => 'moderator']);
        $token = $author->createToken('mobile')->plainTextToken;
        $review = $moderator->createToken('review')->plainTextToken;
        $source = $author->contributions()->create([
            'name' => 'Centre', 'latitude' => 6.37, 'longitude' => 2.42, 'status' => 'published',
        ]);
        $photo = $source->photos()->create(['path' => 'private/example.jpg', 'mime_type' => 'image/jpeg', 'size' => 512, 'status' => 'published']);
        $place = Mosque::factory()->create(['mosque_contribution_id' => $source->id]);
        $url = "/api/v1/mosques/$place->id/reports";
        $this->bearer($token);
        $body = ['reason' => 'duplicate', 'details' => 'DETAIL_CONFIDENTIEL'];
        $first = $this->postJson($url, $body)->assertAccepted()->assertJsonPath('data.photo_id', null)->json('data.id');
        $second = $this->postJson($url, $body + ['photo_id' => $photo->id])->assertAccepted()->assertJsonPath('data.photo_id', $photo->id)->json('data.id');
        $this->postJson($url, $body)->assertConflict();
        $this->getJson(self::MINE)->assertJsonCount(2, 'data')->assertJsonPath('data.0.status', 'pending')->assertJsonPath('data.0.photo_number', 1);
        $this->getJson(self::QUEUE)->assertForbidden();
        $decision = ['status' => 'resolved', 'moderator_note' => 'NOTE_INTERNE', 'reporter_reply' => 'REPONSE_PRIVEE'];
        $target = self::QUEUE."/$first";
        $this->patchJson($target, $decision)->assertForbidden();

        $this->bearer($review);
        $this->getJson(self::MINE)->assertJsonCount(0, 'data');
        $this->getJson(self::QUEUE)->assertJsonCount(2, 'data')->assertJsonPath('data.1.photo_id', $photo->id);
        $this->patchJson($target, ['status' => 'resolved'])->assertJsonValidationErrors('moderator_note');
        $this->patchJson($target, $decision)->assertOk();
        $this->patchJson($target, ['status' => 'dismissed'] + $decision)->assertConflict();
        $this->patchJson(self::QUEUE."/$second", ['status' => 'dismissed', 'moderator_note' => 'NOTE_INTERNE'])->assertOk();
        $this->getJson(self::QUEUE)->assertJsonCount(0, 'data');

        $this->bearer($token);
        $this->getJson(self::MINE)->assertOk()->assertDontSee('NOTE_INTERNE')->assertDontSee('private/')
            ->assertJsonPath('data.0.status', 'dismissed')->assertJsonPath('data.0.reply', null)
            ->assertJsonPath('data.1.status', 'resolved')->assertJsonPath('data.1.reply', 'REPONSE_PRIVEE');
        $this->postJson('/api/v1/auth/logout')->assertSuccessful();
        $this->bearer($token);
        $this->getJson(self::MINE)->assertUnauthorized();
        $this->postJson($url, $body)->assertUnauthorized();
        $this->assertDatabaseCount('mosque_reports', 2);

        $messages = Mail::mailer('array')->getSymfonyTransport()->messages();
        $this->assertCount(4, $messages);
        $labels = ['Fiche signalée', 'Photo signalée', "n° $first a été résolu", "n° $second a été classé sans suite"];
        foreach ($messages as $index => $sent) {
            $mail = $sent->getOriginalMessage();
            $this->assertSame([$index < 2 ? $moderator->email : $author->email], array_map(fn ($to) => $to->getAddress(), $mail->getTo()));
            foreach ([$mail->getTextBody(), $mail->getHtmlBody()] as $content) {
                $this->assertStringContainsString($labels[$index], $content);
                $this->assertDoesNotMatchRegularExpression('/NOTE_INTERNE|DETAIL_CONFIDENTIEL|REPONSE_PRIVEE/', $content);
            }
        }
    }

    public function test_invalid_target_ids_are_rejected_before_model_binding(): void
    {
        Mosque::factory()->create(['id' => 1]);
        $this->bearer(User::factory()->create(['role' => 'moderator'])->createToken('review')->plainTextToken);
        foreach (['1.0', '1e0', 'abc', str_repeat('9', 40)] as $id) {
            $this->postJson("/api/v1/mosques/$id/reports", ['reason' => 'other'])->assertNotFound();
            $this->patchJson(self::QUEUE."/$id", [])->assertNotFound();
        }
    }
}
