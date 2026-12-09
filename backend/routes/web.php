<?php

use App\Http\Controllers\ModerationDashboardController;
use App\Http\Controllers\ModerationSessionController;
use App\Http\Middleware\SecureModeration;
use Illuminate\Support\Facades\Route;

Route::view('/', 'welcome');

Route::middleware(SecureModeration::class)->prefix('moderation')->group(function (): void {
    Route::get('/connexion', [ModerationSessionController::class, 'create'])->name('login');
    Route::post('/connexion', [ModerationSessionController::class, 'store'])
        ->middleware('throttle:login')->name('moderation.store');

    Route::middleware(['auth:web', 'auth.session', 'can:moderate'])->group(function (): void {
        Route::get('/', ModerationDashboardController::class)->name('moderation.home');
        Route::post('/deconnexion', [ModerationSessionController::class, 'destroy'])->name('moderation.logout');
    });
});
