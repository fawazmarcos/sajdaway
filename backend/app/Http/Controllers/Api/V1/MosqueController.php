<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ListMosquesRequest;
use App\Http\Resources\MosqueResource;
use App\Models\Mosque;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class MosqueController extends Controller
{
    public function index(ListMosquesRequest $request): AnonymousResourceCollection
    {
        $validated = $request->validated();
        $query = Mosque::query()->published()->with('source.contributor');

        if (isset($validated['city'])) {
            $query->where('city', 'like', '%'.$validated['city'].'%');
        }

        if (isset($validated['search'])) {
            $search = $validated['search'];
            $query->where(function ($builder) use ($search): void {
                $builder->where('name', 'like', '%'.$search.'%')
                    ->orWhere('address', 'like', '%'.$search.'%');
            });
        }

        $mosques = $query->get();

        if (isset($validated['latitude'], $validated['longitude'])) {
            $radius = $validated['radius_km'] ?? 10;
            $mosques = $mosques->map(function (Mosque $mosque) use ($validated): Mosque {
                $mosque->distance_km = $this->distanceInKilometers(
                    (float) $validated['latitude'], (float) $validated['longitude'],
                    $mosque->latitude, $mosque->longitude,
                );

                return $mosque;
            })->filter(fn (Mosque $mosque): bool => $mosque->distance_km <= $radius)
                ->sortBy('distance_km')->values();
        } else {
            $mosques = $mosques->sortBy('name')->values();
        }

        return MosqueResource::collection($mosques);
    }

    public function show(Mosque $mosque): MosqueResource
    {
        abort_unless($mosque->publication_status === 'published', 404);

        return MosqueResource::make($mosque->load('source.contributor'));
    }

    private function distanceInKilometers(float $latitude, float $longitude, float $mosqueLatitude, float $mosqueLongitude): float
    {
        $earthRadius = 6371;
        $latitudeDelta = deg2rad($mosqueLatitude - $latitude);
        $longitudeDelta = deg2rad($mosqueLongitude - $longitude);
        $a = sin($latitudeDelta / 2) ** 2
            + cos(deg2rad($latitude)) * cos(deg2rad($mosqueLatitude))
            * sin($longitudeDelta / 2) ** 2;

        return $earthRadius * 2 * asin(min(1, sqrt($a)));
    }
}
