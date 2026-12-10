<?php

namespace Tests\Feature;

use App\Models\MosqueContribution;
use App\Models\MosqueIdentity;
use App\Models\User;
use App\Notifications\ContributionStatusChanged;
use App\Notifications\NewModerationItem;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Notification;
use Tests\TestCase;

class ContributionMailTest extends TestCase
{
    public function test_decision_and_moderation_emails_are_french_and_treat_input_as_text(): void
    {
        config(['mail.default' => 'array']);
        $author = new User(['name' => 'Nom & prénom', 'email' => 'a@example.org']);
        $moderator = new User(['role' => 'moderator', 'name' => 'Équipe', 'email' => 'm@example.org']);
        $moderator->territory_key = MosqueIdentity::territory('Bénin', 'Cotonou');
        $item = new MosqueContribution([
            'status' => 'needs_correction',
            'name' => 'Lieu <img src="https://example.org/pixel">',
            'moderator_note' => 'Précisez l’entrée [ici](https://example.org/).',
        ]);
        $decision = new ContributionStatusChanged($item);
        $item->status = 'published';
        $item->moderator_note = null;
        Notification::sendNow($author, $decision);
        Notification::sendNow($moderator, new NewModerationItem('Proposition corrigée', null, MosqueIdentity::territory('Bénin', 'Cotonou')));
        $messages = Mail::mailer('array')->getSymfonyTransport()->messages();
        $this->assertCount(2, $messages);
        foreach ($messages as $index => $sent) {
            $mail = $sent->getOriginalMessage();
            $this->assertSame($index === 0 ? $author->email : $moderator->email, $mail->getTo()[0]->getAddress());
            $html = $mail->getHtmlBody();
            $this->assertStringNotContainsString('<img', $html);
            $this->assertStringNotContainsString('<a ', $html);
            foreach ([$html, $mail->getTextBody()] as $body) {
                $this->assertStringContainsString('L’équipe SajdaWay', $body);
                $this->assertStringNotContainsString('Regards,', $body);
                $this->assertStringContainsString($index === 0 ? 'Précisez l’entrée' : 'Proposition corrigée', $body);
            }
        }
    }
}
