<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\ContributionController;
use App\Http\Controllers\Api\V1\MosqueController;
use App\Http\Controllers\Api\V1\PasswordController;
use App\Http\Controllers\Api\V1\ReportController;
use App\Http\Controllers\Api\V1\WalkingRouteController;
use App\Http\Controllers\PrayerObservationController;
use Illuminate\Support\Facades\Route;

// Reject invalid and oversized identifiers before implicit binding on both SQL engines.
$identifiers = array_fill_keys(['mosque', 'photo', 'report', 'contribution', 'id'], '[1-9][0-9]{0,17}');
Route::prefix('v1')->where($identifiers)->group(function (): void {
    Route::post('/auth/forgot-password', [PasswordController::class, 'forgot'])->middleware('throttle:5,1,forgot');
    Route::post('/auth/reset-password', [PasswordController::class, 'reset'])->middleware('throttle:5,1,reset')->name('mobile.reset');
    Route::post('/auth/register', [AuthController::class, 'register'])->middleware('throttle:registration');
    Route::post('/auth/login', [AuthController::class, 'login'])->middleware('throttle:login');
    Route::middleware('throttle:60,1')->group(function (): void {
        Route::post('/mosques/{mosque}/walking-route', WalkingRouteController::class)->middleware('throttle:10,1,walking');
        Route::get('/mosques/cities', [MosqueController::class, 'cities']);
        Route::post('/mosques/area', [MosqueController::class, 'index'])->name('mosques.area');
        Route::post('/mosques/nearby', [MosqueController::class, 'index']);
        Route::get('/mosques', [MosqueController::class, 'index']);
        Route::get('/mosques/{mosque}', [MosqueController::class, 'show'])->name('mosques.show');
        Route::get('/mosques/{mosque}/photos/{photo}', [MosqueController::class, 'photo']);
    });

    Route::middleware('auth:sanctum')->group(function (): void {
        Route::post('/mosques/{mosque}/prayer', [PrayerObservationController::class, 'store'])->middleware('throttle:10,1,prayer');
        Route::get('/auth/profile', [AuthController::class, 'profile']);
        Route::patch('/auth/profile', [AuthController::class, 'updateProfile'])->middleware('throttle:20,1,profile');
        Route::put('/auth/password', [PasswordController::class, 'change'])->middleware('throttle:5,1,change');
        Route::get('/auth/session', [AuthController::class, 'current']);
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::post('/contributions', [ContributionController::class, 'store']);
        Route::post('/contributions/{id}/correct', [ContributionController::class, 'correct'])->middleware('throttle:10,1,correction');
        Route::get('/contributions/{id}/photos/{photo}', [ContributionController::class, 'photo'])->whereNumber(['id', 'photo']);
        Route::get('/contributions/mine', [ContributionController::class, 'mine']);
        Route::get('/reports/mine', [ReportController::class, 'mine'])->middleware('throttle:60,1,my-reports');
        Route::post('/mosques/{mosque}/reports', [ReportController::class, 'store'])->middleware('throttle:10,1,reports');

        Route::middleware('can:moderate')->prefix('moderation')->group(function (): void {
            Route::get('/contributions', [ContributionController::class, 'pending']);
            Route::get('/contributions/{contribution}/matches', [ContributionController::class, 'matches'])->middleware('throttle:60,1,matches');
            Route::get('/reports', [ReportController::class, 'pending']);
            Route::patch('/mosques/{mosque}/withdraw', [ContributionController::class, 'withdraw']);
            Route::patch('/reports/{report}', [ReportController::class, 'review']);
            Route::patch('/contributions/{contribution}', [ContributionController::class, 'review']);
        });
    });
});
