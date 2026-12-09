<?php

namespace App\Notifications;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Notification;

class NewModerationItem extends Notification implements ShouldQueue
{
    use Queueable;

    public function __construct(private readonly string $subjectLabel) {}

    public function via(object $notifiable): array
    {
        return ['mail'];
    }

    public function toMail(object $notifiable): MailMessage
    {
        return (new MailMessage)
            ->view(['mail.contribution', 'mail.contribution-plain'])
            ->subject('SajdaWay - Élément à modérer')
            ->greeting('Bonjour '.$notifiable->name)
            ->line('Un nouvel élément nécessite votre attention : '.$this->subjectLabel);
    }
}
