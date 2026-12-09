<?php

namespace App\Models;

use Illuminate\Support\Facades\DB;

final class ModerationJournal
{
    public const CASES = ['proposal' => 'Proposition', 'report' => 'Signalement', 'mosque' => 'Fiche'];

    public const ACTIONS = [
        'published' => 'Publication validée',
        'needs_correction' => 'Correction demandée',
        'resubmitted' => 'Correction reçue',
        'rejected' => 'Proposition refusée',
        'archived' => 'Proposition archivée',
        'resolved' => 'Signalement résolu',
        'dismissed' => 'Classé sans suite',
        'withdraw_photo' => 'Photo retirée',
        'withdraw_mosque' => 'Fiche retirée',
    ];

    public static function proposal(MosqueContribution $item, ?int $placeId = null): void
    {
        DB::table('moderation_events')->insert([
            'kind' => 'proposal', 'case_id' => $item->id, 'revision' => $item->revision,
            'action' => $item->status === 'pending' ? 'resubmitted' : $item->status,
            'actor_id' => $item->reviewed_by, 'occurred_at' => $item->reviewed_at ?? now(),
            'note' => $item->moderator_note, 'mosque_id' => $placeId,
        ]);
    }

    public static function report(MosqueReport $report): void
    {
        DB::table('moderation_events')->insert([
            'kind' => 'report', 'case_id' => $report->id,
            'action' => match ($report->withdrawal) {
                'photo' => 'withdraw_photo',
                'mosque' => 'withdraw_mosque',
                default => $report->status,
            },
            'actor_id' => $report->reviewed_by, 'occurred_at' => $report->reviewed_at,
            'note' => $report->moderator_note, 'reply' => $report->reporter_reply,
            'mosque_id' => $report->mosque_id, 'photo_id' => $report->photo_id,
        ]);
    }

    public static function withdrawal(Mosque $place): void
    {
        DB::table('moderation_events')->insert([
            'kind' => 'mosque', 'case_id' => $place->id, 'action' => 'withdraw_mosque',
            'actor_id' => $place->withdrawn_by, 'occurred_at' => $place->withdrawn_at,
            'note' => $place->withdrawal_reason, 'mosque_id' => $place->id,
        ]);
    }
}
