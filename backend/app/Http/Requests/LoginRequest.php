<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class LoginRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        if (is_string($this->input('email'))) {
            $this->merge(['email' => mb_strtolower(trim($this->input('email')))]);
        }
    }

    public function messages(): array
    {
        return [
            'email.required' => 'Indiquez une adresse e-mail.',
            'email.email' => 'Adresse e-mail invalide.',
            'password.required' => 'Indiquez votre mot de passe.',
        ];
    }

    public function rules(): array
    {
        return [
            'email' => ['required', 'email:rfc', 'max:255'],
            'password' => ['required', 'string'],
            'verification_code' => ['sometimes', 'string', 'regex:/^[0-9]{6}$/D'],
            'resend' => ['sometimes', 'boolean', 'prohibits:verification_code'],
        ];
    }
}
