<?php

namespace App\Models;

use App\Notifications\NewModerationItem;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Notification;

final class SubmitReport
{
    public function handle(User $author, Mosque $mosque, string $reason, ?string $details, ?int $photoId): MosqueReport
    {
        return DB::transaction(function () use ($author, $mosque, $reason, $details, $photoId): MosqueReport {
            $place = Mosque::query()->published()->lockForUpdate()->findOrFail($mosque->id);
            if ($photoId !== null) {
                // An unrelated, withdrawn or unpublished image must look like a missing one.
                $source = $place->source()->where('status', 'published')->firstOrFail();
                $source->photos()->where('status', 'published')->lockForUpdate()->findOrFail($photoId);
            }

            try {
                $report = MosqueReport::create([
                    'user_id' => $author->id,
                    'mosque_id' => $place->id,
                    'photo_id' => $photoId,
                    'reason' => $reason,
                    'details' => $details,
                    'status' => 'pending',
                ]);

            } catch (UniqueConstraintViolationException) {
                abort(409, 'Un signalement identique est déjà en cours de vérification.');
            }
            DB::afterCommit(static function () use ($report, $photoId, $place): void {
                $moderators = TerritoryScope::recipients($place->territory_key)->get();
                $label = $photoId === null ? 'Fiche signalée' : 'Photo signalée';
                Notification::send($moderators, new NewModerationItem($label." · signalement n° {$report->id}", "report:{$report->id}", $place->territory_key));
            });

            return $report;
        }, 3);
    }
}
