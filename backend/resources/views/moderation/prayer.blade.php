@extends('moderation.workspace')
@section('title', 'Renseignements de prière')
@section('content')
<h1>Prier sur place</h1>
<p>Vérifiez chaque renseignement avant de le publier. La date de votre validation figurera sur la fiche.</p>
@forelse($items as $item)
<section>
    <h2>{{ $item->mosque->name }}</h2>
    <p>{{ $item->mosque->city }} · {{ $item->mosque->country }}</p>
    <strong>{{ \App\Models\PrayerObservation::LABELS[$item->feature] }}</strong>
    @php($previous = $item->mosque->prayerFacts->firstWhere('feature', $item->feature))
    <p>Fiche actuelle : {{ $previous ? ($previous->available ? 'Oui' : 'Non') : 'Non renseigné' }}@if($previous) · vérifié le {{ $previous->reviewed_at->format('d/m/Y') }} {{ $previous->entrance }}@endif</p>
    <p>Réponse proposée : {{ $item->available ? 'Oui' : 'Non' }}</p>
    @if($item->entrance)<p>Entrée indiquée : {{ $item->entrance }}</p>@endif
    <form method="post">@csrf
        <button formaction="{{ route('prayer.decide', [$item->id,'verified']) }}">Valider et publier</button>
        <button formaction="{{ route('prayer.decide', [$item->id,'rejected']) }}">Écarter</button>
    </form>
</section>
@empty
<p>Aucun renseignement en attente dans votre périmètre.</p>
@endforelse
{{ $items->links() }}
@endsection
