<?php

namespace App\Http\Controllers;

use App\Http\Requests\DecideProposalRequest;
use App\Http\Requests\FilterProposalsRequest;
use App\Models\ContributionWorkflow;
use App\Models\MosqueMatches;
use App\Models\PublishedPhoto;
use App\Models\TerritoryScope;
use Illuminate\Contracts\View\View;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Exceptions\HttpResponseException;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;
use Symfony\Component\HttpKernel\Exception\HttpException;

class ModerationProposalController extends Controller
{
    public function index(FilterProposalsRequest $request): View
    {
        $filter = $request->validated('filter');
        $q = $request->validated('q');
        $query = TerritoryScope::current()->proposals()->where('status', 'pending')
            ->select(['id', 'name', 'address', 'city', 'revision', 'created_at'])
            ->withCount('photos');

        if ($q !== null) {
            $pattern = '%'.strtr($q, ['!' => '!!', '%' => '!%', '_' => '!_']).'%';
            $query->where(function (Builder $query) use ($pattern) {
                foreach (['name', 'address', 'city'] as $column) {
                    $query->orWhereRaw("lower($column) like lower(?) escape '!'", [$pattern]);
                }
            });
        }
        $query->when($filter === 'corrected', fn (Builder $q) => $q->where('revision', '>', 1))
            ->when($filter === 'initial', fn (Builder $q) => $q->where('revision', 1))
            ->when($filter === 'photos', fn (Builder $q) => $q->has('photos'));

        $items = $query->orderBy('created_at')->orderBy('id')->paginate(15)->appends(compact('q', 'filter'));

        return view('moderation.proposals', compact('items', 'q', 'filter'));
    }

    public function show(int $id, MosqueMatches $matches): View|Response
    {
        $item = TerritoryScope::current()->proposals()->findOrFail($id);
        if ($item->status !== 'pending') {
            return $this->conflict($id);
        }
        $photos = $item->photos()->where('status', 'pending')->orderBy('id')->pluck('id');
        $previous = DB::table('contribution_corrections')->where('mosque_contribution_id', $id)
            ->where('revision', $item->revision - 1)->first(['moderator_note', 'resubmitted_at']);

        return view('moderation.proposal', [
            'item' => $item, 'photos' => $photos, 'previous' => $previous, 'matches' => $matches->candidates($item),
        ]);
    }

    public function photo(int $id, int $photo, PublishedPhoto $preview): Response
    {
        $item = TerritoryScope::current()->proposals()->where('status', 'pending')->findOrFail($id);
        $image = $item->photos()->where('status', 'pending')->findOrFail($photo);

        return response($preview->jpeg($image), 200, ['Content-Type' => 'image/jpeg']);
    }

    public function decide(DecideProposalRequest $request, int $id, ContributionWorkflow $workflow): RedirectResponse|Response
    {
        $item = TerritoryScope::current()->proposals()->findOrFail($id);
        try {
            $workflow->review($item, $request->user(), $request->validated('status'),
                $request->validated('moderator_note'), $request->integer('revision'), $request->validated('distinct_from', []));
        } catch (HttpResponseException $e) {
            if ($e->getResponse()->getStatusCode() !== 409) {
                throw $e;
            }

            return $this->conflict($id, 'Vérifiez à nouveau chaque fiche similaire avant de publier.');
        } catch (HttpException $e) {
            return match ($e->getStatusCode()) {
                409 => $this->conflict($id),
                503 => response()->view('moderation.conflict', ['retry' => true, 'id' => $id, 'message' => 'Une photo est indisponible. La publication a été annulée.'], 503),
                default => throw $e,
            };
        }

        $result = match ($item->status) {
            'published' => 'Mosquée publiée',
            'needs_correction' => 'Correction demandée',
            'rejected' => 'Proposition refusée',
        };

        return to_route('proposals.index')->with('status', "$result · Dossier n° $id");
    }

    private function conflict(int $id, string $message = 'Ce dossier a changé ou a déjà été traité. Aucune nouvelle décision enregistrée.'): Response
    {
        return response()->view('moderation.conflict', ['retry' => TerritoryScope::current()->proposals()->whereKey($id)->where('status', 'pending')->exists(), 'id' => $id, 'message' => $message], 409);
    }
}
