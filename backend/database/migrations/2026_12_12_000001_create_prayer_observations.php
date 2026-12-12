<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('mosque_contributions', function (Blueprint $table) {
            $table->json('prayer')->nullable();
        });
        Schema::create('prayer_observations', function (Blueprint $table) {
            $table->id();
            $table->foreignId('mosque_id')->constrained()->cascadeOnDelete();
            $table->foreignId('user_id')->constrained()->restrictOnDelete();
            $table->enum('feature', ['jumuah', 'women_space', 'ablutions']);
            $table->boolean('available');
            $table->string('entrance')->nullable();
            $table->enum('status', ['pending', 'verified', 'rejected', 'superseded'])->default('pending');
            $table->unsignedBigInteger('previous_id')->nullable();
            $table->foreignId('reviewed_by')->nullable()->constrained('users')->restrictOnDelete();
            $table->timestamp('reviewed_at')->nullable();
            $table->timestamps();
            $table->index(['mosque_id', 'feature', 'status', 'available']);
        });
        DB::statement("CREATE UNIQUE INDEX prayer_current ON prayer_observations(mosque_id, feature) WHERE status = 'verified'");
        DB::statement("CREATE UNIQUE INDEX prayer_pending ON prayer_observations(mosque_id, user_id, feature) WHERE status = 'pending'");
    }

    public function down(): void
    {
        Schema::dropIfExists('prayer_observations');
        Schema::table('mosque_contributions', fn (Blueprint $table) => $table->dropColumn('prayer'));
    }
};
