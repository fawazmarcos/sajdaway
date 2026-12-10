<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;

final class ResolveMailAttempt extends Command
{
    protected $signature = 'mail:resolve {fingerprint} {decision : accepted ou rejected}';

    protected $description = 'Enregistrer le résultat vérifié auprès du relais SMTP avant reprise manuelle';

    public function handle(): int
    {
        $key = $this->argument('fingerprint');
        $decision = $this->argument('decision');
        if (! preg_match('/^[a-f0-9]{64}$/D', $key) || ! in_array($decision, ['accepted', 'rejected'], true)) {
            $this->error('Empreinte ou décision invalide.');

            return self::INVALID;
        }

        return DB::transaction(function () use ($key, $decision): int {
            $query = DB::table('mail_delivery_attempts')->where('fingerprint', $key)->where('started_at', '<=', now()->subMinutes(2));
            if (! $row = $query->lockForUpdate()->first()) {
                $this->error('Aucun envoi incertain de plus de deux minutes ne correspond.');

                return self::FAILURE;
            }
            if ($decision === 'accepted') {
                Cache::put('sajdaway:mail:'.$key, true, now()->addDays(7));
            }
            $query->delete();
            Log::notice('mail.delivery.reconciled', ['fingerprint' => $key, 'decision' => $decision, 'job_uuid' => $row->job_uuid]);
            $this->info('Décision enregistrée. Aucun envoi lancé.');

            return self::SUCCESS;
        });
    }
}
