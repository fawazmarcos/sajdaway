@extends('moderation.layout')
@section('page', 'dashboard')

@push('styles')
    <link rel="stylesheet" href="{{ asset('dashboard.css') }}">
    <link rel="stylesheet" href="{{ asset('proposals.css') }}">
@endpush
@section('actions')
<nav aria-label="Modération">
    <a href="{{ route('moderation.home') }}#overview"><span aria-hidden="true">◫</span> Vue d’ensemble</a>
    <a href="{{ route('proposals.index') }}" @if(request()->routeIs('proposals.*')) aria-current="page" @endif><span aria-hidden="true">▤</span> Propositions</a>
    <a href="{{ route('reports.index') }}" @if(request()->routeIs('reports.*')) aria-current="page" @endif><span aria-hidden="true">⚑</span> Signalements</a>
    <a href="{{ route('journal.index') }}" @if(request()->routeIs('journal.*')) aria-current="page" @endif><span aria-hidden="true">◴</span> Journal</a>
    <a href="{{ route('prayer.index') }}">Prier sur place</a>
    @can('manage-access')
        <a href="{{ route('territories.index') }}" @if(request()->routeIs('territories.*')) aria-current="page" @endif><span aria-hidden="true">◎</span> Territoires</a>
        <a href="{{ route('access.index') }}" @if(request()->routeIs('access.*')) aria-current="page" @endif><span aria-hidden="true">⚿</span> Gestion des accès</a>
    @endcan
    @if(isset($proposals))
        <a href="#queue"><span aria-hidden="true">◷</span> À traiter <b>{{ $proposals + $reports }}</b></a>
        <a href="#week"><span aria-hidden="true">↗</span> Dépôts</a>
        <a href="#recent"><span aria-hidden="true">☷</span> Activité récente</a>
    @endif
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
