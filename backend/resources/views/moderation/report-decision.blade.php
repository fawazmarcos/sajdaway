@php
    $sameReport = old('report') === (string) $item->id;
    $withdrawLabel = $item->photo_id ? 'Retirer uniquement cette photo' : 'Retirer la fiche et toutes ses photos';
@endphp
<section>
    <h2>Décision</h2>
    <form id="decision" method="post" action="{{ route('reports.decide',$item) }}">
        @csrf
        <input type="hidden" name="report" value="{{ $item->id }}">
        <fieldset>
            <legend>Quelle suite donner au signalement ?</legend>
            <label><input type="radio" name="status" value="resolved" required> Résoudre</label>
            <label><input type="radio" name="status" value="dismissed" required> Classer sans suite</label>
        </fieldset>
        @if($available)
            <div id="removal">
                <label><input type="checkbox" name="withdrawal" value="{{ $item->photo_id ? 'photo' : 'mosque' }}"> {{ $withdrawLabel }}</label>
                <small>Le retrait est facultatif et réservé aux résolutions.</small>
                <noscript><label><input type="checkbox" name="confirm" value="1"> Je confirme le retrait sélectionné.</label></noscript>
            </div>
        @endif
        <label for="note">Justification interne</label>
        <small id="private">Obligatoire · Visible uniquement par la modération.</small>
        <textarea id="note" name="moderator_note" rows="3" maxlength="2000" required aria-describedby="private">{{ $sameReport && is_string(old('moderator_note')) ? old('moderator_note') : '' }}</textarea>
        <label for="reply">Réponse à l’auteur du signalement</label>
        <small id="shared">Facultative · Visible dans « Mes signalements ».</small>
        <textarea id="reply" name="reporter_reply" rows="3" maxlength="2000" aria-describedby="shared">{{ $sameReport && is_string(old('reporter_reply')) ? old('reporter_reply') : '' }}</textarea>
        <button type="submit" class="primary" data-busy="Enregistrement…">Vérifier et confirmer</button>
    </form>
</section>
<dialog id="confirmation" aria-labelledby="decision-title">
    <div class="eyebrow">Signalement n° {{ $item->id }}</div>
    <h2 id="decision-title"></h2>
    <strong>{{ $place->name }}</strong>
    <p id="impact">{{ $withdrawLabel }}</p>
    <small>Message destiné à l’auteur du signalement</small>
    <p id="summary"></p>
    <div class="confirm-actions">
        <button type="button" autofocus>Annuler</button>
        <button form="decision" type="submit" name="confirm" value="1" class="apply">Confirmer</button>
    </div>
</dialog>
