<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Auth;
use Tests\TestCase;

class ModerationSessionTest extends TestCase
{
    use RefreshDatabase;

    public function test_guests_and_mobile_tokens_cannot_enter_the_portal(): void
    {
        $user = User::factory()->create(['role' => 'admin']);
        $this->get('/moderation')->assertRedirectToRoute('login');
        $this->withToken($user->createToken('phone')->plainTextToken)->get('/moderation')->assertRedirectToRoute('login');
        $this->get('/moderation/deconnexion')->assertMethodNotAllowed();
    }

    public function test_moderator_signs_in_and_out_without_creating_a_mobile_token(): void
    {
        $user = User::factory()->create(['role' => 'moderator', 'name' => '<b>Equipe</b>']);
        $this->get(route('login'))->assertOk()->assertSee('name="_token"', false);
        $this->post(route('moderation.store'), ['email' => strtoupper($user->email), 'password' => 'password'])->assertRedirectToRoute('moderation.home');
        $this->assertAuthenticatedAs($user);
        $this->get(route('moderation.home'))->assertOk()->assertSee($user->name)->assertDontSee($user->name, false)
            ->assertHeader('Cache-Control', 'no-store, private')->assertHeader('Content-Security-Policy');
        $this->assertDatabaseCount('personal_access_tokens', 0);
        $this->post(route('moderation.logout'))->assertRedirectToRoute('login');
        $this->assertGuest();
        $this->get('/moderation')->assertRedirectToRoute('login');
    }

    public function test_invalid_password_and_contributor_get_the_same_error_and_are_throttled(): void
    {
        $user = User::factory()->create(['role' => 'contributor']);
        $credentials = ['email' => $user->email, 'password' => 'password', 'role' => 'admin'];
        $this->post(route('moderation.store'), $credentials)->assertSessionHasErrors('email')->assertSessionMissing('_old_input.password');
        $error = session('errors')->first('email');
        $this->assertGuest();
        $user->update(['role' => 'admin']);
        $credentials['password'] = 'incorrect';
        for ($i = 0; $i < 4; $i++) {
            $this->post(route('moderation.store'), $credentials)->assertSessionHasErrors(['email' => $error]);
        }
        $this->post(route('moderation.store'), $credentials)->assertTooManyRequests()->assertSee('Trop de tentatives');
        $this->assertGuest();
    }

    public function test_revoking_the_role_closes_an_active_session(): void
    {
        $user = User::factory()->create(['role' => 'admin']);
        $this->actingAs($user)->get('/moderation')->assertOk()->assertSee('Administrateur');
        $user->update(['role' => 'contributor']);
        $this->get('/moderation')->assertRedirectToRoute('login');
        $this->assertGuest();
    }

    public function test_password_change_invalidates_session_even_before_first_visit(): void
    {
        $user = User::factory()->create(['role' => 'admin']);
        $this->post(route('moderation.store'), ['email' => $user->email, 'password' => 'password'])->assertRedirectToRoute('moderation.home');
        $user->update(['password' => 'Changed-123!']);
        Auth::forgetGuards();
        $this->get('/moderation')->assertRedirectToRoute('login');
        $this->assertGuest();
    }

    public function test_forged_forms_are_rejected_with_a_recovery_link(): void
    {
        $this->app['env'] = 'local';
        $this->post('/moderation/connexion')->assertStatus(419)->assertSee('Session expirée');
        $this->actingAs(User::factory()->create(['role' => 'admin']))->post('/moderation/deconnexion')->assertStatus(419);
        $this->assertAuthenticated();
    }
}
