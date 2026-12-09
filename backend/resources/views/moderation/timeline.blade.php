@extends('moderation.workspace')
@section('title', 'Historique du dossier')
@push('styles')
    <link rel="stylesheet" href="{{ asset('journal.css') }}">
@endpush
@section('content')
<a href="{{ route('journal.index') }}">← Journal de modération</a>
<div class="case-title">
    <div class="eyebrow">{{ $cases[$kind] }} n° {{ $case->id }} · Historique</div>
    <h1>{{ $name }}</h1>
    @if($kind==='report')<strong>{{ $case->reasonLabel() }}</strong> · @endif
    <small>Heure du Bénin</small>
    @if($case->status==='pending')
        <div><a href="{{ route($kind==='proposal'?'proposals.show':'reports.show',$case->id) }}">Examiner le dossier →</a></div>
    @endif
</div>
<section class="timeline">
    @if($items->onFirstPage() && $case->created_at)
        <article><small>{{ $case->created_at->timezone($zone)->format('d/m/Y · H:i:s') }}</small>
            <h2>{{ $kind==='mosque'?'Création de la fiche':'Dépôt initial' }}</h2>
        </article>
    @endif
    @forelse($items as $event)
        <article>
            <small>{{ \Carbon\CarbonImmutable::parse($event->occurred_at,'UTC')->setTimezone($zone)->format('d/m/Y · H:i:s') }}
                @if($event->revision) · Version {{ $event->revision }} @endif
                @if($event->imported) · Repris de l’historique @endif
            </small>
            <h2>{{ $actions[$event->action] ?? 'Décision' }}</h2>
            @if($event->action !== 'resubmitted')
                <div>{{ $event->operator ?? 'Compte indisponible' }} @if($event->actor_id) · n° {{ $event->actor_id }} @endif</div>
            @endif
            @if($event->note !== null)
                <div class="memo"><strong>{{ $event->kind==='proposal'?'Message au contributeur':'Justification interne' }}</strong><p>{{ $event->note }}</p></div>
            @endif
            @if($event->reply !== null)
                <div class="memo response"><strong>Réponse à l’auteur du signalement</strong><p>{{ $event->reply }}</p></div>
            @endif
            @if($kind==='mosque' && $event->kind!=='mosque')
                <a href="{{ route('journal.show',[$event->kind,$event->case_id]) }}">{{ $cases[$event->kind] }} n° {{ $event->case_id }} →</a>
            @elseif($kind!=='mosque' && $event->mosque_id)
                <a href="{{ route('journal.show',['mosque',$event->mosque_id]) }}">Historique de la fiche n° {{ $event->mosque_id }} →</a>
            @endif
            @if($event->photo_id)<small> · Photo n° {{ $event->photo_id }}</small>@endif
        </article>
    @empty
        <p>Aucune décision enregistrée.</p>
    @endforelse
</section>
@include('moderation.journal-pages')
@endsection
