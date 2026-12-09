<?php

namespace App\Notifications;

use Illuminate\Bus\Queueable;
use Illuminate\Contracts\Queue\ShouldBeEncrypted;
use Illuminate\Contracts\Queue\ShouldQueue;
use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Notifications\Notification;
use Illuminate\Support\Facades\Password;

class RecoveryCode extends Notification implements ShouldBeEncrypted, ShouldQueue
{
    use Queueable;

    public int $tries = 3;

    public int $backoff = 30;

    public function __construct(public readonly string $token) {}

    public function via(object $notifiable): array
    {
        return ['mail'];
    }

    public function shouldSend(object $notifiable, string $channel): bool
    {
        return Password::tokenExists($notifiable, $this->token);
    }

    public function toMail(object $notifiable): MailMessage
    {
        return (new MailMessage)->subject('Votre code de récupération SajdaWay')->greeting('Bonjour,')
            ->line('Copiez ce code à usage unique dans SajdaWay pour choisir un nouveau mot de passe. Il expire après '.config('auth.passwords.users.expire').' minutes.')
            ->line($this->token)->line('Ne communiquez ce code à personne. Si vous n’avez rien demandé, ignorez ce message.')->salutation('L’équipe SajdaWay');
    }
}
