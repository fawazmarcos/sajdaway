<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

final class StoreTerritoryRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->can('manage-access') ?? false;
    }

    public function rules(): array
    {
        return [
            'city' => ['required', 'string', 'max:100', 'regex:/\pL/u'],
            'country' => ['required', 'string', 'max:100', 'regex:/\pL/u'],
        ];
    }

    public function messages(): array
    {
        return [
            'city.*' => 'Indiquez une ville valide (100 caractères maximum).',
            'country.*' => 'Indiquez un pays valide (100 caractères maximum).',
        ];
    }
}
