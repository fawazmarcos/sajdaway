<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

final class AccessAdministrationTest extends TestCase
{
    use RefreshDatabase;

    public function test_only_admin_can_consult_or_edit_accounts(): void
    {
        $target = User::factory()->create(['role' => 'contributor']);
        $this->get(route('access.index'))->assertRedirect(route('login'));
        $moderator = User::factory()->create(['role' => 'moderator']);
        $this->actingAs($moderator)->get(route('moderation.home'))->assertDontSee('Gestion des accès');
        $this->get(route('access.index'))->assertForbidden();
        $this->get(route('access.show', $target))->assertForbidden();
        $this->patch(route('access.update', $target), ['role' => 'admin'])->assertForbidden();
        $this->assertDatabaseCount('role_changes', 0);
        $this->actingAs($target)->get(route('access.index'))->assertRedirect(route('login'));
    }

    public function test_admin_changes_role_and_history_is_atomic_on_stale_replay(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);
        $target = User::factory()->create(['role' => 'contributor']);
        $this->actingAs($admin)->get(route('access.index', ['q' => $target->email]))->assertOk()->assertSee($target->email)->assertDontSee($admin->email);
        $payload = ['previous_role' => 'contributor', 'role' => 'moderator', 'reason' => 'Renfort terrain'];
        $this->patch(route('access.update', $target), $payload)->assertRedirect(route('access.show', $target));
        $this->assertDatabaseHas('role_changes', ['user_id' => $target->id, 'actor_id' => $admin->id, 'reason' => 'Renfort terrain', 'previous_role' => 'contributor', 'new_role' => 'moderator']);
        $this->get(route('access.show', $target))->assertSee('Renfort terrain')->assertSee($admin->name);
        $this->patch(route('access.update', $target), $payload)->assertSessionHasErrors('previous_role');
        $this->assertDatabaseCount('role_changes', 1);
        $this->actingAs($target->fresh())->get(route('moderation.home'))->assertOk();
    }

    public function test_admin_cannot_change_self_or_assign_invalid_or_unjustified_roles(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);
        $target = User::factory()->create(['role' => 'moderator']);
        $this->actingAs($admin)->get(route('access.show', $admin))->assertDontSee('Appliquer le changement');
        $this->patch(route('access.update', $admin), ['role' => 'contributor', 'previous_role' => 'admin', 'reason' => 'Test'])->assertForbidden();
        $this->patch(route('access.update', $target), ['role' => 'unknown', 'previous_role' => 'moderator', 'reason' => ' '])->assertSessionHasErrors(['role', 'reason']);
        $this->assertDatabaseCount('role_changes', 0);
    }

    public function test_an_admin_demoted_by_another_loses_access_for_the_next_request(): void
    {
        $actor = User::factory()->create(['role' => 'admin']);
        $target = User::factory()->create(['role' => 'admin']);
        $this->actingAs($actor)->patch(route('access.update', $target), ['role' => 'moderator', 'previous_role' => 'admin', 'reason' => 'Fin de mission'])->assertRedirect(route('access.show', $target));
        $this->actingAs($target->fresh())->get(route('access.index'))->assertForbidden();
        $this->get(route('moderation.home'))->assertOk();
    }
}
