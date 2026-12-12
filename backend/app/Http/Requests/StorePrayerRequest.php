<?php

namespace App\Http\Requests;

use App\Models\PrayerObservation;
use Illuminate\Foundation\Http\FormRequest;

class StorePrayerRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    public function rules(): array
    {
        return PrayerObservation::rules(true);
    }

    public function messages(): array
    {
        return ['prayer.*' => 'Proposez au moins un renseignement valide.', 'prayer.*.in' => 'Choisissez Oui ou Non.', 'prayer.women_entrance.*' => 'Précisez l’entrée en 200 caractères maximum pour un espace femmes présent.'];
    }
}
