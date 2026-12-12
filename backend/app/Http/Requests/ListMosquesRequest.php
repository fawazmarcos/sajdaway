<?php

namespace App\Http\Requests;

use App\Models\PrayerObservation;
use Illuminate\Foundation\Http\FormRequest;

class ListMosquesRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $area = $this->routeIs('mosques.area');
        $edge = $area ? 'required' : 'prohibited';
        $presence = $area ? 'prohibited' : ($this->isMethod('post') ? 'required' : 'nullable');

        return [
            ...array_fill_keys(array_keys(PrayerObservation::LABELS), ['sometimes', 'in:1']),
            'latitude' => [$presence, 'numeric', 'between:-90,90', 'required_with:longitude,radius_km'],
            'longitude' => [$presence, 'numeric', 'between:-180,180', 'required_with:latitude,radius_km'],
            'north' => [$edge, 'numeric', 'between:-90,90', 'gt:south'],
            'south' => [$edge, 'numeric', 'between:-90,90'],
            'west' => [$edge, 'numeric', 'between:-180,180', 'different:east'],
            'east' => [$edge, 'numeric', 'between:-180,180'],
            'per_page' => ['sometimes', 'integer', 'between:1,50'],
            'cursor' => ['sometimes', 'string', 'max:4096'],
            'country' => ['nullable', 'string', 'max:100'],
            'radius_km' => [$area ? 'prohibited' : 'nullable', 'numeric', 'min:0.1', 'max:50'],
            'search' => ['nullable', 'string', 'max:120'],
            'city' => ['nullable', 'string', 'max:100'],
        ];
    }

    public function messages(): array
    {
        return [
            'north.*' => 'Vérifiez la limite nord de la carte.',
            'south.*' => 'Vérifiez la limite sud de la carte.',
            'east.*' => 'Vérifiez la limite est de la carte.',
            'west.*' => 'Vérifiez la limite ouest de la carte.',
            'per_page.*' => 'Choisissez entre 1 et 50 résultats.',
            'cursor.*' => 'Recommencez la recherche.',
            'latitude.required' => 'Indiquez votre latitude.',
            'longitude.required' => 'Indiquez votre longitude.',
            'latitude.between' => 'La latitude doit être comprise entre -90 et 90.',
            'longitude.between' => 'La longitude doit être comprise entre -180 et 180.',
            'radius_km.min' => 'Le rayon minimal est de 100 mètres.',
            'latitude.required_with' => 'La latitude et la longitude doivent être fournies ensemble.',
            'longitude.required_with' => 'La latitude et la longitude doivent être fournies ensemble.',
            'radius_km.max' => 'Le rayon de recherche ne peut pas dépasser 50 kilomètres.',
        ];
    }
}
