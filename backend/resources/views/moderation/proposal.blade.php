@extends('moderation.workspace')
@section('title', 'Examen de la proposition')
@section('content')
<a href="{{ route('proposals.index') }}">← Propositions</a>
<div class="case-title">
    <div class="eyebrow">Dossier n° {{ $item->id }} · Version {{ $item->revision }}</div>
    <h1>{{ $item->name }}</h1>
    <small>Dépôt initial le {{ $item->created_at?->timezone('Africa/Porto-Novo')->format('d/m/Y à H:i') }} · Heure du Bénin</small>
    <div><a href="{{ route('journal.show',['proposal',$item->id]) }}">Historique du dossier →</a></div>
</div>
@if($errors->any())<p role="alert">{{ $errors->first() }}</p>@endif
<div class="review">
    <div>
        @if($item->prayer)
            <section><h2>Prier sur place</h2><p>Vérifiez ces réponses avant publication ou demandez une correction.</p>
            @foreach(\App\Models\PrayerObservation::LABELS as $key => $label)
                @isset($item->prayer[$key])<p>{{ $label }} · {{ $item->prayer[$key] === 'yes' ? 'Oui' : 'Non' }}</p>@endisset
            @endforeach
            @isset($item->prayer['women_entrance'])<p>Entrée : {{ $item->prayer['women_entrance'] }}</p>@endisset</section>
        @endif
        @if($previous)
            <section>
                <h2>Correction reçue le {{ \Carbon\CarbonImmutable::parse($previous->resubmitted_at,'UTC')->setTimezone('Africa/Porto-Novo')->format('d/m/Y à H:i') }}</h2>
                <small>Demande précédente</small>
                <p>{{ $previous->moderator_note }}</p>
            </section>
        @endif
        <section>
            <h2>Emplacement</h2>
            <strong>{{ $item->address ?: 'Adresse non précisée' }} · {{ $item->city }}, {{ $item->country }}</strong>
            <p>{{ $item->description }}</p>
            <div>{{ $item->latitude }}, {{ $item->longitude }}</div>
            <small>Afficher la carte transmet ces coordonnées à OpenStreetMap.</small>
            <a id="map-link" rel="noreferrer" target="_blank" href="https://www.openstreetmap.org/?mlat={{ $item->latitude }}&amp;mlon={{ $item->longitude }}#map=18/{{ $item->latitude }}/{{ $item->longitude }}">Afficher la carte</a>
            <div id="map" data-lat="{{ $item->latitude }}" data-lon="{{ $item->longitude }}"></div>
        </section>
        <section>
            <h2>Photos du lieu</h2>
            <div class="evidence">
                @forelse($photos as $photo)
                    <a href="{{ route('proposals.photo',[$item,$photo]) }}" target="_blank" rel="noopener">
                        <img src="{{ route('proposals.photo',[$item,$photo]) }}" alt="Aperçu de la photo {{ $loop->iteration }}">
                        Agrandir la photo {{ $loop->iteration }} ↗
                    </a>
                @empty
                    <small>Aucune photo jointe.</small>
                @endforelse
            </div>
        </section>
        <section id="comparisons">
            <h2>Fiches similaires · {{ count($matches) }}</h2>
            <small>Dans un rayon de 100 m, ou de même nom ou adresse.</small>
            @forelse($matches as $match)
                <div class="candidate">
                    <strong>{{ $match['name'] }} · {{ $match['distance_m'] }} m</strong>
                    <div>{{ $match['address'] ?: $match['city'] }}</div>
                    <small>{{ implode(' · ',array_filter([$match['nearby']?'À proximité':null,$match['same_name']?'Même nom':null,$match['same_address']?'Même adresse':null])) }}</small>
                    <a target="_blank" rel="noreferrer" href="https://www.openstreetmap.org/?mlat={{ $match['latitude'] }}&amp;mlon={{ $match['longitude'] }}#map=18/{{ $match['latitude'] }}/{{ $match['longitude'] }}">Comparer la fiche n° {{ $match['id'] }} sur la carte ↗</a>
                    <label><input form="decision" type="checkbox" name="distinct_from[]" value="{{ $match['id'] }}"> J’ai vérifié que ces deux lieux sont distincts.</label>
                </div>
            @empty
                <p>Aucune fiche similaire détectée.</p>
            @endforelse
        </section>
    </div>
    @include('moderation.decision')
</div>
<script src="{{ asset('proposal.js') }}" defer></script>
@endsection
