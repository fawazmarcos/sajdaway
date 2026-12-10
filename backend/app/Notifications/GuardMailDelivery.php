<?php

namespace App\Notifications;

use Closure;
use Illuminate\Notifications\SendQueuedNotifications;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use RuntimeException;
use Symfony\Component\Mailer\Exception\TransportExceptionInterface;
use Symfony\Component\Mailer\Exception\UnexpectedResponseException;
use Throwable;

final class GuardMailDelivery
{
    public function __construct(private readonly string $receipt) {}

    public function handle(SendQueuedNotifications $job, Closure $next): void
    {
        $fingerprint = substr($this->receipt, -64);
        $attempt = DB::table('mail_delivery_attempts')->where('fingerprint', $fingerprint);
        if (Cache::has($this->receipt)) {
            $attempt->delete();

            return;
        }

        if (! DB::table('mail_delivery_attempts')->insertOrIgnore([
            'fingerprint' => $fingerprint, 'job_uuid' => $job->job?->uuid(), 'started_at' => now(),
        ])) {
            $job->fail(new RuntimeException("Remise SMTP à vérifier. Empreinte $fingerprint."));

            return;
        }

        try {
            $next($job);
        } catch (Throwable $error) {
            if ($error instanceof TransportExceptionInterface && $this->definitelyRejected($error)) {
                $attempt->delete();
                // Never persist an SMTP reply that could contain an address or message excerpt.
                $failure = new RuntimeException('Remise SMTP refusée ou connexion impossible.');
                if ($error->getCode() >= 500) {
                    $job->fail($failure);

                    return;
                }
                throw $failure;
            }

            $job->fail(new RuntimeException("Remise non confirmée. Vérifier l’empreinte $fingerprint avant reprise."));

            return;
        }
        $attempt->delete();
    }

    private function definitelyRejected(TransportExceptionInterface $error): bool
    {
        // Symfony can reconnect after an accepted message. Failure there is ambiguous.
        if (in_array('checkRestartThreshold', array_column($error->getTrace(), 'function'), true)) {
            return false;
        }

        return str_starts_with($error->getMessage(), 'Connection could not be established with host')
            || ($error instanceof UnexpectedResponseException && $error->getCode() >= 400 && $error->getCode() < 600);
    }
}
