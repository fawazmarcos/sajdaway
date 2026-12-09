<?php

namespace App\Http\Requests;

class DecideReportRequest extends ReviewReportRequest
{
    public function rules(): array
    {
        return [
            ...parent::rules(),
            'status' => ['required', 'string', 'in:resolved,dismissed'],
            'withdrawal' => ['nullable', 'string', 'in:photo,mosque', 'prohibited_unless:status,resolved'],
            'confirm' => ['accepted_if:withdrawal,photo,mosque'],
            'photo_id' => ['missing'],
            'mosque_id' => ['missing'],
        ];
    }

    public function messages(): array
    {
        return [
            ...parent::messages(),
            'status.*' => 'Choisissez une décision.',
            'withdrawal.*' => 'Le retrait nécessite une résolution et une cible valide.',
            'confirm.*' => 'Confirmez le retrait du contenu signalé.',
            'photo_id.*' => 'La photo est déterminée par le signalement.',
            'mosque_id.*' => 'La fiche est déterminée par le signalement.',
            'moderator_note.string' => 'Saisissez une justification en texte simple.',
        ];
    }

    protected function getRedirectUrl(): string
    {
        return route('reports.show', $this->route('id'));
    }
}
