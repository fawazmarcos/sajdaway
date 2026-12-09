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
            'moderator_note' => ['required', 'string', 'max:2000'],
        ];
    }

    public function messages(): array
    {
        return [
            'status.in' => 'Choisissez une décision valide.',
            'moderator_note.required' => 'Justifiez la décision.',
            'moderator_note.max' => 'La justification doit contenir au plus 2 000 caractères.',
        ];
    }
}
