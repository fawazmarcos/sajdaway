@extends('moderation.layout')
@section('title', 'Accès interrompu')
@section('content')
<section class="scene"><span class="location">Cotonou · Bénin</span></section>
<section class="panel">
    <div>
        <span class="eyebrow">Espace de modération</span>
        @if($code === 429)
            <h1>Trop de tentatives</h1>
            <p>Patientez une minute avant de réessayer.</p>
        @else
            <h1>Session expirée</h1>
            <p>Rouvrez votre espace pour poursuivre en toute sécurité.</p>
        @endif
        <a class="primary" href="{{ route('login') }}">Revenir à la connexion</a>
    </div>
</section>
@endsection
