<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\ReviewContributionRequest;
use App\Http\Requests\StoreContributionRequest;
use App\Models\Mosque;
use App\Models\MosqueContribution;
use App\Models\User;
use App\Notifications\ContributionStatusChanged;
use App\Notifications\NewModerationItem;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\Notification;

class ContributionController extends Controller
{
    public function store(StoreContributionRequest $request): JsonResponse
    {
        $contribution = MosqueContribution::create([
            ...$request->validated(),
            'user_id' => $request->user()->id,
            'status' => 'pending',
        ]);

        $this->notifyModerators('Nouvelle contribution de mosquée');

        return response()->json(['data' => $contribution], 202);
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
        $status = $request->string('status')->toString();
        $contribution->fill([
            'status' => $status,
            'moderator_note' => $request->validated('moderator_note'),
            'reviewed_by' => $request->user()->id,
            'reviewed_at' => now(),
        ])->save();

        if ($status === 'published') {
            Mosque::create($contribution->only([
                'name', 'description', 'address', 'city', 'country',
                'latitude', 'longitude',
            ]) + [
                'publication_status' => 'published',
                'last_verified_at' => now(),
            ]);
            $contribution->loadMissing('contributor');
            $contribution->contributor->notify(new ContributionStatusChanged($contribution));
        } elseif (in_array($status, ['needs_correction', 'rejected', 'archived'], true)) {
            $contribution->loadMissing('contributor');
            $contribution->contributor->notify(new ContributionStatusChanged($contribution));
        }

        return response()->json(['data' => $contribution->fresh()], 200);
    }

    private function notifyModerators(string $label): void
    {
        $moderators = User::query()->whereIn('role', ['moderator', 'admin'])->get();
        Notification::send($moderators, new NewModerationItem($label));
    }
}
