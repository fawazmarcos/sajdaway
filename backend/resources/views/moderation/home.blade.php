@extends('moderation.layout')
@section('title', 'Espace de modération')
@section('actions')
<form method="post" action="{{ route('moderation.logout') }}">
    @csrf
    <button type="submit">Se déconnecter</button>
</form>
@endsection
@section('content')
<section class="scene">
    <div class="welcome">
        <span class="location">Cotonou &nbsp; · &nbsp; Bénin</span>
        <h1>Espace de modération</h1>
    </div>
</section>
<section class="panel">
    <div class="identity">
        <span class="eyebrow">Session active</span>
        <h1>Bonjour, {{ auth()->user()->name }}</h1>
        <dl>
            <dt>Compte connecté</dt>
            <dd>{{ auth()->user()->email }}</dd>
            <dt>Niveau d’accès</dt>
            <dd>{{ auth()->user()->role === 'admin' ? 'Administrateur' : 'Modérateur' }}</dd>
        </dl>
        <p>Sur un appareil partagé, déconnectez-vous avant de quitter cet espace.</p>
    </div>
</section>
@endsection
