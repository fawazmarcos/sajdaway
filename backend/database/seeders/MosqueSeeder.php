<?php

namespace Database\Seeders;

use App\Models\Mosque;
use Illuminate\Database\Seeder;

class MosqueSeeder extends Seeder
{
    public function run(): void
    {
        Mosque::query()->upsert([
            ['name' => 'Mosquée de démonstration - Cotonou Centre', 'description' => 'Donnée de démonstration du pilote SajdaWay à Cotonou.', 'address' => 'Cotonou Centre', 'city' => 'Cotonou', 'country' => 'Bénin', 'latitude' => 6.3703, 'longitude' => 2.3912, 'publication_status' => 'published', 'last_verified_at' => now()],
            ['name' => 'Mosquée de démonstration - Zongo', 'description' => 'Donnée de démonstration du pilote SajdaWay à Cotonou.', 'address' => 'Quartier Zongo, Cotonou', 'city' => 'Cotonou', 'country' => 'Bénin', 'latitude' => 6.3817, 'longitude' => 2.4186, 'publication_status' => 'published', 'last_verified_at' => now()],
            ['name' => 'Mosquée de démonstration - Akpakpa', 'description' => 'Donnée de démonstration du pilote SajdaWay à Cotonou.', 'address' => 'Akpakpa, Cotonou', 'city' => 'Cotonou', 'country' => 'Bénin', 'latitude' => 6.3608, 'longitude' => 2.4541, 'publication_status' => 'published', 'last_verified_at' => now()],
        ], ['name', 'city', 'country'], ['description', 'address', 'latitude', 'longitude', 'last_verified_at']);
    }
}
