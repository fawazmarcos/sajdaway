const toggle = document.querySelector('.password button');
if (toggle) {
    const password = document.getElementById('password');
    toggle.hidden = false;
    toggle.addEventListener('click', () => {
        const reveal = password.type === 'password';
        password.type = reveal ? 'text' : 'password';
        toggle.textContent = reveal ? 'Masquer' : 'Afficher';
    });
}

for (const form of document.forms) {
    form.addEventListener('submit', () => {
        const button = form.querySelector('[type=submit]');
        button.disabled = true;
        button.textContent = form.closest('header') ? 'Déconnexion…' : 'Connexion…';
    });
}

window.addEventListener('pageshow', event => {
    if (event.persisted) location.reload();
});
