<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (DB::table('mosque_reports')->select('user_id', 'mosque_id', 'reason')
            ->where('status', 'pending')->whereNotNull('user_id')
            ->groupBy('user_id', 'mosque_id', 'reason')->havingRaw('count(*) > 1')->first()) {
            throw new RuntimeException('Traitez les signalements en double avant de relancer la migration.');
        }
        Schema::table('mosque_reports', function (Blueprint $table) {
            $table->foreignId('photo_id')->nullable()->constrained('mosque_contribution_photos')->restrictOnDelete();
            $table->index('photo_id');
        });
        // NULL targets are distinct in ordinary unique indexes on SQLite and PostgreSQL.
        DB::statement("CREATE UNIQUE INDEX pending_place_reports ON mosque_reports (user_id, mosque_id, reason) WHERE status = 'pending' AND photo_id IS NULL");
        DB::statement("CREATE UNIQUE INDEX pending_photo_reports ON mosque_reports (user_id, photo_id, reason) WHERE status = 'pending' AND photo_id IS NOT NULL");
    }

    public function down(): void
    {
        if (DB::table('mosque_reports')->whereNotNull('photo_id')->exists()) {
            throw new RuntimeException('Retour bloqué pour préserver la cible des signalements photo.');
        }
        Schema::table('mosque_reports', function (Blueprint $table) {
            DB::statement('DROP INDEX pending_place_reports');
            DB::statement('DROP INDEX pending_photo_reports');
            $table->dropIndex(['photo_id']);
            $table->dropForeign(['photo_id']);
            $table->dropColumn('photo_id');
        });
    }
};
