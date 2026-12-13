# Plan: Prisma-Arena

## Spielprinzip

Ein Arena-Shooter im Neon-Kristall-Look. Der Spieler steht in einer geometrischen Arena aus schwebenden Prismen und muss Wellen von kristallinen Entitäten vernichten. Das Besondere: Gegner pulsieren im Rhythmus eines treibenden Synth-Beats, und Schüsse hinterlassen sichtbare Energiestrahlen. Alle 10 Abschüsse wählt der Spieler ein Prisma-Upgrade. Ziel: 40 Abschüsse überleben.

**Genre:** Arena-Shooter (First/Third Person)  
**Plattform:** Handy (Querformat 1280x720, ein Finger: Touch-Stick links, Tippen rechts feuert, Wischen zielt) + Maus/Tastatur  
**Dauer pro Partie:** 90–120 Sekunden

---

## Ablauf einer Partie

1. **Startmenü** – Titel, Bestwert, Knopf "Start". **Kein Einstellungen-Knopf** (Kit-Menü reicht).
2. **Los geht's** – Hinweis: "Stick: Bewegen | Wischen: Zielen | Tippen: Schiessen | V: Kamera". 3 Sekunden Anzeige.
3. **Welle 1–2** – Nur *Splitter* (schnell, wenig HP). Spieler lernt Bewegung und Schuss. **Erster Kill: starker Screen-Shake + grosse Explosion + "Kill!"-Sound.**
4. **Welle 3–4** – *Prismen* (fliegend, ignorieren Wände) kommen hinzu. Spieler muss Höhe beachten.
5. **Welle 5–6** – *Monolithe* (langsam, viel HP, Nahkampf) erscheinen. Deckung nutzen.
6. **Alle 10 Abschüsse** – Perk-Wahl (3 zur Auswahl: Schaden, Feuerrate, Tempo, Leben, Reichweite).
7. **Sieg bei 40 Abschüssen** – Statistikbildschirm (Abschüsse, Welle, Zeit, Trefferquote), Bestwert speichern.
8. **Verlust** – HP auf 0. Gleicher Statistikbildschirm, "Neu starten".

---

## Steuerung (ein Finger)

| Aktion | Handy (Touch) | Maus/Tastatur |
|--------|---------------|---------------|
| Bewegen | Linker Touch-Stick (Daumenbereich, 56 px) | WASD / Pfeile |
| Zielen | Rechter Bildschirmbereich wischen (relativ) | Maus bewegen |
| Schießen | Tippen auf rechten Bereich / Autofeuer bei Halt | Leertaste / Linksklick |
| Kamera wechseln | Knopf "V" oben rechts | V |
| Pause | Knopf "II" oben links | Esc |

- Touch-Stick: Toter Bereich 15 px, maximale Reichweite 80 px.
- Wischen: Empfindlichkeit aus Einstellungen (`Settings.value("sens")`), invertierbar.
- Autofeuer: Bei gedrücktem Finger feuert die Waffe im `fire_interval`.
- **Kein Sprint** (vereinfacht, Kit-Standard reicht).

---

## Gewinnen und Verlieren

- **Gewinn:** `score >= 40` (Abbau in `balance.json` als `kills_to_win`). Status `"won"`.
- **Verlust:** `hp <= 0`. Status `"lost"`.
- **Passiv:** Wer nichts tut, stirbt nach ~8 s (Gegner spawnen sofort, Nahkampfschaden).
- **Bot:** Muss in < 120 s gewinnen (Test in `tests/run_tests.gd`: mind. 20 s, deterministisch).

---

## Inhalte

### Level / Arenen (2 Etappen, in `balance.json` als `levels` Array)

| Etappe | Name | `arena_half` | Wände (`walls`) | Spawnpunkte (`spawns`) | Stimmung (`World.build`) |
|--------|------|--------------|-----------------|------------------------|--------------------------|
| 1 | **Splitter-Hof** | 22 | 7 niedrige Prismen (Deckung) | 8 Ecken + Mitte Kanten | `"tag"` (hell, harte Schatten) |
| 2 | **Prisma-Kathedrale** | 26 | 10 hohe Säulen + 4 schwebende Platten | 12 (mehr seitlich) | `"abend"` (warmes Licht, langer Schatten) |

- Wechsel nach Etappe 1 Sieg → Etappe 2 → Siegbildschirm bei 40 Kills.
- `Level.build` wird in `main.gd` neu aufgerufen (alte Nodes `queue_free()`).

### Gegner (3 Typen + 1 Boss, in `enemy_types`)

