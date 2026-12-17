<?php

namespace Tests\Feature;

use App\Models\User;
use App\Notifications\VerifyEmailCode;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Notification;
use Tests\TestCase;

class MobileAuthTest extends TestCase
{
    use RefreshDatabase;

    private const LOGIN = '/api/v1/auth/login';

    private const REGISTER = '/api/v1/auth/register';

    private const MINE = '/api/v1/contributions/mine';

    public function test_registration_is_private_by_default_and_cannot_grant_privileges(): void
    {
        Notification::fake();
        $data = ['name' => 'A', 'email' => 'A@example.org', 'password' => 'Example-123', 'password_confirmation' => 'Example-123', 'role' => 'admin'];
        $this->postJson(self::REGISTER, array_replace($data, ['password_confirmation' => 'wrong']))->assertUnprocessable();
        $this->postJson(self::REGISTER, $data)->assertAccepted()->assertJsonMissingPath('token');
        $user = User::firstOrFail();
        $this->assertSame('anonymous', $user->contributor_visibility);
        $this->assertSame('contributor', $user->role);
        $this->postJson(self::LOGIN, $data)->assertAccepted();
        $this->assertDatabaseCount('personal_access_tokens', 0);
        $notice = Notification::sent($user, VerifyEmailCode::class)->sole();
        $this->assertMatchesRegularExpression('/^[0-9]{6}$/', $notice->code);
        $this->assertStringContainsString($notice->code, (string) $notice->toMail($user)->render());
        $res = $this->postJson(self::LOGIN, $data + ['verification_code' => $notice->code])->assertOk();
        $this->assertNotNull($user->fresh()->email_verified_at);
        $this->postJson(self::LOGIN, $data + ['verification_code' => $notice->code])->assertUnprocessable();
        $this->postJson(self::REGISTER, array_replace($data, ['email' => 'a@example.org']))->assertUnprocessable();
        $this->assertDatabaseCount('users', 1);
        $this->withToken($res->json('token'))->getJson('/api/v1/moderation/reports')->assertForbidden();
    }

    public function test_expired_codes_and_resend_limits(): void
    {
        Notification::fake();
        $credentials = ['email' => 'new@example.org', 'password' => 'Example-123'];
        $this->postJson(self::REGISTER, $credentials + ['name' => 'Test', 'password_confirmation' => 'Example-123'])->assertAccepted();
        $user = User::firstOrFail();
        $old = Notification::sent($user, VerifyEmailCode::class)->sole();
        $this->postJson(self::LOGIN, $credentials + ['resend' => true])->assertTooManyRequests();
        $this->travel(11)->minutes();
        $this->postJson(self::LOGIN, $credentials + ['verification_code' => $old->code])->assertUnprocessable();
        $this->postJson(self::LOGIN, $credentials + ['resend' => true])->assertAccepted();
        $this->assertFalse($old->shouldSend($user, 'mail'));
        $new = Notification::sent($user, VerifyEmailCode::class)->last();
        $wrong = $new->code === '000000' ? '111111' : '000000';
        for ($i = 0; $i < 5; $i++) {
            $this->travel(61)->seconds();
            $this->postJson(self::LOGIN, $credentials + ['verification_code' => $wrong])->assertUnprocessable();
        }
        $this->postJson(self::LOGIN, $credentials + ['verification_code' => $new->code])->assertUnprocessable();
        $this->assertDatabaseCount('personal_access_tokens', 0);
    }

    public function test_sessions_are_isolated_and_logout_only_revokes_the_presented_token(): void
    {
        $a = User::factory()->create();
        $b = User::factory()->create();
        foreach ([$a, $b] as $user) {
            $user->contributions()->create(['name' => $user->name, 'city' => 'Cotonou', 'country' => 'Bénin', 'latitude' => 6.37, 'longitude' => 2.4, 'visibility' => 'anonymous']);
        }
        $credentials = ['email' => strtoupper($a->email), 'password' => 'password'];
        $first = $this->postJson(self::LOGIN, $credentials)->assertOk()->assertJsonStructure(['expires_at'])->json('token');
        $second = $this->postJson(self::LOGIN, $credentials)->assertOk()->json('token');
        foreach ([[$first, $a], [$b->createToken('other')->plainTextToken, $b]] as [$token,$user]) {
            Auth::forgetGuards();
            $this->withToken($token)->getJson(self::MINE)->assertOk()->assertJsonCount(1, 'data')->assertJsonPath('data.0.user_id', $user->id);
        }
        Auth::forgetGuards();
        $this->withToken($first)->postJson('/api/v1/auth/logout')->assertOk();
        Auth::forgetGuards();
        $this->withToken($first)->getJson(self::MINE)->assertUnauthorized();
        Auth::forgetGuards();
        $this->withToken($second)->getJson(self::MINE)->assertOk();
    }

    public function test_new_and_legacy_sessions_expire(): void
    {
        $user = User::factory()->create();
        $legacy = $user->createToken('mobile')->plainTextToken;
        $this->withToken($legacy)->getJson('/api/v1/auth/session')->assertOk()->assertJsonPath('user.id', $user->id)->assertJsonStructure(['expires_at'])->assertJsonMissingPath('token');
        Auth::forgetGuards();
        $token = $this->postJson(self::LOGIN, ['email' => $user->email, 'password' => 'password'])->assertOk()->json('token');
        $this->travel(31)->days();
        foreach ([$legacy, $token] as $value) {
            Auth::forgetGuards();
            $this->withToken($value)->getJson(self::MINE)->assertUnauthorized();
        }
    }

    public function test_login_limit_normalizes_email_and_resets(): void
    {
        $user = User::factory()->create();
        $bad = ['email' => $user->email, 'password' => 'incorrect'];
        $message = $this->postJson(self::LOGIN, ['email' => 'unknown@example.org', 'password' => 'incorrect'])->assertUnprocessable()->json('message');
        for ($i = 0; $i < 5; $i++) {
            $this->postJson(self::LOGIN, $bad)->assertUnprocessable()->assertJsonPath('message', $message);
        }
        $this->postJson(self::LOGIN, ['email' => strtoupper($user->email), 'password' => 'password'])->assertTooManyRequests()->assertHeader('Retry-After');
        $this->travel(61)->seconds();
        $this->postJson(self::LOGIN, ['email' => $user->email, 'password' => 'password'])->assertOk();
    }

    public function test_registration_is_limited_even_for_invalid_payloads(): void
    {
        for ($i = 0; $i < 5; $i++) {
            $this->postJson(self::REGISTER)->assertUnprocessable();
        }
        $this->postJson(self::REGISTER)->assertTooManyRequests();
    }
}
