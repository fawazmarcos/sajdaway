<?php

namespace App\Http\Resources;

use App\Models\PrayerObservation;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class MosqueResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $source = $this->source;
        $author = $source?->contributor;
        $signed = $source?->signed_by_author && $source->status === 'published' && $author?->contributor_visibility === $source->visibility;

        return [
            'prayer' => $this->when($request->routeIs('mosques.show'), fn () => (object) PrayerObservation::where('mosque_id', $this->id)->where('status', 'verified')->get()->mapWithKeys(fn ($row) => [$row->feature => ['available' => $row->available, 'entrance' => $row->entrance, 'verified_on' => $row->reviewed_at->toDateString()]])->all()),
            'photo_ids' => $this->when($request->routeIs('mosques.show'), fn () => $source?->status === 'published' ? $source->photos->modelKeys() : []),
            'signature' => $signed ? match ($source->visibility) {
                'public' => $author->name,
                'pseudonym' => $author->pseudonym,
                default => null,
            } : null,
            'id' => $this->id, 'name' => $this->name, 'description' => $this->description,
            'address' => $this->address, 'city' => $this->city, 'country' => $this->country,
            'coordinates' => ['latitude' => $this->latitude, 'longitude' => $this->longitude],
            'distance_km' => isset($this->distance_km) ? round((float) $this->distance_km, 2) : null,
            'last_verified_at' => $this->last_verified_at?->toIso8601String(),
        ];
    }
}
