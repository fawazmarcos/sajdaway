<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class WalkingRouteRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        return [
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
        ];
    }

    public function messages(): array
    {
        return ['*.required' => 'Indiquez le point de départ.', '*.numeric' => 'Coordonnée invalide.', '*.between' => 'Coordonnée hors limites.'];
    }
}
