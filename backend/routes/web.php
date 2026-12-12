<?php

use App\Http\Controllers\AccessController;
use App\Http\Controllers\ModerationDashboardController;
use App\Http\Controllers\ModerationJournalController;
use App\Http\Controllers\ModerationProposalController;
use App\Http\Controllers\ModerationReportController;
use App\Http\Controllers\ModerationSessionController;
use App\Http\Controllers\PrayerObservationController;
use App\Http\Controllers\TerritoryController;
use App\Http\Middleware\SecureModeration;
use Illuminate\Support\Facades\Route;

Route::view('/', 'welcome');
Route::view('/informations', 'informations')->name('informations');

Route::middleware(SecureModeration::class)->prefix('moderation')->group(function (): void {
    Route::get('/connexion', [ModerationSessionController::class, 'create'])->name('login');
    Route::post('/connexion', [ModerationSessionController::class, 'store'])
        ->middleware('throttle:login')->name('moderation.store');

    Route::middleware(['auth:web', 'auth.session', 'can:moderate'])->group(function (): void {
        Route::get('/renseignements', [PrayerObservationController::class, 'index'])->name('prayer.index');
        Route::post('/renseignements/{id}/{decision}', [PrayerObservationController::class, 'decide'])->whereNumber('id')->whereIn('decision', ['verified', 'rejected'])->middleware('throttle:30,1,prayer-review')->name('prayer.decide');
        Route::get('/', ModerationDashboardController::class)->name('moderation.home');
        Route::middleware('can:manage-access')->prefix('territoires')->name('territories.')->controller(TerritoryController::class)->group(function (): void {
            Route::get('/', 'index')->name('index');
            Route::post('/', 'store')->middleware('throttle:20,1,territories')->name('store');
            Route::patch('/comptes/{account}', 'assign')->where('account', '[1-9][0-9]{0,17}')->middleware('throttle:20,1,assign')->name('assign');
        });
        Route::middleware('can:manage-access')->prefix('acces')->name('access.')->controller(AccessController::class)
            ->where(['account' => '[1-9][0-9]{0,17}'])->group(function (): void {
                Route::get('/', 'index')->name('index');
                Route::get('/{account}', 'show')->name('show');
                Route::patch('/{account}', 'update')->middleware('throttle:20,1,role-changes')->name('update');
            });
        Route::get('/journal', [ModerationJournalController::class, 'index'])->name('journal.index');
        Route::get('/journal/{kind}/{id}', [ModerationJournalController::class, 'show'])
            ->whereIn('kind', ['proposal', 'report', 'mosque'])->where('id', '[1-9][0-9]{0,17}')->name('journal.show');
        Route::prefix('propositions')->name('proposals.')->controller(ModerationProposalController::class)
            ->where(['id' => '[1-9][0-9]{0,17}', 'photo' => '[1-9][0-9]{0,17}'])->group(function (): void {
                Route::get('/', 'index')->name('index');
                Route::get('/{id}', 'show')->name('show');
                Route::get('/{id}/photos/{photo}', 'photo')->middleware('throttle:120,1,private-photo')->name('photo');
                Route::post('/{id}/decision', 'decide')->middleware('throttle:30,1,proposal-decision')->name('decide');
            });
        Route::prefix('signalements')->name('reports.')->controller(ModerationReportController::class)
            ->where(['id' => '[1-9][0-9]{0,17}'])->group(function (): void {
                Route::get('/', 'index')->name('index');
                Route::get('/{id}', 'show')->name('show');
                Route::post('/{id}/decision', 'decide')->middleware('throttle:30,1,report-decision')->name('decide');
            });
        Route::post('/deconnexion', [ModerationSessionController::class, 'destroy'])->name('moderation.logout');
    });
});
