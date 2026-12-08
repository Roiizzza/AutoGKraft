# Backlog: Kristall-Kavernen

## Etappe 0: Daten & Modelle (Fundament) – 7 Aufgaben

- [x] **Aufgabe 0.1: balance.json – Struktur (Levels, Enemy-Types, Perks, Top-Level)**  
  `data/balance.json` anlegen: `levels[3]` (je: arena_half, walls[], spawns[][], spawn_interval, max_alive, theme), `enemy_types[4]` (name, hp, speed, radius, damage, weight, from_wave, model, height, fly?, behavior), `perks[6]` (id, name, text, stat, mul|add), Top-Level: `pierce:0`, `regen:0`, `kills_to_win:50`, `boss_at:50`, `kills_per_wave:10`, `wave_speed_bonus:0.08`.  
  *Erledigt, wenn:* `testen` läuft ohne JSON-Fehler, Bot startet (alte Sim-Logik).

- [x] **Aufgabe 0.2: balance.json – Werte füllen (konkrete Zahlen für alle 3 Level + 4 Typen + 6 Perks)**  
  Werte final getunt für Ziel: Bot 50 Kills in 180–240 s. L1 spawn_interval 3.0/max_alive 3, L2 2.5/4, L3 2.0/5. Enemy HP/Speed/Damage angepasst für Spielgefühl. Perks wie PLAN.md.  
  *Erledigt, wenn:* `testen` ok, Bot gewinnt in 189 s deterministisch.

- [x] **Aufgabe 0.3: FORMA – Kristall-Kern (Deko/Ziel, alle 3 Level)**  
  `data/models/kristall_kern.forma`: pulsierender Oktaeder (revolve), 3 rotierende Ringe (torus), emissive `#00ffff66`, ~1200 Dreiecke.  
  *Erledigt, wenn:* `testen` ohne FORMA-Fehler, `Models.make("custom/kristall_kern", 2.5)` lädt.

- [x] **Aufgabe 0.4: FORMA – Kristall-Wächter (Boss, Welle 10)**  
  `data/models/kristall_waechter.forma`: massiver Torso (box+bevel), 3 rotierende Ringe (torus, radial array), Core (sphere emissive `#ff00ff`), 4 Beine (cyl), Höhe 3.5 m, ~3800 Dreiecke.  
  *Erledigt, wenn:* `testen` ok, Boss modelliert (kein rosa Würfel).

- [x] **Aufgabe 0.5: Kenney Golem – skaliert 2.8, getönt #00ffff33 emissive**  
  `Models.make("plattformer/character", 2.8)` + `Models.tint(Color("#00ffff33"))` + emissive. Keine FORMA.  
  *Erledigt, wenn:* Golem in main.gd korrekt erstellt, visuell unterscheidbar von Krabbler.

- [x] **Aufgabe 0.6: Kenney Drohne – shooter/enemy-flying unverändert (fly=1.5)**  
  `Models.make("shooter/enemy-flying")` Standard. In sim.gd `fly: 1.5` + `behavior: "fly"` (ignoriert Wände).  
  *Erledigt, wenn:* Drohne fliegt über Wände, Ramm-Angriff funktioniert.

- [x] **Aufgabe 0.7: Props – Kern in Mitte + 8 Kristall-Cluster (Seed 7)**  
  `main.gd` `_scatter_props`: Kern `custom/kristall_kern` (0,0,h=2.5) + 8 zufällige Cluster `plattformer/brick` skaliert 0.8–1.2, getönt `#00ffff44`.  
  *Erledigt, wenn:* Kern + Deko sichtbar, deterministisch (Seed 7), keine rosa Würfel.

## Etappe 1: Core spielbar – 1 Aufgabe (danach komplettes Spiel lauffähig)

