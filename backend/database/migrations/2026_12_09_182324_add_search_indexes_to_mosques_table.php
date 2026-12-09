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
        Schema::table('mosques', function (Blueprint $table) {
            $table->index(['publication_status', 'latitude', 'longitude'], 'mosques_area');
            $table->index(['publication_status', 'city', 'country', 'name', 'id'], 'mosques_directory');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('mosques', function (Blueprint $table) {
            $table->dropIndex('mosques_area');
            $table->dropIndex('mosques_directory');
        });
    }
};
