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
    form.addEventListener('submit', event => {
        if (event.defaultPrevented) return;
        const button = form.querySelector('[type=submit]');
        button.disabled = true;
        button.textContent = button.dataset.busy || (form.closest('header') ? 'Déconnexion…' : 'Connexion…');
    });
}

window.addEventListener('pageshow', event => {
    if (event.persisted) location.reload();
});

const refresh = document.getElementById('refresh');
if (refresh) {
    const syncNavigation = () => {
        for (const link of document.querySelectorAll('nav a')) {
            if (link.hash === (location.hash || '#overview')) {
                link.setAttribute('aria-current', 'location');
            } else {
                link.removeAttribute('aria-current');
            }
        }
    };
    syncNavigation();
    window.addEventListener('hashchange', syncNavigation);
    refresh.addEventListener('click', event => {
        if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
        refresh.setAttribute('aria-busy', 'true');
        refresh.textContent = 'Actualisation…';
    });
}
