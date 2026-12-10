<?php

namespace App\Notifications;

use Illuminate\Notifications\Messages\MailMessage;

class NewModerationItem extends QueuedMail
{
    public function __construct(private readonly string $subjectLabel, ?string $event = null)
    {
        $this->eventKey = $event;
    }

    public function shouldSend(object $notifiable, string $channel): bool
    {
        return $notifiable->isModerator() && parent::shouldSend($notifiable, $channel);
    }

    public function toMail(object $notifiable): MailMessage
    {
        return $this->message($notifiable, 'Modération', 'Un dossier à examiner')
            ->subject('SajdaWay - Élément à modérer')
            ->greeting('Bonjour '.$notifiable->name)
            ->line('Un nouvel élément nécessite votre attention : '.$this->subjectLabel)
            ->line('Ouvrez le portail web SajdaWay pour examiner ce dossier.');
    }
}
