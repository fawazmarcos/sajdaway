<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\CorrectContributionRequest;
use App\Http\Requests\ModerationQueueRequest;
use App\Http\Requests\ReviewContributionRequest;
use App\Http\Requests\StoreContributionRequest;
use App\Http\Requests\WithdrawMosqueRequest;
use App\Models\ContributionWorkflow;
use App\Models\Mosque;
use App\Models\MosqueContribution;
use App\Models\MosqueMatches;
use App\Models\PublishedPhoto;
use App\Models\TerritoryScope;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Response;

class ContributionController extends Controller
{
    private const REVIEW_FIELDS = [
        'id', 'name', 'address', 'description', 'city', 'country', 'latitude', 'longitude',
        'revision', 'status', 'created_at', 'updated_at', 'prayer',
    ];

    public function __construct(private readonly ContributionWorkflow $workflow) {}

    public function store(StoreContributionRequest $request): JsonResponse
    {
        $item = $this->workflow->submit($request->user(), $request->safe()->except('photos'), $request->file('photos', []));

        return response()->json(['data' => $item], 202);
    }

    public function mine(): JsonResponse
    {
        $items = request()->user()->contributions()->select(['id', 'user_id', 'name', 'address', 'description', 'city', 'country', 'latitude', 'longitude', 'visibility', 'prayer', 'status', 'moderator_note', 'revision', 'created_at', 'updated_at'])
            ->addSelect(['publication' => Mosque::query()->select('publication_status')->whereColumn('mosque_contribution_id', 'mosque_contributions.id')->limit(1)])
            ->with(['photos' => fn ($query) => $query->select('id', 'mosque_contribution_id')->where('status', '!=', 'archived')->orderBy('id')])->orderByDesc('id')->simplePaginate(20);

        foreach ($items as $item) {
            if ($item->publication === 'archived') {
                $item->status = 'archived';
            }
            $item->photo_ids = $item->photos->modelKeys();
            $item->photos_count = count($item->photo_ids);
            $item->unsetRelation('photos');
            unset($item->publication);
        }

        return response()->json(['data' => $items->items(), 'has_more' => $items->hasMorePages()])->header('Cache-Control', 'private, no-store');
    }

    public function photo(int $id, int $photo, PublishedPhoto $renderer): Response
    {
        $proposal = request()->user()->contributions()->findOrFail($id);
        $image = $proposal->photos()->where('status', '!=', 'archived')->findOrFail($photo);

        return response($renderer->jpeg($image), 200, [
            'Content-Type' => 'image/jpeg',
            'Cache-Control' => 'private, no-store',
            'X-Content-Type-Options' => 'nosniff',
        ]);
    }

    public function correct(CorrectContributionRequest $request, int $id): JsonResponse
    {
        $item = $this->workflow->submit($request->user(), [...$request->safe()->except(['photos', 'revision', 'photo_action', 'clear_prayer']), ...($request->boolean('clear_prayer') ? ['prayer' => null] : [])], $request->file('photos', []), $id, $request->integer('revision'), $request->validated('photo_action'));

        return response()->json(['data' => $item], 202);
    }

    public function pending(ModerationQueueRequest $request): JsonResponse
    {
        return response()->json(TerritoryScope::current()->proposals()
            ->select(self::REVIEW_FIELDS)
            ->where('status', 'pending')
            ->latest()->orderByDesc('id')
            ->simplePaginate(25, ['*'], 'page', $request->integer('page', 1)))
            ->header('Cache-Control', 'private, no-store');
    }

    public function matches(MosqueContribution $contribution, MosqueMatches $matches): JsonResponse
    {
        TerritoryScope::current()->proposals()->findOrFail($contribution->id);
        abort_unless($contribution->status === 'pending', 409, 'Cette contribution a déjà été traitée.');

        return response()->json(['revision' => $contribution->revision, 'matches' => $matches->candidates($contribution)])->header('Cache-Control', 'private, no-store');
    }

    public function review(MosqueContribution $contribution, ReviewContributionRequest $request): JsonResponse
    {
        $item = $this->workflow->review(
            $contribution,
            $request->user(),
            $request->validated('status'),
            $request->validated('moderator_note'),
            $request->integer('revision', 1),
            $request->validated('distinct_from', []),
        );

        return response()->json(['data' => $item->only(self::REVIEW_FIELDS)])->header('Cache-Control', 'private, no-store');
    }

    public function withdraw(WithdrawMosqueRequest $request, Mosque $mosque): Response
    {
        $this->workflow->withdraw($mosque, $request->user(), $request->validated('reason'));

        return response()->noContent();
    }
}
