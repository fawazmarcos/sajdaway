<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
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
}
