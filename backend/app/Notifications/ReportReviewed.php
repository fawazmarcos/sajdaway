<?php

namespace App\Notifications;

use Illuminate\Notifications\Messages\MailMessage;

final class ReportReviewed extends QueuedMail
{
    public function __construct(private readonly int $reportId, private readonly string $status)
    {
        $this->eventKey = (string) $reportId;
        $this->afterCommit();
    }

    public function toMail(object $notifiable): MailMessage
    {
        $decision = match ($this->status) {
            'resolved' => 'résolu',
            'dismissed' => 'classé sans suite',
        };

        return $this->message($notifiable, 'Mes signalements', 'Signalement '.$decision)
            ->subject('SajdaWay · Votre signalement a été examiné')
            ->greeting('Bonjour,')
            ->line("Votre signalement n° {$this->reportId} a été {$decision}.")
            ->line('Pour consulter la décision, ouvrez Mon compte puis Mes signalements dans SajdaWay.')
            ->line('Merci de nous aider à garder les fiches à jour.');
    }
}
