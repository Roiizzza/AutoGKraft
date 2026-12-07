// Live-Status je Spiel. Quellen: oeffentliche GitHub-API (Laeufe) und die Dateien im Repo.
// Ohne Anmeldung erlaubt GitHub 60 API-Abfragen pro Stunde, daher Zwischenspeicher und langer Takt.
(() => {
  const repo = document.body.dataset.repo;
  const API = 'https://api.github.com/repos/' + repo;
  const RAW = 'https://raw.githubusercontent.com/' + repo + '/main/games/';
  const EVERY = 200000;
  const banner = document.getElementById('live');
  const cards = [...document.querySelectorAll('article[data-game]')];

  async function api(path, maxAge) {
    const key = 'gh:' + path;
    const old = JSON.parse(localStorage.getItem(key) || 'null');
    if (old && Date.now() - old.at < maxAge) return old.data;
    const response = await fetch(API + path, { cache: 'no-cache' });
    if (!response.ok) {
      if (old) return old.data;
      throw new Error(response.status);
    }
    const data = await response.json();
    localStorage.setItem(key, JSON.stringify({ at: Date.now(), data }));
    return data;
  }

  // Nur die benoetigten Felder behalten.
  async function jobs(run, maxAge) {
    const data = await api('/actions/runs/' + run.id + '/jobs?per_page=20', maxAge);
    return data.jobs.map(j => ({ name: j.name, status: j.status, conclusion: j.conclusion,
      steps: (j.steps || []).map(s => ({ name: s.name, status: s.status })) }));
  }

  const gameOf = list => {
    for (const job of list)
      for (const step of job.steps)
        if (step.name.startsWith('Spiel: ')) return step.name.slice(7).trim();
    return '';
  };

  function activity(list, planning) {
    const job = list.find(j => j.status === 'in_progress');
    if (!job) return 'Startet gerade';
    if (job.name === 'apply') return 'Änderung wird übernommen';
    if (job.name.startsWith('publish')) return 'Spiel wird veröffentlicht';
    if (job.name !== 'agent') return 'Runde wird abgeschlossen';
    const step = (job.steps.find(s => s.status === 'in_progress') || {}).name || '';
    if (step.includes('arbeitet')) return planning ? 'Nemotron plant das Spiel' : 'Nemotron schreibt Code';
    if (step.includes('Spieletester')) return 'Spieletester prüft den Plan';
    if (step.includes('kontrolliert')) return 'Nemotron prüft seine Arbeit';
    if (step.includes('repariert')) return 'Nemotron repariert Fehler';
    if (step.includes('est')) return 'Tests laufen';
    return 'Wird vorbereitet';
  }

  function ago(time) {
    const minutes = Math.max(0, Math.round((Date.now() - Date.parse(time)) / 60000));
    if (minutes < 60) return 'vor ' + minutes + ' Min';
    if (minutes < 2880) return 'vor ' + Math.round(minutes / 60) + ' Std';
    return 'vor ' + Math.round(minutes / 1440) + ' Tagen';
  }

  function outcome(run, list) {
    const when = ' (' + ago(run.updated_at) + ')';
    if (run.conclusion === 'cancelled') return ['bad', 'Letzte Runde abgebrochen' + when];
    if (list.some(j => j.name === 'apply' && j.conclusion === 'success'))
      return ['good', 'Letzte Runde erfolgreich' + when];
    if (list.some(j => j.conclusion === 'failure')) return ['bad', 'Letzte Runde fehlgeschlagen' + when];
    return ['bad', 'Letzte Runde nicht bestanden' + when];
  }

  async function raw(path) {
    const response = await fetch(RAW + path, { cache: 'no-cache' });
    return response.ok ? response.text() : '';
  }

  // Aufgabenstand direkt aus dem Repo, auch wenn die Seite noch nicht neu gebaut wurde.
  async function repoState(id) {
    const [backlog, attempts] = await Promise.all([raw(id + '/BACKLOG.md'), raw(id + '/attempts.json')]);
    const lines = backlog.split('\n');
    const count = mark => lines.filter(l => l.startsWith('- [' + mark + ']')).length;
    const next = lines.find(l => l.startsWith('- [ ] ')) || '';
    let failed = 0;
    try { failed = JSON.parse(attempts).count || 0; } catch (error) { /* keine Fehlversuche */ }
    return { done: count('x'), todo: count(' '), skipped: count('!'), failed,
      task: next.slice(6).replace(/\*\*/g, '').split(/ — |: /).slice(0, 2).join(': ').slice(0, 70) };
  }

  function paint(card, kind, text, detail) {
    const box = card.querySelector('.live');
    box.className = 'live ' + kind;
    box.textContent = text;
    if (detail) box.append(Object.assign(document.createElement('small'), { textContent: detail }));
  }

  async function update() {
    const states = {};
    await Promise.all(cards.map(async card => {
      const state = states[card.dataset.game] = await repoState(card.dataset.game);
      const total = state.done + state.todo + state.skipped;
      if (!total) return;
      const bar = card.querySelector('progress');
      bar.max = total;
      bar.value = state.done;
      card.querySelector('.count').textContent = state.done + ' von ' + total + ' Aufgaben erledigt'
        + (state.skipped ? ', ' + state.skipped + ' übersprungen' : '');
    }));

    // Warteschlange: Platz je offenem Spiel, Knopf zum Vorziehen.
    const response = await fetch(RAW.replace('/games/', '/queue.txt'), { cache: 'no-cache' });
    const listed = response.ok ? (await response.text()).split(/\s+/).filter(Boolean) : [];
    const rank = id => (listed.includes(id) ? listed.indexOf(id) : 99);
    const waiting = cards.map(c => c.dataset.game).filter(id => states[id].todo).sort((a, b) => rank(a) - rank(b));
    for (const card of cards) {
      const place = waiting.indexOf(card.dataset.game);
      card.querySelector('.queue').textContent = place < 0 ? ''
        : 'Platz ' + (place + 1) + ' in der Warteschlange';
      card.querySelector('.first').hidden = place < 1;
    }

    const all = (await api('/actions/workflows/loop.yml/runs?per_page=12', EVERY - 5000)).workflow_runs
      .filter(r => r.conclusion !== 'skipped')
      .map(r => ({ id: r.id, status: r.status, conclusion: r.conclusion,
        started: r.run_started_at, updated_at: r.updated_at }));
    const active = all.find(r => r.status === 'in_progress') || all.find(r => r.status !== 'completed');
    const activeJobs = active ? await jobs(active, EVERY - 5000) : [];
    const working = gameOf(activeJobs);

    // Je Spiel die juengste abgeschlossene Runde suchen (Ergebnisse aendern sich nicht mehr).
    const last = {};
    for (const run of all.filter(r => r.status === 'completed').slice(0, 6)) {
      const list = await jobs(run, Infinity);
      const id = gameOf(list);
      if (id && !last[id]) last[id] = outcome(run, list);
    }

    for (const card of cards) {
      const id = card.dataset.game, state = states[id];
      const failed = state.failed ? state.failed + ' von 5 Versuchen ohne Erfolg' : '';
      if (id === working) {
        const planning = state.task.startsWith('Planen');
        paint(card, 'busy', activity(activeJobs, planning) + ' · ' + ago(active.started).replace('vor ', 'seit '),
          state.task);
      } else if (!state.todo) {
        paint(card, 'good', 'Fertig', '');
      } else if (last[id]) {
        paint(card, last[id][0], last[id][1], failed || 'Als Nächstes: ' + state.task);
      } else {
        paint(card, 'idle', 'Wartet', failed || 'Als Nächstes: ' + state.task);
      }
    }

    // Stopp-Schalter: ein offenes Issue "Stopp" des Besitzers haelt den Loop an.
    const owner = repo.split('/')[0];
    const commands = (await api('/issues?state=open&per_page=30', 600000))
      .filter(i => i.user.login === owner).map(i => i.title.trim().toLowerCase());
    const stopped = commands.includes('stopp') && !commands.includes('weiter');
    const toggle = document.getElementById('switch');
    toggle.textContent = stopped ? '▶ Loop fortsetzen' : '⏸ Loop anhalten';
    toggle.href = 'https://github.com/' + repo + '/issues/new?title='
      + (stopped ? 'Weiter&body=Loop%20fortsetzen' : 'Stopp&body=Loop%20anhalten');

    const title = id => {
      const card = cards.find(c => c.dataset.game === id);
      return card ? card.querySelector('h3').textContent : id;
    };
    if (stopped) {
      banner.className = 'live bad';
      banner.textContent = active ? 'Angehalten: die laufende Runde wird noch beendet.'
        : 'Angehalten. Mit „Loop fortsetzen“ geht es weiter.';
    } else if (active) {
      banner.className = 'live busy';
      banner.textContent = working ? 'Läuft: ' + title(working) + ' – ' + activity(activeJobs, false)
        : 'Eine Runde läuft: ' + activity(activeJobs, false);
    } else {
      banner.className = 'live idle';
      banner.textContent = Object.values(states).some(s => s.todo)
        ? 'Gerade läuft nichts. Der Zeitplan startet spätestens alle 2 Stunden neu.'
        : 'Alle Spiele sind fertig.';
    }
    banner.append(Object.assign(document.createElement('small'),
      { textContent: 'Stand ' + new Date().toLocaleTimeString('de-DE', { hour: '2-digit', minute: '2-digit' }) }));
  }

  let lastUpdate = 0;
  function tick() {
    if (document.hidden || Date.now() - lastUpdate < EVERY) return;
    lastUpdate = Date.now();
    update().catch(() => {
      banner.className = 'live idle';
      banner.textContent = 'Status gerade nicht abrufbar. Neuer Versuch in wenigen Minuten.';
    });
  }
  tick();
  setInterval(tick, 10000);
  document.addEventListener('visibilitychange', tick);
})();
