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
        Schema::table('users', function (Blueprint $table) {
            $table->string('pseudonym', 40)->nullable();
        });
        Schema::table('mosque_contributions', function (Blueprint $table) {
            $table->boolean('signed_by_author')->default(false);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn('pseudonym');
        });
        Schema::table('mosque_contributions', function (Blueprint $table) {
            $table->dropColumn('signed_by_author');
        });
    }
};
