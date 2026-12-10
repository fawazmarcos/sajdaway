@if($account->role === 'moderator')
<section class="inbox">
    <h2>Territoire de modération</h2>
    <p>{{ $account->territoryLabel() }}</p>
    <form class="role-reason" method="post" action="{{ route('territories.assign',$account) }}">
        @csrf @method('PATCH')
        <input type="hidden" name="previous" value="{{ $account->territory_key }}">
        <label for="territory">Affectation</label>
        <select id="territory" name="territory">
            <option value="">Aucun territoire</option>
            @foreach($territories as $zone)<option value="{{ $zone->key }}" @selected($account->territory_key===$zone->key)>{{ $zone->city }} · {{ $zone->country }}</option>@endforeach
        </select>
        <label for="assignment-reason">Motif de l’affectation ou du retrait</label>
        <textarea id="assignment-reason" name="reason" required maxlength="500" rows="2"></textarea>
        <button type="submit" data-busy="Enregistrement…">Enregistrer l’affectation</button>
    </form>
</section>
@endif
@if($assignments->total())
<section class="inbox role-history"><h2>Historique des affectations</h2>
    @foreach($assignments as $entry)
        <article>
            @foreach([$entry->previous_key,$entry->new_key] as $key)
                @php($zone=$territories->firstWhere('key',$key))
                <strong>{{ $zone ? $zone->city.' · '.$zone->country : 'Aucun territoire' }}</strong> @if($loop->first) → @endif
            @endforeach
            <small>{{ $entry->actor_name }} · {{ \Illuminate\Support\Carbon::parse($entry->created_at)->timezone('Africa/Porto-Novo')->format('d/m/Y à H:i') }}</small>
            <p>{{ $entry->reason }}</p>
        </article>
    @endforeach
    @include('moderation.journal-pages',['items'=>$assignments])
</section>
@endif
