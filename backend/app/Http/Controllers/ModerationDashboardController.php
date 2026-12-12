<?php

namespace App\Http\Controllers;

use App\Models\ModerationDashboard;
use App\Models\PrayerObservation;
use App\Models\TerritoryScope;
use Illuminate\Database\QueryException;
use Illuminate\Http\Response;

class ModerationDashboardController extends Controller
{
    public function __invoke(ModerationDashboard $dashboard): Response
    {
        $now = now('Africa/Porto-Novo')->toImmutable();

        try {
            $data = $dashboard->snapshot($now);
            $data['prayerPending'] = PrayerObservation::where('status', 'pending')->whereIn('mosque_id', TerritoryScope::current()->mosques()->select('id'))->count();
            $data['territoryLabel'] = request()->user()->territoryLabel();
        } catch (QueryException $error) {
            report($error);

            return response()->view('moderation.home', ['now' => $now, 'unavailable' => true], 503);
        }

        return response()->view('moderation.home', ['now' => $now, ...$data]);
    }
}