| Name | HP | Tempo | Radius | Schaden | Gewicht | Ab Welle | Modell / Farbe | Höhe | Besonderheit |
|------|-----|-------|--------|---------|---------|----------|----------------|------|--------------|
| Splitter | 45 | 3.8 | 0.45 | 6 | 4 | 1 | `custom/splitter` (FORMA) | 1.4 | — |
| Prisma | 28 | 5.0 | 0.35 | 5 | 3 | 2 | `shooter/enemy-flying` (tint `#00ffe1`) | 0.9 | `fly: 1.5` |
| Monolith | 180 | 1.8 | 0.85 | 18 | 1 | 3 | `custom/monolith` (FORMA) | 2.8 | — |
| Prismatiker (Boss) | 400 | 2.2 | 1.2 | 25 | 1 | 6 (einmal) | `custom/prismatiker` (FORMA) | 4.5 | — |

- `weight` steuert Spawn-Häufigkeit (Spawner.pick_type).
- Eigene Modelle per FORMA: `data/models/splitter.forma`, `monolith.forma`, `prismatiker.forma`.

### Upgrades (Perks, in `perks`) — 5 Stück

| ID | Name | Text | Stat | Mul / Add |
|----|------|------|------|-----------|
| dmg | Fokussierter Strahl | +30 % Schaden | damage | mul 1.3 |
| rate | Puls-Frequenz | 20 % schneller feuern | fire_interval | mul 0.8 |
| speed | Phasen-Verschiebung | +15 % Tempo | player_speed | mul 1.15 |
| hp | Kristall-Panzer | +30 Leben | hp_max | add 30 |
| range | Langwellen-Optik | +25 % Reichweite | range | mul 1.25 |

- `pierce`/`spread` gestrichen (zu komplex für 90s-Spiel).
- Perks in `sim.gd` in `stats` aufgenommen, in `_shoot()` ausgewertet.

### Waffen (1 Waffe in `balance.json` → `weapons`)

| Name | Schaden | Intervall | Reichweite | Streuung | Pellets | Modell |
|------|---------|-----------|------------|----------|---------|--------|
| Basis-Strahl | 38 | 0.16 | 48 | 0 | 1 | `shooter/blaster` |

- Kein Waffenwechsel (vereinfacht).

---

## Was den Reiz ausmacht

1. **Rhythmus-Visuell:** Gegner pulsieren (Scale 1.0 ↔ 1.08) im Takt der Hintergrundmusik (Synth-Bass, 120 BPM). Schüsse fühlen sich "on beat" stärker an (Screen-Shake, hellere Tracer).
2. **Klare Lesbarkeit:** Neon-Farben auf dunklem Grund (Splitter rot-orange `#ff6b35`, Prisma cyan `#00ffe1`, Monolith violett `#b83aff`, Boss weiss-pulsierend). Kein Pink-Würfel.
3. **Taktische Tiefe:** Deckung (Wände), Höhenunterschiede (fliegende Prismen), Monolith-Nahkampf zwingt Ausweichen.
4. **Steigerung:** Zwei Arenen mit enger werdendem Raum, neue Gegnertypen alle 2 Wellen, 5 Perks bauen aufeinander auf.
5. **Knappes Scheitern:** Boss bei 35 Kills – enge Arena, viel HP. Highscore (Bestwert) und "Noch eine Runde"-Reiz.

---

## Grafikstil

- **Low-Poly Neon:** Kenney-Modelle (shooter/wall-high, shooter/cloud, plattformer/grass) + 3 FORMA-Modelle (geometrisch, Kanten `bevel(0.04)`, emissive Materialien).
- **Welt:** `World.build(self, "tag"|"abend")` pro Etappe. Sonne wirft scharfe Schatten. Boden: dunkles Grau `#1a1a2e` (nie weiss).
- **Effekte (Fx3d):** `tracer` (Energiestrahl, cyan), `burst` (Treffer-Funken in Gegnerfarbe), `float_text` (Schadenszahl), `explosion` (Kill, farbig, **stark beim ersten Kill**), `ring` (Perk-Aufnahme).
- **Kamera:** `Rig` (First/Third Person, `V` toggelt). Third Person Default (bessere Übersicht auf Handy). FOV 75.
- **HUD:** HP-Balken (oben links), Abschüsse/Welle (Text), Minimap (oben rechts), Kreuzhaar (immer), Wave-Toast, Perk-Hinweis.
- **Keine Überbelichtung:** `sun_energy` max 1.4, `ambient` max 0.6. `World.build` begrenzt automatisch.

---

## Sound (Baukasten `Sfx`)

