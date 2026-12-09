<?php

namespace Tests\Feature;

use App\Models\Mosque;
use App\Models\MosqueContribution;
use App\Models\User;
use App\Notifications\ContributionStatusChanged;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PublicationIntegrityTest extends TestCase
{
    use RefreshDatabase;

    private User $author;

    private User $moderator;

    private const BASE = '/api/v1/moderation/';

    private const PLACE = ['name' => 'Essai', 'city' => 'Cotonou', 'country' => 'Bénin', 'latitude' => 6.37, 'longitude' => 2.39, 'visibility' => 'anonymous'];

    protected function setUp(): void
    {
        parent::setUp();
        Notification::fake();
        Storage::fake('local');
        $this->author = User::factory()->create();
        $this->moderator = User::factory()->create(['role' => 'moderator']);
        Sanctum::actingAs($this->moderator);
    }

    private function pending(): MosqueContribution
    {
        return MosqueContribution::create(self::PLACE + ['user_id' => $this->author->id, 'status' => 'pending']);
    }

    public function test_only_the_first_decision_wins_and_withdrawal_preserves_original_review(): void
    {
        $item = $this->pending();
        $url = self::BASE."contributions/$item->id";
        $this->patchJson($url, ['status' => 'published'])->assertOk();
        $mosque = Mosque::sole();
        $this->assertEquals($item->id, $mosque->mosque_contribution_id);
        $other = User::factory()->create(['role' => 'admin']);
        Sanctum::actingAs($other);
        foreach (['archived', 'published', 'rejected'] as $status) {
            $this->patchJson($url, compact('status') + ['moderator_note' => 'Déjà traitée'])->assertConflict();
        }
        $this->assertEquals($this->moderator->id, $item->fresh()->reviewed_by);
        Notification::assertSentToTimes($this->author, ContributionStatusChanged::class, 1);
        $withdraw = self::BASE."mosques/$mosque->id/withdraw";
        $payload = ['reason' => 'Fermeture confirmée'];
        Sanctum::actingAs($this->author);
        $this->patchJson($withdraw, $payload)->assertForbidden();
        Sanctum::actingAs($other);
        $this->patchJson($withdraw, [])->assertUnprocessable();
        $this->patchJson($withdraw, $payload)->assertNoContent();
        $this->patchJson($withdraw, $payload)->assertConflict();
        $this->assertDatabaseHas('mosques', ['id' => $mosque->id, 'withdrawn_by' => $other->id, 'withdrawal_reason' => $payload['reason'], 'publication_status' => 'archived']);
        $this->assertNotNull($mosque->fresh()->withdrawn_at);
        $this->assertSame('published', $item->fresh()->status);
        Sanctum::actingAs($this->author);
        $this->getJson('/api/v1/contributions/mine')->assertJsonPath('data.0.status', 'archived')->assertDontSee('Fermeture confirmée');
        $this->getJson("/api/v1/mosques/$mosque->id")->assertNotFound();
        $this->getJson('/api/v1/mosques')->assertJsonCount(0, 'data');
    }

    public function test_name_collision_rolls_back_the_decision(): void
    {
        $item = $this->pending();
        Mosque::factory()->create(['name' => $item->name]);
        $this->patchJson(self::BASE."contributions/$item->id", ['status' => 'published'])->assertConflict();
        $this->assertSame('pending', $item->fresh()->status);
        $this->assertNull($item->fresh()->reviewed_by);
        Notification::assertNothingSent();
    }

    public function test_incomplete_storage_prevents_publication_and_allows_retry(): void
    {
        $item = $this->pending();
        foreach (['one', 'two'] as $path) {
            $item->photos()->create(['path' => $path, 'size' => 3, 'mime_type' => 'image/jpeg']);
        }
        Storage::disk('local')->put('one', 'abc');
        $url = self::BASE."contributions/$item->id";
        $this->patchJson($url, ['status' => 'published'])->assertStatus(503);
        $this->assertDatabaseCount('mosques', 0);
        $this->assertSame(2, $item->photos()->where('status', 'pending')->count());
        Notification::assertNothingSent();
        Storage::disk('local')->put('two', 'def');
        $this->patchJson($url, ['status' => 'published'])->assertOk();
        $this->assertSame(2, $item->photos()->where('status', 'published')->count());
        $this->patchJson(self::BASE.'mosques/'.Mosque::sole()->id.'/withdraw', ['reason' => 'Test'])->assertNoContent();
        $this->assertSame(2, $item->photos()->where('status', 'archived')->count());
    }

    public function test_second_upload_failure_removes_all_files_and_rows(): void
    {
        Sanctum::actingAs($this->author);
        $disk = Storage::disk('local');
        $partial = \Mockery::mock($disk);
        $partial->shouldReceive('putFileAs')->once()->andReturnUsing(fn (...$args) => $disk->putFileAs(...$args));
        $partial->shouldReceive('putFileAs')->once()->andReturn(false);
        Storage::shouldReceive('disk')->with('local')->andReturn($partial);
        $this->post('/api/v1/contributions', self::PLACE + ['photos' => [UploadedFile::fake()->image('a.jpg'), UploadedFile::fake()->image('b.jpg')]], ['Accept' => 'application/json'])->assertStatus(503);
        $this->assertSame([], $disk->allFiles());
        $this->assertDatabaseCount('mosque_contributions', 0);
        $this->assertDatabaseCount('mosque_contribution_photos', 0);
        Notification::assertNothingSent();
    }

    public function test_outer_rollback_suppresses_the_decision_notification(): void
    {
        $item = $this->pending();
        DB::beginTransaction();
        try {
            $this->patchJson(self::BASE."contributions/$item->id", ['status' => 'rejected', 'moderator_note' => 'Doublon'])->assertOk();
            Notification::assertNothingSent();
        } finally {
            DB::rollBack();
        }
        Notification::assertNothingSent();
        $this->assertSame('pending', $item->fresh()->status);
    }

    public function test_pending_archive_never_creates_a_public_record(): void
    {
        $item = $this->pending();
        $url = self::BASE."contributions/$item->id";
        $this->patchJson($url, ['status' => 'archived'])->assertOk();
        $this->patchJson($url, ['status' => 'published'])->assertConflict();
        $this->assertDatabaseCount('mosques', 0);
        Notification::assertSentToTimes($this->author, ContributionStatusChanged::class, 1);
    }

    public function test_submit_then_publish_preserves_the_two_private_originals(): void
    {
        Sanctum::actingAs($this->author);
        $response = $this->post('/api/v1/contributions', self::PLACE + [
            'photos' => [UploadedFile::fake()->image('a.jpg'), UploadedFile::fake()->image('b.jpg')],
        ], ['Accept' => 'application/json'])->assertAccepted();
        $item = MosqueContribution::findOrFail($response->json('data.id'));
        $paths = $item->photos()->orderBy('id')->pluck('path')->all();
        $this->assertCount(2, $paths);
        $this->assertDatabaseCount('mosques', 0);
        Sanctum::actingAs($this->moderator);
        $this->patchJson(self::BASE."contributions/$item->id", ['status' => 'published'])->assertOk();
        $this->assertSame($paths, $item->photos()->where('status', 'published')->orderBy('id')->pluck('path')->all());
        Storage::disk('local')->assertExists($paths);
    }
}
