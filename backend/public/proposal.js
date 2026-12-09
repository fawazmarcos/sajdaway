const map = document.getElementById('map');
const link = document.getElementById('map-link');
link.addEventListener('click', event => {
    if (map.childElementCount || event.metaKey || event.ctrlKey || event.shiftKey) return;
    event.preventDefault();
    const lat = Number(map.dataset.lat);
    const lon = Number(map.dataset.lon);
    const url = new URL('https://www.openstreetmap.org/export/embed.html');
    url.searchParams.set('bbox', [lon - .003, lat - .002, lon + .003, lat + .002].join(','));
    url.searchParams.set('marker', [lat, lon].join(','));
    const frame = document.createElement('iframe');
    frame.title = 'Emplacement proposé sur OpenStreetMap';
    frame.referrerPolicy = 'no-referrer';
    frame.src = url;
    map.append(frame);
    link.textContent = 'Ouvrir dans OpenStreetMap ↗';
});

const decision = document.getElementById('decision');
const note = document.getElementById('note');
const comparisons = document.querySelectorAll('.candidate input');
function syncDecision() {
    const publish = decision.elements.status.value === 'published';
    note.required = !publish;
    for (const checkbox of comparisons) {
        checkbox.required = publish;
        checkbox.disabled = !publish && Boolean(decision.elements.status.value);
    }
}
decision.addEventListener('change', syncDecision);
const confirmation = document.getElementById('confirmation');
const confirmButton = confirmation.querySelector('[type=submit]');
confirmation.querySelector('[type=button]').addEventListener('click', () => confirmation.close());
decision.addEventListener('submit', event => {
    if (event.submitter === confirmButton && confirmation.open) {
        confirmation.close();
        confirmButton.disabled = true;
        return;
    }
    event.preventDefault();
    const selected = decision.querySelector('input[name=status]:checked');
    confirmation.querySelector('h2').textContent = selected.parentNode.textContent.trim() + ' ?';
    confirmation.querySelector('#summary').textContent = note.value.trim();
    confirmation.showModal();
}, true);
syncDecision();

for (const image of document.querySelectorAll('.evidence img')) {
    const unavailable = () => {
        image.parentElement.textContent = 'Photo indisponible · Réessayer';
        const publish = decision.querySelector('[value=published]');
        publish.checked = false;
        publish.disabled = true;
        syncDecision();
    };
    if (image.complete && !image.naturalWidth) unavailable();
    else image.addEventListener('error', unavailable, { once: true });
}
