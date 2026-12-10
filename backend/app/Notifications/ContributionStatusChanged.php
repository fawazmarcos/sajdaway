<?php

namespace App\Notifications;

use App\Models\MosqueContribution;
use Illuminate\Notifications\Messages\MailMessage;

class ContributionStatusChanged extends QueuedMail
{
    private readonly string $status;

    private readonly ?string $note;

    private readonly string $name;

    public function __construct(MosqueContribution $contribution)
    {
        // A correction may arrive before the queued mail is delivered.
        $this->eventKey = $contribution->id.'|'.$contribution->revision;
        $this->status = $contribution->status;
        $this->note = $contribution->moderator_note;
        $this->name = $contribution->name;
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

        return $this->message($notifiable, 'Mes contributions', match ($this->status) {
            'published' => 'Votre fiche est en ligne',
            'needs_correction' => 'Une précision est nécessaire',
            'rejected' => 'Proposition refusée',
            'archived' => 'Proposition archivée',
            default => 'Suivi de votre proposition',
        })
            ->subject('SajdaWay - Mise à jour de votre contribution')
            ->greeting('Bonjour '.$notifiable->name)
            ->line($this->name)
            ->line($message)
            ->lineIf($this->status === 'needs_correction', 'Ouvrez Mon compte puis Mes contributions dans SajdaWay pour corriger cette proposition.')
            ->lineIf($this->note !== null, 'Note du modérateur : '.$this->note);
    }
}