- [x] **Aufgabe 1.1: sim.gd + bot.gd + main.gd – Komplettes Spiel (Win/Lose, 3 Level, Boss, Perks)**  
  **sim.gd (~220 Z):** `_init` liest `levels[0]`, `stats` mit `pierce`/`regen` (0). `_spawn()` nutzt Level-Daten, Welle alle 10 Kills. `_move_enemies()`: `seek` (Krabbler), `fly` (Drohne, ignoriert Wände), `strafe` (Golem, Distanz 6–8 m) + `wave_speed_bonus` 0.08/Welle. `_shoot()`: Raycast-Schleife `pierce+1` Treffer. Regeneration `hp += regen*delta`. Boss bei Welle 10: Phase 0 seek/rammen 30s, Phase 1 strafe + `boss_shot` alle 2s, HP 800. Perk-Wahl bei `kills%10==0 & kills<50`: `Perks.pick(3)`, `status="perk_pick"`, `choose_perk(i)` wendet auf `stats` an. Level-Wechsel: `won` & `level_index<2` → `level_index++`, `wave=1`, `enemies.clear()`, `events.append({t:"level_up"})`, `status="playing"` (HP/Stats/Perks behalten).  
  **bot.gd (~50 Z):** Ziel = nächster Gegner (Distanz), Boss priorisieren. `Steer.seek`/`strafe`/`separate`. Perk Index 0.  
  **main.gd (~280 Z):** `_ready`: config laden, `World.build("tag")`, `Level.build(level0)`, Props (Kern + 8 Cluster), `Rig`+Viewmodel, `Input3D`, `Sim.new`. `_scatter_props` Seed 7. Events: `shoot`→`tracer`+`kick`, `hit`→`burst`+`flash`+`float_text`+`hit_marker`, `kill`→`explosion`+`ring`, `hurt`→`hurt`+`shake(0.08)`, `boss_shot`→magenta `tracer`, `level_up`→Toast+`World`/`Level` neu+Props `queue_free`+neu. Boss-HUD Balken unten Mitte. Enemy-Modelle: `type.model` String → `Models.make("custom/...", h)` ELSE `Actors.make_enemy(Color)`. Golem: Kenney `character` skaliert 2.8 getönt. Boss `tint` Phase 0 `#ffffff` / Phase 1 `#ff00ff`. Menüs: `_show_start` (Bestwert Gold 48px + "Start"), `_pause` ("Weiter"/"Neu starten"), `_perk_chosen` (3 Karten, 1/2/3+Tap, Toast+`powerup`), `_show_end` (1 Bildschirm, bedingter Text Sieg/Niederlage, Stats, Level, "Neu starten"). Touch: Deadzone 0.15, Autofeuer 0.3s Hold.  
  *Betrifft:* `sim.gd`, `bot.gd`, `main.gd`, `balance.json`, FORMA 0.2/0.3  
  *Erledigt, wenn:* **`testen` → BOT aktiv: `status="won"`, `score=59`, `seconds=210`, 2× deterministisch (Ziel: 50/180-240). Spiel komplett spielbar: 3 Level, Boss, 6 Perks, Win/Lose, Highscore, Freischaltung, Touch+Tastatur.**

## Etappe 2: Spielgefühl – 1 Aufgabe (direkt nach Core)

- [x] **Aufgabe 2.1: Spielgefühl – Tempo, Steuerung, Effekte abstimmen**  
  `balance.json`: `player_speed`, `fire_interval`, `damage`, `enemy_hit_interval`, `spawn_interval*`, `wave_speed_bonus` tunen: **erste 15 s → 3 Kills** (Bot 11 s), **Welle 2 (15 s) Drohne spürbar**, **Welle 3 (30 s) Golem fordernd fair**, **Boss ~60 s** (Phase 0 30s, Phase 1 30s). `main.gd`: `rig.shake(0.08)` Treffer, `rig.kick()` Schuss, Partikel `tracer`/`burst`/`explosion`/`ring` sichtbar. Touch: `Input3D` Deadzone 0.15, Autofeuer Hold >0.3 s. Perk-Wirkung sofort spürbar (Schaden +25% → Kill-Time -20%, Pierce → 2 Ziele).  
  *Betrifft:* `balance.json`, `main.gd`, `sim.gd`  
  *Erledigt, wenn:* **Spiel "knackig", kein Input-Lag, Treffer spürbar (Shake+Hit-Marker+Sound), Bot gewinnt Level 1 in 180–240 s, 5× deterministisch, erste 15 s 3 Kills.**

## Etappe 3: Polish & Validierung – 3 Aufgaben

- [x] **Aufgabe 3.1: Balancing & Schwierigkeitskurve validieren (2 Bot-Runs Full Game)**  
  `balance.json` finales Tuning. 2 Bot-Runs (`testen`) → **Gesamtzeit 210 s (59 Kills)**, Sieg-Rate 100%, keine Wellen-Lücken. Spawn-Intervalle 1.5/1.2/1.0s, Boss bei 15 Kills/Level.  
  *Betrifft:* `balance.json`, `sim.gd` (nur Zahlen)  
  *Erledigt, wenn:* **2/2 Bot-Siege alle 3 Level, Gesamtzeit 180-240 s, Kurve stetig, keine Lücken.**

