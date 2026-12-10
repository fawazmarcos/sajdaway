<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ListMyReportsRequest;
use App\Http\Requests\ModerationQueueRequest;
use App\Http\Requests\ReviewReportRequest;
use App\Http\Requests\StoreReportRequest;
use App\Http\Resources\MyReportResource;
use App\Models\Mosque;
use App\Models\MosqueReport;
use App\Models\SubmitReport;
use App\Models\TerritoryScope;
use Illuminate\Http\JsonResponse;

class ReportController extends Controller
{
    public function store(StoreReportRequest $request, Mosque $mosque, SubmitReport $submit): JsonResponse
    {
        $report = $submit->handle(
            $request->user(), $mosque, $request->validated('reason'),
            $request->validated('details'), $request->validated('photo_id'),
        );

        return response()->json(['data' => $report->only(['id', 'mosque_id', 'photo_id', 'reason', 'status', 'created_at'])], 202)
            ->header('Cache-Control', 'private, no-store');
    }

    public function mine(ListMyReportsRequest $request): JsonResponse
    {
        $before = $request->validated('before_id');
        $page = MosqueReport::query()
            ->select(['id', 'mosque_id', 'photo_id', 'reason', 'details', 'status', 'created_at', 'reviewed_at', 'reporter_reply'])
            ->where('user_id', $request->user()->id)
            ->when($before, fn ($query) => $query->where('id', '<', $before))
            ->with([
                'mosque:id,name,city,address,publication_status,mosque_contribution_id',
                'mosque.source:id,status',
                'mosque.source.photos' => fn ($query) => $query->select(['id', 'mosque_contribution_id'])->where('status', 'published')->orderBy('id'),
            ])
            ->orderByDesc('id')->simplePaginate(20, ['*'], 'page', 1);

        return response()->json([
            'data' => MyReportResource::collection($page->getCollection()),
            'next_before_id' => $page->hasMorePages() ? $page->last()->id : null,
        ])->header('Cache-Control', 'private, no-store');
    }

    public function pending(ModerationQueueRequest $request): JsonResponse
    {
        return response()->json(TerritoryScope::current()->reports()
            ->select(['id', 'mosque_id', 'photo_id', 'reason', 'details'])
            ->with('mosque:id,name')
            ->where('status', 'pending')
            ->orderBy('id')
            ->simplePaginate(25, ['*'], 'page', $request->integer('page', 1)))->header('Cache-Control', 'private, no-store');
    }

    public function review(ReviewReportRequest $request, MosqueReport $report): JsonResponse
    {
        $report->decide(
            $request->user(),
            $request->validated('status'),
            $request->validated('moderator_note'),
            $request->validated('reporter_reply'),
        );

        return response()->json(['message' => 'Décision enregistrée.']);
    }
}
