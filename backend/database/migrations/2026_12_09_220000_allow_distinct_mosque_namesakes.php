<?php

use App\Models\MosqueIdentity;
use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('mosques', function (Blueprint $table) {
            $table->char('name_key', 64)->nullable()->index();
            $table->char('address_key', 64)->nullable()->index();
            $table->char('source_key', 64)->nullable()->unique();
            $table->json('distinct_from')->nullable();
        });
        DB::table('mosques')->chunkById(250, function ($rows) {
            foreach ($rows as $row) {
                DB::table('mosques')->where('id', $row->id)->update([
                    'name_key' => MosqueIdentity::key($row->country, $row->city, $row->name),
                    'address_key' => MosqueIdentity::key($row->country, $row->city, $row->address),
                ]);
            }
        });
        Schema::table('mosques', fn (Blueprint $table) => $table->dropUnique(['name', 'city', 'country']));
    }

    public function down(): void
    {
        if (DB::table('mosques')->select('name', 'city', 'country')->groupBy('name', 'city', 'country')->havingRaw('count(*) > 1')->first()) {
            throw new RuntimeException('Retour impossible sans arbitrage des homonymes. Aucune fiche supprimée.');
        }
        Schema::table('mosques', function (Blueprint $table) {
            $table->unique(['name', 'city', 'country']);
            $table->dropIndex(['name_key']);
            $table->dropIndex(['address_key']);
            $table->dropUnique(['source_key']);
            $table->dropColumn(['name_key', 'address_key', 'source_key', 'distinct_from']);
        });
    }
};
