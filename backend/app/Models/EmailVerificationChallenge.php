<?php

namespace App\Models;

use App\Notifications\VerifyEmailCode;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Hash;

class EmailVerificationChallenge extends Model
{
    public const MINUTES = 10;

    protected $primaryKey = 'user_id';

    public $incrementing = false;

    protected function casts(): array
    {
        return ['expires_at' => 'datetime'];
    }

    // Callers serialize issuance and consumption by locking the associated account.
    public static function issue(User $user): void
    {
        $code = sprintf('%06d', random_int(0, 999999));
        $challenge = self::find($user->id) ?? new self;
        $challenge->forceFill([
            'user_id' => $user->id, 'digest' => Hash::make($code),
            'expires_at' => now()->addMinutes(self::MINUTES), 'attempts' => 0,
        ])->save();
        $user->notify(new VerifyEmailCode($code, $challenge->digest));
    }

    public function consume(#[\SensitiveParameter] string $code): bool
    {
        if ($this->expires_at->isPast() || $this->attempts >= 5) {
            return false;
        }
        if (! Hash::check($code, $this->digest)) {
            $this->increment('attempts');

            return false;
        }
        $this->delete();

        return true;
    }
}
