<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Pagination\Cursor;
use Illuminate\Pagination\CursorPaginator;
use Illuminate\Validation\ValidationException;

final class MosqueSearch
{
    private const EARTH_RADIUS_KM = 6371;

    public function page(array $filters): CursorPaginator
    {
        $query = Mosque::query()->published();
        foreach (array_keys(PrayerObservation::LABELS) as $feature) {
            if (isset($filters[$feature])) {
                $query->whereIn('id', PrayerObservation::select('mosque_id')->where('feature', $feature)->where('status', 'verified')->where('available', true));
            }
        }
        if (isset($filters['country'])) {
            $query->where('country', $filters['country']);
        }
        if (isset($filters['city'])) {
            if (isset($filters['country'])) {
                $query->where('city', $filters['city']);
            } else {
                $query->whereLike('city', '%'.$filters['city'].'%');
            }
        }
        if (isset($filters['search'])) {
            $like = '%'.$filters['search'].'%';
            $query->where(fn (Builder $q) => $q->whereLike('name', $like)->orWhereLike('address', $like));
        }
        if (isset($filters['north'])) {
            $query->whereBetween('latitude', [$filters['south'], $filters['north']]);
            $west = (float) $filters['west'];
            $east = (float) $filters['east'];
            if ($west > $east) {
                $query->where(fn (Builder $q) => $q->where('longitude', '>=', $west)->orWhere('longitude', '<=', $east));
            } else {
                $query->whereBetween('longitude', [$west, $east]);
            }
        }
        $nearby = isset($filters['latitude'],$filters['longitude']);
        if ($nearby) {
            $query = $this->nearby($query, (float) $filters['latitude'], (float) $filters['longitude'], (float) ($filters['radius_km'] ?? 10));
        }
        $sort = $nearby ? 'distance_mm' : 'name';
        $cursor = $this->cursor($filters['cursor'] ?? null, $sort);
        $page = $query->orderBy($sort)->orderBy('id')
            ->cursorPaginate((int) ($filters['per_page'] ?? 20), ['*'], 'cursor', $cursor);
        $page->getCollection()->load('source.contributor');

        return $page;
    }

    private function cursor(?string $encoded, string $sort): ?Cursor
    {
        if ($encoded === null) {
            return null;
        }
        $cursor = Cursor::fromEncoded($encoded);
        $data = $cursor?->toArray();
        if (($data['_pointsToNextItems'] ?? null) !== true || ! is_int($data['id'] ?? null)
            || ($sort === 'name' ? ! is_string($data['name'] ?? null) : ! is_int($data['distance_mm'] ?? null))) {
            throw ValidationException::withMessages(['cursor' => 'Curseur invalide. Relancez la recherche.']);
        }

        return $cursor;
    }

    public function nearby(Builder $query, float $latitude, float $longitude, float $radius): Builder
    {
        $angle = $radius / self::EARTH_RADIUS_KM;
        $dy = rad2deg($angle) + 1e-7;
        $query->whereBetween('latitude', [$latitude - $dy, $latitude + $dy]);
        if (abs($latitude) + $dy < 90) {
            $dx = rad2deg(asin(min(1, sin($angle) / cos(deg2rad($latitude))))) + 1e-7;
            if (abs($longitude) + $dx < 180) {
                $query->whereBetween('longitude', [$longitude - $dx, $longitude + $dx]);
            }
        }

        // SQLite builds do not all include the trigonometric extension.
        $connection = $query->getConnection();
        if ($connection->getDriverName() === 'sqlite') {
            $pdo = $connection->getReadPdo();
            $function = method_exists($pdo, 'createFunction') ? 'createFunction' : 'sqliteCreateFunction';
            $pdo->$function('sajda_distance', self::distance(...), 4);
            $query->selectRaw('mosques.*, sajda_distance(?, ?, latitude, longitude) as distance_km', [$latitude, $longitude]);
        } else {
            $query->selectRaw('mosques.*, 12742 * asin(sqrt(least(1, power(sin(radians(latitude - ?) / 2),2) + cos(radians(?)) * cos(radians(latitude)) * power(sin(radians(longitude - ?) / 2),2)))) as distance_km', [$latitude, $latitude, $longitude]);
        }
        // An integer cursor avoids float precision loss between HTTP requests.
        $ranked = Mosque::query()->fromSub($query, 'candidates')->where('distance_km', '<=', $radius)
            ->selectRaw('candidates.*, cast(round(distance_km * 1000000) as integer) as distance_mm');

        return Mosque::query()->fromSub($ranked, 'mosques');
    }

    public static function distance(float $latitude, float $longitude, float $lat, float $lng): float
    {
        $a = sin(deg2rad($lat - $latitude) / 2) ** 2 + cos(deg2rad($latitude)) * cos(deg2rad($lat)) * sin(deg2rad($lng - $longitude) / 2) ** 2;

        return self::EARTH_RADIUS_KM * 2 * asin(min(1, sqrt($a)));
    }
}
