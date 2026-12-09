<?php

namespace App\Notifications;

use App\Models\MosqueContribution;
use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Notification;

class ContributionStatusChanged extends Notification implements ShouldQueue
{
    use Queueable;

    public function __construct(private readonly MosqueContribution $contribution) {}

    public function via(object $notifiable): array
    {
        return ['mail'];
    }

    public function toMail(object $notifiable): MailMessage
    {
        $message = match ($this->contribution->status) {
            'published' => 'Votre contribution a été publiée après modération.',
            'needs_correction' => 'Votre contribution nécessite une correction avant publication.',
            'rejected' => 'Votre contribution n’a pas été publiée.',
            'archived' => 'Votre contribution a été archivée.',
            default => 'Le statut de votre contribution a changé.',
        };

        return (new MailMessage)
            ->subject('SajdaWay - Mise à jour de votre contribution')
            ->greeting('Bonjour '.$notifiable->name)
            ->line($message)
            ->lineIf($this->contribution->moderator_note !== null, 'Note du modérateur : '.$this->contribution->moderator_note);
    }
}
