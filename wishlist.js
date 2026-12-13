(() => {
  const status = document.querySelector('#status');
  const list = document.querySelector('#books');
  const updated = document.querySelector('#updated');
  const shareId = new URLSearchParams(location.search).get('id') || '';
  const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

  function showError(message) {
    status.textContent = message;
    status.classList.add('error');
  }

  async function loadWishlist() {
    const config = window.AEHLIC_SUPABASE || {};
    if (!uuid.test(shareId)) {
      showError('Este enlace no es válido. Pídele a quien lo compartió que copie el enlace desde Aehlic.');
      return;
    }
    if (!/^https:\/\//.test(config.url || '') || !config.anonKey) {
      showError('La lista todavía no está configurada. Inténtalo más tarde.');
      return;
    }

    let response;
    try {
      response = await fetch(`${config.url.replace(/\/$/, '')}/rest/v1/rpc/aehlic_get_public_wishlist`, {
        method: 'POST',
        cache: 'no-store',
        referrerPolicy: 'no-referrer',
        headers: {
          apikey: config.anonKey,
          Authorization: `Bearer ${config.anonKey}`,
          'Content-Type': 'application/json'
        },
        body: JSON.stringify({ p_share_id: shareId })
      });
    } catch {
      showError('No se pudo conectar para cargar la lista. Revisa tu conexión e inténtalo de nuevo.');
      return;
    }

    if (!response.ok) {
      showError('No se pudo cargar la lista. Puede que todavía no esté disponible; prueba de nuevo más tarde.');
      return;
    }

    let result;
    try {
      result = await response.json();
    } catch {
      showError('La respuesta de la lista no tiene un formato válido.');
      return;
    }
    if (!result || !Array.isArray(result.books)) {
      showError('Esta lista ya no está disponible.');
      return;
    }

    list.replaceChildren(...result.books.map(book => {
      const item = document.createElement('li');
      item.className = 'book';
      const title = document.createElement('h2');
      title.textContent = String(book.title || '');
      item.append(title);
      if (book.author) {
        const author = document.createElement('p');
        author.textContent = String(book.author);
        item.append(author);
      }
      return item;
    }));

    status.textContent = result.books.length
      ? `${result.books.length} libro${result.books.length === 1 ? '' : 's'} en la lista`
      : 'La lista está vacía por ahora.';
    list.hidden = result.books.length === 0;
    if (result.updated_at) {
      const date = new Date(result.updated_at);
      if (Number.isFinite(date.getTime())) {
        updated.textContent = `Actualizada: ${date.toLocaleString('es')}`;
        updated.hidden = false;
      }
    }
  }

  loadWishlist();
})();
