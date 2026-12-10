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
        Schema::create('territories', function (Blueprint $table) {
            $table->char('key', 64)->primary();
            $table->string('city', 100);
            $table->string('country', 100);
        });
        $pilot = MosqueIdentity::territory('Bénin', 'Cotonou');
        DB::table('territories')->insert(['key' => $pilot, 'city' => 'Cotonou', 'country' => 'Bénin']);
        Schema::table('users', function (Blueprint $table) {
            $table->char('territory_key', 64)->nullable()->index();
            $table->foreign('territory_key')->references('key')->on('territories')->restrictOnDelete();
        });
        DB::table('users')->where('role', 'moderator')->update(['territory_key' => $pilot]);
        foreach (['mosques', 'mosque_contributions'] as $name) {
            Schema::table($name, fn (Blueprint $table) => $table->char('territory_key', 64)->nullable()->index());
            DB::table($name)->select('id', 'city', 'country')->chunkById(200, function ($rows) use ($name) {
                foreach ($rows as $row) {
                    DB::table($name)->where('id', $row->id)->update(['territory_key' => MosqueIdentity::territory($row->country, $row->city)]);
                }
            });
        }
        Schema::create('territory_changes', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->restrictOnDelete();
            $table->foreignId('actor_id')->constrained('users')->restrictOnDelete();
            $table->char('previous_key', 64)->nullable();
            $table->char('new_key', 64)->nullable();
            $table->string('reason', 500);
            $table->timestamp('created_at');
            $table->index(['user_id', 'id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('territory_changes');
        Schema::table('users', fn (Blueprint $table) => $table->dropForeign(['territory_key']));
        foreach (['users', 'mosques', 'mosque_contributions'] as $name) {
            Schema::table($name, function (Blueprint $table) {
                $table->dropIndex(['territory_key']);
                $table->dropColumn('territory_key');
            });
        }
        Schema::dropIfExists('territories');
    }
};
