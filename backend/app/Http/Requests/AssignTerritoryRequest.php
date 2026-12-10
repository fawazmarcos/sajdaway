<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class AssignTerritoryRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->can('manage-access') ?? false;
    }

    public function rules(): array
    {
        return [
            'territory' => ['present', 'nullable', 'string', 'size:64', 'exists:territories,key'],
            'previous' => ['present', 'nullable', 'string', 'size:64'],
            'reason' => ['required', 'string', 'max:500'],
        ];
    }

    public function messages(): array
    {
        return [
            'territory.*' => 'Sélectionnez un territoire disponible ou retirez l’affectation.',
            'previous.*' => 'Rechargez le compte pour vérifier son territoire.',
            'reason.*' => 'Indiquez le motif du changement (500 caractères maximum).',
        ];
    }
}
