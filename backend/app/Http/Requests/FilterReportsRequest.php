<?php

namespace App\Http\Requests;

use App\Models\MosqueReport;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class FilterReportsRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->can('moderate') ?? false;
    }

    public function rules(): array
    {
        return [
            'q' => ['nullable', 'string', 'max:100'],
            'target' => ['nullable', 'string', 'in:mosque,photo'],
            'reason' => ['nullable', 'string', Rule::in(array_keys(MosqueReport::REASONS))],
            'page' => ['sometimes', 'integer', 'between:1,1000000'],
        ];
    }

    public function messages(): array
    {
        return [
            'q.*' => 'La recherche accepte jusqu’à 100 caractères.',
            'target.*' => 'Choisissez une cible proposée.',
            'reason.*' => 'Choisissez un motif proposé.',
            'page.*' => 'La page demandée est invalide.',
        ];
    }

    protected function getRedirectUrl(): string
    {
        return route('reports.index');
    }
}
