<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class ListMosquesRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    public function rules(): array
    {
        $presence = $this->isMethod('post') ? 'required' : 'nullable';

        return [
            'latitude' => [$presence, 'numeric', 'between:-90,90', 'required_with:longitude,radius_km'],
            'longitude' => [$presence, 'numeric', 'between:-180,180', 'required_with:latitude,radius_km'],
            'radius_km' => ['nullable', 'numeric', 'min:0.1', 'max:50'],
            'search' => ['nullable', 'string', 'max:120'],
            'city' => ['nullable', 'string', 'max:100'],
        ];
    }

    public function messages(): array
    {
        return [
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
