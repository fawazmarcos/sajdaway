<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Symfony\Component\HttpFoundation\Response;

class SecureModeration
{
    public function handle(Request $request, Closure $next): Response
    {
        if ($request->user('web')?->cannot('moderate')) {
            Auth::guard('web')->logoutCurrentDevice();
            $request->session()->invalidate();
            $request->session()->regenerateToken();

            return to_route('login')->withErrors(['email' => 'Votre accès à la modération a été retiré.']);
        }

        $response = $next($request);
        $response->headers->set('Cache-Control', 'no-store, private');
        $frames = $request->routeIs('proposals.show') ? 'https://www.openstreetmap.org' : "'none'";
        $response->headers->set('Content-Security-Policy', "default-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'self'; object-src 'none'; frame-src $frames");
        $response->headers->set('Referrer-Policy', 'no-referrer');
        $response->headers->set('X-Content-Type-Options', 'nosniff');

        return $response;
    }
}
