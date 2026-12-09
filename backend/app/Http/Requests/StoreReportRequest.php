<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class StoreReportRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    public function rules(): array
    {
        return [
            'reason' => ['required', 'in:closed,duplicate,wrong_location,incorrect_information,inappropriate_content,other'],
            'details' => ['nullable', 'string', 'max:2000'],
        ];
    }
}
