<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ListMosquesRequest;
use App\Http\Resources\MosqueResource;
use App\Models\Mosque;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;

class MosqueController extends Controller
{
    private const EARTH_RADIUS_KM = 6371;

    public function index(ListMosquesRequest $request): AnonymousResourceCollection
    {
        $validated = $request->validated();
        $query = Mosque::query()->published();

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

        if (isset($validated['latitude'], $validated['longitude'])) {
            $radius = (float) ($validated['radius_km'] ?? 10);
            $latitude = (float) $validated['latitude'];
            $longitude = (float) $validated['longitude'];
            $angle = $radius / self::EARTH_RADIUS_KM;
            $dy = rad2deg($angle) + 1e-7;
            $query->whereBetween('latitude', [$latitude - $dy, $latitude + $dy]);
            // At a pole or across the date line the exact distance handles longitude.
            if (abs($latitude) + $dy < 90) {
                $dx = rad2deg(asin(min(1, sin($angle) / cos(deg2rad($latitude))))) + 1e-7;
                if (abs($longitude) + $dx < 180) {
                    $query->whereBetween('longitude', [$longitude - $dx, $longitude + $dx]);
                }
            }
            $mosques = $query->orderBy('id')->get()->map(function (Mosque $mosque) use ($validated): Mosque {
                $mosque->distance_km = $this->distanceInKilometers(
                    (float) $validated['latitude'], (float) $validated['longitude'],
                    $mosque->latitude, $mosque->longitude,
                );

                return $mosque;
            })->filter(fn (Mosque $mosque): bool => $mosque->distance_km <= $radius)
                ->sortBy('distance_km')->values();
        } else {
            $mosques = $query->orderBy('name')->orderBy('id')->get();
        }

        return MosqueResource::collection($mosques->load('source.contributor'));
    }

    public function show(Mosque $mosque): MosqueResource
    {
        abort_unless($mosque->publication_status === 'published', 404);

        return MosqueResource::make($mosque->load('source.contributor'));
    }

    private function distanceInKilometers(float $latitude, float $longitude, float $mosqueLatitude, float $mosqueLongitude): float
    {
        $latitudeDelta = deg2rad($mosqueLatitude - $latitude);
        $longitudeDelta = deg2rad($mosqueLongitude - $longitude);
        $a = sin($latitudeDelta / 2) ** 2
            + cos(deg2rad($latitude)) * cos(deg2rad($mosqueLatitude))
            * sin($longitudeDelta / 2) ** 2;

        return self::EARTH_RADIUS_KM * 2 * asin(min(1, sqrt($a)));
    }
}
