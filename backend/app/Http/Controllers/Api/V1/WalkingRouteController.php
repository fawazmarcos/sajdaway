<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Requests\WalkingRouteRequest;
use App\Models\Mosque;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;

final class WalkingRouteController
{
    public function __invoke(WalkingRouteRequest $request, Mosque $mosque): JsonResponse
    {
        abort_unless($mosque->publication_status === 'published', 404);
        $url = config('services.walking.url');
        abort_unless($url, 503, 'Calcul piéton indisponible.');
        // Atomic across workers. No user location is retained in this shared key.
        abort_unless(Cache::add('walking:provider-slot', true, 2), 429, 'Calcul occupé. Réessayez dans un instant.');
        $points = sprintf('%.5F,%.5F;%.5F,%.5F', $request->float('longitude'), $request->float('latitude'), $mosque->longitude, $mosque->latitude);
        try {
            $response = Http::withUserAgent('SajdaWay/1.0 (walking routes)')->withoutRedirecting()->connectTimeout(3)->timeout(9)
                ->get(rtrim($url, '/').'/route/v1/foot/'.$points, ['geometries' => 'geojson', 'overview' => 'simplified', 'radiuses' => '100;100']);
        } catch (ConnectionException) {
            abort(503, 'Service de calcul inaccessible.');
        }
        if (in_array($response->json('code'), ['NoSegment', 'NoRoute'], true)) {
            abort(422, 'Aucun chemin piéton trouvé à proximité des points choisis.');
        }
        abort_unless($response->successful() && $response->json('code') === 'Ok', 503, 'Service de calcul indisponible.');
        $route = $response->json('routes.0');
        $coordinates = data_get($route, 'geometry.coordinates');
        $gap = $response->json('waypoints.1.distance');
        abort_unless(is_array($coordinates) && count($coordinates) >= 2 && is_numeric($gap) && is_numeric(data_get($route, 'distance')) && is_numeric(data_get($route, 'duration')), 503);

        return response()->json(['coordinates' => $coordinates, 'meters' => $route['distance'], 'seconds' => $route['duration'], 'entrance_gap' => $gap])->header('Cache-Control', 'private, no-store');
    }
}
