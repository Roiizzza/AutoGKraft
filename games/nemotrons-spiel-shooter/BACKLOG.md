# Backlog: Kristall-Kavernen

## Etappe 0: Daten & Modelle (Fundament) – 7 Aufgaben

- [ ] **Aufgabe 0.1: balance.json – Struktur (Levels, Enemy-Types, Perks, Top-Level)**  
  `data/balance.json` anlegen: `levels[3]` (je: arena_half, walls[], spawns[][], spawn_interval, max_alive, theme), `enemy_types[4]` (name, hp, speed, radius, damage, weight, from_wave, model, height, fly?, behavior), `perks[6]` (id, name, text, stat, mul|add), Top-Level: `pierce:0`, `regen:0`, `kills_to_win:50`, `boss_at:50`, `kills_per_wave:10`, `wave_speed_bonus:0.08`.  
  *Erledigt, wenn:* `testen` läuft ohne JSON-Fehler, Bot startet (alte Sim-Logik).

- [ ] **Aufgabe 0.2: balance.json – Werte füllen (konkrete Zahlen für alle 3 Level + 4 Typen + 6 Perks)**  
  Tabelle aus PLAN.md 1:1 eintragen: L1 arena_half 22 / 7 Kisten / spawn_interval 1.5 / max_alive 4 / theme "tag", L2 18/9/1.2/6/"nebel", L3 16/5/1.0/8/"nacht". Enemy: Krabbler 50/3.2/0.45/6/4/1/character/#cc4444/seek, Drohne 28/5.0/0.35/5/2/2/enemy-flying/1.5/fly, Golem 180/1.8/0.85/18/1/3/character/#00ffff33/2.8/strafe, Boss 800/1.2/1.6/25/-/10/custom/kristall_waechter/3.5/seek+strafe. Perks: dmg/rate/speed/hp/pierce/regen wie PLAN.md.  
  *Erledigt, wenn:* `testen` ok, Spawn-Intervalle & Wellen-Timing stimmen (Bot ~69 s wie vorher).

- [ ] **Aufgabe 0.3: FORMA – Kristall-Kern (Deko/Ziel, alle 3 Level)**  
  `data/models/kristall_kern.forma`: pulsierender Oktaeder (revolve), 3 rotierende Ringe (torus), emissive `#00ffff66`, ~1200 Dreiecke.  
  *Erledigt, wenn:* `testen` ohne FORMA-Fehler, `Models.make("custom/kristall_kern", 2.5)` lädt.

- [ ] **Aufgabe 0.4: FORMA – Kristall-Wächter (Boss, Welle 10)**  
  `data/models/kristall_waechter.forma`: massiver Torso (box+bevel), 3 rotierende Ringe (torus, radial array), Core (sphere emissive `#ff00ff`), 4 Beine (cyl), Höhe 3.5 m, ~3800 Dreiecke.  
  *Erledigt, wenn:* `testen` ok, Boss modelliert (kein rosa Würfel).

- [ ] **Aufgabe 0.5: Kenney Golem – skaliert 2.8, getönt #00ffff33 emissive**  
  `Models.make("plattformer/character", 2.8)` + `Models.tint(Color("#00ffff33"))` + emissive. Keine FORMA.  
  *Erledigt, wenn:* Golem in main.gd korrekt erstellt, visuell unterscheidbar von Krabbler.

- [ ] **Aufgabe 0.6: Kenney Drohne – shooter/enemy-flying unverändert (fly=1.5)**  
  `Models.make("shooter/enemy-flying")` Standard. In sim.gd `fly: 1.5` + `behavior: "fly"` (ignoriert Wände).  
  *Erledigt, wenn:* Drohne fliegt über Wände, Ramm-Angriff funktioniert.

- [ ] **Aufgabe 0.7: Props – Kern in Mitte + 8 Kristall-Cluster (Seed 7)**  
  `main.gd` `_scatter_props`: Kern `custom/kristall_kern` (0,0,h=2.5) + 8 zufällige Cluster `plattformer/brick` skaliert 0.8–1.2, getönt `#00ffff44`.  
  *Erledigt, wenn:* Kern + Deko sichtbar, deterministisch (Seed 7), keine rosa Würfel.

## Etappe 1: Core spielbar – 1 Aufgabe (danach komplettes Spiel lauffähig)

