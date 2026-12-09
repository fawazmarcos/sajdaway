<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ReviewContributionRequest;
use App\Http\Requests\StoreContributionRequest;
use App\Http\Requests\WithdrawMosqueRequest;
use App\Models\ContributionWorkflow;
use App\Models\Mosque;
use App\Models\MosqueContribution;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Response;

class ContributionController extends Controller
{
    public function __construct(private readonly ContributionWorkflow $workflow) {}

    public function store(StoreContributionRequest $request): JsonResponse
    {
        $item = $this->workflow->submit($request->user(), $request->safe()->except('photos'), $request->file('photos', []));

        return response()->json(['data' => $item], 202);
    }

    public function mine(): JsonResponse
    {
        return response()->json(['data' => request()->user()->contributions()->latest()->get()]);
    }

    public function pending(): JsonResponse
    {
        abort_unless(request()->user()->isModerator(), 403);

        return response()->json(['data' => MosqueContribution::query()->where('status', 'pending')->latest()->get()]);
    }

    public function review(MosqueContribution $contribution, ReviewContributionRequest $request): JsonResponse
    {
        $item = $this->workflow->review($contribution, $request->user(), $request->validated('status'), $request->validated('moderator_note'));

        return response()->json(['data' => $item]);
    }

    public function withdraw(WithdrawMosqueRequest $request, Mosque $mosque): Response
    {
        $this->workflow->withdraw($mosque, $request->user(), $request->validated('reason'));

        return response()->noContent();
    }
}
