<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class MosqueContributionPhoto extends Model
{
    protected $fillable = [
        'mosque_contribution_id',
        'path',
        'mime_type',
        'size',
        'status',
    ];

    public function contribution(): BelongsTo
    {
        return $this->belongsTo(MosqueContribution::class, 'mosque_contribution_id');
    }
}
