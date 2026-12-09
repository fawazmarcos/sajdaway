@extends('moderation.layout')
@section('title', 'Connexion à la modération')
@section('content')
<section class="scene" aria-label="Cotonou, Bénin">
    <div class="location">Cotonou &nbsp; · &nbsp; Bénin</div>
</section>
<section class="panel">
    <form method="post" action="{{ route('moderation.store') }}">
        @csrf
        <span class="eyebrow">Espace de modération</span>
        <h1>Connexion</h1>
        <p>Utilisez votre compte de modérateur ou d’administrateur pour accéder à cet espace.</p>
        @if(session('status')) <p role="status">{{ session('status') }}</p> @endif
        @if($errors->any()) <p role="alert">{{ $errors->first() }}</p> @endif
        <label for="email">Adresse e-mail</label>
        <input id="email" name="email" value="{{ old('email') }}" type="email" required maxlength="255" autocomplete="username" autocapitalize="none" placeholder="nom@exemple.com">
        <label for="password">Mot de passe</label>
        <div class="password">
            <input id="password" name="password" type="password" required autocomplete="current-password">
            <button type="button" hidden aria-controls="password">Afficher</button>
        </div>
        <button class="primary" type="submit">Se connecter <span aria-hidden="true">→</span></button>
    </form>
</section>
@endsection
