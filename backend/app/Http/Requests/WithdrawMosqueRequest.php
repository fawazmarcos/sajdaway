<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class WithdrawMosqueRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->isModerator() ?? false;
    }

    public function rules(): array
    {
        return ['reason' => ['required', 'string', 'max:2000']];
    }

    public function messages(): array
    {
        return ['reason.required' => 'Justifiez le retrait de la fiche.', 'reason.string' => 'Le motif doit être un texte.', 'reason.max' => 'Le motif est limité à 2 000 caractères.'];
    }
}
