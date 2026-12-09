<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ReviewReportRequest;
use App\Http\Requests\StoreReportRequest;
use App\Models\Mosque;
use App\Models\MosqueReport;
use App\Models\User;
use App\Notifications\NewModerationItem;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Notification;

class ReportController extends Controller
{
    public function store(StoreReportRequest $request, Mosque $mosque): JsonResponse
    {
        abort_unless($mosque->publication_status === 'published', 404);

        $report = MosqueReport::create([
            ...$request->validated(),
            'user_id' => $request->user()->id,
            'mosque_id' => $mosque->id,
            'status' => 'pending',
        ]);

        $moderators = User::query()->whereIn('role', ['moderator', 'admin'])->get();
        Notification::send($moderators, new NewModerationItem('Nouveau signalement sur '.$mosque->name));

        return response()->json(['data' => $report], 202);
    }

    public function pending(): JsonResponse
    {
        return response()->json(MosqueReport::query()
            ->select(['id', 'mosque_id', 'reason', 'details'])
            ->with('mosque:id,name')
            ->where('status', 'pending')
            ->orderBy('id')
            ->simplePaginate(25));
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
