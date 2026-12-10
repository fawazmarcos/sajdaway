@extends('moderation.workspace')
@section('title', 'Gestion des accès')
@section('content')
<div class="heading"><div><h1>Gestion des accès</h1><small>{{ $items->total() }} {{ $items->total() > 1 ? 'comptes' : 'compte' }}</small></div></div>
@if($errors->any()) <p role="alert">{{ $errors->first() }}</p> @endif
<form class="filters" action="{{ route('access.index') }}">
    <label>Rechercher un compte<input type="search" name="q" maxlength="100" placeholder="Nom ou adresse e-mail" value="{{ $q }}"></label>
    <button class="apply" data-busy="Recherche…" type="submit">Rechercher</button>
    @if($q !== '')<a href="{{ route('access.index') }}">Effacer</a>@endif
</form>
<section class="inbox" aria-label="Comptes">
    @forelse($items as $account)
        <a class="ticket" href="{{ route('access.show',$account) }}">
            <span class="number">N° {{ $account->id }}</span>
            <span><strong>{{ $account->name }}</strong><small>{{ $account->email }}</small></span>
            <span>{{ \App\Models\User::ROLE_LABELS[$account->role] ?? 'Rôle inconnu' }} →</span>
        </a>
    @empty
        <h2>Aucun compte trouvé</h2><p>Vérifiez le nom ou essayez l’adresse e-mail.</p>
    @endforelse
</section>
@include('moderation.journal-pages')
@endsection
