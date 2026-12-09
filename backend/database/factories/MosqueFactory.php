<?php

namespace Database\Factories;

use App\Models\Mosque;
use Illuminate\Database\Eloquent\Factories\Factory;

class MosqueFactory extends Factory
{
    protected $model = Mosque::class;

    public function definition(): array
    {
        return [
            'name' => fake()->unique()->company().' Mosque', 'description' => fake()->sentence(),
            'address' => fake()->address(), 'city' => 'Cotonou', 'country' => 'Bénin',
            'latitude' => fake()->randomFloat(7, 6.2, 6.5), 'longitude' => fake()->randomFloat(7, 2.2, 2.6),
            'publication_status' => 'published', 'last_verified_at' => now(),
        ];
    }
}
