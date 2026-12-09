@extends('moderation.layout')
@section('page', 'dashboard')
@section('title', 'Tableau de bord')
@push('styles')
    <link rel="stylesheet" href="{{ asset('dashboard.css') }}">
@endpush
@section('actions')
<nav aria-label="Modération">
    <a href="#overview"><span aria-hidden="true">◫</span> Vue d’ensemble</a>
    @unless($unavailable ?? false)
        <a href="#queue"><span aria-hidden="true">◷</span> À traiter <b>{{ $proposals + $reports }}</b></a>
        <a href="#week"><span aria-hidden="true">↗</span> Dépôts</a>
        <a href="#recent"><span aria-hidden="true">☷</span> Activité récente</a>
    @endunless
</nav>
<div class="account">
    <strong>{{ auth()->user()->name }}</strong>
    {{ auth()->user()->role === 'admin' ? 'Administrateur' : 'Modérateur' }}
</div>
<form method="post" action="{{ route('moderation.logout') }}">
    @csrf
    <button type="submit">Se déconnecter</button>
</form>
@endsection
@section('content')
<div class="heading" id="overview">
    <div>
        <div class="eyebrow">Modération · Cotonou</div>
        <h1>Tableau de bord</h1>
        <small>{{ $now->locale('fr')->isoFormat('D MMMM YYYY [à] HH:mm') }} · Heure du Bénin</small>
    </div>
    <a href="{{ route('moderation.home') }}" id="refresh"><span aria-hidden="true">↻</span> Actualiser</a>
</div>
@if($unavailable ?? false)
    <p role="alert">Les indicateurs sont indisponibles. Utilisez « Actualiser » pour réessayer.</p>
@else
    <section class="metrics" aria-label="Indicateurs">
        <div><strong>{{ $published }}</strong>Mosquées publiées</div>
        <div><strong>{{ $proposals }}</strong>Propositions en attente</div>
        <div><strong>{{ $reports }}</strong>Signalements en attente</div>
    </section>
    <div class="insights">
        @include('moderation.chart')
        <section id="queue">
            <h2>À traiter</h2>
            <small>Les cinq plus anciens dossiers en attente</small>
            <ol>
            @forelse($oldest as $item)
                <li>
                    <span>{{ $item['label'] }} n° {{ $item['id'] }}</span>
                    <time title="{{ $item['date']->format('d/m/Y H:i') }}" datetime="{{ $item['date']->toIso8601String() }}">
                        {{ $item['date']->locale('fr')->diffForHumans($now, \Carbon\CarbonInterface::DIFF_ABSOLUTE, true, 2) }}
                    </time>
                </li>
            @empty
                <li class="empty">Aucun dossier en attente.</li>
            @endforelse
            </ol>
        </section>
    </div>
    <section id="recent">
        <h2>Activité récente</h2>
        <small>Dernière mise à jour par dossier</small>
        <ol>
        @forelse($recent as $item)
            <li>
                <strong>{{ $item['action'] }}</strong>
                <span>{{ $item['label'] }} n° {{ $item['id'] }}</span>
                <time datetime="{{ $item['date']->toIso8601String() }}">{{ $item['date']->locale('fr')->isoFormat('D MMM YYYY · HH:mm') }}</time>
            </li>
        @empty
            <li class="empty">Les prochains dépôts et décisions apparaîtront ici.</li>
        @endforelse
        </ol>
    </section>
@endif
@endsection
