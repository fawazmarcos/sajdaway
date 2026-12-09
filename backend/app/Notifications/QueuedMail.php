<?php

namespace App\Notifications;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldBeEncrypted;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Notification;
use Illuminate\Queue\Middleware\WithoutOverlapping;
use Illuminate\Support\Facades\Cache;

abstract class QueuedMail extends Notification implements ShouldBeEncrypted, ShouldQueue
{
    use Queueable;

    protected ?string $eventKey = null;

    public function via(object $notifiable): array
    {
        return ['mail'];
    }

    protected function message(string $section, string $headline, ?string $code = null): MailMessage
    {
        return (new MailMessage)->view(['mail.contribution', 'mail.contribution-plain'], compact('section', 'headline', 'code'));
    }

    private function receipt(object $notifiable): string
    {
        // Older jobs only carry the UUID assigned by Laravel.
        return 'sajdaway:mail:'.hash('sha256', static::class.'|'.($this->eventKey ?? $this->id).'|'.$notifiable->getKey());
    }

    public function middleware(object $notifiable, string $channel): array
    {
        return [(new WithoutOverlapping($this->receipt($notifiable)))->expireAfter(120)->dontRelease()];
    }

    public function shouldSend(object $notifiable, string $channel): bool
    {
        return ! Cache::has($this->receipt($notifiable));
    }

    public function afterSending(object $notifiable, string $channel, mixed $response): void
    {
        // A suppressed or failed transport must not prevent a later retry.
        if ($response !== null) {
            Cache::put($this->receipt($notifiable), true, now()->addDays(7));
        }
    }
}
