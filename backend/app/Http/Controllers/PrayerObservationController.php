<?php

namespace App\Http\Controllers;

use App\Http\Requests\StorePrayerRequest;
use App\Models\Mosque;
use App\Models\PrayerObservation;
use App\Models\TerritoryScope;
use App\Notifications\NewModerationItem;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Notification;
use Illuminate\View\View;

class PrayerObservationController extends Controller
{
    public function store(StorePrayerRequest $request, Mosque $mosque): JsonResponse
    {
        DB::transaction(function () use ($request, $mosque) {
            $place = Mosque::published()->lockForUpdate()->findOrFail($mosque->id);
            PrayerObservation::record($place, $request->validated('prayer'), $request->user()->id);
            $event = 'prayer:'.PrayerObservation::where('mosque_id', $place->id)->max('id');
            DB::afterCommit(fn () => Notification::send(TerritoryScope::recipients($place->territory_key)->get(), new NewModerationItem('Renseignements de prière', $event, $place->territory_key)));
        });

        return response()->json(['status' => 'pending'], 202);
    }

    public function index(): View
    {
        $items = PrayerObservation::where('status', 'pending')->whereIn('mosque_id', TerritoryScope::current()->mosques()->select('id'))->with('mosque.prayerFacts')->orderBy('id')->paginate(25);

        return view('moderation.prayer', compact('items'));
    }

    public function decide(Request $request, int $id, string $decision): RedirectResponse
    {
        DB::transaction(function () use ($request, $id, $decision) {
            $scope = TerritoryScope::locked($request->user());
            $item = PrayerObservation::whereIn('mosque_id', $scope->mosques()->select('id'))->findOrFail($id);
            $place = $scope->mosques()->lockForUpdate()->findOrFail($item->mosque_id);
            $item->refresh();
            abort_unless($item->status === 'pending', 409, 'Ce renseignement a déjà été traité.');
            if ($decision === 'verified') {
                $current = PrayerObservation::where('mosque_id', $place->id)->where('feature', $item->feature)->where('status', 'verified')->first();
                abort_unless($place->publication_status === 'published' && $current?->id === $item->previous_id, 409, 'La fiche a changé. Écartez cette proposition et demandez une nouvelle vérification.');
                $current?->update(['status' => 'superseded']);
            }
            $item->update(['status' => $decision, 'reviewed_by' => $request->user()->id, 'reviewed_at' => now()]);
        }, 3);

        return redirect()->route('prayer.index')->with('status', 'Décision enregistrée.');
    }
}
