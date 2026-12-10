<?php

namespace App\Http\Controllers;

use App\Http\Requests\DecideReportRequest;
use App\Http\Requests\FilterReportsRequest;
use App\Models\MosqueReport;
use App\Models\ReviewReportedContent;
use App\Models\TerritoryScope;
use Illuminate\Contracts\View\View;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Response;
use Symfony\Component\HttpKernel\Exception\HttpException;

class ModerationReportController extends Controller
{
    public function index(FilterReportsRequest $request): View
    {
        $filters = $request->safe()->only(['q', 'target', 'reason']);
        $query = TerritoryScope::current()->reports()->select(['id', 'mosque_id', 'photo_id', 'reason', 'created_at'])
            ->where('status', 'pending')->with('mosque:id,name,city,publication_status');
        if (isset($filters['q'])) {
            $text = $filters['q'];
            $pattern = '%'.strtr($text, ['!' => '!!', '%' => '!%', '_' => '!_']).'%';
            $query->where(function (Builder $query) use ($text, $pattern): void {
                $query->whereHas('mosque', fn (Builder $place) => $place->whereRaw("lower(name) like lower(?) escape '!'", [$pattern]));
                if (preg_match('/^[1-9][0-9]{0,17}$/D', $text)) {
                    $query->orWhere('id', (int) $text);
                }
            });
        }
        if (isset($filters['target'])) {
            $filters['target'] === 'photo' ? $query->whereNotNull('photo_id') : $query->whereNull('photo_id');
        }
        if (isset($filters['reason'])) {
            $query->where('reason', $filters['reason']);
        }

        return view('moderation.reports', [
            'items' => $query->oldest()->orderBy('id')->paginate(15)->appends($filters),
            'filters' => $filters, 'reasons' => MosqueReport::REASONS,
        ]);
    }

    public function show(int $id): View|Response
    {
        $item = TerritoryScope::current()->reports()->with('mosque')->findOrFail($id);
        if ($item->status !== 'pending') {
            return $this->conflict('Ce signalement a déjà été traité.');
        }
        $place = $item->mosque;
        $available = $place->publication_status === 'published';
        if ($available && $item->photo_id !== null) {
            $available = $place->source?->status === 'published'
                && $place->source->photos()->whereKey($item->photo_id)->where('status', 'published')->exists();
        }

        return view('moderation.report', compact('item', 'place', 'available'));
    }

    public function decide(DecideReportRequest $request, int $id, ReviewReportedContent $review): Response|RedirectResponse
    {
        try {
            $review->handle($id, $request->user(), $request->validated('status'), $request->validated('moderator_note'),
                $request->validated('reporter_reply'), $request->validated('withdrawal'));
        } catch (HttpException $exception) {
            if ($exception->getStatusCode() !== 409) {
                throw $exception;
            }

            return $this->conflict($exception->getMessage());
        }

        $label = match ($request->validated('withdrawal')) {
            'photo' => 'Photo retirée',
            'mosque' => 'Fiche retirée',
            default => $request->validated('status') === 'resolved' ? 'Signalement résolu' : 'Signalement classé sans suite',
        };

        return to_route('reports.index')->with('status', "$label · Signalement n° $id");
    }

    private function conflict(string $message): Response
    {
        return response()->view('moderation.conflict', ['message' => $message, 'reportConflict' => true], 409);
    }
}
