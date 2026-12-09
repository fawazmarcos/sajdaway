@extends('moderation.workspace')
@section('title', 'Décision interrompue')
@section('content')
<section>
    <h1>Décision interrompue</h1>
    <p role="alert">{{ $message }}</p>
    <a href="{{ route('proposals.index') }}">Retour aux propositions</a>
    @if($retry)
        · <a href="{{ route('proposals.show',$id) }}">Réexaminer la version actuelle</a>
    @endif
</section>
@endsection
