@extends('moderation.workspace')
@section('title', 'Décision interrompue')
@section('content')
<section>
    <h1>Décision interrompue</h1>
    <p role="alert">{{ $message }}</p>
    @if($reportConflict ?? false)
        <a href="{{ route('reports.index') }}">Retour aux signalements</a>
    @else
    <a href="{{ route('proposals.index') }}">Retour aux propositions</a>
    @if($retry)
        · <a href="{{ route('proposals.show',$id) }}">Réexaminer la version actuelle</a>
    @endif
    @endif
</section>
@endsection
