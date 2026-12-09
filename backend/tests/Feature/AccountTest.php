<?php

namespace Tests\Feature;

use App\Models\ContributionWorkflow;
use App\Models\User;
use App\Notifications\RecoveryCode;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Queue;
use Tests\TestCase;

class AccountTest extends TestCase
{
    use RefreshDatabase;

    private const PROFILE = '/api/v1/auth/profile';

    private const FORGOT = '/api/v1/auth/forgot-password';

    private const RESET = '/api/v1/auth/reset-password';

    private const PASSWORD = ['password' => 'New-password-123', 'password_confirmation' => 'New-password-123'];

    public function test_only_explicit_signature_is_public_and_withdrawal_is_permanent(): void
    {
        Notification::fake();
        $this->getJson(self::PROFILE)->assertUnauthorized();
        $user = User::factory()->create();
        $this->withToken($user->createToken('mobile')->plainTextToken);
        $this->getJson(self::PROFILE)->assertOk()->assertJsonPath('email', $user->email)->assertJsonMissingPath('password');
        $data = ['name' => 'Privé', 'contributor_visibility' => 'pseudonym'];
        $this->patchJson(self::PROFILE, $data)->assertJsonValidationErrors('pseudonym');
        $data['pseudonym'] = 'Soleil';
        $this->patchJson(self::PROFILE, $data + ['role' => 'admin'])->assertUnprocessable();
        $this->patchJson(self::PROFILE, $data)->assertOk();
        $place = ['name' => 'Essai', 'city' => 'Cotonou', 'country' => 'Bénin', 'latitude' => 6.37, 'longitude' => 2.39];
        $this->postJson('/api/v1/contributions', $place + ['visibility' => 'public'])->assertUnprocessable();
        $this->postJson('/api/v1/contributions', $place + ['visibility' => 'pseudonym'])->assertAccepted();
        app(ContributionWorkflow::class)->review($user->contributions()->sole(), User::factory()->create(['role' => 'admin']), 'published', null);
        $url = '/api/v1/mosques';
        $id = $this->getJson($url)->assertJsonPath('data.0.signature', 'Soleil')->assertJsonMissing(['name' => 'Privé'])->assertDontSee($user->email)->json('data.0.id');
        $this->patchJson(self::PROFILE, ['contributor_visibility' => 'anonymous'] + $data)->assertOk();
        $this->patchJson(self::PROFILE, $data)->assertOk();
        $this->getJson($url.'/'.$id)->assertOk()->assertJsonPath('data.signature', null);
    }

    public function test_recovery_is_discreet_single_use_and_revokes_only_owners_sessions(): void
    {
        Notification::fake();
        $user = User::factory()->create();
        $other = User::factory()->create();
        $other->createToken('mobile');
        $user->createToken('mobile');
        $email = ['email' => $user->email];
        $unknown = $this->postJson(self::FORGOT, ['email' => 'unknown@example.org'])->assertAccepted();
        $this->postJson(self::FORGOT, $email)->assertAccepted()->assertExactJson($unknown->json());
        $this->postJson(self::FORGOT, $email)->assertAccepted();
        Notification::assertSentToTimes($user, RecoveryCode::class, 1);
        $notice = Notification::sent($user, RecoveryCode::class)->sole();
        $this->assertStringContainsString($notice->token, $notice->toMail($user)->render()->toHtml());
        $data = $email + self::PASSWORD + ['token' => $notice->token];
        $this->postJson(self::RESET, ['token' => str_repeat('a', 64)] + $data)->assertUnprocessable();
        $this->assertSame(1, $user->tokens()->count());
        $this->postJson(self::RESET, $data)->assertOk();
        $this->postJson(self::RESET, $data)->assertUnprocessable();
        $this->assertTrue(Hash::check($data['password'], $user->refresh()->password));
        $this->assertSame(0, $user->tokens()->count());
        $this->assertSame(1, $other->tokens()->count());
    }

    public function test_change_requires_proof_and_cancels_recovery_and_all_mobile_tokens(): void
    {
        Notification::fake();
        $user = User::factory()->create(['password' => 'Original123']);
        $this->postJson(self::FORGOT, ['email' => $user->email])->assertAccepted();
        $user->createToken('other');
        $this->withToken($user->createToken('mobile')->plainTextToken);
        $url = '/api/v1/auth/password';
        $this->putJson($url, self::PASSWORD + ['current_password' => 'wrong'])->assertUnprocessable();
        $this->assertSame(2, $user->tokens()->count());
        $this->putJson($url, self::PASSWORD + ['current_password' => 'Original123'])->assertOk();
        $this->assertDatabaseCount('password_reset_tokens', 0);
        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->assertTrue(Hash::check(self::PASSWORD['password'], $user->refresh()->password));
    }

    public function test_expired_code_fails_and_attempts_are_limited(): void
    {
        Notification::fake();
        $user = User::factory()->create();
        $email = ['email' => $user->email];
        $this->postJson(self::FORGOT, $email)->assertAccepted();
        $token = Notification::sent($user, RecoveryCode::class)->sole()->token;
        $this->travel(61)->minutes();
        for ($i = 0; $i < 5; $i++) {
            $this->postJson(self::RESET, $email + self::PASSWORD + ['token' => $token])->assertUnprocessable();
        }
        $this->postJson(self::RESET, $email + self::PASSWORD + ['token' => $token])->assertTooManyRequests();
    }

    public function test_queued_mail_contains_a_usable_code_without_plaintext_in_the_queue(): void
    {
        config(['queue.default' => 'database', 'mail.default' => 'array']);
        $user = User::factory()->create(['email' => 'Mixed@Example.org']);
        $email = ['email' => 'mixed@example.org'];
        $this->postJson(self::FORGOT, $email)->assertAccepted();
        $job = Queue::connection('database')->pop();
        $this->assertNotNull($job);
        $payload = $job->getRawBody();
        $job->fire();
        $messages = Mail::mailer('array')->getSymfonyTransport()->messages();
        $mail = $messages->sole()->getOriginalMessage();
        $this->assertSame($user->email, $mail->getTo()[0]->getAddress());
        $this->assertSame(1, preg_match('/\b[a-f0-9]{64}\b/', $mail->getTextBody(), $matches));
        $this->assertStringNotContainsString($matches[0], $payload);
        $this->postJson(self::RESET, $email + self::PASSWORD + ['token' => $matches[0]])->assertOk();
    }
}
