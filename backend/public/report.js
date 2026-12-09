const form = document.getElementById('decision');
const dialog = document.getElementById('confirmation');
const removal = form.elements.withdrawal;
const confirmButton = dialog.querySelector('[type=submit]');

function updateRemoval() {
    if (!removal) return;
    removal.disabled = form.elements.status.value !== 'resolved';
    if (removal.disabled) removal.checked = false;
}
form.addEventListener('change', updateRemoval);
updateRemoval();

dialog.querySelector('[type=button]').addEventListener('click', () => dialog.close());
form.addEventListener('submit', event => {
    if (event.submitter === confirmButton && dialog.open) {
        dialog.close();
        return;
    }
    event.preventDefault();
    const resolved = form.elements.status.value === 'resolved';
    dialog.querySelector('h2').textContent = resolved ? 'Résoudre ce signalement ?' : 'Classer sans suite ?';
    dialog.querySelector('#impact').hidden = !removal?.checked;
    dialog.querySelector('#summary').textContent = form.elements.reporter_reply.value.trim() || 'Seule la décision sera visible.';
    confirmButton.textContent = removal?.checked ? 'Confirmer le retrait' : 'Confirmer';
    dialog.showModal();
}, true);

const image = document.querySelector('.evidence img');
if (image) {
    const unavailable = () => {
        image.parentElement.textContent = 'Aperçu indisponible · Réessayer';
    };
    if (image.complete && !image.naturalWidth) unavailable();
    else image.addEventListener('error', unavailable, { once: true });
}
