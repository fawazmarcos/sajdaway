<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class MyReportResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $place = $this->mosque;
        $published = $place->publication_status === 'published';

        $number = null;
        if ($this->photo_id !== null && $published && $place->source?->status === 'published') {
            $index = array_search($this->photo_id, $place->source->photos->modelKeys(), true);
            $number = $index === false ? null : $index + 1;
        }

        return [
            'photo_number' => $number,
            'id' => $this->id,
            'status' => $this->status,
            'reason' => $this->reason,
            'details' => $this->details,
            'target' => $this->photo_id === null ? 'mosque' : 'photo',
            'mosque' => $published ? $place->only(['id', 'name', 'city', 'address']) : null,
            'created_at' => $this->created_at?->toIso8601String(),
            'reviewed_at' => $this->reviewed_at?->toIso8601String(),
            'reply' => $this->status === 'pending' ? null : $this->reporter_reply,
        ];
    }
}
