@extends('moderation.workspace')
@section('title','Territoires')
@section('content')
<h1>Territoires</h1>
@if(session('status'))<p role="status">{{ session('status') }}</p>@endif
@if($errors->any())<p role="alert">{{ $errors->first() }}</p>@endif
<form class="filters" method="post" action="{{ route('territories.store') }}">
    @csrf
    <label>Ville<input name="city" required maxlength="100" value="{{ old('city') }}"></label>
    <label>Pays<input name="country" required maxlength="100" value="{{ old('country') }}"></label>
    <button class="apply" type="submit" data-busy="Création…">Créer le territoire</button>
</form>
<section class="inbox">
@foreach($items as $item)
    <article><h2>{{ $item->city }} · {{ $item->country }}</h2><p>{{ $item->moderators }} {{ $item->moderators > 1 ? 'modérateurs affectés':'modérateur affecté' }}</p></article>
@endforeach
</section>
@include('moderation.journal-pages')
<p><a href="{{ route('access.index') }}">Choisir un compte pour modifier son affectation</a></p>
@endsection
