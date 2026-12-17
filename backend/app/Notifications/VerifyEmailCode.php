<?php

namespace App\Notifications;

use App\Models\EmailVerificationChallenge;
use Illuminate\Notifications\Messages\MailMessage;

class VerifyEmailCode extends QueuedMail
{
    public function __construct(public readonly string $code, private readonly string $digest)
    {
        $this->eventKey = $digest;
        $this->onQueue(config('auth.verification_queue'))->afterCommit();
    }

    public function shouldSend(object $notifiable, string $channel): bool
    {
        return parent::shouldSend($notifiable, $channel) && EmailVerificationChallenge::whereKey($notifiable->getKey())
            ->where('digest', $this->digest)->where('expires_at', '>', now())->where('attempts', '<', 5)->exists();
    }

    public function toMail(object $notifiable): MailMessage
    {
        return $this->message($notifiable, 'Création de compte', 'Confirmez votre adresse e-mail', $this->code)
            ->subject('Votre code de confirmation SajdaWay')
            ->greeting('Bonjour,')
            ->line('Saisissez ce code dans SajdaWay pour terminer votre inscription.')
            ->line('Ce code est valable '.EmailVerificationChallenge::MINUTES.' minutes. Gardez-le pour vous.')
            ->line('Si vous n’avez pas demandé ce compte, vous pouvez ignorer cet e-mail.');
    }
}
