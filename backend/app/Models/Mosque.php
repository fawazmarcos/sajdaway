<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Mosque extends Model
{
    use HasFactory;

    protected $fillable = [
        'name', 'description', 'address', 'city', 'country',
        'latitude', 'longitude', 'publication_status', 'last_verified_at',
    ];

    protected $hidden = ['territory_key', 'name_key', 'address_key', 'source_key', 'distinct_from'];

    protected static function booted(): void
    {
        static::saving(static function (self $place): void {
            if ($place->isDirty(['city', 'country'])) {
                $place->territory_key = MosqueIdentity::territory($place->country, $place->city);
            }
            if ($place->isDirty(['city', 'country', 'name', 'address'])) {
                $place->name_key = MosqueIdentity::key($place->country, $place->city, $place->name);
                $place->address_key = MosqueIdentity::key($place->country, $place->city, $place->address);
            }
        });
    }

    protected function casts(): array
    {
        return [
            'distinct_from' => 'array',
            'latitude' => 'float',
            'longitude' => 'float',
            'last_verified_at' => 'datetime',
        ];
    }

    public function prayerFacts(): HasMany
    {
        return $this->hasMany(PrayerObservation::class)->where('status', 'verified');
    }

    public function source(): BelongsTo
    {
        return $this->belongsTo(MosqueContribution::class, 'mosque_contribution_id');
    }

    public function scopePublished(Builder $query): Builder
    {
        return $query->where('publication_status', 'published');
    }
}
