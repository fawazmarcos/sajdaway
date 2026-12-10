<?php

namespace App\Http\Requests;

use App\Models\User;
use Illuminate\Foundation\Http\FormRequest;
use Illuminate\Validation\Rule;

class ChangeRoleRequest extends FormRequest
{
    public function authorize(): bool
    {
        return $this->user()->can('manage-access') && ! $this->route('account')->is($this->user());
    }

    public function rules(): array
    {
        $roles = Rule::in(array_keys(User::ROLE_LABELS));

        return [
            'previous_role' => ['required', $roles],
            'role' => ['required', $roles, 'different:previous_role'],
            'reason' => ['required', 'string', 'max:500'],
        ];
    }

    public function messages(): array
    {
        return [
            'previous_role.*' => 'Rechargez le compte avant de modifier son rôle.',
            'role.different' => 'Choisissez un rôle différent du rôle actuel.',
            'role.*' => 'Choisissez un rôle dans la liste.',
            'reason.required' => 'Indiquez le motif de ce changement.',
            'reason.*' => 'Utilisez un texte de 500 caractères au maximum.',
        ];
    }
}
