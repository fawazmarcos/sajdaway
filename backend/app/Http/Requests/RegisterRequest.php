<?php

namespace App\Http\Requests;

use App\Models\User;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rules\Password;
use Illuminate\Validation\Validator;

class RegisterRequest extends FormRequest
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
            'name.required' => 'Indiquez votre nom.',
            'password.confirmed' => 'Les mots de passe ne correspondent pas.',
        ];
    }

    public function after(): array
    {
        return [function (Validator $validator): void {
            if (! $validator->errors()->has('email') && User::whereRaw('lower(email) = ?', [$this->input('email')])->exists()) {
                $validator->errors()->add('email', 'Inscription impossible avec ces informations.');
            }
        }];
    }

    public function rules(): array
    {
        return [
            'name' => ['required', 'string', 'max:100'],
            'email' => ['required', 'email:rfc', 'max:255'],
            'password' => ['required', 'confirmed', Password::defaults()],
            'pseudonym' => ['nullable', 'required_if:contributor_visibility,pseudonym', 'string', 'min:2', 'max:40', 'regex:/^[\pL\pM\pN ._-]+$/u'],
            'contributor_visibility' => ['sometimes', 'required', 'in:anonymous,pseudonym,public'],
        ];
    }
}