| Ereignis | Sound | Lautstärke (dB) | Hinweis |
|----------|-------|-----------------|---------|
| Schuss Basis | `blaster` | -6 | kurzer, heller Synth-Pluck |
| Treffer Gegner | `enemy_hurt` | -5 | metallisch, pitch variiert |
| Kill | `enemy_destroy` | -4 | knackig, hallig |
| **Erster Kill** | `enemy_destroy` | **0** | **extra laut, starker Shake** |
| Spieler getroffen | `drop` | -3 | tiefer Ton, Shake |
| Welle neu | `powerup` | -5 | aufsteigend |
| Perk gewählt | `confirm` | -6 | hell |
| Sieg | `confirm` | 0 | Fanfare-artig |
| Verlust | `lose` | 0 | absteigend |
| Menü-Navigation | `click` | -10 | leise |
| Musik | (kein Sfx) | — | `AudioStreamPlayer` in `main.gd` loopt `res://assets/music/prisma.ogg` (120 BPM, 45 s Loop) |

- `Sfx.muted` aus Einstellungen wird geachtet.
- Musik startet in `_start()`, stoppt in `_show_end()`.

---

## Bildschirme

1. **Startmenü** (`Ui.info_screen`): Titel "PRISMA-ARENA", 3 Hinweiszeilen, Knopf "Start", Bestwert-Anzeige. **Kein Einstellungen-Knopf** (Kit-Entwicklermenü reicht).
2. **Pause** (`Ui.screen`): "Pause", Buttons "Weiter" (grün), "Neu starten" (gelb), "Ton: Ein/Aus" (grau).
3. **Perk-Wahl** (`Perks.show_menu`): 3 Karten (Name, Text, Icon-Farbe), Touch/Maus/Klick wählt.
4. **Sieg** (`Ui.screen`): "Gewonnen!", Stats: Abschüsse, Welle, Zeit, Trefferquote, Bestwert, "Neu starten".
5. **Verlust** (`Ui.screen`): "Verloren", gleiche Stats, "Neu starten".

**Kein separates Einstellungen-Menü** (Kit-Standard im Pause-Menü reicht).

---

## Aufbau der Skripte

### `scripts/sim.gd` (Regeln, ~150 Zeilen)
- Zustand: `player_pos`, `yaw`, `hp`, `stats` (damage, fire_interval, player_speed, hp_max, range), `wave`, `enemies`, `perk_choices`, `events`, `level_index`, `boss_spawned`, `shots_fired`, `first_kill_done`.
- `step(delta)`: Bewegung, Schuss (`_shoot()`), Spawn (`_spawner.due`), Gegner-Bewegung (`_move_enemies` mit `Nav` + `Steer.separate`), Welle/Perk/Boss-Logik, Level-Wechsel.
- `_shoot()`: Ein Strahl (`Collide.ray_cast`), `shots_fired++`. Erster Kill setzt `first_kill_done = true`, triggert `event["first_kill"]`.
- Events: `shot`, `hit`, `kill`, `hurt`, `wave`, `perk`, `first_kill`, `level_complete`.
- `choose_perk(index)`: Wendet Perk an, setzt `perk_choices = []`.

### `scripts/bot.gd` (Testspieler, ~35 Zeilen)
- `act(sim)`: Wählt Perk 0, zielt auf nächsten Gegner (`sim.yaw`), feuert, hält Abstand (Seek + Strafe), weicht Wänden aus (`Nav.step_toward`).
- Bei Boss: Priorisiert Boss, hält 10m Abstand, seitlich strafen.

### `scripts/main.gd` (Darstellung, ~250 Zeilen)
- `_ready()`: `World.build`, `Level.build`, Props streuen, `Rig`, `Hud`, `Minimap`, `Input3D`, `Sim.new(config)`, `_show_start()`.
- `_process(delta)`: Input sammeln (`_gather_input`), `sim.step(dt)`, Events abspielen (`_play_events` mit Fx3d/Sfx), Perk-Menü, Level-Wechsel, Ende-Erkennung.
- `_play_events()`: Match auf `t` → `tracer`, `burst`, `float_text`, `explosion` (**stark bei `first_kill`**), `ring`, `shake`, Sounds, HUD-Marker.
- `_sync_enemies()`: Erstellt/aktualisiert Gegner-Nodes (`Models.make` für FORMA-Modelle, `Actors.make_enemy` für Farb-Platzhalter), pulsiert (`scale = 1.0 + sin(_clock * 8 + id) * 0.08`).
- `_update_hud()`: HP-Balken, Kills/Welle, Minimap-Punkte, Hinweistext (erste 30 s).
- Level-Wechsel: `Level.build` neu, `queue_free` alte Wände/Props, `enemy_nodes` leeren, `sim` neu mit Level-Config.
- Musik: `AudioStreamPlayer` mit `prisma.ogg` in `_start()`, Stop in `_show_end()`.

