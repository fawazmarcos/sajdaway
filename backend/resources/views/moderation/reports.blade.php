@extends('moderation.workspace')
@section('title', 'Signalements')
@section('content')
<div class="heading">
    <div>
        <div class="eyebrow">{{ auth()->user()->territoryLabel() }} · En attente</div>
        <h1>Signalements</h1>
        <small>{{ $items->total() }} {{ $items->total() === 1 ? 'dossier' : 'dossiers' }} · Du plus ancien au plus récent</small>
    </div>
</div>
@if(session('status')) <p role="status">{{ session('status') }}</p> @endif
@if($errors->any()) <p role="alert">{{ $errors->first() }}</p> @endif
<form class="filters report-filters" action="{{ route('reports.index') }}">
    <label>Rechercher
        <input type="search" name="q" maxlength="100" value="{{ $filters['q'] ?? '' }}" placeholder="Mosquée ou n° de dossier">
    </label>
    <label>Contenu
        <select name="target">
            <option value="">Tous</option>
            <option value="mosque" @selected(($filters['target'] ?? '') === 'mosque')>Fiches</option>
            <option value="photo" @selected(($filters['target'] ?? '') === 'photo')>Photos</option>
        </select>
    </label>
    <label>Motif
        <select name="reason">
            <option value="">Tous les motifs</option>
            @foreach($reasons as $code=>$label)
                <option value="{{ $code }}" @selected(($filters['reason'] ?? '') === $code)>{{ $label }}</option>
            @endforeach
        </select>
    </label>
    <button class="apply" data-busy="Recherche…" type="submit">Filtrer</button>
</form>
@if(array_filter($filters, 'is_string')) <a href="{{ route('reports.index') }}">Effacer les filtres</a>@endif
<section class="inbox">
@forelse($items as $item)
    <a class="ticket report-ticket" href="{{ route('reports.show',$item) }}">
        <span class="number">N° {{ $item->id }}</span>
        <span><strong>{{ $item->mosque->name }}</strong><small>{{ $item->mosque->publication_status === 'published' ? $item->mosque->city : 'Fiche retirée' }}</small></span>
        <span><b>{{ $item->photo_id ? 'Photo' : 'Fiche' }}</b><small>{{ $item->reasonLabel() }}</small></span>
        <span>{{ $item->created_at?->timezone('Africa/Porto-Novo')->format('d/m/Y · H:i') }}</span>
        <span aria-hidden="true">→</span>
    </a>
@empty
    <h2>{{ $items->total() ? 'Page indisponible' : (array_filter($filters,'is_string') ? 'Aucun résultat' : 'Aucun signalement en attente') }}</h2>
    <a href="{{ route('reports.index') }}">Revenir à la file complète</a>
@endforelse
</section>
@if($items->hasPages())
    <div class="pager">
        @if($items->previousPageUrl())<a href="{{ $items->previousPageUrl() }}">← Précédente</a>@endif
        Page {{ $items->currentPage() }} sur {{ $items->lastPage() }}
        @if($items->nextPageUrl())<a href="{{ $items->nextPageUrl() }}">Suivante →</a>@endif
    </div>
@endif
@endsection
