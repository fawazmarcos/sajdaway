<?php

namespace Tests\Feature;

use App\Models\MosqueContribution;
use App\Models\MosqueIdentity;
use App\Models\User;
use App\Notifications\ContributionStatusChanged;
use App\Notifications\NewModerationItem;
use App\Notifications\RecoveryCode;
use App\Notifications\ReportReviewed;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Mail;
use Illuminate\Support\Facades\Password;
use Tests\TestCase;

class NotificationDeliveryTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config(['mail.default' => 'array']);
    }

    public function test_alerts_are_private_per_recipient_and_revision_and_require_current_rights(): void
    {
        $mod = User::factory()->create(['role' => 'moderator']);
        $admin = User::factory()->create(['role' => 'admin']);
        foreach ([$mod, $admin, $mod] as $user) {
            $user->notify(new NewModerationItem('Proposition n° 7', 'proposal:7:1', MosqueIdentity::territory('Bénin', 'Cotonou')));
        }
        $mod->update(['role' => 'contributor']);
        foreach ([$mod, $admin] as $user) {
            $user->notify(new NewModerationItem('Proposition corrigée', 'proposal:7:2', MosqueIdentity::territory('Bénin', 'Cotonou')));
        }
        $messages = Mail::mailer('array')->getSymfonyTransport()->messages();
        $this->assertCount(3, $messages);
        foreach ($messages as $index => $sent) {
            $mail = $sent->getOriginalMessage();
            $this->assertCount(1, $mail->getTo());
            $this->assertSame($index === 0 ? $mod->email : $admin->email, $mail->getTo()[0]->getAddress());
            $this->assertSame([], $mail->getCc());
            $this->assertSame([], $mail->getBcc());
        }
    }

    public function test_each_decision_is_sent_once_in_html_and_text(): void
    {
        $user = User::factory()->create();
        $item = new MosqueContribution(['name' => 'Mosquée du marché']);
        $item->id = 1;
        $labels = ['nécessite une correction', 'a été publiée', 'n’a pas été publiée', 'a été archivée', 'a été résolu', 'a été classé sans suite'];
        foreach (['needs_correction', 'published', 'rejected', 'archived'] as $index => $status) {
            $item->revision = $index + 1;
            $item->status = $status;
            $user->notify(new ContributionStatusChanged($item));
            $user->notify(new ContributionStatusChanged($item));
        }
        foreach (['resolved', 'dismissed'] as $id => $status) {
            $user->notify(new ReportReviewed($id + 1, $status));
            $user->notify(new ReportReviewed($id + 1, $status));
        }
        $messages = Mail::mailer('array')->getSymfonyTransport()->messages();
        $this->assertCount(6, $messages);
        foreach ($messages as $index => $sent) {
            $mail = $sent->getOriginalMessage();
            foreach ([$mail->getTextBody(), $mail->getHtmlBody()] as $body) {
                $this->assertStringContainsString($labels[$index], $body);
            }
        }
    }

    public function test_only_current_recovery_code_is_sent_once_and_never_in_subject(): void
    {
        $user = User::factory()->create();
        $obsolete = Password::createToken($user);
        $current = Password::createToken($user);
        foreach ([$obsolete, $current, $current] as $token) {
            $user->notify(new RecoveryCode($token));
        }
        $mail = Mail::mailer('array')->getSymfonyTransport()->messages()->sole()->getOriginalMessage();
        $this->assertStringNotContainsString($current, $mail->getSubject());
        foreach ([$mail->getTextBody(), $mail->getHtmlBody()] as $body) {
            $this->assertStringNotContainsString($obsolete, $body);
            $this->assertSame(1, substr_count($body, $current));
        }
    }
}
