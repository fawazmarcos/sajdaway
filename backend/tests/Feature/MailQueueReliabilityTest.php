<?php

namespace Tests\Feature;

use App\Models\MosqueIdentity;
use App\Models\User;
use App\Notifications\GuardMailDelivery;
use App\Notifications\NewModerationItem;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Notifications\SendQueuedNotifications;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Mail;
use Symfony\Component\Mailer\Exception\TransportException;
use Symfony\Component\Mailer\Exception\UnexpectedResponseException;
use Tests\TestCase;

final class MailQueueReliabilityTest extends TestCase
{
    use RefreshDatabase;

    public function test_operator_can_only_reconcile_stale_attempts_and_confirmed_acceptance_blocks_replay(): void
    {
        $moderator = User::factory()->create(['role' => 'moderator']);
        $key = hash('sha256', NewModerationItem::class.'|event|'.$moderator->id);
        DB::table('mail_delivery_attempts')->insert(['fingerprint' => $key, 'started_at' => now()]);
        $this->artisan("mail:resolve $key rejected")->assertFailed();
        $this->travel(3)->minutes();
        $this->artisan('mail:status')->assertFailed();
        $this->artisan("mail:resolve $key accepted")->assertSuccessful();
        $moderator->notify(new NewModerationItem('Dossier', 'event', MosqueIdentity::territory('Bénin', 'Cotonou')));
        $this->assertCount(0, Mail::mailer('array')->getSymfonyTransport()->messages());
        $this->artisan('mail:status')->assertSuccessful();
        $this->artisan("mail:resolve $key accepted")->assertFailed();
    }

    public function test_confirmed_rejection_allows_one_retry_and_message_id_identifies_it(): void
    {
        $mod = User::factory()->create(['role' => 'moderator']);
        $key = hash('sha256', NewModerationItem::class.'|event|'.$mod->id);
        DB::table('mail_delivery_attempts')->insert(['fingerprint' => $key, 'started_at' => now()->subMinutes(3)]);
        $this->artisan("mail:resolve $key rejected")->assertSuccessful();
        foreach ([1, 2] as $_) {
            $mod->notify(new NewModerationItem('Dossier', 'event', MosqueIdentity::territory('Bénin', 'Cotonou')));
        }
        $mail = Mail::mailer('array')->getSymfonyTransport()->messages()->sole()->getOriginalMessage();
        $this->assertSame($key.'@notifications.sajdaway.invalid', $mail->getHeaders()->get('Message-ID')->getId());
        $this->assertTrue(Cache::has('sajdaway:mail:'.$key));
    }

    public function test_monitor_signals_overdue_mail_but_excludes_other_jobs(): void
    {
        config(['queue.default' => 'database']);
        User::factory()->create(['role' => 'admin'])->notify(new NewModerationItem('Alerte', 'alert', MosqueIdentity::territory('Bénin', 'Cotonou')));
        $this->artisan('mail:status')->assertSuccessful();
        $this->travel(11)->minutes();
        $this->artisan('mail:status')->assertFailed();
        DB::table('jobs')->update(['payload' => json_encode(['displayName' => 'Other'])]);
        $this->artisan('mail:status')->assertSuccessful();
    }

    public function test_transport_refusals_and_uncertain_disconnects_are_handled_differently(): void
    {
        $key = str_repeat('a', 64);
        $guard = new GuardMailDelivery('sajdaway:mail:'.$key);
        $user = User::factory()->create();
        foreach ([451, 550, 0] as $code) {
            $job = (new SendQueuedNotifications($user, new NewModerationItem('Alerte', 'test', MosqueIdentity::territory('Bénin', 'Cotonou'))))->withFakeQueueInteractions();
            $error = $code ? new UnexpectedResponseException('SMTP private recipient', $code) : new TransportException('Lost connection');
            try {
                $guard->handle($job, static fn () => throw $error);
                $this->assertNotSame(451, $code);
                $job->assertFailed();
            } catch (\RuntimeException $failure) {
                $this->assertSame(451, $code);
                $this->assertStringNotContainsString('private recipient', $failure->getMessage());
                $job->assertNotFailed();
            }
            $this->assertDatabaseCount('mail_delivery_attempts', $code === 0 ? 1 : 0);
        }
    }
}
