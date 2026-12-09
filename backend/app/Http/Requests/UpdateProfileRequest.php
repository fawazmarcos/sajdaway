<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class UpdateProfileRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:100'],
            'pseudonym' => ['nullable', 'required_if:contributor_visibility,pseudonym', 'string', 'min:2', 'max:40', 'regex:/^[\pL\pM\pN ._-]+$/u'],
            'contributor_visibility' => ['required', 'in:anonymous,pseudonym,public'],
            'role' => ['prohibited'], 'email' => ['prohibited'],
        ];
    }

    public function messages(): array
    {
        return [
            'name.required' => 'Indiquez votre nom.',
            'name.max' => 'Votre nom ne peut dépasser 100 caractères.',
            'pseudonym.*' => 'Choisissez un pseudonyme de 2 à 40 caractères sans adresse e-mail.',
            'contributor_visibility.*' => 'Choisissez une visibilité valide.',
        ];
    }
}
