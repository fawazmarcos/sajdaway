<?php

namespace Database\Seeders;

use App\Models\Mosque;
use Illuminate\Database\Seeder;

class MosqueSeeder extends Seeder
{
    public function run(): void
    {
        if (! app()->environment(['local', 'testing'])) {
            return;
        }

        foreach ([
            ['name' => 'Mosquée de démonstration - Cotonou Centre', 'description' => 'Donnée de démonstration du pilote SajdaWay à Cotonou.', 'address' => 'Cotonou Centre', 'city' => 'Cotonou', 'country' => 'Bénin', 'latitude' => 6.3703, 'longitude' => 2.3912, 'publication_status' => 'published', 'last_verified_at' => now()],
            ['name' => 'Mosquée de démonstration - Zongo', 'description' => 'Donnée de démonstration du pilote SajdaWay à Cotonou.', 'address' => 'Quartier Zongo, Cotonou', 'city' => 'Cotonou', 'country' => 'Bénin', 'latitude' => 6.3817, 'longitude' => 2.4186, 'publication_status' => 'published', 'last_verified_at' => now()],
            ['name' => 'Mosquée de démonstration - Akpakpa', 'description' => 'Donnée de démonstration du pilote SajdaWay à Cotonou.', 'address' => 'Akpakpa, Cotonou', 'city' => 'Cotonou', 'country' => 'Bénin', 'latitude' => 6.3608, 'longitude' => 2.4541, 'publication_status' => 'published', 'last_verified_at' => now()],
        ] as $demo) {
            if (Mosque::query()->where('name', $demo['name'])->where('city', $demo['city'])->where('country', $demo['country'])->exists()) {
                continue;
            }
            $place = new Mosque($demo);
            $place->source_key = hash('sha256', 'demo:'.$demo['name']);
            $place->save();
        }
    }
}
