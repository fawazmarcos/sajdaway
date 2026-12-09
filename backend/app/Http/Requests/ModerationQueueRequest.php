<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class ModerationQueueRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->can('moderate') ?? false;
    }

    public function rules(): array
    {
        return ['page' => ['sometimes', 'integer', 'between:1,1000000']];
    }

    public function messages(): array
    {
        return ['page.*' => 'Choisissez une page valide de la file de modération.'];
    }
}
