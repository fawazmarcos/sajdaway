<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class ReviewReportRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->isModerator() ?? false;
    }

    public function rules(): array
    {
        return [
            'status' => ['required', 'in:resolved,dismissed'],
            'reporter_reply' => ['nullable', 'string', 'max:2000'],
            'moderator_note' => ['required', 'string', 'max:2000'],
        ];
    }

    public function messages(): array
    {
        return [
            'reporter_reply.string' => 'Rédigez la réponse sous forme de texte.',
            'reporter_reply.max' => 'La réponse à l’auteur est limitée à 2 000 caractères.',
            'status.in' => 'Choisissez une décision valide.',
            'moderator_note.required' => 'Justifiez la décision.',
            'moderator_note.max' => 'La justification doit contenir au plus 2 000 caractères.',
        ];
    }
}
