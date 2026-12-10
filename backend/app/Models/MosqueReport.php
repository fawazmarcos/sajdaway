<?php

namespace App\Models;

use App\Notifications\ReportReviewed;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Facades\DB;

class MosqueReport extends Model
{
    public const REASONS = [
        'closed' => 'Lieu fermé',
        'duplicate' => 'Doublon',
        'wrong_location' => 'Position incorrecte',
        'incorrect_information' => 'Information incorrecte',
        'inappropriate_content' => 'Contenu inapproprié',
        'other' => 'Autre motif',
    ];

    public function reasonLabel(): string
    {
        return self::REASONS[$this->reason] ?? 'Autre motif';
    }

    protected $fillable = [
        'user_id', 'mosque_id', 'photo_id', 'reason', 'details', 'status',
        'moderator_note', 'reviewed_by', 'reviewed_at',
    ];

    protected $hidden = ['withdrawal', 'moderator_note', 'reviewed_by', 'user_id', 'reporter_reply'];

    public function decide(User $moderator, string $status, string $note, ?string $reply): void
    {
        DB::transaction(function () use ($moderator, $status, $note, $reply): void {
            $scope = TerritoryScope::locked($moderator);
            $scope->reports()->lockForUpdate()->findOrFail($this->id);
            $updated = $scope->reports()->whereKey($this->id)->where('status', 'pending')->update([
                'status' => $status,
                'moderator_note' => $note,
                'reporter_reply' => $reply,
                'reviewed_by' => $moderator->id,
                'reviewed_at' => now(),
            ]);
            abort_unless($updated === 1, 409, 'Ce signalement a déjà été traité.');
            ModerationJournal::report($this->refresh());
            DB::afterCommit(function () use ($status): void {
                User::find($this->user_id)?->notify(new ReportReviewed($this->id, $status));
            });
        }, 3);
    }

    protected function casts(): array
    {
        return ['reviewed_at' => 'datetime'];
    }

    public function mosque(): BelongsTo
    {
        return $this->belongsTo(Mosque::class);
    }
}
