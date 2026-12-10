@extends('moderation.workspace')
@section('title', 'Droits du compte')
@section('content')
<a href="{{ route('access.index') }}">← Gestion des accès</a>
<div class="case-title"><div class="eyebrow">Compte n° {{ $account->id }}</div><h1>{{ $account->name }}</h1><p>{{ $account->email }}</p></div>
<p>Rôle actuel · <strong>{{ \App\Models\User::ROLE_LABELS[$account->role] ?? 'Rôle inconnu' }}</strong></p>
@if(session('status'))<p role="status">{{ session('status') }}</p>@endif
@if($errors->any())<div role="alert">@foreach($errors->all() as $error)<p>{{ $error }}</p>@endforeach</div>@endif
@if(auth()->id() !== $account->id)
<form class="review access-review" method="post" action="{{ route('access.update',$account) }}">
    @csrf
    @method('PATCH')
    <input type="hidden" name="previous_role" value="{{ $account->role }}">
    <fieldset><legend>Nouveau rôle</legend>
        @foreach(['contributor'=>'Utilise l’application et propose des lieux.', 'moderator'=>'Examine les propositions et les signalements.', 'admin'=>'Modère les contenus et gère les droits des comptes.'] as $role=>$description)
            @if($role !== $account->role)
                <label><input type="radio" required name="role" value="{{ $role }}" @checked(old('role') === $role)><span><strong>{{ \App\Models\User::ROLE_LABELS[$role] }}</strong><br>{{ $description }}</span></label>
            @endif
        @endforeach
    </fieldset>
    <div class="role-reason">
    <label for="reason">Motif du changement</label>
    <textarea id="reason" name="reason" required maxlength="500" rows="3">{{ old('reason') }}</textarea>
    <button type="submit" data-busy="Enregistrement…">Appliquer le changement</button>
    </div>
</form>
@else
    <p>Seul un autre administrateur peut modifier votre rôle.</p>
@endif
<section class="inbox role-history"><h2>Historique des accès</h2>
    @forelse($items as $change)
        <article><strong>{{ \App\Models\User::ROLE_LABELS[$change->previous_role] }} → {{ \App\Models\User::ROLE_LABELS[$change->new_role] }}</strong>
            <small>{{ \Illuminate\Support\Carbon::parse($change->created_at)->timezone('Africa/Porto-Novo')->format('d/m/Y à H:i') }} · {{ $change->actor_name ?? 'Initialisation locale' }}</small>
            <p>{{ $change->reason }}</p></article>
    @empty
        <p>Aucun changement de rôle enregistré.</p>
    @endforelse
</section>
@include('moderation.journal-pages')
@include('moderation.assignment')
@endsection
