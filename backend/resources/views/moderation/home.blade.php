@extends('moderation.workspace')
@section('title', 'Tableau de bord')
@section('content')
<div class="heading" id="overview">
    <div>
        <div class="eyebrow">Modération · {{ $territoryLabel ?? 'Tableau de bord' }}</div>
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
        <div><a href="{{ route('prayer.index') }}"><strong>{{ $prayerPending }}</strong>Renseignements de prière en attente</a></div>
    </section>
    <div class="insights">
        @include('moderation.chart')
        <section id="queue">
            <h2>À traiter</h2>
            <small>Les cinq plus anciens dossiers en attente</small>
            <ol>
            @forelse($oldest as $item)
                <li>
                    @if($item['kind'] === 'proposal')
                        <a href="{{ route('proposals.show', $item['id']) }}">Proposition n° {{ $item['id'] }}</a>
                    @else
                        <a href="{{ route('reports.show', $item['id']) }}">Signalement n° {{ $item['id'] }}</a>
                    @endif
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
                <a href="{{ route('journal.show',[$item['kind'],$item['id']]) }}">{{ $item['label'] }} n° {{ $item['id'] }}</a>
                <time datetime="{{ $item['date']->toIso8601String() }}">{{ $item['date']->locale('fr')->isoFormat('D MMM YYYY · HH:mm') }}</time>
            </li>
        @empty
            <li class="empty">Les prochains dépôts et décisions apparaîtront ici.</li>
        @endforelse
        </ol>
    </section>
@endif
@endsection
