<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('mosque_contributions', function (Blueprint $table) {
            $table->unsignedInteger('revision')->default(1);
            $table->index(['user_id', 'id']);
        });
        Schema::create('contribution_corrections', function (Blueprint $table) {
            $table->foreignId('mosque_contribution_id')->constrained()->cascadeOnDelete();
            $table->unsignedInteger('revision');
            $table->foreignId('reviewed_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamp('reviewed_at')->nullable();
            $table->text('moderator_note')->nullable();
            $table->timestamp('resubmitted_at');
            $table->primary(['mosque_contribution_id', 'revision']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('contribution_corrections');
        Schema::table('mosque_contributions', function (Blueprint $table) {
            $table->dropIndex(['user_id', 'id']);
            $table->dropColumn('revision');
        });
    }
};
