<?php

namespace Tests\Feature;

use App\Models\Mosque;
use App\Models\MosqueContribution;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PublicPhotosTest extends TestCase
{
    use RefreshDatabase;

    public function test_an_image_too_large_to_render_is_refused_before_storage(): void
    {
        Storage::fake('local');
        Sanctum::actingAs(User::factory()->create());
        $this->post('/api/v1/contributions', [
            'name' => 'Centre', 'city' => 'Cotonou', 'country' => 'Bénin',
            'latitude' => 6.37, 'longitude' => 2.4, 'visibility' => 'anonymous',
            'photos' => [UploadedFile::fake()->image('wide.png', 4097, 50)],
        ], ['Accept' => 'application/json'])->assertUnprocessable()->assertJsonValidationErrors(['photos.0']);
        $this->assertDatabaseCount('mosque_contribution_photos', 0);
    }

    public function test_only_public_photos_of_this_place_are_served_without_metadata(): void
    {
        $disk = Storage::fake('local');
        $item = MosqueContribution::create([
            'user_id' => User::factory()->create()->id, 'name' => 'Centre', 'city' => 'Cotonou', 'country' => 'Bénin',
            'latitude' => 6.37, 'longitude' => 2.4, 'visibility' => 'anonymous', 'status' => 'published',
        ]);
        $mosque = Mosque::factory()->create(['mosque_contribution_id' => $item->id]);
        $url = "/api/v1/mosques/$mosque->id";
        $raw = UploadedFile::fake()->image('place.png', 1800, 900)->get().'private-tag';
        $attributes = ['size' => strlen($raw), 'mime_type' => 'image/png'];
        $disk->put('private/location.png', $raw);
        $photo = $item->photos()->create($attributes + ['path' => 'private/location.png', 'status' => 'published']);
        $hidden = $item->photos()->create($attributes + ['path' => 'private/hidden.png', 'status' => 'pending']);
        $disk->put($hidden->path, $raw);
        $this->getJson($url)->assertOk()->assertJsonPath('data.photo_ids', [$photo->id])
            ->assertJsonPath('data.signature', null)->assertDontSee('private')->assertDontSee('user_id');
        $this->getJson('/api/v1/mosques')->assertJsonMissingPath('data.0.photo_ids');
        $this->getJson("$url/photos/$hidden->id")->assertNotFound();
        $other = Mosque::factory()->create();
        $this->getJson("/api/v1/mosques/$other->id/photos/$photo->id")->assertNotFound();
        $path = "$url/photos/$photo->id";
        $result = $this->get($path)->assertOk()->assertHeader('Content-Type', 'image/jpeg')->assertHeader('X-Content-Type-Options', 'nosniff');
        $this->assertStringContainsString('no-store', $result->headers->get('Cache-Control'));
        $this->assertStringNotContainsString('private-tag', $result->getContent());
        $this->assertEquals([1600, 800], array_slice(getimagesizefromstring($result->getContent()), 0, 2));
        $this->assertSame($result->getContent(), $this->get($path)->assertOk()->getContent());
        $photo->update(['status' => 'archived']);
        $this->getJson($path)->assertNotFound();
        $photo->update(['status' => 'published']);
        $item->update(['status' => 'archived']);
        $this->getJson($url)->assertJsonPath('data.photo_ids', []);
        $this->getJson($path)->assertNotFound();
        $item->update(['status' => 'published']);
        $disk->delete($photo->path);
        $this->getJson($path)->assertNotFound();
        $disk->put($photo->path, $raw);
        $mosque->update(['publication_status' => 'archived']);
        $this->getJson($url)->assertNotFound();
        $this->getJson($path)->assertNotFound();
    }
}