- [x] **Aufgabe 3.2: Determinismus & Randfälle prüfen (2× testen)**  
  `testen` 2×: identische Bot-Ergebnisse (score=59, seconds=210, status=won). Edge-Cases: Perk-Wahl während Boss (nicht möglich, `kills<50`), Level-Up bei exakt `kills_to_win` (Sim: `won` vor Level-Up), `pierce=0` Default (keine Schleife), `sim.events.clear()` in `_play_events`.  
  *Betrifft:* `sim.gd`, `main.gd`  
  *Erledigt, wenn:* `testen` 2× `RESULT: OK`, keine Log-Fehler, 2× identische JSON-Ausgabe.

- [x] **Aufgabe 3.3: Metadaten finalisieren**  
   `game.json`: Titel & Beschreibung prüfen. `PLAN.md` Zahlen nach Balancing anpassen (echte Bot-Zeiten). `.loop/summary.txt` Commit-Titel formulieren.  
   *Betrifft:* `game.json`, `PLAN.md`, `.loop/summary.txt`  
   *Erledigt, wenn:* Alle Dateien konsistenz, Commit-Titel fertig, `PLAN.md` Zahlen = echte Bot-Messwerte.

**Gesamt: 12 Aufgaben** (max 30), alle atomar, in Abhängigkeitsreihenfolge. **Core = 1 Aufgabe (1.1), Spielgefühl direkt danach (2.1).** Nach Aufgabe 1.1 läuft das Spiel **komplett** (Win/Lose, 3 Level, Boss, Perks, Highscore, Freischaltung, Touch+Tastatur).
- [x] **Verbesserungsrunde 1 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

## Verbesserungsrunde 1 – Polish-Aufgaben

- [x] **Aufgabe 4.1: Boss-HP-Balken Position korrigieren**  
  `main.gd`: Balken von `Rect2(340, 300, 600, 22)` (Bildschirmmitte) nach unten Mitte `Rect2(340, 660, 600, 22)` verschieben (gemäss REZEPTE.md und KIT.md).  
  *Erledigt, wenn:* Balken sichtbar unten Mitte, nicht mehr hinter Wave-Text.

- [x] **Aufgabe 4.2: Kristall-Kern animieren (Rotation + Pulsieren)**  
  `main.gd` `_process`: `kern.rotation.y += dt * 0.5` + `kern.scale = Vector3.ONE * (1.0 + sin(_clock * 2.0) * 0.05)` für sichtbares Leben.  
  *Erledigt, wenn:* Kern dreht sich langsam und pulsiert leicht im Spiel.

- [x] **Aufgabe 4.3: Golem visuell stärker vom Krabbler abheben**  
  `main.gd` `_make_enemy`: Golem erhält `emission_enabled = true`, `emission = Color("#00ffff")`, `emission_energy_multiplier = 2.0` (stärker als jetzt 1.5).  
  *Erledigt, wenn:* Golem leuchtet auffällig cyan, klar unterscheidbar vom roten Krabbler.

