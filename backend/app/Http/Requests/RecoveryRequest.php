<?php

namespace App\Http\Requests;

use App\Models\User;
use Illuminate\Foundation\Http\FormRequest;

class RecoveryRequest extends FormRequest
{
    public function authorize(): bool
    {
        return true;
    }

    protected function prepareForValidation(): void
    {
        if (is_string($this->email)) {
            $this->merge(['email' => mb_strtolower(trim($this->email))]);
        }
    }

    /** @return array<string,string> */
    public function credentials(): array
    {
        $credentials = $this->validated();
        // Older accounts can retain mixed-case addresses, as on login.
        $email = $credentials['email'];
        $credentials['email'] = User::where('email', $email)->value('email')
            ?? User::whereRaw('lower(email) = ?', [$email])->value('email')
            ?? $email;

        return $credentials;
    }

    public function rules(): array
    {
        return ['email' => ['required', 'email:rfc', 'max:255']];
    }

    public function messages(): array
    {
        return ['email.*' => 'Indiquez une adresse e-mail valide.'];
    }
}
