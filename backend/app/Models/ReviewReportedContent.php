<?php

namespace App\Models;

use Illuminate\Support\Facades\DB;

final class ReviewReportedContent
{
    public function __construct(private readonly ContributionWorkflow $workflow) {}

    public function handle(int $id, User $actor, string $status, string $note, ?string $reply, ?string $withdrawal): void
    {
        DB::transaction(function () use ($id, $actor, $status, $note, $reply, $withdrawal): void {
            $report = TerritoryScope::locked($actor)->reports()->lockForUpdate()->findOrFail($id);
            abort_unless($report->status === 'pending', 409, 'Un autre modérateur a déjà traité ce signalement.');

            if ($withdrawal !== null) {
                $target = $report->photo_id === null ? 'mosque' : 'photo';
                abort_unless($status === 'resolved' && $withdrawal === $target, 409, 'La cible ne correspond pas au signalement.');
                $this->withdraw($report, $actor, $note);
                $report->withdrawal = $target;
                $report->save();
            }

            // The existing notification is dispatched only after this outer transaction commits.
            $report->decide($actor, $status, $note, $reply);
        }, 3);
    }

    private function withdraw(MosqueReport $report, User $actor, string $note): void
    {
        $place = Mosque::query()->published()->lockForUpdate()->find($report->mosque_id);
        abort_unless($place, 409, 'Cette fiche a déjà été retirée.');
        if ($report->photo_id === null) {
            $this->workflow->withdraw($place, $actor, $note, $report);

            return;
        }

        $source = $place->source()->where('status', 'published')->first();
        $changed = $source?->photos()->whereKey($report->photo_id)->where('status', 'published')->update(['status' => 'archived']);
        abort_unless($changed === 1, 409, 'Cette photo n’est plus disponible sur la fiche.');
    }
}
