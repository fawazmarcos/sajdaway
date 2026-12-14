<?php

namespace Tests\Feature;

use App\Models\MosqueContribution;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ContributionPhotosTest extends TestCase
{
    use RefreshDatabase;

    private const PLACE = ['name' => 'Entrée test', 'latitude' => 6.37, 'longitude' => 2.42, 'city' => 'Cotonou', 'country' => 'Bénin', 'visibility' => 'anonymous'];

    protected function setUp(): void
    {
        parent::setUp();
        Storage::fake('local');
        Storage::fake('public');
        Notification::fake();
        Sanctum::actingAs(User::factory()->create());
    }

    public function test_five_uploads_stay_private_in_the_selected_order(): void
    {
        $files = [];
        foreach ([34, 32, 31, 35, 33] as $width) {
            $files[] = UploadedFile::fake()->image('original.png', $width, 20);
        }
        $this->post('/api/v1/contributions', self::PLACE + ['photos' => $files], ['Accept' => 'application/json'])
            ->assertAccepted()->assertJsonPath('data.status', 'pending')->assertDontSee('original.png');
        $photos = MosqueContribution::sole()->photos()->orderBy('id')->get();
        $this->assertCount(5, $photos);
        foreach ($photos as $i => $photo) {
            $this->assertSame('pending', $photo->status);
            $this->assertSame($files[$i]->get(), Storage::disk('local')->get($photo->path));
            $this->assertStringNotContainsString('original', $photo->path);
        }
        $item = MosqueContribution::sole();
        $this->getJson('/api/v1/contributions/mine')->assertOk()
            ->assertJsonPath('data.0.photo_ids', $photos->modelKeys())
            ->assertJsonPath('data.0.photos_count', 5);
        $url = "/api/v1/contributions/{$item->id}/photos/{$photos->first()->id}";
        $response = $this->get($url)->assertOk()->assertHeader('Content-Type', 'image/jpeg');
        $this->assertSame(34, getimagesizefromstring($response->getContent())[0]);
        Sanctum::actingAs(User::factory()->create());
        $this->getJson($url)->assertNotFound();
        $this->assertSame([], Storage::disk('public')->allFiles());
        $this->assertDatabaseCount('mosques', 0);
    }

    public function test_invalid_batches_leave_no_record_or_private_file(): void
    {
        $png = UploadedFile::fake()->image('real.png')->get();
        $six = array_map(fn ($i) => UploadedFile::fake()->image("$i.jpg"), range(1, 6));
        foreach ([
            [$six, 'photos'],
            [[UploadedFile::fake()->image('large.jpg')->size(5121)], 'photos.0'],
            [[UploadedFile::fake()->createWithContent('false.jpg', 'not a jpeg')], 'photos.0'],
            [[UploadedFile::fake()->image('valid.jpg'), UploadedFile::fake()->createWithContent('broken.png', substr($png, 0, 33))], 'photos.1'],
        ] as [$files,$field]) {
            $this->post('/api/v1/contributions', self::PLACE + ['photos' => $files], ['Accept' => 'application/json'])
                ->assertUnprocessable()->assertJsonValidationErrors([$field]);
        }
        $this->assertSame([], Storage::disk('local')->allFiles());
        $this->assertDatabaseCount('mosque_contributions', 0);
        Notification::assertNothingSent();
    }
}
