<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class ReviewContributionRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->isModerator() ?? false;
    }

    public function messages(): array
    {
        return [
            'status.*' => 'Choisissez une décision valide.',
            'revision.*' => 'Actualisez la proposition avant de la traiter.',
            'distinct_from.*.*' => 'Indiquez chaque fiche distincte une seule fois.',
            'distinct_from.array' => 'Envoyez la liste des fiches vérifiées.',
            'distinct_from.list' => 'Envoyez une liste ordonnée.',
            'distinct_from.prohibited_unless' => 'La confirmation concerne uniquement la publication.',
            'moderator_note.required_if' => 'Précisez le motif de la décision.',
            'moderator_note.max' => 'Le motif ne peut pas dépasser 2 000 caractères.',
        ];
    }

    public function rules(): array
    {
        return [
            'status' => ['required', 'in:published,needs_correction,rejected,archived'],
            'distinct_from' => ['prohibited_unless:status,published', 'array', 'list'],
            'distinct_from.*' => ['integer', 'min:1', 'distinct'],
            'revision' => ['sometimes', 'integer', 'min:1'],
            'moderator_note' => ['required_if:status,needs_correction,rejected', 'nullable', 'string', 'max:2000'],
        ];
    }
}
