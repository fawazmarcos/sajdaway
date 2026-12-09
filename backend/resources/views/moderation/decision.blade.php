<section>
    <h2>Décision</h2>
    <form id="decision" method="post" action="{{ route('proposals.decide',$item) }}">
        @csrf
        <input type="hidden" name="dossier" value="{{ $item->id }}">
        <input type="hidden" name="revision" value="{{ $item->revision }}">
        <fieldset>
            <legend>Quel suivi donner au dossier ?</legend>
            @foreach(['published'=>'Publier la mosquée','needs_correction'=>'Demander une correction','rejected'=>'Refuser la proposition'] as $value=>$label)
                <label><input required type="radio" name="status" value="{{ $value }}"> {{ $label }}</label>
            @endforeach
        </fieldset>
        @if($matches)<small>Pour publier, <a href="#comparisons">confirmez chaque comparaison</a>. En cas de doublon, refusez la proposition en précisant la fiche existante.</small>@endif
        <label for="note">Message au contributeur</label>
        <textarea id="note" maxlength="2000" name="moderator_note" rows="5" aria-describedby="hint">{{ old('dossier') === (string) $item->id && old('revision') === (string) $item->revision && is_string(old('moderator_note')) ? old('moderator_note') : '' }}</textarea>
        <small id="hint">Obligatoire pour corriger ou refuser. Ce message sera envoyé par e-mail.</small>
        <button class="primary" type="submit" data-busy="Enregistrement…">Confirmer la décision</button>
    </form>
</section>
<dialog id="confirmation" aria-labelledby="decision-title">
    <div class="eyebrow">Dossier n° {{ $item->id }}</div>
    <h2 id="decision-title"></h2>
    <strong>{{ $item->name }}</strong>
    <p id="summary"></p>
    <small>Cette décision sera communiquée au contributeur.</small>
    <div class="confirm-actions">
        <button type="button" autofocus>Annuler</button>
        <button type="submit" form="decision" class="apply">Confirmer</button>
    </div>
</dialog>
