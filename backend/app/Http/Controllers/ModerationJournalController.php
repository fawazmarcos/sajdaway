<?php

namespace App\Http\Controllers;

use App\Http\Requests\FilterJournalRequest;
use App\Models\ModerationJournal;
use App\Models\TerritoryScope;
use Carbon\CarbonImmutable;
use Illuminate\Contracts\View\View;
use Illuminate\Database\Query\Builder;
use Illuminate\Support\Facades\DB;

class ModerationJournalController extends Controller
{
    private const ZONE = 'Africa/Porto-Novo';

    public function index(FilterJournalRequest $request): View
    {
        $filters = array_filter($request->safe()->except('page'), fn ($value) => $value !== null);
        $query = $this->events();
        foreach (['actor' => 'e.actor_id', 'action' => 'e.action', 'number' => 'e.case_id'] as $field => $column) {
            if (isset($filters[$field])) {
                $query->where($column, $filters[$field]);
            }
        }
        if (isset($filters['from'])) {
            $query->where('e.occurred_at', '>=', CarbonImmutable::parse($filters['from'], self::ZONE)->utc());
        }
        if (isset($filters['until'])) {
            $query->where('e.occurred_at', '<', CarbonImmutable::parse($filters['until'], self::ZONE)->addDay()->utc());
        }
        $items = $query->orderByDesc('e.occurred_at')->orderByDesc('e.id')->paginate(20)->appends($filters);
        $actors = $this->events()->select('u.name', 'e.actor_id')
            ->whereNotNull('e.actor_id')->distinct()->orderBy('e.actor_id')->pluck('u.name', 'e.actor_id');

        return view('moderation.journal', compact('items', 'filters', 'actors') + $this->labels());
    }

    public function show(string $kind, int $id): View
    {
        $case = match ($kind) {
            'proposal' => TerritoryScope::current()->proposals()->findOrFail($id, ['id', 'name', 'created_at', 'status']),
            'report' => TerritoryScope::current()->reports()->with('mosque:id,name')->findOrFail($id, ['id', 'mosque_id', 'created_at', 'status', 'reason']),
            'mosque' => TerritoryScope::current()->mosques()->findOrFail($id, ['id', 'name', 'created_at']),
        };
        $name = $kind === 'report' ? $case->mosque->name : $case->name;
        $query = $this->events()->addSelect('e.note', 'e.reply');
        if ($kind === 'mosque') {
            $query->where('e.mosque_id', $id);
        } else {
            $query->where('e.kind', $kind)->where('e.case_id', $id);
        }
        $query->orderBy('e.occurred_at');
        if ($kind === 'proposal') {
            // Historical corrections and their resubmissions may share the same second.
            $query->orderBy('e.revision')->orderByRaw("case when e.action = 'resubmitted' then 0 else 1 end");
        }
        $items = $query->orderBy('e.id')->paginate(20);

        return view('moderation.timeline', compact('case', 'kind', 'name', 'items') + $this->labels());
    }

    private function events(): Builder
    {
        $query = DB::table('moderation_events as e')->leftJoin('users as u', 'u.id', '=', 'e.actor_id')
            ->select(['e.id', 'e.kind', 'e.case_id', 'e.action', 'e.revision', 'e.mosque_id', 'e.photo_id', 'e.actor_id',
                'u.name as operator', 'e.occurred_at', 'e.imported']);
        if (request()->user()->role !== 'admin') {
            $scope = TerritoryScope::current();
            $query->where(fn ($kinds) => $kinds
                ->where(fn ($p) => $p->where('e.kind', 'proposal')->whereIn('e.case_id', $scope->proposals()->select('id')))
                ->orWhere(fn ($r) => $r->where('e.kind', 'report')->whereIn('e.case_id', $scope->reports()->select('id')))
                ->orWhere(fn ($m) => $m->where('e.kind', 'mosque')->whereIn('e.case_id', $scope->mosques()->select('id'))));
        }

        return $query;
    }

    /** @return array{actions:array<string,string>, cases:array<string,string>, zone:string} */
    private function labels(): array
    {
        return ['actions' => ModerationJournal::ACTIONS, 'cases' => ModerationJournal::CASES, 'zone' => self::ZONE];
    }
}