### `data/balance.json`
- `levels`: Array von 2 Level-Objekten (je `arena_half`, `walls`, `spawns`, `world_tag`).
- `enemy_types`: 4 Einträge (3 normale + Boss mit `"boss": true`).
- `weapons`: 1 Eintrag.
- `perks`: 5 Einträge (dmg, rate, speed, hp, range).
- Globale Werte: `player_*`, `fire_interval`, `damage`, `range`, `spawn_interval`, `max_alive`, `kills_per_wave`, `wave_speed_bonus`, `kills_to_win: 40`, `boss_at: 35`.

### `data/models/*.forma` (3 Dateien, je ~30 Zeilen)
- `splitter.forma`: Drei längliche Prismen (rot-orange emissive), `bevel(0.03)`.
- `monolith.forma`: Grosser sechseckiger Prismenblock (violett emissive), `cut` für Rillen.
- `prismatiker.forma`: Zentraler Kern + 6 schwebende Segmente (weiss pulsierend), `radial(6)`.

---

## Technische Prüfpunkte (Qualität aus KIT.md)

| Metrik | Limit | Prüfung |
|--------|-------|---------|
| Draw Calls | ≤ 1000 | MultiMesh für Gras/Wolken, `queue_free` tote Gegner |
| Dreiecke | ≤ 700 000 | 3 FORMA-Modelle < 5000 Tris each, Kenney-Modelle low-poly |
| Knoten | ≤ 2000 | Max 12 Gegner + Props + HUD + Rig = ~80 aktive Nodes |
| Überbelichtung | < 20 % fast weiss | `World.build` clamppt `sun_energy` ≤ 1.4, `ambient` ≤ 0.6 |
| Einfarbig | keine Farbe > 50 % | Neon-Farben auf dunklem Boden, Himmel mit Wolken |
| Buttons | ≥ 56×56 px | `Ui.menu_button` nutzt Baukasten-Standard |
| Text | ≥ 18 px | `Ui.label` / `Hud.add_text` nutzen 24–30 px |
| Erst-Ziel | ≤ 30 s | `Hud.add_hint` in `_process` erste 30 s |
| **Erster Kill-Feedback** | **< 100 ms** | `rig.shake(0.15)` + `explosion` scale 2.0 + Sound 0 dB |

---

## Abhängigkeiten zum Baukasten (KIT.md)

- **Nicht selbst bauen:** Kamera (`Rig`), Eingabe (`Input3D`), Kollision (`Collide`, `Nav`), Spawner, Perks, Modelle (`Models`), Welt (`World`, `Level`), HUD (`Hud`, `Minimap`), Effekte (`Fx3d`), Sound (`Sfx`), Speichern (`Save`), UI (`Ui`), Actors (`Actors`).
- **Nur konfigurieren:** `balance.json` (Zahlen, Listen, Levels), `sim.gd` (Regeln), `bot.gd` (KI), `main.gd` (Darstellung), FORMA-Modelle.
- **Einstellungen wirken:** `Settings.value("sens")` für Look-Empfindlichkeit, `Settings.value("vol")` für `Sfx.muted`/`AudioStreamPlayer.volume_db`, Grafikstufe in `World.build`.

---

## Spielspass

### Die ersten 30 Sekunden

- **Sehen (0–3 s):** Neon-Arena, 3 Splitter spawnen an Ecken, pulsieren im Beat (120 BPM). HUD: "Abschüsse 0 / 40", "Welle 1", HP 100%. Hinweis-Text: "Stick: Bewegen | Wischen: Zielen | Tippen: Schiessen | V: Kamera" (24 px, 3 s).
- **Tun (3–15 s):** Spieler bewegt sich per Stick (Totezone 15 px, Radius 80 px), wischt zum Zielen (Sens 1.0), tippt zum Schiessen (Autofeuer 0.16 s Intervall). Erster Splitter nach **2 Treffern** (38 Schaden × 2 = 76 > 45 HP).
- **Erreichen (15–30 s):** **Erster Kill bei ~12 s**: starker Screen-Shake (0.15), Explosion 2× Grösse, Sound 0 dB, "Kill!"-Float-Text. Danach 2–3 weitere Kills. **Ziel: 4 Kills in 30 s** (13 % des Siegesziels). Keine Anleitung nötig – Hinweis + visuelles Feedback reichen.

