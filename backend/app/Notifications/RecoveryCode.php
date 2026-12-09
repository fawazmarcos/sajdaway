<?php

namespace App\Notifications;

use Illuminate\Notifications\Messages\MailMessage;
use Illuminate\Support\Facades\Password;

class RecoveryCode extends QueuedMail
{
    public int $tries = 3;

    public int $backoff = 30;

    public function __construct(public readonly string $token)
    {
        $this->eventKey = hash('sha256', $token);
    }

    public function shouldSend(object $notifiable, string $channel): bool
    {
        return parent::shouldSend($notifiable, $channel) && Password::tokenExists($notifiable, $this->token);
    }

    public function toMail(object $notifiable): MailMessage
    {
        return $this->message('Sécurité du compte', 'Votre code de récupération', $this->token)->subject('Votre code de récupération SajdaWay')->greeting('Bonjour,')
            ->line('Copiez ce code à usage unique dans SajdaWay pour choisir un nouveau mot de passe. Il expire après '.config('auth.passwords.users.expire').' minutes.')
            ->line('Ne communiquez ce code à personne. Si vous n’avez rien demandé, ignorez ce message.')->salutation('L’équipe SajdaWay');
    }
}
