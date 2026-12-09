<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class MosqueResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id, 'name' => $this->name, 'description' => $this->description,
            'address' => $this->address, 'city' => $this->city, 'country' => $this->country,
            'coordinates' => ['latitude' => $this->latitude, 'longitude' => $this->longitude],
            'distance_km' => isset($this->distance_km) ? round((float) $this->distance_km, 2) : null,
            'last_verified_at' => $this->last_verified_at?->toIso8601String(),
        ];
    }
}
