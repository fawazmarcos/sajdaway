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
        return ['moderator_note.required_if' => 'Précisez le motif de la décision.'];
    }

    public function rules(): array
    {
        return [
            'status' => ['required', 'in:published,needs_correction,rejected,archived'],
            'revision' => ['sometimes', 'integer', 'min:1'],
            'moderator_note' => ['required_if:status,needs_correction,rejected', 'nullable', 'string', 'max:2000'],
        ];
    }
}
