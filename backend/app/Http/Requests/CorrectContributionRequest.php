<?php

namespace App\Http\Requests;

class CorrectContributionRequest extends StoreContributionRequest
{
    public function rules(): array
    {
        return [
            ...parent::rules(),
            'clear_prayer' => ['sometimes', 'accepted', 'prohibits:prayer'],
            'revision' => ['required', 'integer', 'min:1'],
            'photo_action' => ['required', 'in:keep,replace,remove'],
            'photos' => ['required_if:photo_action,replace', 'prohibited_unless:photo_action,replace', ...parent::rules()['photos']],
        ];
    }

    public function messages(): array
    {
        return [
            ...parent::messages(),
            'revision.*' => 'Actualisez la proposition avant de la corriger.',
            'photo_action.*' => 'Indiquez si vous souhaitez conserver, remplacer ou retirer les photos.',
            'photos.required_if' => 'Ajoutez les nouvelles photos.',
            'photos.prohibited_unless' => 'Choisissez de remplacer les photos avant d’en ajouter.',
        ];
    }
}
