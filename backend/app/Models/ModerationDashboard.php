<?php

namespace App\Models;

use Carbon\CarbonImmutable;
use Illuminate\Database\Query\Builder;
use Illuminate\Support\Facades\DB;

final class ModerationDashboard
{
    /** @return array{published:int, proposals:int, reports:int, oldest:array, recent:array, days:array} */
    public function snapshot(CarbonImmutable $now): array
    {
        $counts = $this->dossiers()->where('status', 'pending')
            ->groupBy('kind')->selectRaw('kind, count(*) as total')->pluck('total', 'kind');

        return [
            'published' => TerritoryScope::current()->mosques()->published()->count(),
            'proposals' => (int) ($counts['proposal'] ?? 0),
            'reports' => (int) ($counts['report'] ?? 0),
            'oldest' => $this->items(true, $now),
            'recent' => $this->items(false, $now),
            'days' => $this->week($now),
        ];
    }

    /** Keep the two queues comparable without loading author or review details. */
    private function dossiers(): Builder
    {
        $proposals = TerritoryScope::current()->proposals()->toBase()
            ->selectRaw("id, 'proposal' as kind, status, created_at, reviewed_at");
        $reports = TerritoryScope::current()->reports()->toBase()
            ->selectRaw("id, 'report' as kind, status, created_at, reviewed_at");

        return DB::query()->fromSub($proposals->unionAll($reports), 'd');
    }

    /** @return list<array{kind:string, label:string, id:int, date:CarbonImmutable, action:string}> */
    private function items(bool $pending, CarbonImmutable $now): array
    {
        $corrections = DB::table('contribution_corrections')
            ->selectRaw('mosque_contribution_id, max(resubmitted_at) as submitted')
            ->groupBy('mosque_contribution_id');

        $query = $this->dossiers()->leftJoinSub($corrections, 'c', function ($join) {
            $join->on('c.mosque_contribution_id', '=', 'd.id')->where('d.kind', 'proposal');
        });

        $timestamp = $pending ? 'coalesce(c.submitted, d.created_at)' : 'coalesce(d.reviewed_at, c.submitted, d.created_at)';
        if ($pending) {
            $query->where('d.status', 'pending');
        }

        return $query->selectRaw("d.id, d.kind, d.status, c.submitted, $timestamp as occurred")
            ->whereRaw("$timestamp is not null")
            ->orderBy('occurred', $pending ? 'asc' : 'desc')->orderBy('kind')->orderByDesc('id')
            ->limit($pending ? 5 : 6)->get()
            ->map(static fn (object $row): array => [
                'kind' => $row->kind,
                'label' => $row->kind === 'proposal' ? 'Proposition' : 'Signalement',
                'id' => (int) $row->id,
                'date' => CarbonImmutable::parse($row->occurred, 'UTC')->setTimezone($now->timezone),
                'action' => match ($row->status) {
                    'pending' => $row->submitted ? 'Correction reçue' : 'Nouveau dépôt',
                    'needs_correction' => 'Correction demandée',
                    'published' => 'Publication validée',
                    'archived' => 'Proposition archivée',
                    'rejected' => 'Proposition refusée',
                    'resolved' => 'Signalement résolu',
                    'dismissed' => 'Classé sans suite',
                    default => 'Mise à jour',
                },
            ])->all();
    }

    /** @return list<array{date:CarbonImmutable, proposal:int, report:int}> */
    private function week(CarbonImmutable $now): array
    {
        // Convert local calendar boundaries to UTC before binding them on either SQL engine.
        $start = $now->startOfDay()->subDays(6);
        $query = $this->dossiers()->whereBetween('created_at', [$start->utc(), $now->utc()]);
        $days = [];
        for ($i = 0; $i < 7; $i++) {
            $day = $start->addDays($i);
            $days[] = ['date' => $day, 'proposal' => 0, 'report' => 0];
            $query->selectRaw("sum(case when created_at >= ? and created_at < ? then 1 else 0 end) as day$i",
                [$day->utc(), $day->addDay()->utc()]);
        }

        foreach ($query->addSelect('kind')->groupBy('kind')->get() as $row) {
            foreach (array_keys($days) as $i) {
                $days[$i][$row->kind] = (int) $row->{"day$i"};
            }
        }

        return $days;
    }
}
