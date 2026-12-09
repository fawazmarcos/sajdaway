<?php

use App\Http\Controllers\Api\V1\MosqueController;
use Illuminate\Support\Facades\Route;

Route::prefix('v1')->group(function (): void {
    Route::get('/mosques', [MosqueController::class, 'index']);
    Route::get('/mosques/{mosque}', [MosqueController::class, 'show']);
});
