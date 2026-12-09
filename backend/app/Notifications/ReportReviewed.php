<?php

namespace App\Notifications;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Notification;

final class ReportReviewed extends Notification implements ShouldQueue
{
    use Queueable;

    public function __construct(private readonly int $reportId, private readonly string $status)
    {
        $this->afterCommit();
    }

    public function via(object $notifiable): array
    {
        return ['mail'];
    }

    public function toMail(object $notifiable): MailMessage
    {
        $decision = match ($this->status) {
            'resolved' => 'résolu',
            'dismissed' => 'classé sans suite',
        };

        return (new MailMessage)
            ->view(['mail.contribution', 'mail.contribution-plain'])
            ->subject('SajdaWay · Votre signalement a été examiné')
            ->greeting('Bonjour,')
            ->line("Votre signalement n° {$this->reportId} a été {$decision}.")
            ->line('Pour consulter la décision, ouvrez Mon compte puis Mes signalements dans SajdaWay.')
            ->line('Merci de nous aider à garder les fiches à jour.');
    }
}
