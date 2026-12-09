<?php

namespace App\Http\Requests;

use App\Models\ModerationJournal;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class FilterJournalRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->can('moderate') ?? false;
    }

    public function rules(): array
    {
        return [
            'actor' => ['nullable', 'integer', 'min:1'],
            'number' => ['nullable', 'integer', 'min:1'],
            'action' => ['nullable', 'string', Rule::in(array_keys(ModerationJournal::ACTIONS))],
            'from' => ['nullable', 'date_format:Y-m-d'],
            'until' => ['nullable', 'date_format:Y-m-d', Rule::when($this->filled('from'), 'after_or_equal:from')],
            'page' => ['sometimes', 'integer', 'between:1,1000000'],
        ];
    }

    public function messages(): array
    {
        return [
            'actor.*' => 'Choisissez un modérateur.',
            'number.*' => 'Indiquez un numéro de dossier positif.',
            'action.*' => 'Choisissez une action proposée.',
            'from.*' => 'La date de début est invalide.',
            'until.after_or_equal' => 'La fin de période doit suivre ou égaler le début.',
            'until.*' => 'La date de fin est invalide.',
            'page.*' => 'Cette page est invalide.',
        ];
    }

    protected function getRedirectUrl(): string
    {
        return route('journal.index');
    }
}
