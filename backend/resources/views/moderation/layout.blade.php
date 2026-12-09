<!doctype html>
<html lang="fr">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="robots" content="noindex,nofollow">
    <title>@yield('title') · SajdaWay</title>
    <link rel="stylesheet" href="{{ asset('moderation.css') }}">
    @stack('styles')
    <script src="{{ asset('moderation.js') }}" defer></script>
</head>
<body class="@yield('page')">
    <header>
        <div class="brand">
            <svg aria-hidden="true" viewBox="0 0 40 40"><circle cx="20" cy="20" r="20" fill="currentColor"/><path fill="#005349" d="m8 32 8-16 16-8-8 16z"/><circle cx="20" cy="20" r="2.4" fill="white"/></svg>
            SajdaWay
        </div>
        @yield('actions')
    </header>
    <main>@yield('content')</main>
</body>
</html>
