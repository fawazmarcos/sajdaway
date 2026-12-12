<?php

namespace App\Http\Requests;

use App\Models\PrayerObservation;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Validator;

class StoreContributionRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user() !== null;
    }

    public function messages(): array
    {
        return [
            'photos.max' => 'Vous pouvez joindre cinq photos au maximum.',
            'photos.list' => 'Envoyez les photos dans l’ordre souhaité.',
            'photos.*.image' => 'Ce fichier ne contient pas une image valide.',
            'photos.*.mimes' => 'Utilisez une photo JPEG, PNG ou WebP.',
            'photos.*.max' => 'Chaque photo doit peser au maximum 5 Mo.',
            'photos.*.dimensions' => 'Chaque photo doit mesurer au maximum 4 096 pixels par côté.',
        ];
    }

    public function rules(): array
    {
        return [
            ...PrayerObservation::rules(false),
            'name' => ['required', 'string', 'max:160'],
            'description' => ['nullable', 'string', 'max:2000'],
            'address' => ['nullable', 'string', 'max:255'],
            'city' => ['required', 'string', 'max:100'],
            'country' => ['required', 'string', 'max:100'],
            'latitude' => ['required', 'numeric', 'between:-90,90'],
            'longitude' => ['required', 'numeric', 'between:-180,180'],
            'visibility' => ['required', 'in:anonymous,pseudonym,public'],
            'photos' => ['nullable', 'array', 'list', 'max:5'],
            'photos.*' => ['bail', 'file', 'max:5120', 'image', 'mimes:jpg,jpeg,png,webp', 'dimensions:max_width=4096,max_height=4096'],
        ];
    }

    public function after(): array
    {
        return [function (Validator $validator): void {
            // Check the byte and pixel limits before allocating a decoded bitmap.
            if ($validator->errors()->isNotEmpty()) {
                return;
            }
            foreach ($this->file('photos', []) as $index => $photo) {
                $bytes = $photo->get();
                if (! is_string($bytes) || ! @imagecreatefromstring($bytes)) {
                    $validator->errors()->add("photos.$index", 'Photo illisible. Sélectionnez une autre image.');
                }
            }
        }];
    }
}
