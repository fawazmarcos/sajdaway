<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class StoreReportRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    public function rules(): array
    {
        $reasons = ['duplicate', 'incorrect_information', 'inappropriate_content', 'other'];
        if ($this->input('photo_id') === null) {
            $reasons[] = 'closed';
            $reasons[] = 'wrong_location';
        }

        return [
            'photo_id' => ['nullable', 'integer:strict', 'min:1'],
            'reason' => ['required', 'string', Rule::in($reasons)],
            'details' => ['nullable', 'string', 'max:2000'],
        ];
    }

    public function messages(): array
    {
        return [
            'reason.required' => 'Choisissez un motif.',
            'reason.in' => 'Choisissez un motif proposé.',
            'reason.string' => 'Le motif est invalide.',
            'photo_id.*' => 'Sélectionnez une photo publiée.',
            'details.string' => 'Saisissez vos précisions sous forme de texte.',
            'details.max' => 'Limitez vos précisions à 2 000 caractères.',
        ];
    }
}
