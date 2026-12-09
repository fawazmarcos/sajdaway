<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\PasswordUpdateRequest;
use App\Http\Requests\RecoveryRequest;
use App\Models\User;
use App\Notifications\RecoveryCode;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Password;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class PasswordController extends Controller
{
    public function forgot(RecoveryRequest $request): JsonResponse
    {
        Password::sendResetLink($request->credentials(), static function (User $user, string $token): void {
            $user->notify(new RecoveryCode($token));
        });

        return response()->json(['message' => 'Si le compte existe, vous recevrez un code par e-mail.'], 202)->header('Cache-Control', 'no-store');
    }

    public function reset(PasswordUpdateRequest $request): JsonResponse
    {
        $status = DB::transaction(function () use ($request): string {
            $credentials = $request->credentials();
            User::where('email', $credentials['email'])->lockForUpdate()->first();

            return Password::reset($credentials, $this->replace(...));
        });
        if ($status !== Password::PASSWORD_RESET) {
            throw ValidationException::withMessages(['token' => 'Code invalide ou expiré.']);
        }

        return $this->success();
    }

    public function change(PasswordUpdateRequest $request): JsonResponse
    {
        DB::transaction(function () use ($request): void {
            $user = User::query()->lockForUpdate()->findOrFail($request->user()->id);
            if (! Hash::check($request->validated('current_password'), $user->password)) {
                throw ValidationException::withMessages(['current_password' => 'Mot de passe actuel incorrect.']);
            }
            if (Hash::check($request->validated('password'), $user->password)) {
                throw ValidationException::withMessages(['password' => 'Choisissez un mot de passe différent.']);
            }
            $this->replace($user, $request->validated('password'));
            Password::deleteToken($user);
        });

        return $this->success();
    }

    private function replace(User $user, #[\SensitiveParameter] string $password): void
    {
        $user->password = Hash::make($password);
        $user->setRememberToken(Str::random(60));
        $user->save();
        $user->tokens()->delete();
    }

    private function success(): JsonResponse
    {
        return response()->json(['message' => 'Mot de passe modifié. Reconnectez-vous.'])->header('Cache-Control', 'no-store');
    }
}
