<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class FilterProposalsRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->can('moderate') ?? false;
    }

    public function rules(): array
    {
        return [
            'q' => ['nullable', 'string', 'max:100'],
            'filter' => ['nullable', 'string', 'in:corrected,photos,initial'],
            'page' => ['sometimes', 'integer', 'between:1,1000000'],
        ];
    }

    public function messages(): array
    {
        return [
            'q.*' => 'La recherche accepte jusqu’à 100 caractères.',
            'filter.*' => 'Choisissez un filtre proposé.',
            'page.*' => 'La page demandée est invalide.',
        ];
    }

    protected function getRedirectUrl(): string
    {
        return route('proposals.index');
    }
}
