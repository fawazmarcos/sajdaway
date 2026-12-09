<?php

namespace App\Http\Controllers;

use App\Http\Requests\LoginRequest;
use App\Models\User;
use Illuminate\Contracts\View\View;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\Gate;

class ModerationSessionController extends Controller
{
    public function create(): View|RedirectResponse
    {
        return Auth::guard('web')->check()
            ? to_route('moderation.home')
            : view('moderation.login');
    }

    public function store(LoginRequest $request): RedirectResponse
    {
        $guard = Auth::guard('web');
        if ($guard->check()) {
            return to_route('moderation.home');
        }

        if (! $guard->attemptWhen($request->validated(), fn (User $user): bool => Gate::forUser($user)->allows('moderate'))) {
            return to_route('login')->withInput($request->only('email'))
                ->withErrors(['email' => 'Connexion impossible. Vérifiez vos identifiants et votre accès à la modération.']);
        }

        // Bind the session immediately, even if the password changes before the redirect.
        $request->session()->put('password_hash_web', $guard->hashPasswordForCookie($guard->user()->getAuthPassword()));

        return to_route('moderation.home');
    }

    public function destroy(Request $request): RedirectResponse
    {
        Auth::guard('web')->logoutCurrentDevice();
        $request->session()->invalidate();
        $request->session()->regenerateToken();

        return to_route('login')->with('status', 'Vous êtes déconnecté.');
    }
}
