<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('mosque_reports', function (Blueprint $table) {
            $table->text('reporter_reply')->nullable();
            $table->index(['user_id', 'id']);
        });
    }

    public function down(): void
    {
        Schema::table('mosque_reports', function (Blueprint $table) {
            $table->dropIndex(['user_id', 'id']);
            $table->dropColumn('reporter_reply');
        });
    }
};
