// Fotos des Spiels mit Funden und Ideen der Bild-KI, je Karte zum Aufklappen.
(() => {
  const base = 'https://raw.githubusercontent.com/' + document.body.dataset.repo + '/main/optik/';
  const FILES = { 'Startbildschirm': '1-start', 'Laufendes Spiel': '2-spiel', 'Laufendes Spiel (zweite Kameraansicht)': '2b-kamera2', 'Pausenmenue': '3-pause',
    'Spielende (verloren)': '4-ende' };
  const make = (tag, text) => Object.assign(document.createElement(tag), { textContent: text || '' });

  async function fill(box, id) {
    const response = await fetch(base + id + '/report.md', { cache: 'no-cache' });
    if (!response.ok) {
      box.append(make('p', 'Noch keine Prüfung. Sie kommt mit der nächsten Bau-Runde.'));
      return;
    }
    const sections = (await response.text()).split(/^## /m).slice(1);
    for (const section of sections) {
      const [title, ...rest] = section.split('\n');
      const text = rest.join('\n').trim();
      box.append(make('h4', title === 'Pausenmenue' ? 'Pausenmenü' : title));
      if (FILES[title]) {
        const image = make('img');
        image.src = base + id + '/' + FILES[title] + '.jpg';
        image.alt = title;
        image.loading = 'lazy';
        box.append(image);
      }
      const findings = make('p', text);
      findings.className = 'findings';
      box.append(findings);
    }
  }

  document.querySelectorAll('article[data-game]').forEach(card => {
    const box = make('details');
    box.className = 'optik';
    box.append(make('summary', '📷 Fotos und KI-Befunde'));
    box.addEventListener('toggle', () => {
      if (!box.open || box.dataset.loaded) return;
      box.dataset.loaded = 'yes';
      fill(box, card.dataset.game).catch(() => {
        delete box.dataset.loaded;
      });
    });
    card.append(box);
  });
})();
