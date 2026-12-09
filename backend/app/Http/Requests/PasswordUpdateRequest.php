<?php

namespace App\Http\Requests;

use Illuminate\Validation\Rules\Password;

class PasswordUpdateRequest extends RecoveryRequest
{
    public function authorize(): bool
    {
        return $this->routeIs('mobile.reset') || $this->user() !== null;
    }

    public function rules(): array
    {
        $proof = $this->routeIs('mobile.reset') ? parent::rules() + ['token' => ['required', 'string', 'size:64']] : ['current_password' => ['required', 'string']];

        return $proof + ['password' => ['required', 'string', 'confirmed', Password::defaults(), 'max:72', function (string $attribute, mixed $value, \Closure $fail): void {
            if (is_string($value) && strlen($value) > 72) {
                $fail('Utilisez 72 octets maximum.');
            }
        }]];
    }

    public function messages(): array
    {
        return parent::messages() + [
            'current_password.*' => 'Indiquez le mot de passe actuel.',
            'token.*' => 'Code invalide ou expiré.',
            'password.confirmed' => 'Les mots de passe ne correspondent pas.',
            'password.*' => 'Utilisez au moins 8 caractères et au plus 72 octets.',
        ];
    }
}
