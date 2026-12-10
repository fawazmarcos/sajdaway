<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;

final class TerritoryScope
{
    public function __construct(private readonly User $actor) {}

    public static function current(): self
    {
        return new self(request()->user());
    }

    public static function locked(User $actor): self
    {
        $current = User::query()->lockForUpdate()->findOrFail($actor->id);
        abort_unless($current->isModerator(), 403);

        return new self($current);
    }

    public function proposals(): Builder
    {
        return $this->places(MosqueContribution::query());
    }

    public function mosques(): Builder
    {
        return $this->places(Mosque::query());
    }

    public function reports(): Builder
    {
        return MosqueReport::query()->when($this->actor->role !== 'admin', fn ($query) => $query->whereIn('mosque_id', $this->mosques()->select('id')));
    }

    private function places(Builder $query): Builder
    {
        if ($this->actor->role === 'admin') {
            return $query;
        }
        if ($this->actor->role !== 'moderator' || ! $this->actor->territory_key) {
            return $query->whereRaw('1 = 0');
        }

        return $query->where('territory_key', $this->actor->territory_key);
    }

    public static function recipients(string $key): Builder
    {
        return User::query()->where('role', 'admin')->orWhere(fn ($users) => $users->where('role', 'moderator')->where('territory_key', $key));
    }
}
