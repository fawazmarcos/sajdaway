<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Http\Requests\LoginRequest;
use App\Http\Requests\RegisterRequest;
use App\Models\User;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Timebox;

class AuthController extends Controller
{
    public function register(RegisterRequest $request): JsonResponse
    {
        try {
            return DB::transaction(function () use ($request): JsonResponse {
                $user = User::create([
                    ...$request->validated(),
                    'password' => Hash::make($request->validated('password')),
                    'role' => 'contributor',
                    'contributor_visibility' => $request->validated('contributor_visibility', 'anonymous'),
                ]);

                return $this->session($user, 201);
            });
        } catch (UniqueConstraintViolationException) {
            return response()->json(['message' => 'Inscription impossible avec ces informations.'], 422);
        }
    }

    public function login(LoginRequest $request, Timebox $timebox): JsonResponse
    {
        return $timebox->call(function (Timebox $timer) use ($request): JsonResponse {
            $credentials = $request->validated();
            $user = User::where('email', $credentials['email'])->first()
                ?? User::whereRaw('lower(email) = ?', [$credentials['email']])->first();
            if (! $user || ! Hash::check($credentials['password'], $user->password)) {
                return response()->json(['message' => 'Identifiants invalides.'], 422);
            }
            $timer->returnEarly();

            return $this->session($user);
        }, 200000);
    }

    private function session(User $user, int $status = 200): JsonResponse
    {
        $expires = now()->addMinutes(config('sanctum.expiration'));

        return response()->json([
            'user' => $user->only(['id', 'name', 'email', 'role', 'contributor_visibility']),
            'token' => $user->createToken('mobile', ['*'], $expires)->plainTextToken,
            'expires_at' => $expires->toISOString(),
        ], $status)->header('Cache-Control', 'no-store');
    }

    public function current(): JsonResponse
    {
        $user = request()->user();
        $token = $user->currentAccessToken();
        $limit = $token->created_at->copy()->addMinutes(config('sanctum.expiration'));
        $expiry = $token->expires_at?->min($limit) ?? $limit;

        return response()->json(['user' => ['id' => $user->id], 'expires_at' => $expiry->toISOString()])->header('Cache-Control', 'no-store');
    }

    public function logout(): JsonResponse
    {
        request()->user()->currentAccessToken()?->delete();

        return response()->json(['message' => 'Déconnexion réussie.']);
    }
}
