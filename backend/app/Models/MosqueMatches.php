<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Support\Facades\DB;

final class MosqueMatches
{
    private const RADIUS_KM = 0.1;

    public function __construct(private readonly MosqueSearch $search) {}

    /** @return list<array<string, mixed>> */
    public function candidates(MosqueContribution $item): array
    {
        $name = MosqueIdentity::key($item->country, $item->city, $item->name);
        $address = MosqueIdentity::key($item->country, $item->city, $item->address);
        $places = $this->search->nearby(Mosque::query()->published(), $item->latitude, $item->longitude, self::RADIUS_KM)->get();
        if ($name !== null || $address !== null) {
            $similar = Mosque::query()->published()->where(function (Builder $query) use ($name, $address) {
                if ($name !== null) {
                    $query->where('name_key', $name);
                }
                if ($address !== null) {
                    $query->orWhere('address_key', $address);
                }
            })->get();
            $places = $places->merge($similar);
        }

        return $places->map(static function (Mosque $place) use ($item, $name, $address) {
            $km = MosqueSearch::distance($item->latitude, $item->longitude, $place->latitude, $place->longitude);

            return [
                ...$place->only(['id', 'name', 'address', 'city', 'country', 'latitude', 'longitude']),
                'distance_m' => (int) round($km * 1000),
                'nearby' => $km <= self::RADIUS_KM,
                'same_name' => $name !== null && $name === $place->name_key,
                'same_address' => $address !== null && $address === $place->address_key,
            ];
        })->sortBy([['distance_m', 'asc'], ['id', 'asc']])->values()->all();
    }

    /**
     * @param  list<int|string>  $distinct
     * @return list<int>
     */
    public function verify(MosqueContribution $item, array $distinct): array
    {
        // SQLite already holds the write lock after the conditional review update.
        // PostgreSQL must also serialize publications of two unrelated submissions.
        if (DB::getDriverName() === 'pgsql') {
            DB::statement('LOCK TABLE mosques IN SHARE ROW EXCLUSIVE MODE');
        }
        $matches = $this->candidates($item);
        $expected = array_column($matches, 'id');
        sort($expected);
        $actual = array_map('intval', $distinct);
        sort($actual);
        if ($actual !== $expected) {
            throw new HttpResponseException(response()->json([
                'message' => 'Vérifiez les fiches similaires avant de publier.',
                'revision' => $item->revision, 'matches' => $matches,
            ], 409)->header('Cache-Control', 'private, no-store'));
        }

        return $actual;
    }
}
