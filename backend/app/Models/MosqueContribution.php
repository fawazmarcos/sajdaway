<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class MosqueContribution extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id', 'name', 'description', 'address', 'city', 'country',
        'latitude', 'longitude', 'status', 'visibility', 'moderator_note',
        'reviewed_by', 'reviewed_at', 'prayer',
    ];

    // Match the SQL defaults when older callers omit the pilot location.
    protected $attributes = ['city' => 'Cotonou', 'country' => 'Bénin'];

    protected $hidden = ['territory_key'];

    protected static function booted(): void
    {
        static::saving(static function (self $place): void {
            if (! $place->exists || $place->isDirty(['city', 'country'])) {
                $place->territory_key = MosqueIdentity::territory($place->country, $place->city);
            }
        });
    }

    protected function casts(): array
    {
        return ['prayer' => 'array', 'latitude' => 'float', 'longitude' => 'float', 'reviewed_at' => 'datetime'];
    }

    public function contributor(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }

    public function photos(): HasMany
    {
        return $this->hasMany(MosqueContributionPhoto::class);
    }
}
