<?php

namespace App\Http\Requests;

class DecideProposalRequest extends ReviewContributionRequest
{
    public function rules(): array
    {
        return [
            ...parent::rules(),
            'revision' => ['required', 'integer', 'min:1'],
            'status' => ['required', 'string', 'in:published,needs_correction,rejected'],
        ];
    }

    public function messages(): array
    {
        return [...parent::messages(), 'moderator_note.string' => 'Saisissez une note en texte simple.'];
    }

    protected function getRedirectUrl(): string
    {
        return route('proposals.show', $this->route('id'));
    }
}
