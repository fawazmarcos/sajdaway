<?php

namespace Tests\Feature;

use App\Models\ContributionWorkflow;
use App\Models\Mosque;
use App\Models\MosqueContribution;
use App\Models\User;
use App\Notifications\ContributionStatusChanged;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class ModerationProposalTest extends TestCase
{
    use RefreshDatabase;

    private User $author;

    private User $operator;

    private MosqueContribution $item;

    private string $url;

    protected function setUp(): void
    {
        parent::setUp();
        Notification::fake();
        Storage::fake('local');
        $this->author = User::factory()->create();
        $this->operator = User::factory()->create(['role' => 'moderator']);
        $this->item = $this->author->contributions()->create(['name' => 'Marché <b>Nord</b>', 'address' => 'Rue 12', 'latitude' => 6.37, 'longitude' => 2.42, 'status' => 'pending']);
        $this->url = route('proposals.show', $this->item);
    }

    private function addPhoto(): int
    {
        $file = UploadedFile::fake()->image('entrée.png', 20, 20);
        $path = $file->store('contributions', 'local');

        return $this->item->photos()->create(['path' => $path, 'size' => Storage::disk('local')->size($path), 'mime_type' => 'image/png'])->id;
    }

    public function test_private_gallery_checks_role_scope_and_current_state(): void
    {
        $photo = $this->addPhoto();
        $url = "$this->url/photos/$photo";
        $this->get($url)->assertRedirectToRoute('login');
        $this->actingAs($this->author)->post("$this->url/decision", ['status' => 'published', 'revision' => 1])->assertRedirectToRoute('login');
        $this->actingAs($this->author)->get($url)->assertRedirectToRoute('login');
        $this->actingAs($this->operator)->get($url)->assertOk()->assertHeader('Content-Type', 'image/jpeg')->assertHeader('Cache-Control', 'no-store, private');
        $other = $this->item->replicate();
        $other->save();
        $this->get(route('proposals.photo', [$other, $photo]))->assertNotFound();
        $this->get($this->url)->assertOk()->assertSee($url)->assertDontSee('contributions/')->assertDontSee($this->author->email)->assertDontSee('<b>Nord</b>', false);
        $this->post("$this->url/decision", ['revision' => 1, 'status' => 'rejected', 'moderator_note' => 'Doublon'])->assertRedirectToRoute('proposals.index');
        $this->get($url)->assertNotFound();
        $this->get($this->url)->assertConflict();
        $this->assertDatabaseCount('mosques', 0);
        Notification::assertSentToTimes($this->author, ContributionStatusChanged::class, 1);
    }

    public function test_paginated_search_filters_and_excludes_decisions(): void
    {
        $this->addPhoto();
        $this->actingAs($this->operator);
        for ($i = 0; $i < 16; $i++) {
            $copy = $this->item->replicate();
            $copy->name = "Centre $i";
            $copy->revision = 2;
            $copy->save();
        }
        $this->item->replicate()->fill(['status' => 'rejected', 'name' => 'Refus privé'])->save();
        $url = route('proposals.index');
        $this->get("$url?q=centre&filter=corrected")->assertOk()->assertSee('Suivante')->assertViewHas('items', fn ($items) => $items->count() === 15 && $items->total() === 16);
        $this->get("$url?filter=photos")->assertSee($this->item->name)->assertDontSee('Centre 1');
        $this->get("$url?q=Rue&filter=initial")->assertSee($this->item->name)->assertDontSee('Refus privé');
        $this->get("$url?q=%25")->assertSee('Aucun résultat');
        $this->get("$url?filter=bad")->assertSessionHasErrors('filter');
    }

    public function test_new_match_blocks_publication_until_acknowledged_and_replay_is_rejected(): void
    {
        $this->actingAs($this->operator)->get($this->url)->assertSee('Aucune fiche similaire');
        $near = Mosque::factory()->create(['latitude' => 6.3701, 'longitude' => 2.42]);
        $body = ['revision' => 1, 'status' => 'published'];
        $this->post("$this->url/decision", $body)->assertConflict()->assertSee('chaque fiche similaire');
        $this->get($this->url)->assertSee('À proximité');
        Notification::assertNothingSent();
        $body['distinct_from'] = [(string) $near->id];
        $this->post("$this->url/decision", $body)->assertRedirectToRoute('proposals.index');
        $this->actingAs(User::factory()->create(['role' => 'admin']))->post("$this->url/decision", $body)->assertConflict();
        $this->assertDatabaseHas('mosques', ['mosque_contribution_id' => $this->item->id, 'publication_status' => 'published']);
        $this->assertDatabaseCount('mosques', 2);
        Notification::assertSentToTimes($this->author, ContributionStatusChanged::class, 1);
    }

    public function test_correction_requires_a_reason_and_current_revision(): void
    {
        $this->actingAs($this->operator);
        $url = "$this->url/decision";
        $this->post($url, ['status' => 'published'])->assertSessionHasErrors('revision');
        $this->post($url, ['revision' => 1, 'status' => 'archived'])->assertSessionHasErrors('status');
        foreach (['rejected', 'needs_correction'] as $status) {
            $this->post($url, ['revision' => 1, 'status' => $status])->assertSessionHasErrors('moderator_note');
        }
        $body = ['status' => 'needs_correction', 'moderator_note' => 'Précisez le quartier.'];
        $this->post($url, $body + ['revision' => 2])->assertConflict();
        Notification::assertNothingSent();
        $this->post($url, $body + ['revision' => 1])->assertRedirectToRoute('proposals.index');
        $this->assertDatabaseHas('mosque_contributions', ['id' => $this->item->id, ...$body]);
        Notification::assertSentToTimes($this->author, ContributionStatusChanged::class, 1);
    }

    public function test_corrected_submission_reopens_with_the_previous_request_and_rejects_the_stale_form(): void
    {
        $this->actingAs($this->operator);
        $this->post("$this->url/decision", ['status' => 'needs_correction', 'revision' => 1, 'moderator_note' => 'Indiquez la rue.'])->assertRedirect();
        $fields = $this->item->refresh()->only(['name', 'city', 'country', 'latitude', 'longitude', 'visibility']);
        app(ContributionWorkflow::class)->submit($this->author, $fields + ['address' => 'Rue 21'], [], $this->item->id, 1);
        $this->get($this->url)->assertOk()->assertSee('Version 2')->assertSee('Indiquez la rue.')->assertSee('Rue 21');
        $this->post("$this->url/decision", ['status' => 'published', 'revision' => 1])->assertConflict();
        $this->post("$this->url/decision", ['status' => 'published', 'revision' => 2])->assertRedirectToRoute('proposals.index');
        $this->assertDatabaseHas('mosques', ['mosque_contribution_id' => $this->item->id, 'address' => 'Rue 21']);
        Notification::assertSentToTimes($this->author, ContributionStatusChanged::class, 2);
    }

    public function test_form_without_csrf_proof_cannot_publish(): void
    {
        $this->app['env'] = 'local';
        $this->actingAs($this->operator)->post("$this->url/decision", ['status' => 'published', 'revision' => 1])->assertStatus(419);
        $this->assertDatabaseCount('mosques', 0);
        Notification::assertNothingSent();
    }

    public function test_missing_photo_rolls_back_publication(): void
    {
        $this->addPhoto();
        Storage::disk('local')->deleteDirectory('contributions');
        $this->actingAs($this->operator)->post("$this->url/decision", ['status' => 'published', 'revision' => 1])->assertStatus(503)->assertSee('indisponible');
        $this->assertSame('pending', $this->item->refresh()->status);
        Notification::assertNothingSent();
    }
}
