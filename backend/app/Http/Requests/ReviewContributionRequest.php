<?php

namespace App\Http\Requests;

use Illuminate\Foundation\Http\FormRequest;

class ReviewContributionRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()?->isModerator() ?? false;
    }

    public function rules(): array
    {
        return [
            'status' => ['required', 'in:published,needs_correction,rejected,archived'],
            'moderator_note' => ['nullable', 'string', 'max:2000'],
        ];
    }
}
