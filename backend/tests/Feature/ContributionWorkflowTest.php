<?php

namespace Tests\Feature;

use App\Models\Mosque;
use App\Models\MosqueContribution;
use App\Models\MosqueReport;
use App\Models\User;
use App\Notifications\ContributionStatusChanged;
use App\Notifications\NewModerationItem;
use App\Notifications\VerifyEmailCode;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ContributionWorkflowTest extends TestCase
{
    use RefreshDatabase;

    public function test_pilot_submission_becomes_searchable_after_review(): void
    {
        Notification::fake();
        $moderator = User::factory()->create(['role' => 'moderator']);
        $password = 'Pilot-Example-123!';
        $this->postJson('/api/v1/auth/register', [
            'name' => 'Compte de recette',
            'email' => 'recette@example.com',
            'password' => $password,
            'password_confirmation' => $password,
        ])->assertAccepted();
        $user = User::where('email', 'recette@example.com')->firstOrFail();
        $account = $this->postJson('/api/v1/auth/login', ['email' => $user->email, 'password' => $password,
            'verification_code' => Notification::sent($user, VerifyEmailCode::class)->sole()->code])->assertOk();

        $submission = $this->withToken($account->json('token'))->postJson('/api/v1/contributions', [
            'name' => 'Lieu fictif de recette',
            'city' => 'Cotonou',
            'country' => 'Bénin',
            'latitude' => 6.37,
            'longitude' => 2.39,
            'visibility' => 'anonymous',
        ])->assertAccepted()->assertJsonPath('data.status', 'pending');
        $search = '/api/v1/mosques?city=Cotonou&search=recette';
        $review = '/api/v1/moderation/contributions/'.$submission->json('data.id');

        $this->getJson($search)->assertOk()->assertJsonCount(0, 'data');
        $this->patchJson($review, ['status' => 'published'])->assertForbidden();
        app('auth')->forgetGuards();
        $this->withToken($moderator->createToken('recette')->plainTextToken)
            ->patchJson($review, ['status' => 'published'])
            ->assertOk();

        $this->flushHeaders()->getJson($search)->assertOk()->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Lieu fictif de recette')
            ->assertJsonMissingPath('data.0.user_id');
        Notification::assertSentTo($moderator, NewModerationItem::class);
        Notification::assertSentTo(User::where('email', 'recette@example.com')->firstOrFail(), ContributionStatusChanged::class);
    }

    public function test_user_can_register_and_submit_a_pending_contribution(): void
    {
        Notification::fake();
        $admin = User::factory()->create(['role' => 'admin']);

        $registration = $this->postJson('/api/v1/auth/register', [
            'name' => 'Contributeur Cotonou',
            'email' => 'contributeur@example.com',
            'password' => 'Password123!',
            'password_confirmation' => 'Password123!',
            'contributor_visibility' => 'pseudonym',
            'pseudonym' => 'Voyageur',
        ]);

        $registration->assertAccepted()->assertJsonMissingPath('token');

        $user = User::query()->where('email', 'contributeur@example.com')->firstOrFail();
        $session = $this->postJson('/api/v1/auth/login', ['email' => $user->email, 'password' => 'Password123!',
            'verification_code' => Notification::sent($user, VerifyEmailCode::class)->sole()->code])->assertOk();
        $this->withToken($session->json('token'));

        $response = $this->postJson('/api/v1/contributions', [
            'name' => 'Nouvelle mosquée',
            'address' => 'Cotonou',
            'city' => 'Cotonou',
            'country' => 'Bénin',
            'latitude' => 6.37,
            'longitude' => 2.39,
            'visibility' => 'pseudonym',
        ]);

        $response->assertAccepted()->assertJsonPath('data.status', 'pending');
        $this->assertDatabaseHas('mosque_contributions', [
            'name' => 'Nouvelle mosquée',
            'status' => 'pending',
        ]);
        Notification::assertSentTo($admin, NewModerationItem::class);
    }

    public function test_only_a_moderator_can_publish_a_contribution(): void
    {
        Notification::fake();
        $contributor = User::factory()->create();
        $admin = User::factory()->create(['role' => 'admin']);
        $contribution = MosqueContribution::query()->create([
            'user_id' => $contributor->id,
            'name' => 'Mosquée à publier',
            'city' => 'Cotonou',
            'country' => 'Bénin',
            'latitude' => 6.37,
            'longitude' => 2.39,
            'status' => 'pending',
            'visibility' => 'anonymous',
        ]);

        Sanctum::actingAs($contributor);
        $this->patchJson('/api/v1/moderation/contributions/'.$contribution->id, [
            'status' => 'published',
        ])->assertForbidden();

        Sanctum::actingAs($admin);
        $this->patchJson('/api/v1/moderation/contributions/'.$contribution->id, [
            'status' => 'published',
        ])->assertOk()->assertJsonPath('data.status', 'published');

        $this->assertDatabaseHas('mosques', ['name' => 'Mosquée à publier']);
        Notification::assertSentTo($contributor, ContributionStatusChanged::class);
    }

    public function test_authenticated_user_can_report_a_published_mosque(): void
    {
        Notification::fake();
        $user = User::factory()->create();
        $moderator = User::factory()->create(['role' => 'moderator']);
        $mosque = Mosque::factory()->create();

        Sanctum::actingAs($user);
        $response = $this->postJson('/api/v1/mosques/'.$mosque->id.'/reports', [
            'reason' => 'wrong_location',
            'details' => 'La position doit être vérifiée.',
        ]);

        $response->assertAccepted();
        $this->assertDatabaseHas('mosque_reports', [
            'mosque_id' => $mosque->id,
            'reason' => 'wrong_location',
            'status' => 'pending',
        ]);
        Notification::assertSentTo($moderator, NewModerationItem::class);
        $report = MosqueReport::query()->sole();
        $queue = '/api/v1/moderation/reports';
        $decision = ['status' => 'resolved', 'moderator_note' => 'Position contrôlée.'];

        $this->getJson($queue)->assertForbidden();
        $this->patchJson($queue.'/'.$report->id, $decision)->assertForbidden();

        Sanctum::actingAs($moderator);
        $this->getJson($queue)->assertOk()->assertJsonPath('data.0.mosque.name', $mosque->name);
        $this->patchJson($queue.'/'.$report->id, ['status' => 'resolved'])->assertUnprocessable();
        $this->patchJson($queue.'/'.$report->id, $decision)->assertOk();
        $this->patchJson($queue.'/'.$report->id, $decision)->assertConflict();
        $this->getJson($queue)->assertOk()->assertJsonCount(0, 'data');
        $this->assertDatabaseHas('mosque_reports', $decision + [
            'id' => $report->id,
            'reviewed_by' => $moderator->id,
        ]);
    }

    public function test_contribution_photo_is_stored_as_pending(): void
    {
        Storage::fake('local');
        Notification::fake();
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $response = $this->post('/api/v1/contributions', [
            'name' => 'Mosquée avec photo',
            'city' => 'Cotonou',
            'country' => 'Bénin',
            'latitude' => 6.37,
            'longitude' => 2.39,
            'visibility' => 'anonymous',
            'photos' => [UploadedFile::fake()->image('mosque.jpg')],
        ], ['Accept' => 'application/json']);

        $response->assertAccepted();
        $this->assertDatabaseHas('mosque_contribution_photos', ['status' => 'pending', 'mime_type' => 'image/jpeg']);
    }
}
