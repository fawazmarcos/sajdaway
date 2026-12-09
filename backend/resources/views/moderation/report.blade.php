@extends('moderation.workspace')
@section('title', 'Examiner un signalement')
@section('content')
<a href="{{ route('reports.index') }}">← Signalements</a>
<div class="case-title">
    <div class="eyebrow">Signalement n° {{ $item->id }} · {{ $item->photo_id ? 'Photo' : 'Fiche' }}</div>
    <h1>{{ $place->name }}</h1>
    <small>Reçu le {{ $item->created_at?->timezone('Africa/Porto-Novo')->format('d/m/Y à H:i') }} · Heure du Bénin</small>
    <div><a href="{{ route('journal.show',['report',$item->id]) }}">Historique du dossier →</a></div>
</div>
@if($errors->any()) <p role="alert">{{ $errors->first() }}</p> @endif
<div class="review">
    <div>
        <section>
            <div class="eyebrow">Motif du signalement</div>
            <h2>{{ $item->reasonLabel() }}</h2>
            <p>{{ $item->details ?? 'Aucune précision ajoutée.' }}</p>
        </section>
        <section>
            <h2>{{ $item->photo_id ? 'Photo signalée' : 'Fiche signalée' }}</h2>
            @unless($available)
                <p>Ce contenu n’est plus disponible. Vous pouvez clôturer le dossier sans autre retrait.</p>
            @else
                @if($item->photo_id)
                    <div class="evidence">
                        <a target="_blank" rel="noopener" href="{{ url('/api/v1/mosques/'.$place->id.'/photos/'.$item->photo_id) }}">
                            <img src="{{ url('/api/v1/mosques/'.$place->id.'/photos/'.$item->photo_id) }}" alt="Photo signalée de {{ $place->name }}">
                            Agrandir la photo ↗
                        </a>
                    </div>
                @else
                    <p>{{ $place->description }}</p>
                @endif
                <strong>{{ $place->address ?: 'Adresse non précisée' }} · {{ $place->city }}, {{ $place->country }}</strong>
                <div>{{ $place->latitude }}, {{ $place->longitude }}</div>
                <a target="_blank" rel="noreferrer" href="https://www.openstreetmap.org/?mlat={{ $place->latitude }}&amp;mlon={{ $place->longitude }}#map=18/{{ $place->latitude }}/{{ $place->longitude }}">Vérifier sur OpenStreetMap ↗</a>
            @endunless
        </section>
    </div>
    @include('moderation.report-decision')
</div>
<script src="{{ asset('report.js') }}" defer></script>
@endsection
