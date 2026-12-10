<?php

namespace App\Http\Controllers;

use App\Http\Requests\ChangeRoleRequest;
use App\Models\TerritoryAssignment;
use App\Models\User;
use Illuminate\Contracts\View\View;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final class AccessController extends Controller
{
    public function index(Request $request): View
    {
        $filters = $request->validate(['q' => ['nullable', 'string', 'max:100'], 'page' => ['sometimes', 'integer', 'between:1,1000000']], [
            'q.*' => 'Saisissez un nom ou une adresse de 100 caractères au maximum.',
            'page.*' => 'Choisissez une page valide.',
        ]);
        $q = $filters['q'] ?? '';
        $items = User::query()->select(['id', 'name', 'email', 'role'])
            ->when($q !== '', fn ($users) => $users->where(fn ($match) => $match->whereLike('name', "%{$q}%")->orWhereLike('email', "%{$q}%")))
            ->orderBy('name')->orderBy('id')->paginate(20)->withQueryString();

        return view('moderation.access', compact('items', 'q'));
    }

    public function show(User $account): View
    {
        $items = DB::table('role_changes as changes')
            ->leftJoin('users as actors', 'actors.id', '=', 'changes.actor_id')
            ->where('changes.user_id', $account->id)->orderByDesc('changes.id')
            ->paginate(15, ['changes.previous_role', 'changes.new_role', 'changes.reason', 'changes.created_at', 'actors.name as actor_name']);

        $territories = DB::table('territories')->orderBy('country')->orderBy('city')->get();
        $assignments = DB::table('territory_changes as c')->join('users as u', 'u.id', '=', 'c.actor_id')->where('c.user_id', $account->id)->orderByDesc('c.id')->paginate(10, ['c.*', 'u.name as actor_name'], 'assignments');

        return view('moderation.access-account', compact('account', 'items', 'territories', 'assignments'));
    }

    public function update(ChangeRoleRequest $request, User $account): RedirectResponse
    {
        DB::transaction(function () use ($account, $request): void {
            // Lock both accounts in a stable order so two administrators cannot demote each other simultaneously.
            $users = User::query()->whereKey([$account->id, $request->user()->id])->orderBy('id')->lockForUpdate()->get()->keyBy('id');
            $actor = $users->get($request->user()->id);
            abort_unless($actor?->can('manage-access'), 403);
            $target = $users->get($account->id);
            abort_unless($target, 404);
            if ($target->role !== $request->validated('previous_role')) {
                throw ValidationException::withMessages(['previous_role' => 'Le rôle a changé entre-temps. Vérifiez le rôle actuel avant de confirmer.']);
            }

            $previous = $target->role;
            if ($target->territory_key !== null) {
                TerritoryAssignment::record($target, $actor, null, $request->validated('reason'));
            }
            $target->update(['role' => $request->validated('role')]);
            DB::table('role_changes')->insert([
                'actor_id' => $actor->id, 'user_id' => $target->id, 'previous_role' => $previous, 'new_role' => $target->role,
                'reason' => $request->validated('reason'), 'created_at' => now(),
            ]);
        }, 3);

        return to_route('access.show', $account)->with('status', 'Le nouveau rôle est appliqué.');
    }
}
