<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ReviewReportRequest;
use App\Http\Requests\StoreReportRequest;
use App\Models\Mosque;
use App\Models\MosqueReport;
use App\Models\SubmitReport;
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

    public function pending(): JsonResponse
    {
        return response()->json(MosqueReport::query()
            ->select(['id', 'mosque_id', 'photo_id', 'reason', 'details'])
            ->with('mosque:id,name')
            ->where('status', 'pending')
            ->orderBy('id')
            ->simplePaginate(25))->header('Cache-Control', 'private, no-store');
    }

    public function review(ReviewReportRequest $request, MosqueReport $report): JsonResponse
    {
        $updated = MosqueReport::query()->whereKey($report->id)->where('status', 'pending')->update([
            ...$request->validated(),
            'reviewed_by' => $request->user()->id,
            'reviewed_at' => now(),
        ]);

        abort_if($updated === 0, 409, 'Ce signalement a déjà été traité.');

        return response()->json(['message' => 'Décision enregistrée.']);
    }
}