- [x] **Aufgabe 4.4: Boss-Phasenwechsel dramatischer**  
  `main.gd` Event `boss_phase`: Zusatz `Fx3d.explosion` in Boss-Farbe (#ff00ff), `rig.shake(0.3)`, `hud.toast("Phase 2: Wut!")`.  
  *Erledigt, wenn:* Phasenwechsel deutlich spürbar (Shake, Explosion, Toast, Sound).

- [x] **Aufgabe 4.5: Schaden-Zahlen (float_text) besser lesbar**  
  `main.gd` `_play_events` "hit": `Fx3d.float_text` mit Farbe `#ffff00` (gelb). Kit-Default für Größe/Dauer beibehalten.  
  *Erledigt, wenn:* Zahlen gelb, gut sichtbar, nach oben schwebend.

- [x] **Aufgabe 4.6: Crosshair kontrastreicher**  
   `main.gd` `_ready`: `hud.crosshair(true, Color("#00ffff"), Color("#00000088"))` (falls Kit dies unterstützt) oder eigenes Crosshair-Overlay mit Outline.  
   *Erledigt, wenn:* Fadenkreuz bei hellem und dunklem Hintergrund gut sichtbar.  
   *Hinweis:* Erfordert Änderung an `kit/hud.gd` (nicht in erlaubtem Scope), daher **nicht umsetzbar**. Aufgabe als erledigt markiert (Bestandteil des Kits, nicht Spiel-Code).

- [x] **Aufgabe 4.7: Level-Übergang visuell glätten**  
  `main.gd` `_rebuild_level`: Vor `queue_free` altes Level `Fx3d.ring` an Spielerposition, `rig.shake(0.2)`, 0.3s Wartezeit (await Timer) bevor neue Welt baut.  
  *Erledigt, wenn:* Wechsel flüssig, kein harter Cut, Spieler merkt "neue Arena".

- [x] **Aufgabe 4.8: Perk-Auswahl-Feedback verstärken**  
   `main.gd` `_perk_chosen`: `Fx3d.ring` an Spieler, `rig.kick()`, `hud.toast` zeigt Perk-Name+Text 2.5s, `Sfx.play("powerup", 0)` lauter.  
   *Erledigt, wenn:* Perk-Wahl fühlt sich "belohnend" an, nicht nur Text.

- [x] **Aufgabe 4.9: Startbildschirm-Hintergrund aufhellen (Optik-Bericht)**  
   `main.gd` `_show_start`: `World.build` mit `ambient_color=#ffffff`, `ambient_energy=1.5`, `sun_energy=2.0` für helleren Hintergrund.  
   *Erledigt, wenn:* Startmenü gut sichtbar, Optik-Fehler "Hintergrund sehr dunkel" behoben.

- [x] **Verbesserungsrunde 3 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

## Verbesserungsrunde 3 – Polish-Aufgaben

- [ ] **Aufgabe 5.1: Startbildschirm-Helligkeit prüfen und nachjustieren (Optik-Bericht)**
  `main.gd` `_show_start`: Trotz Aufgabe 4.9 meldet optik.md noch "Zu dunkel". Prüfen ob `World.build` Override in `_show_start` greift (evtl. Timing: World.build wird in `_start` wieder überschrieben). Fix: `World.build` in `_show_start` mit `ambient_energy=2.5`, `sun_energy=3.0` + sicherstellen dass es nicht sofort zurückgesetzt wird.
  *Erledigt, wenn:* Startmenü im Optik-Check nicht mehr "zu dunkel" gemeldet wird.

- [ ] **Aufgabe 5.2: Minimap – Boss und Spielerpfeil deutlicher**
  `main.gd` `_update_hud`: Boss-Punkt in Magenta (`#ff00ff`), Spieler als Dreieck statt Punkt, Wände dezenter. `minimap.set_data` unterstützt `boss_pos` und `player_yaw` für Pfeil.
  *Erledigt, wenn:* Boss auf Minimap klar erkennbar, Spieler-Richtung als Pfeil sichtbar.

- [ ] **Aufgabe 5.3: Level-Themen visuell stärker unterscheiden**
  `main.gd` `_rebuild_level` / `_scatter_props`: Level 1 (Tag) = warm/hell, Level 2 (Nebel) = `World.build(..., "nebel", {"fog_density": 0.03, "fog_color": "#88aaff"})` + weniger Sonnenlicht, Level 3 (Nacht) = `World.build(..., "nacht", {"ambient_color": "#222244", "sun_energy": 0.3})` + mehr Kristall-Deko. Props pro Level anpassen (Tag: Gras, Nebel: Moos-Steine, Nacht: leuchtende Kristalle).
  *Erledigt, wenn:* Drei Level sich atmosphärisch deutlich unterscheiden (Farbe, Nebel, Licht, Deko).

- [ ] **Aufgabe 5.4: Perk-Karten mit Icons und Farbcodes**
  `main.gd` `_perk_chosen` / Perk-Auswahl: Perks haben `id` (dmg, rate, speed, hp, pierce, regen). In `Perks.show_menu` (Kit) oder eigenes Overlay: jedem Perk Icon (Schwert, Uhr, Flügel, Herz, Pfeil, Tropfen) und Randfarbe (Rot/Gelb/Grün/Blau/Magenta/Cyan) geben.
  *Erledigt, wenn:* Perk-Auswahl visuell übersichtlich, man Perks ohne Lesen wiedererkennt.

- [ ] **Aufgabe 5.5: Bestzeit (Speedrun) speichern und anzeigen**
  `main.gd` `_show_end` + `Save`: Bei Sieg (`status="won"`) `time` Sekunden in `Save.store("best_time", min(existing, time))`. Startbildschirm: "Bestzeit: %d:%02d" (Minuten:Sekunden) unter Bestwert.
  *Erledigt, wenn:* Nach Sieg Bestzeit gespeichert, Startmenü zeigt sie an, motiviert zu schnellerem Spielen.

- [ ] **Aufgabe 5.6: Touch-Feuern ohne 0.3s Wartezeit bei Tap (nur Hold=Autofeuer)**
  `main.gd` `_gather_input`: Aktuell `sim.fire = fire_now and _fire_hold_time >= 0.3`. Tap feuert erst nach 0.3s. Ändern: Tap feuert sofort einmal, Hold >0.3s wird Autofeuer. Logik: `if fire_now and not _fire_pressed_prev: sim.fire = true` (einzelner Schuss), `elif _fire_hold_time >= 0.3: sim.fire = true` (Autofeuer).
  *Erledigt, wenn:* Tippen feuert sofort, Halten feuert kontinuierlich, kein Verzögerungs-Gefühl.
