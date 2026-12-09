<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class ListMyReportsRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    public function rules(): array
    {
        return ['before_id' => ['sometimes', 'required', 'integer', 'min:1']];
    }

    public function messages(): array
    {
        return ['before_id.*' => 'Actualisez vos signalements pour reprendre la lecture.'];
    }
}
