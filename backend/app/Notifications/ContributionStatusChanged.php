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

    private readonly string $status;

    private readonly ?string $note;

    private readonly string $name;

    public function __construct(MosqueContribution $contribution)
    {
        // A correction may arrive before the queued mail is delivered.
        $this->status = $contribution->status;
        $this->note = $contribution->moderator_note;
        $this->name = $contribution->name;
    }

    public function via(object $notifiable): array
    {
        return ['mail'];
    }

    public function toMail(object $notifiable): MailMessage
    {
        $message = match ($this->status) {
            'published' => 'Votre contribution a été publiée après modération.',
            'needs_correction' => 'Votre contribution nécessite une correction avant publication.',
            'rejected' => 'Votre contribution n’a pas été publiée.',
            'archived' => 'Votre contribution a été archivée.',
            default => 'Le statut de votre contribution a changé.',
        };

        return (new MailMessage)
            ->view(['mail.contribution', 'mail.contribution-plain'])
            ->subject('SajdaWay - Mise à jour de votre contribution')
            ->greeting('Bonjour '.$notifiable->name)
            ->line($this->name)
            ->line($message)
            ->lineIf($this->status === 'needs_correction', 'Ouvrez Mon compte puis Mes contributions dans SajdaWay pour corriger cette proposition.')
            ->lineIf($this->note !== null, 'Note du modérateur : '.$this->note);
    }
}
