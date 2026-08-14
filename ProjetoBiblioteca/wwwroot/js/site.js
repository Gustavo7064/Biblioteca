document.addEventListener('DOMContentLoaded', () => {
  document.querySelectorAll('form.favorite-form').forEach((form) => {
    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const button = form.querySelector('button.book-fav');
      if (!button || button.disabled) return;

      const originalLabel = button.getAttribute('aria-label') || '';
      button.disabled = true;
      form.classList.add('is-saving');

      try {
        const response = await fetch(form.action, {
          method: 'POST',
          body: new FormData(form),
          headers: { 'X-Requested-With': 'XMLHttpRequest' },
          credentials: 'same-origin'
        });
        const data = await response.json();
        if (!response.ok || !data.success) throw new Error('Não foi possível atualizar o favorito.');

        const favorited = data.favorited === true;
        button.classList.toggle('is-active', favorited);
        button.textContent = favorited ? '♥' : '♡';
        button.setAttribute('aria-pressed', favorited ? 'true' : 'false');
        button.setAttribute('aria-label', favorited ? originalLabel.replace('Adicionar', 'Remover') : originalLabel.replace('Remover', 'Adicionar'));

        const actionName = favorited ? 'Desfavoritar' : 'Favoritar';
        const base = form.action.substring(0, form.action.lastIndexOf('/') + 1);
        form.action = `${base}${actionName}`;
      } catch (error) {
        console.error(error);
      } finally {
        button.disabled = false;
        form.classList.remove('is-saving');
      }
    });
  });

  document.querySelectorAll('form').forEach((form) => {
    form.addEventListener('submit', () => {
      const button = form.querySelector('button[type="submit"]');
      if (button && button.classList.contains('btn-borrow')) {
        button.disabled = true;
        button.textContent = 'Adicionando';
      }
    });
  });

  document.querySelectorAll('a[href^="#"]').forEach((link) => {
    link.addEventListener('click', (event) => {
      const target = document.querySelector(link.getAttribute('href'));
      if (target) {
        event.preventDefault();
        target.scrollIntoView({ behavior: 'smooth', block: 'start' });
      }
    });
  });
});
