@extends('moderation.workspace')
@section('title', 'Journal de modération')
@push('styles')
    <link rel="stylesheet" href="{{ asset('journal.css') }}">
@endpush
@section('content')
<div class="heading">
    <div>
        <div class="eyebrow">SajdaWay · Modération</div>
        <h1>Journal de modération</h1>
        <small>{{ $items->total() }} événement{{ $items->total()>1?'s':'' }} · Heure du Bénin</small>
    </div>
</div>
@if($errors->any())<p role="alert">{{ $errors->first() }}</p>@endif
<form class="filters journal-filters" action="{{ route('journal.index') }}">
    <label>Modérateur
        <select name="actor">
            <option value="">Tous</option>
            @foreach($actors as $id=>$name)
                <option value="{{ $id }}" @selected(($filters['actor']??null)==$id)>{{ $name ?? 'Compte retiré' }} · n° {{ $id }}</option>
            @endforeach
        </select>
    </label>
    <label>Action
        <select name="action">
            <option value="">Toutes</option>
            @foreach($actions as $code=>$label)
                <option value="{{ $code }}" @selected(($filters['action']??null)===$code)>{{ $label }}</option>
            @endforeach
        </select>
    </label>
    <label>N° de dossier<input type="number" min="1" name="number" value="{{ $filters['number']??'' }}"></label>
    <label>Du<input type="date" name="from" value="{{ $filters['from']??'' }}"></label>
    <label>Au<input type="date" name="until" value="{{ $filters['until']??'' }}"></label>
    <div><button type="submit" class="apply" data-busy="Recherche…">Filtrer</button>
    @if($filters)<a href="{{ route('journal.index') }}">Effacer</a>@endif</div>
</form>
<section class="log">
@forelse($items as $event)
    <a href="{{ route('journal.show',[$event->kind,$event->case_id]) }}">
        <time>{{ \Carbon\CarbonImmutable::parse($event->occurred_at,'UTC')->setTimezone($zone)->format('d/m/Y · H:i:s') }}</time>
        <span><strong>{{ $actions[$event->action] ?? 'Décision' }}</strong>
            <small>{{ $cases[$event->kind] }} n° {{ $event->case_id }} @if($event->revision) · v{{ $event->revision }} @endif</small>
        </span>
        <span>{{ $event->action==='resubmitted' ? 'Contributeur' : ($event->operator ?? 'Compte indisponible') }}
            @if($event->imported)<small>Repris de l’historique</small>@endif
        </span>
        <span aria-hidden="true">→</span>
    </a>
@empty
    <h2>{{ $filters ? 'Aucun événement pour ces critères' : 'Aucun événement à afficher' }}</h2>
    <a href="{{ route('journal.index') }}">Recharger le journal complet</a>
@endforelse
</section>
@include('moderation.journal-pages')
@endsection
