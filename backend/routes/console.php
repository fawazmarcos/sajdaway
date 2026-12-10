<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Facades\Schedule;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

Schedule::command('sanctum:prune-expired --hours=24')->daily();

if (config('queue.default') === 'database' && config('queue.failed.driver') === 'database-uuids') {
    Schedule::command('mail:status')->everyFiveMinutes()->withoutOverlapping(4)
        ->onFailure(static fn () => Log::warning('mail.queue.needs_attention'));
}
