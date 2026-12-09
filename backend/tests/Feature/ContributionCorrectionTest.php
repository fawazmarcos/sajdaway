<?php

namespace Tests\Feature;

use App\Models\MosqueContribution;
use App\Models\User;
use App\Notifications\ContributionStatusChanged;
use App\Notifications\NewModerationItem;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ContributionCorrectionTest extends TestCase
{
    use RefreshDatabase;

    private const PLACE = ['name' => 'Entrée', 'latitude' => 6.37, 'longitude' => 2.42, 'city' => 'Cotonou', 'country' => 'Bénin', 'visibility' => 'anonymous'];

    private const BASE = '/api/v1/contributions';

    public function test_only_owner_can_correct_once_and_only_current_revision_can_be_published(): void
    {
        Storage::fake('local');
        Notification::fake();
        $author = User::factory()->create();
        $moderator = User::factory()->create(['role' => 'moderator']);
        Sanctum::actingAs($author);
        $this->postJson(self::BASE, self::PLACE + ['photos' => [UploadedFile::fake()->image('test.jpg')]])->assertAccepted();
        $item = MosqueContribution::sole();
        $review = "/api/v1/moderation/contributions/$item->id";
        $url = self::BASE."/$item->id/correct";
        $changes = ['revision' => 1, 'photo_action' => 'keep', 'name' => 'Entrée sud'] + self::PLACE;
        $this->postJson($url, $changes)->assertConflict();
        Sanctum::actingAs($moderator);
        $this->patchJson($review, ['status' => 'rejected'])->assertUnprocessable();
        $this->patchJson($review, ['status' => 'needs_correction'])->assertUnprocessable();
        $this->patchJson($review, ['status' => 'needs_correction', 'moderator_note' => 'Précisez le nom'])->assertOk();
        $this->getJson(self::BASE.'/mine')->assertJsonCount(0, 'data');
        $this->postJson($url, $changes)->assertNotFound();
        Sanctum::actingAs($author);
        $this->getJson(self::BASE.'/mine')->assertJsonPath('data.0.moderator_note', 'Précisez le nom')->assertJsonPath('data.0.photos_count', 1)->assertJsonMissingPath('data.0.reviewed_by');
        $this->postJson($url, ['photo_action' => 'replace'] + $changes)->assertUnprocessable();
        $this->postJson($url, $changes)->assertAccepted()->assertJsonPath('data.id', $item->id)->assertJsonPath('data.status', 'pending')->assertJsonPath('data.revision', 2)->assertJsonPath('data.moderator_note', null);
        $this->postJson($url, $changes)->assertConflict();
        $this->assertDatabaseCount('mosque_contributions', 1);
        $this->assertDatabaseHas('contribution_corrections', ['revision' => 1, 'moderator_note' => 'Précisez le nom']);
        $this->assertSame('pending', $item->photos()->sole()->status);
        $this->assertDatabaseCount('mosques', 0);
        Notification::assertSentToTimes($moderator, NewModerationItem::class, 2);
        $mail = Notification::sent($author, ContributionStatusChanged::class)->sole()->toMail($author);
        $this->assertStringContainsString('Précisez le nom', implode(' ', $mail->introLines));
        Sanctum::actingAs($moderator);
        $this->patchJson($review, ['status' => 'published'])->assertConflict();
        $this->patchJson($review, ['status' => 'published', 'revision' => 2])->assertOk();
        $this->assertDatabaseHas('mosques', ['name' => 'Entrée sud']);
        Notification::assertSentToTimes($author, ContributionStatusChanged::class, 2);
    }

    public function test_replacement_and_removal_are_explicit_and_stale_edits_are_refused(): void
    {
        Storage::fake('local');
        Notification::fake();
        $author = User::factory()->create();
        Sanctum::actingAs($author);
        $item = $author->contributions()->create(self::PLACE + ['status' => 'needs_correction']);
        $url = self::BASE."/$item->id/correct";
        $payload = ['revision' => 1, 'photo_action' => 'replace', 'photos' => [UploadedFile::fake()->image('test.jpg')]] + self::PLACE;
        $this->postJson($url, $payload)->assertAccepted();
        $path = $item->photos()->sole()->path;
        Storage::disk('local')->assertExists($path);
        $item->refresh()->update(['status' => 'needs_correction']);
        $this->postJson($url, $payload)->assertConflict();
        $this->postJson($url, ['revision' => 2, 'photo_action' => 'remove'] + self::PLACE)->assertAccepted();
        Storage::disk('local')->assertMissing($path);
        $this->assertDatabaseCount('mosque_contribution_photos', 0);
        $item->refresh()->update(['status' => 'rejected']);
        $this->postJson($url, ['revision' => 3, 'photo_action' => 'keep'] + self::PLACE)->assertConflict();
    }

    public function test_public_profile_does_not_sign_anonymous_submissions_and_mine_is_paginated(): void
    {
        Notification::fake();
        $user = User::factory()->create(['name' => 'Testeur public', 'contributor_visibility' => 'public']);
        $moderator = User::factory()->create(['role' => 'moderator']);
        foreach (['public', 'anonymous'] as $mode) {
            Sanctum::actingAs($user);
            $id = $this->postJson(self::BASE, ['visibility' => $mode, 'name' => 'Lieu '.$mode, 'latitude' => $mode === 'public' ? 6.37 : 6.38] + self::PLACE)->assertAccepted()->json('data.id');
            Sanctum::actingAs($moderator);
            $this->patchJson("/api/v1/moderation/contributions/$id", ['status' => 'published'])->assertOk();
            $this->getJson('/api/v1/mosques?search='.$mode)->assertJsonPath('data.0.signature', $mode === 'public' ? $user->name : null)->assertDontSee($user->email);
        }
        Sanctum::actingAs($user);
        for ($i = 0; $i < 19; $i++) {
            $user->contributions()->create(self::PLACE);
        }
        $this->getJson(self::BASE.'/mine')->assertJsonCount(20, 'data')->assertJsonPath('has_more', true);
        $this->getJson(self::BASE.'/mine?page=2')->assertJsonCount(1, 'data')->assertJsonPath('has_more', false);
    }
}
