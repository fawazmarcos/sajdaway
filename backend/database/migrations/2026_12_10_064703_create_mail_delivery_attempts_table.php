<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('mail_delivery_attempts', function (Blueprint $table) {
            $table->char('fingerprint', 64)->primary();
            $table->uuid('job_uuid')->nullable()->index();
            $table->timestamp('started_at')->index();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('mail_delivery_attempts');
    }
};
