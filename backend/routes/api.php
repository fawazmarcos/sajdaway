<?php

use App\Http\Controllers\Api\V1\AuthController;
use App\Http\Controllers\Api\V1\ContributionController;
use App\Http\Controllers\Api\V1\MosqueController;
use App\Http\Controllers\Api\V1\ReportController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function (): void {
    Route::post('/auth/register', [AuthController::class, 'register'])->middleware('throttle:registration');
    Route::post('/auth/login', [AuthController::class, 'login'])->middleware('throttle:login');
    Route::middleware('throttle:60,1')->group(function (): void {
        Route::get('/mosques', [MosqueController::class, 'index']);
        Route::get('/mosques/{mosque}', [MosqueController::class, 'show']);
    });

    Route::middleware('auth:sanctum')->group(function (): void {
        Route::get('/auth/session', [AuthController::class, 'current']);
        Route::post('/auth/logout', [AuthController::class, 'logout']);
        Route::post('/contributions', [ContributionController::class, 'store']);
        Route::get('/contributions/mine', [ContributionController::class, 'mine']);
        Route::post('/mosques/{mosque}/reports', [ReportController::class, 'store'])->middleware('throttle:10,1');

        Route::middleware('can:moderate')->prefix('moderation')->group(function (): void {
            Route::get('/contributions', [ContributionController::class, 'pending']);
            Route::get('/reports', [ReportController::class, 'pending']);
            Route::patch('/mosques/{mosque}/withdraw', [ContributionController::class, 'withdraw']);
            Route::patch('/reports/{report}', [ReportController::class, 'review']);
            Route::patch('/contributions/{contribution}', [ContributionController::class, 'review']);
        });
    });
});
