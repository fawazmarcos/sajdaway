<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('mosques', function (Blueprint $table): void {
            $table->foreignId('mosque_contribution_id')->nullable()->unique()->constrained()->restrictOnDelete();
            $table->foreignId('withdrawn_by')->nullable()->constrained('users')->restrictOnDelete();
            $table->timestamp('withdrawn_at')->nullable();
            $table->text('withdrawal_reason')->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('mosques', function (Blueprint $table): void {
            $table->dropForeign(['mosque_contribution_id']);
            $table->dropForeign(['withdrawn_by']);
            $table->dropUnique(['mosque_contribution_id']);
            $table->dropColumn(['mosque_contribution_id', 'withdrawn_by', 'withdrawn_at', 'withdrawal_reason']);
        });
    }
};
