<?php

namespace App\Models;

use Illuminate\Support\Facades\DB;

final class TerritoryAssignment
{
    /** Caller holds locks on the accounts inside the role or territory change transaction. */
    public static function record(User $target, User $actor, ?string $key, string $reason): void
    {
        DB::table('territory_changes')->insert([
            'user_id' => $target->id, 'actor_id' => $actor->id, 'previous_key' => $target->territory_key, 'new_key' => $key, 'reason' => $reason, 'created_at' => now(),
        ]);
        $target->territory_key = $key;
        $target->save();
    }
}