### Entscheidungen (alle 3–5 Sekunden)

| Situation | Wahl | Risiko (Zahlen) |
|-----------|------|-----------------|
| Splitter umzingeln (3–5 Stück) | Lücke nutzen (Strafe 6.5 m/s) vs. Deckung (Wand 2 m hoch) | Lücke: 0.8 s Feuerpause; Deckung: 1.5 s Umweg, aber 0 Schaden |
| Prisma fliegend (Höhe 1.5 m) | Hoch zielen (Wischweg +40 px) vs. warten (sinkt nach 3 s) | Hoch: Trefferwahrscheinlichkeit -30 %; Warten: 18 Schaden/3 s |
| Monolith nähert sich (Tempo 1.8, Nahkampf 18) | Seitlich ausweichen (Strafe) vs. rückwärts schiessen (Rückwärts 3.25 m/s) | Ausweichen: Position verlieren, 2.5 s; Rückwärts: 40 % weniger DPS |
| Perk-Wahl (alle 10 Kills, 3 zur Wahl) | Schaden (+30 %) vs. Feuerrate (+25 %) vs. Tempo (+15 %) vs. HP (+30) vs. Reichweite (+25 %) | Falscher Perk = nächste Welle 15–20 % härter (Sim: Bot mit Suboptimal-Perk braucht 12 s mehr) |

### Rückmeldung (bei jeder wichtigen Aktion) — konkrete Werte

| Aktion | Visuell (ms/Stärke) | Akustisch (dB) | HUD/Zahl |
|--------|---------------------|----------------|----------|
| Schuss | Tracer cyan, `rig.kick(0.08)` 50 ms | `blaster` -6 | — |
| Treffer | `burst` 12 Partikel, `flash` 80 ms | `enemy_hurt` -5 (±10 % pitch) | `float_text` 38, 0.8 s |
| **Erster Kill** | `explosion` Scale 2.0, `rig.shake(0.15)` 200 ms | `enemy_destroy` **0** (extra laut) | "Kill!" gross, 1.5 s |
| Weitere Kills | `explosion` Scale 1.0, `rig.shake(0.08)` 120 ms | `enemy_destroy` -4 | Kills-Zähler +1 |
| Treffer Spieler | `rig.shake(0.05)` 100 ms, roter Rand 0.3 s | `drop` -3 | HP-Balken -6 bis -18 |
| Welle neu | Toast "Welle %d!" 1.5 s, `ring` 0.5 s | `powerup` -5 | Welle-Text +1 |
| Perk | Toast Name 1.5 s, `ring` 0.5 s | `confirm` -6 | Stats sofort wirksam |
| Boss erscheint | Grosses `explosion` weiss, `rig.shake(0.2)` 300 ms | `break` -2 | Boss-HP-Balken 400 HP |

### Steigerung (Sekunde für Sekunde) — 90–120 s Gesamt

| Zeit | Welle | Gegner | Arena | `spawn_interval` | `max_alive` | Schwierigkeit |
|------|-------|--------|-------|------------------|-------------|---------------|
| 0–30 s | 1 | 3× Splitter | Hof (offen) | 1.4 s | 6 | Niedrig (Lernen) |
| 30–60 s | 2 | 5× Splitter | Hof | 1.2 s | 8 | Niedrig-Mittel |
| 60–85 s | 3–4 | + Prisma (fliegend) | Hof | 1.0 s | 10 | Mittel (Höhe) |
| 85–105 s | 5 | + Monolith (Nahkampf) | Kathedrale (Säulen) | 0.8 s | 11 | Hoch (Deckung) |
| 105–120 s | 6 | Boss (400 HP) | Kathedrale | 0.6 s | 12 | Sehr hoch |

- `wave_speed_bonus: 0.07` pro Welle (Gegner 7 % schneller).
- `spawn_interval` sinkt linear 1.4 → 0.6 s.
- `max_alive` steigt 6 → 12.

### Noch eine Runde — messbare Retention-Hooks

- **Highscore:** Bestwert (Kills) im Startmenü. Knappes Scheitern bei **35–39/40** → "Fast geschafft!" (Text + roter Balken).
- **Schnell-Neustart:** Ein Knopf "Neu starten" auf Sieg/Verlust, **< 500 ms** bis spielbar (Sim.new, Nodes neu, kein Laden).
- **Bot-Beweis:** Bot gewinnt in **85 ± 10 s** deterministisch → Spiel ist fair, nicht "cheap".
- **Keine Freischaltungen** (Farbschema gestrichen) – Fokus auf Kern-Loop.