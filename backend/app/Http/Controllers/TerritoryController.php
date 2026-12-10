<?php

namespace App\Http\Controllers;

use App\Http\Requests\AssignTerritoryRequest;
use App\Http\Requests\StoreTerritoryRequest;
use App\Models\MosqueIdentity;
use App\Models\TerritoryAssignment;
use App\Models\User;
use Illuminate\Contracts\View\View;
use Illuminate\Http\RedirectResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

final class TerritoryController extends Controller
{
    public function index(): View
    {
        $items = DB::table('territories as t')->select('t.*')->selectSub(User::query()->selectRaw('count(*)')->where('role', 'moderator')->whereColumn('territory_key', 't.key'), 'moderators')->orderBy('country')->orderBy('city')->paginate(20);

        return view('moderation.territories', compact('items'));
    }

    public function store(StoreTerritoryRequest $request): RedirectResponse
    {
        $data = $request->validated();
        DB::transaction(function () use ($request, $data): void {
            abort_unless(User::lockForUpdate()->findOrFail($request->user()->id)->can('manage-access'), 403);
            if (! DB::table('territories')->insertOrIgnore($data + ['key' => MosqueIdentity::territory($data['country'], $data['city'])])) {
                throw ValidationException::withMessages(['city' => 'Ce territoire existe déjà.']);
            }
        });

        return to_route('territories.index')->with('status', 'Territoire créé.');
    }

    public function assign(AssignTerritoryRequest $request, User $account): RedirectResponse
    {
        $data = $request->validated();
        DB::transaction(function () use ($request, $account, $data): void {
            $locked = User::whereKey([$account->id, $request->user()->id])->orderBy('id')->lockForUpdate()->get()->keyBy('id');
            $actor = $locked->get($request->user()->id);
            abort_unless($actor?->can('manage-access'), 403);
            $target = $locked->get($account->id);
            abort_unless($target && $target->role === 'moderator', 409);
            if ($target->territory_key !== $data['previous'] || $target->territory_key === $data['territory']) {
                throw ValidationException::withMessages(['territory' => 'Vérifiez l’affectation actuelle et choisissez un nouveau territoire.']);
            }
            TerritoryAssignment::record($target, $actor, $data['territory'], $data['reason']);
        }, 3);

        return to_route('access.show', $account)->with('status', 'Affectation mise à jour.');
    }
}
