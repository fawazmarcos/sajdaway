<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('mosques', function (Blueprint $table): void {
            $table->id();
            $table->string('name');
            $table->text('description')->nullable();
            $table->string('address')->nullable();
            $table->string('city')->default('Cotonou');
            $table->string('country')->default('Bénin');
            $table->decimal('latitude', 10, 7);
            $table->decimal('longitude', 10, 7);
            $table->string('publication_status')->default('published')->index();
            $table->timestamp('last_verified_at')->nullable()->index();
            $table->timestamps();

            $table->index(['city', 'country']);
            $table->unique(['name', 'city', 'country']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('mosques');
    }
};
