<?php

namespace App\Console\Commands;

use App\Notifications\ContributionStatusChanged;
use App\Notifications\NewModerationItem;
use App\Notifications\RecoveryCode;
use App\Notifications\ReportReviewed;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

final class MailQueueStatus extends Command
{
    protected $signature = 'mail:status';

    protected $description = 'Contrôler les notifications en échec et les remises incertaines sur la file database du pilote';

    public function handle(): int
    {
        $types = [ContributionStatusChanged::class, NewModerationItem::class, RecoveryCode::class, ReportReviewed::class];
        $failed = DB::connection(config('queue.failed.database'))->table(config('queue.failed.table'));
        $uncertain = DB::table('mail_delivery_attempts')->where('started_at', '<=', now()->subMinutes(2));
        $pending = DB::connection(config('queue.connections.database.connection'))->table(config('queue.connections.database.table'));
        foreach ([$failed, $pending] as $query) {
            // PostgreSQL stores Laravel job payloads as text rather than JSONB.
            $expression = $query->getConnection()->getDriverName() === 'pgsql'
                ? "(payload::jsonb ->> 'displayName')" : "json_extract(payload, '$.displayName')";
            $query->whereIn(DB::raw($expression), $types);
        }
        $overdue = (clone $pending)->where('available_at', '<=', now()->subMinutes(10)->timestamp)->count();
        $failures = $failed->count();
        $unknown = $uncertain->count();
        $this->line("En file {$pending->count()} · En retard {$overdue} · Échecs {$failures} · À vérifier {$unknown}");
        foreach ($uncertain->orderBy('started_at')->limit(20)->get() as $row) {
            $this->line("{$row->fingerprint} · {$row->job_uuid}");
        }
        foreach ($failed->orderByDesc('failed_at')->limit(20)->pluck('uuid') as $uuid) {
            $this->line("Échec · $uuid");
        }

        return $failures || $unknown || $overdue ? self::FAILURE : self::SUCCESS;
    }
}
