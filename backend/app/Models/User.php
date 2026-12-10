<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\HasApiTokens;

#[Fillable(['name', 'email', 'password', 'role', 'pseudonym', 'contributor_visibility'])]
#[Hidden(['password', 'remember_token', 'territory_key'])]
class User extends Authenticatable
{
    use HasApiTokens, HasFactory, Notifiable;

    public const ROLE_LABELS = [
        'contributor' => 'Contributeur',
        'moderator' => 'Modérateur',
        'admin' => 'Administrateur',
    ];

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
        ];
    }

    public function isModerator(): bool
    {
        return in_array($this->role, ['moderator', 'admin'], true);
    }

    public function territoryLabel(): string
    {
        if ($this->role === 'admin') {
            return 'Tous les territoires';
        }
        $territory = DB::table('territories')->where('key', $this->territory_key)->first();

        return $territory ? $territory->city.' · '.$territory->country : 'Aucun territoire affecté';
    }

    public function contributions(): HasMany
    {
        return $this->hasMany(MosqueContribution::class);
    }
}
