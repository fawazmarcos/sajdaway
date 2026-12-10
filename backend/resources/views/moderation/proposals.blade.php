@extends('moderation.workspace')
@section('title', 'Propositions')
@section('content')
<div class="heading">
    <div>
        <div class="eyebrow">{{ auth()->user()->territoryLabel() }} · En attente</div>
        <h1>Propositions</h1>
        <small>{{ $items->total() }} {{ $items->total() === 1 ? 'dossier' : 'dossiers' }} · Par ordre de dépôt initial</small>
    </div>
</div>
@if(session('status')) <p role="status">{{ session('status') }}</p> @endif
@if($errors->any()) <p role="alert">{{ $errors->first() }}</p> @endif
<form class="filters" action="{{ route('proposals.index') }}">
    <label>Rechercher
        <input name="q" value="{{ $q }}" maxlength="100" type="search" placeholder="Mosquée, adresse ou quartier">
    </label>
    <label>Filtrer
        <select name="filter">
            <option value="">Tous les dossiers</option>
            @foreach(['initial'=>'Premiers dépôts','corrected'=>'Après correction','photos'=>'Avec photos'] as $value=>$label)
                <option value="{{ $value }}" @selected($filter === $value)>{{ $label }}</option>
            @endforeach
        </select>
    </label>
    <button class="apply" data-busy="Recherche…" type="submit">Rechercher</button>
    @if($q !== null || $filter !== null)<a href="{{ route('proposals.index') }}">Effacer</a>@endif
</form>
<section class="inbox">
@forelse($items as $item)
    <a class="ticket" href="{{ route('proposals.show',$item) }}">
        <span class="number">N° {{ $item->id }}</span>
        <span><strong>{{ $item->name }}</strong><small>{{ $item->address ?: $item->city }}</small></span>
        <span><b>{{ $item->revision > 1 ? 'Correction reçue' : 'Premier dépôt' }}</b>
        <small>{{ $item->photos_count }} photo{{ $item->photos_count > 1 ? 's' : '' }}</small></span>
        <span>{{ $item->created_at?->timezone('Africa/Porto-Novo')->format('d/m/Y · H:i') }}</span>
        <span aria-hidden="true">→</span>
    </a>
@empty
    <h2>{{ $items->total() ? 'Page indisponible' : ($q || $filter ? 'Aucun résultat' : 'Aucune proposition à examiner') }}</h2>
    <a href="{{ route('proposals.index') }}">Revenir à la file complète</a>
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