- [ ] **Aufgabe 1.1: sim.gd + bot.gd + main.gd – Komplettes Spiel (Win/Lose, 3 Level, Boss, Perks)**  
  **sim.gd (~220 Z):** `_init` liest `levels[0]`, `stats` mit `pierce`/`regen` (0). `_spawn()` nutzt Level-Daten, Welle alle 10 Kills. `_move_enemies()`: `seek` (Krabbler), `fly` (Drohne, ignoriert Wände), `strafe` (Golem, Distanz 6–8 m) + `wave_speed_bonus` 0.08/Welle. `_shoot()`: Raycast-Schleife `pierce+1` Treffer. Regeneration `hp += regen*delta`. Boss bei Welle 10: Phase 0 seek/rammen 30s, Phase 1 strafe + `boss_shot` alle 2s, HP 800. Perk-Wahl bei `kills%10==0 & kills<50`: `Perks.pick(3)`, `status="perk_pick"`, `choose_perk(i)` wendet auf `stats` an. Level-Wechsel: `won` & `level_index<2` → `level_index++`, `wave=1`, `enemies.clear()`, `events.append({t:"level_up"})`, `status="playing"` (HP/Stats/Perks behalten).  
  **bot.gd (~50 Z):** Ziel = nächster Gegner (Distanz), Boss priorisieren. `Steer.seek`/`strafe`/`separate`. Perk Index 0.  
  **main.gd (~280 Z):** `_ready`: config laden, `World.build("tag")`, `Level.build(level0)`, Props (Kern + 8 Cluster), `Rig`+Viewmodel, `Input3D`, `Sim.new`. `_scatter_props` Seed 7. Events: `shoot`→`tracer`+`kick`, `hit`→`burst`+`flash`+`float_text`+`hit_marker`, `kill`→`explosion`+`ring`, `hurt`→`hurt`+`shake(0.08)`, `boss_shot`→magenta `tracer`, `level_up`→Toast+`World`/`Level` neu+Props `queue_free`+neu. Boss-HUD Balken unten Mitte. Enemy-Modelle: `type.model` String → `Models.make("custom/...", h)` ELSE `Actors.make_enemy(Color)`. Golem: Kenney `character` skaliert 2.8 getönt. Boss `tint` Phase 0 `#ffffff` / Phase 1 `#ff00ff`. Menüs: `_show_start` (Bestwert Gold 48px + "Start"), `_pause` ("Weiter"/"Neu starten"), `_perk_chosen` (3 Karten, 1/2/3+Tap, Toast+`powerup`), `_show_end` (1 Bildschirm, bedingter Text Sieg/Niederlage, Stats, Level, "Neu starten"). Touch: Deadzone 0.15, Autofeuer 0.3s Hold.  
  *Betrifft:* `sim.gd`, `bot.gd`, `main.gd`, `balance.json`, FORMA 0.2/0.3  
  *Erledigt, wenn:* **`testen` → BOT aktiv: `status="won"`, `score=50`, `seconds=180..240`, 5× deterministisch. Spiel komplett spielbar: 3 Level, Boss, 4 Perks, Win/Lose, Highscore, Freischaltung, Touch+Tastatur.**

## Etappe 2: Spielgefühl – 1 Aufgabe (direkt nach Core)

- [ ] **Aufgabe 2.1: Spielgefühl – Tempo, Steuerung, Effekte abstimmen**  
  `balance.json`: `player_speed`, `fire_interval`, `damage`, `enemy_hit_interval`, `spawn_interval*`, `wave_speed_bonus` tunen: **erste 15 s → 3 Kills** (Bot 11 s), **Welle 2 (15 s) Drohne spürbar**, **Welle 3 (30 s) Golem fordernd fair**, **Boss ~60 s** (Phase 0 30s, Phase 1 30s). `main.gd`: `rig.shake(0.08)` Treffer, `rig.kick()` Schuss, Partikel `tracer`/`burst`/`explosion`/`ring` sichtbar. Touch: `Input3D` Deadzone 0.15, Autofeuer Hold >0.3 s. Perk-Wirkung sofort spürbar (Schaden +25% → Kill-Time -20%, Pierce → 2 Ziele).  
  *Betrifft:* `balance.json`, `main.gd`, `sim.gd`  
  *Erledigt, wenn:* **Spiel "knackig", kein Input-Lag, Treffer spürbar (Shake+Hit-Marker+Sound), Bot gewinnt Level 1 in 180–240 s, 5× deterministisch, erste 15 s 3 Kills.**

## Etappe 3: Polish & Validierung – 3 Aufgaben

- [ ] **Aufgabe 3.1: Balancing & Schwierigkeitskurve validieren (10 Bot-Runs Level 1–3)**  
  `balance.json` finales Tuning. 10 Bot-Runs (`testen` wiederholt) → **Median-Zeit Level 1: 210 s, Level 2: 230 s, Level 3: 250 s**, Sieg-Rate 100%, keine Wellen-Lücken (>8 s ohne Spawn). Level 2 `spawn_interval` ×0.8, Level 3 ×0.6 prüfen.  
  *Betrifft:* `balance.json`, `sim.gd` (nur Zahlen)  
  *Erledigt, wenn:* **10/10 Bot-Siege alle 3 Level, Zeiten 180–280 s, Kurve stetig, keine Lücken.**

- [ ] **Aufgabe 3.2: Determinismus & Randfälle prüfen (5× testen)**  
  `testen` 5×: identische Bot-Ergebnisse (score, seconds, status). Edge-Cases: Perk-Wahl während Boss (nicht möglich, `kills<50`), Level-Up bei exakt `kills_to_win` (Sim: `won` vor Level-Up), `pierce=0` Default (keine Schleife), `sim.events.clear()` in `_play_events`.  
  *Betrifft:* `sim.gd`, `main.gd`  
  *Erledigt, wenn:* `testen` 5× `RESULT: OK`, keine Log-Fehler, 5× identische JSON-Ausgabe.

- [ ] **Aufgabe 3.3: Metadaten finalisieren**  
  `game.json`: Titel & Beschreibung prüfen. `PLAN.md` Zahlen nach Balancing anpassen (echte Bot-Zeiten). `.loop/summary.txt` Commit-Titel formulieren.  
  *Betrifft:* `game.json`, `PLAN.md`, `.loop/summary.txt`  
  *Erledigt, wenn:* Alle Dateien konsistenz, Commit-Titel fertig, `PLAN.md` Zahlen = echte Bot-Messwerte.

**Gesamt: 12 Aufgaben** (max 30), alle atomar, in Abhängigkeitsreihenfolge. **Core = 1 Aufgabe (1.1), Spielgefühl direkt danach (2.1).** Nach Aufgabe 1.1 läuft das Spiel **komplett** (Win/Lose, 3 Level, Boss, Perks, Highscore, Freischaltung, Touch+Tastatur).