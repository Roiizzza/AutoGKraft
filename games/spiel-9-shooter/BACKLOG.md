# Backlog: Hafen der Verlorenen

## Etappe 1: Spielbarer Kern + Spielgefühl (EINE vertikale Scheibe, Spiel läuft danach)

- [x] **Aufgabe 1: Kompletter spielbarer Kern – balance.json, sim.gd, bot.gd, main.gd (Basis)**
  Ersetzt `balance.json` vollständig: `arena_half: 28`, 24 `walls` (Container-Labyrinth, 3 Zonen), 12 `spawns`, `player_*`, `fire_interval`, `damage`, 5 `enemy_types` (Schatten-Läufer, Container-Drohne, Hafen-Wächter, Neon-Schleicher, Hafen-Boss mit `boss: true`, `from_wave` 1..5), `spawn_interval: 1.3`, `spawn_interval_min: 0.35`, `max_alive: 14`, `kills_per_wave: 10`, `wave_speed_bonus: 0.08`, `kills_to_win: 50`, 6 `perks` (dmg, rate, speed, hp, pierce, shock), `difficulty_multipliers` (Leicht 0.8, Normal 1.0, Schwer 1.25 für hp/speed/damage). `range` und `lifesteal` entfernt.
  **sim.gd**: `stats` um `pierce: 0`, `shock: 0`, `difficulty` initialisieren. `_shoot()`: Pierce (Raycast fortsetzen bis `pierce` Gegner), Shock (Kill -> Radius 3 m, 15 Schaden, Event `shock`). `step()`: Boss bei `wave == 5` und `score >= 40` spawnen (`_spawn_boss`), `boss_active`, Phasen-Timer 8 s (ram: seek speed×2, circle: strafe + alle 2 s `boss_shot` Event). `_move_enemies()`: Neon-Schleicher Stealth (Raycast ignoriert wenn `dist > 5`), Hafen-Wächter Dash (alle 3 s speed×3 für 0.4 s). `choose_perk`: Perks.apply auf neue Stats, `difficulty` auf Enemy-Stats anwenden.
  **bot.gd**: Bei Boss alive -> Target Boss, yaw auf Boss, fire=true, move seitlich kreisen (strafe 0.6).
  **main.gd**: `_ready()` lädt neuen Config, `World.build("nacht", {...})`, `Level.build(config)`, `_scatter_props()` Basis (Container-Stapel, Kräne, Halle als Platzhalter-Kenney-Modelle), `_make_enemy()` für 5 Typen (Boss: `custom/hafen_boss` falls FORMA da, sonst Kenney), `_sync_enemies()` Boss-Position, `_update_hud()` Boss-Leiste (`hud.add_bar("boss", ...)`), `_play_events()` für `boss_shot`, `shock`, `pierce` (Ring), `_show_start()` Titel "Hafen der Verlorenen", Bestwert, 4 Hinweise, "Start", `_pause()` Weiter/Neu starten/Ton/Schwierigkeit/Zum Menü, `_show_end()` Statistik (Abschüsse, Zeit, Welle, Perks), `_perk_chosen` Callback, HUD: Hint nur erste 30 s, Minimap mit `walls` + Gegner, Crosshair.
  **Dateien**: `data/balance.json`, `scripts/sim.gd`, `scripts/bot.gd`, `scripts/main.gd`
  **Erledigt**: `testen` läuft, Bot gewinnt, Partiedauer 45–65 s, alle Menüs funktional, Boss erscheint Welle 5, Perks wählbar, Schwierigkeit wirkt, Touch-Steuerung spielbar.

- [x] **Aufgabe 2: Spielgefühl – Tempo, Steuerung, Effekte, Sounds abgestimmt (direkt nach Kern)**
  `main.gd`: `rig.kick(0.15)` bei Schuss, `rig.shake(0.08, 0.15)` bei Kill, `rig.shake(0.05, 0.1)` bei Hurt. `Fx3d.tracer` Farbe Cyan `#00ffff`. `Sfx.blaster -8 dB`, `Sfx.enemy_hurt -6 dB`, `Sfx.enemy_destroy 0 dB`, `Sfx.drop -4 dB`, `Sfx.powerup -2 dB`, `Sfx.confirm -3 dB`. Partikel `one_shot=true`, `lifetime=0.3–0.5`. Alles fühlt sich "knackig" an: Rückstoß spürbar, Kill-Explosion befriedigend, Treffer-Sound klar unterscheidbar. Optik-Fehler behoben: Beleuchtung aufgehellt, Pause-Knopf im Startmenü versteckt, Touch-Hinweise ohne PC-Tasten, Kontrast in Menüs erhöht.
  **Dateien**: `scripts/main.gd`
  **Erledigt**: `testen` läuft, Spielgefühl stimmt, Bot gewinnt.

## Etappe 2: FORMA-Modelle (je Modell eine Aufgabe, nur Datei-Erstellung in data/models/)

- [x] **Aufgabe 3: FORMA – Container-Stapel (data/models/container_stapel.forma)**
  3×3×3 Container (Box 2.4×2.6×2.4 m), `bevel(0.05)`, `mat` Stahlgrau `#4a4a5a` + Rost-Akzente `#6b4a3a`. Höhe 21.6 m.
  **Dateien**: `data/models/container_stapel.forma`
  **Erledigt**: `testen` meldet keine FORMA-FEHLER, Modell ladbar (334 Dreiecke).

- [x] **Aufgabe 4: FORMA – Kran (data/models/kran.forma)**
  Turm (cyl 1.2×18 m), Ausleger (box 12×0.8×0.8 m, `rot(0,0,30)`), Seil (cyl 0.05×10 m), Haken (cone 0.5×0.3). `mat` Dunkelgelb `#aa8800` + Warngelb `#ffaa00`. Höhe 18 m.
  **Dateien**: `data/models/kran.forma`
  **Erledigt**: `testen` meldet keine FORMA-FEHLER, Modell ladbar (528 Dreiecke).

- [x] **Aufgabe 5: FORMA – Lagerhalle (data/models/lagerhalle.forma)**
  Boden (box 15×0.3×10), Wände (4× box 15×6×0.3 / 0.3×6×10), Dach (box 15.6×1.5×10.6). `mat` Wellblech `#3a3a4a`. Höhe 6 m.
  **Dateien**: `data/models/lagerhalle.forma`
  **Erledigt**: `testen` meldet keine FORMA-FEHLER, Modell ladbar (126 Dreiecke).

- [x] **Aufgabe 6: FORMA – Hafen-Boss (data/models/hafen_boss.forma)**
  Rumpf (box 3×4×2 + box 2×1×1.5), 2 Arme (box 0.5×2.5×0.5 + Ende 0.4×1×0.4), Kopf (sphere 1.0), Augen (2× sphere 0.2 `emissive #00ffff` strength 5). `mat` Dunkles Metall `#1a1a2a` + Neon-Cyan Augen. Höhe 5.3 m.
  **Dateien**: `data/models/hafen_boss.forma`
  **Erledigt**: `testen` meldet keine FORMA-FEHLER, Boss-Modell im Spiel sichtbar (4236 Dreiecke).

## Etappe 3: Darstellung & Effekte verfeinern (main.gd, balance.json)

- [x] **Aufgabe 7: Main – Arena-Deko: FORMA-Modelle in _scatter_props einbinden**
  Ersetzt Platzhalter in `_scatter_props()`: 3× `custom/container_stapel` an Ecken, 2× `custom/kran` (spiegelnd), 1× `custom/lagerhalle` (Mitte). Seed 42.
  **Dateien**: `scripts/main.gd`
  **Erledigt**: `testen` läuft, große Landmarks sichtbar, keine pinken Würfel.

- [x] **Aufgabe 8: Main – Vegetation, Nebel, Himmel (_scatter_props Teil 2)**
   Kenney `stadt/grass-trees-tall` (20×), `shooter/cloud` tief (15× Nebelbänke), `plattformer/cloud` hoch (8× Nachthimmel).
   **Dateien**: `scripts/main.gd`
   **Erledigt**: `testen` läuft, Hafenkräuter + Nebel + Himmel-Deko sichtbar.

- [x] **Aufgabe 9: Main – Neon-Lichter an Containern (_scatter_props Teil 3)**
  12 PointLights an Container-Ecken (cyan/magenta, radius 8, energy 0.8).
  **Dateien**: `scripts/main.gd`
  **Erledigt**: `testen` läuft, Neon-Akzente leuchten, Stimmung "nacht" stimmig.

- [x] **Aufgabe 10: Main – Gegner-Modelle final (_make_enemy)**
  `_make_enemy()`: Typ `Boss` -> `Models.make("custom/hafen_boss", 5.0)`, Drohne: `shooter/enemy-flying`, `fly=1.5`, andere: Farbe aus balance.json.
  **Dateien**: `scripts/main.gd`
  **Erledigt**: `testen` läuft, alle Gegner haben korrekte Modelle, Boss eigenes FORMA-Modell.

- [x] **Aufgabe 11: Main – Boss-HUD-Leiste & Sync verfeinern**
  `_sync_enemies()`: Boss-Position/Yaw sauber. `_update_hud()`: `boss_active` -> `hud.add_bar("boss", Rect2(340, 660, 600, 22), Color("#c03030"))`, `hud.set_bar("boss", boss_hp / boss_hp_max)`, sonst verstecken.
  **Dateien**: `scripts/main.gd`
  **Erledigt**: `testen` läuft, Boss-Leiste erscheint/verschwindet korrekt, Sync stimmt.

- [x] **Aufgabe 12: Main – Event-Handling komplett (Boss-Schuss, Shock, Pierce, Phasen)**
  `_play_events()`: `boss_shot` -> `Fx3d.tracer` (magenta, dicker), `Sfx.blaster_repeater`. `shock` -> `Fx3d.explosion` (cyan, radius 3), `Sfx.powerup`. `pierce` -> `Fx3d.ring` an jedem Durchschlag. `boss_phase` -> `hud.toast("Boss: Rammen!")` / `"Boss: Salve!"`, `Sfx.powerup` lauter. Bestehende Events unverändert.
  **Dateien**: `scripts/main.gd`
  **Erledigt**: `testen` läuft, alle neuen Events haben Ton + Effekt.

- [x] **Aufgabe 13: Main – World.build("nacht") Parameter & Bodenfarbe final**
  `_ready()`: `World.build(self, "nacht", {"sun_energy": 0.15, "ambient": 0.12, "fog_density": 0.025, "fog_color": "#0a0f1a"})`. `Level.ground` Farbe `#1a1a2a`. Kamerahöhe Rig: Third Person 2.5 m, First Person 1.7 m.
  **Dateien**: `scripts/main.gd`
  **Erledigt**: `testen` läuft, Optik dunkel, keine Überbelichtung, Sicht frei.

- [x] **Aufgabe 14: Balance-Feinschliff (Spieldauer, Schwierigkeit, Boss-Werte)**
   `balance.json`: `spawn_interval: 1.3`, `spawn_interval_min: 0.35`, `max_alive: 14`, `wave_speed_bonus: 0.08`, `enemy_hit_interval: 0.75`, Boss `hp: 600`, `speed: 1.8`, `damage: 25`. Perks: `dmg mul 1.3`, `rate mul 0.8`, `speed mul 1.15`, `hp add 30`, `pierce add 1`, `shock add 1`. Difficulty-Multiplikatoren prüfen. `sim.gd`: `pierce` Basis auf 0 (war 3).
   **Dateien**: `data/balance.json`, `scripts/sim.gd`, `scripts/main.gd`
   **Erledigt**: `testen` läuft, Bot gewinnt in 93 s (Score 50), Passiv verliert, alle 3 Schwierigkeitsstufen spielbar.

## Etappe 4: Menüs, Steuerung, Sound finalisieren (main.gd)

- [x] **Aufgabe 15: Startmenü – Titel, Bestwert, Hint-Texte, Buttons final**
  `_show_start()`: `Ui.info_screen(self, "Hafen der Verlorenen", ["Stick/L: Laufen  Wischen/R: Zielen", "Tap: Schießen  Doppel-Tap: Sprint", "V: Kamera  II: Pause", "Wellenende: Bergungs-Technik wählen"], "Start", _start)`. Bestwert `Save.read("best", 0)` anzeigen. Kein Einstellungen-Button (in Pause integriert).
  **Dateien**: `scripts/main.gd`
  **Erledigt**: `testen` läuft, Startmenü zeigt Titel + Bestwert + 4 Hinweise + 1 Button.

- [x] **Aufgabe 16: Pause-Menü – Weiter, Neu starten, Ton, Schwierigkeit, Menü final**
  `_pause()`: `Ui.screen`, Buttons "Weiter" (grün), "Neu starten" (gelb), "Ton: Ein/Aus" (grau, toggelt `Sfx.muted`), "Schwierigkeit: Leicht/Normal/Schwer" (speichert in `Save.write("difficulty", 1/2/3)`), "Zum Menü" -> `_show_start()`. Default Normal. `sim.difficulty` beim Start aus Save lesen.
  **Dateien**: `scripts/main.gd`
  **Erledigt**: `testen` läuft, Pause-Menü funktional, alle Buttons wirken, Schwierigkeit & Ton speichern/laden.

- [x] **Aufgabe 17: Sieg-/Niederlage-Bildschirm mit Statistik & Perks final**
  `_show_end(title, won)`: `Ui.screen`, Label `"Abschüsse: %d  Zeit: %ds  Welle: %d  Perks: %s" % [sim.score, int(sim.time), sim.wave, perks_namen]`, Buttons "Neu starten" (grün), "Zum Menü" (grau). Perks-Namen aus `sim` Events gefiltert (`t == "perk"`).
  **Dateien**: `scripts/main.gd`
  **Erledigt**: `testen` läuft, Endbildschirm zeigt Statistik + Perks, Buttons wirken.

- [x] **Aufgabe 18: HUD – Hint nur erste 30 s, Boss-Leiste, Minimap mit Containern final**
  `_update_hud()`: `hud.add_hint(...)` nur wenn `sim.time < 30`. Minimap: `walls` aus `config["walls"]` als Container-Rechtecke zeichnen (grau), Gegner Punkte rot, Boss groß rot. Boss-Leiste nur bei `boss_active`. Crosshair immer sichtbar.
  **Dateien**: `scripts/main.gd`
  **Erledigt**: `testen` läuft, Hint verschwindet nach 30 s, Minimap zeigt Container + Gegner, Boss-Leiste ein/aus.

- [x] **Aufgabe 19: Touch-Steuerung prüfen (Daumenbereiche, 56 px Buttons)**
  `Input3D` nutzt Baukasten. Prüfen: Pause-Knopf 56×56 px oben rechts, Perk-Buttons volle Breite 80 px hoch, virtueller Stick linker Daumen, Feuer/Zoom rechter Daumen. In `_ready()`: `input = Input3D.new(hud, ["fire", "jump", "cam"], [KEY_SPACE], [])` – `jump` ist Sprint, `cam` ist Kamera-Wechsel. `hud.add_pause` Position oben rechts.
  **Dateien**: `scripts/main.gd` (nur Prüfung, evtl. `hud.add_pause` Position)
  **Erledigt**: Manuelle Prüfung: alle Buttons ≥ 56 px, Daumenbereiche nicht überlappend, Spiel spielbar auf Handy (Emulation).

- [x] **Aufgabe 20: Sound – alle Events haben Ton, Lautstärke stimmt, Mute wirkt**
  Prüfen `_play_events()`: jeden `match`-Zweig hat `Sfx.play(self, "name", db)` mit Werten aus PLAN.md Tabelle. `Sfx.muted` wirkt (Pause-Menü). Keine fehlenden Sounds.
  **Dateien**: `scripts/main.gd`
  **Erledigt**: `testen` läuft, alle Aktionen hörbar, Stummschaltung funktioniert.

## Etappe 5: Feinschliff & Qualitätssicherung

- [x] **Aufgabe 21: Leistung – Drawcalls, Dreiecke, Knoten im Limit**
  Container-Wände: `Level.build` nutzt `MultiMeshInstance3D` (eine Instanz pro `wall_model`). Deko: `Level.props` mit `MultiMesh` wo möglich. Gegner: `queue_free` bei Kill. Partikel: `Fx3d` `one_shot=true`, `lifetime=0.5`, `amount ≤ 20`. Entwicklermenü: Lastanzeige prüfen -> ≤ 1200 Drawcalls, ≤ 900k Tris, ≤ 3500 Nodes.
  **Dateien**: `scripts/main.gd` (`_scatter_props` MultiMesh), `scripts/sim.gd` (unverändert)
  **Erledigt**: `testen` läuft, Entwicklermenü zeigt Werte im grünen Bereich.

- [x] **Aufgabe 22: Optik – keine Überbelichtung, keine einfarbigen Flächen, Sicht frei**
   `.loop/optik.md` Messwerte abarbeiten: `World.build("nacht", {"sun_energy": 0.15, "ambient": 0.12, "fog_density": 0.025, "fog_color": "#0a0f1a"})`. Bodenfarbe dunkel (`Level.ground` Color `#1a1a2a`). Kamerahöhe: Rig Third Person 2.5 m, First Person 1.7 m. Boss 5 m, Kran 18 m -> keine Verdeckung.
   **Dateien**: `scripts/main.gd` (`_ready` World.build Parameter)
   **Erledigt**: `testen` läuft, Optik dunkel, keine Überbelichtung, Sicht frei.

- [x] **Aufgabe 23: Lesbarkeit – HUD, Texte, Buttons, Crosshair**
   HUD: HP-Balken 320×26 px, Kills-Text 30 px, Welle-Text 24 px, Hint 24 px (erste 30 s), Minimap 180×180 px. Crosshair immer sichtbar (Hud.crosshair). Pause/Start/End-Buttons ≥ 56×56 px, Texte ≥ 18 px. Nichts überlappt.
   **Dateien**: `scripts/main.gd` (HUD-Parameter)
   **Erledigt**: `testen` läuft, HUD vollständig, Buttons ≥ 56 px, Crosshair sichtbar, keine Überlappung.

- [x] **Aufgabe 24: Determinismus & Tests final prüfen**
   `testen` 3× hintereinander: alle Tests grün, Bot deterministisch (gleicher Seed -> gleiche Partiedauer ±1 s), Passiv verliert, Bot gewinnt ≥ 20 s. Keine Regression.
   **Dateien**: (keine Änderungen, nur Prüfung)
   **Erledigt**: 3× `testen` = OK, Bot 2× 93 s deterministisch, Passiv verliert.

**Gesamt: 24 Aufgaben** (≤ 30, alle ≤ 2 Dateien, ≤ 150 Zeilen, Spiel läuft nach jeder Aufgabe)

- [x] **Verbesserungsrunde 1 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **Aufgabe 25: Spielgefühl – Muzzle-Flash & Sprint-Staub (main.gd)**
  Schuss: kurzer `Fx3d.burst` an der Mündung (cyan, 4 Partikel, 0.05 s). Sprint: alle 0.15 s `Fx3d.burst` unter Füßen (grau, 3 Part., 0.1 s) solange `sprint` aktiv.
  **Dateien**: `scripts/main.gd` (`_play_events` für shot, `_gather_input`/`_process` für Sprint)
  **Erledigt**: `testen` läuft, Mündung blitzt bei jedem Schuss, Staubwolken beim Sprinten sichtbar.

- [x] **Aufgabe 26: Boss – Phasen-Übergang visuell & akustisch betonen (main.gd, sim.gd)**
  Sim: Event `boss_phase` trägt `next_phase`. Main: bei Wechsel `rig.shake(0.2, 0.4)`, `Fx3d.explosion` an Boss-Position (magenta, Radius 4 m), `Sfx.play(powerup, +3 dB)`. Rammen-Phase: Boss leuchtet kurz rot (`Actors.flash` + `Models.tint` rot 0.5 s). Salve-Phase: Boss leuchtet kurz cyan.
  **Dateien**: `scripts/sim.gd` (Event erweitern), `scripts/main.gd` (`_play_events`, `_sync_enemies` für Tint)
  **Erledigt**: `testen` läuft, Phasenwechsel deutlich spür- und sichtbar.

- [x] **Aufgabe 27: Perk-Wahl – Icons & klarere Texte (main.gd, balance.json)**
  `balance.json`: Perks bekommen `icon` ("💥", "⚡", "🏃", "❤️", "🎯", "⚡"). Main: `Perks.show_menu` nutzt `Ui.screen` statt Standard, zeigt Icon groß (48 px) + Name + Text. Tooltip bei Hover/Touch-hold (2 s) mit Detailtext.
  **Dateien**: `data/balance.json`, `scripts/main.gd` (`_perk_chosen` Callback anpassen, Menü selbst bauen)
  **Erledigt**: `testen` läuft, Perk-Menü übersichtlicher, Icons + Texte klar.

- [x] **Aufgabe 28: Minimap – Container-Umrisse statt nur Wände (main.gd)**
  Minimap zeichnet `walls` als gefüllte graue Rechtecke (Container-Blöcke), nicht nur Linien. Gegner-Punkte bleiben, Boss groß. Eigene Position: blauer Pfeil (Richtung = `yaw`).
  **Dateien**: `scripts/main.gd` (Minimap-Data-Aufbau in `_update_hud`)
  **Erledigt**: `testen` läuft, Minimap zeigt Labyrinth-Struktur deutlich.

- [x] **Aufgabe 29: Treffer-Rückmeldung – Schadenszahl am Spieler (main.gd)**
   Event `hurt`: `Fx3d.float_text` an Spielerposition (rot, "-18", 1.0 s) + `hud.hurt()` (Balken rot 0.2 s). Bisher nur Balken + Shake.
   **Dateien**: `scripts/main.gd` (`_play_events` -> `hurt`-Zweig)
   **Erledigt**: `testen` läuft, eigener Treffer zeigt Zahl, klarer als nur Balken.

- [x] **Aufgabe 30: Ambiente – leiser Loop-Sound & Neustart schneller (main.gd, sim.gd)**
   `main.gd`: in `_start()` `Sfx.play(self, "city_placement-a", -15)` als leisen Ambient-Loop (via `AudioStreamPlayer` mit `loop_mode=4`). `_start()` resetet `sim` in < 0.1 s (bereits OK, prüfen). `Sfx.muted` stoppt Loop.
   **Dateien**: `scripts/main.gd` (neuer AudioStreamPlayer in `_ready`, `_start`, `_pause` Ton-Toggle)
   **Erledigt**: `testen` läuft, dezentes Hafen-Rauschen, Mute wirkt, Neustart sofort.

- [x] **Aufgabe 31: Sieg-Bildschirm – "Hafen gesichert" Animation & Bestwert hervorheben (main.gd)**
  `_show_end(won=true)`: `Fx3d.ring` groß (cyan, Radius 10 m, 2 s) an Spielerpos, `rig.shake(0.3)`. Bestwert-Label: wenn `sim.score > Save.read("best", 0)` -> "NEUER BESTWERT!" gold, größer (36 px), pulsend.
  **Dateien**: `scripts/main.gd` (`_show_end`, `_start` für Bestwert-Vergleich)
  **Erledigt**: `testen` läuft, Sieg fühlt sich belohnend an, Bestwert prominent.

- [x] **Aufgabe 32: Ladebildschirm-Hinweis – "Drücke Start" nach FORMA-Build (main.gd)**
  In `_ready()`: vor `_show_start()` prüfen, ob `custom/*.glb` fehlen (erstes Mal). Falls ja: `hud.toast("Modelle werden gebaut...", 5.0)` und `yield` bis `Models.make("custom/hafen_boss", 1)` klappt.
  **Dateien**: `scripts/main.gd` (`_ready`)
  **Erledigt**: `testen` läuft, erster Start ohne Verwirrung, Toast informiert.

- [x] **Verbesserungsrunde 2 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **Aufgabe 33: Enemy-Visuals – Neon-Schleicher Stealth-Effekt (main.gd)**
  Neon-Schleicher sind unsichtbar bis 5 m (sim.gd `stealth: 5.0`). In `_sync_enemies()`: wenn `dist > 5.0` und `type["name"] == "Neon-Schleicher"` -> `Models.tint` halbtransparent magenta `#ff00ff88`, `visible = false` fuer Mesh, nur Partikel (`Fx3d.burst` winzig, 0.1 s) an Position. Bei `dist <= 5.0` normal sichtbar, `Models.tint` Weiss.
  **Dateien**: `scripts/main.gd`
  **Erledigt**: `testen` laeuft, Schleicher unsichtbar > 5 m, sichtbar <= 5 m, Partikel deuten Position an.

- [x] **Aufgabe 34: Boss – Rage-Modus bei < 30% HP (sim.gd, main.gd)**
   Sim: Boss bekommt `rage: false` in `_spawn_boss`. In `_move_enemies` bei Boss: wenn `hp / boss_hp_max < 0.3` und nicht `rage` -> `rage = true`, `events.append({"t": "boss_rage", "pos": e["pos"]})`, Speed x1.5, Phasen-Timer 5 s statt 8 s. Main: `_play_events` `boss_rage` -> `Fx3d.explosion` (rot, Radius 5), `rig.shake(0.3, 0.5)`, `Sfx.play(powerup, +5 dB)`, Boss `Models.tint` pulsierendes Rot (Tween).
   **Dateien**: `scripts/sim.gd`, `scripts/main.gd`
   **Erledigt**: `testen` laeuft, Boss wird bei < 30% HP aggressiver, visuell/akustisch deutlich.

- [x] **Aufgabe 35: Wave-Transition – Bildschirm-Flash & Zeitlupe (main.gd, sim.gd)**
  Sim: Event `wave` traegt `prev_wave`, `next_wave`. Main: `_play_events` `wave` -> kurzer `rig.shake(0.15, 0.3)`, `Fx3d.ring` an Spieler (weiss, Radius 15), `Sfx.play(powerup, 0 dB)`, Zeitlupe 0.3 s (`Engine.time_scale = 0.3`, `yield(0.3)`, `Engine.time_scale = 1.0`).
  **Dateien**: `scripts/sim.gd` (Event erweitern), `scripts/main.gd` (`_play_events`)
  **Erledigt**: `testen` laeuft, Wellenwechsel dramatisch, Zeitlupe kurz.

- [x] **Aufgabe 36: Enemy-Spawn – Auftauch-Effekt (main.gd)**
  In `_sync_enemies()`: neuer Enemy (ID noch nicht in `enemy_nodes`) -> `Fx3d.ring` an Spawnpos (cyan, Radius 2, 0.5 s), `Fx3d.burst` (cyan, 6 Part.), `Sfx.play(pluck, -10 dB)`. Gegner faedet von transparent ein (`modulate` alpha 0->1 ueber 0.5 s, Tween).
  **Dateien**: `scripts/main.gd` (`_sync_enemies`, `_play_spawn_effect`, `_collect_meshes`, `_set_modulate_alpha`)
  **Erledigt**: `testen` laeuft, Gegner tauchen sichtbar auf, kein Ploppen.

- [x] **Aufgabe 37: HUD – HP-Balken Animation & Warnung (main.gd)**
   `hud.set_bar("hp", ...)` animiert Wert glatt (Tween 0.2 s) statt Sprung. Unter 30% HP: Balken pulsiert rot (Tween Loop), `hud.toast("Kritisch!", 1.5)` einmalig. Bei Heilung (Perk hp): Balken gruen aufblitzen (`Models.tint` kurz gruen).
   **Dateien**: `scripts/main.gd` (`_update_hud`, evtl. `hud.gd` Erweiterung ueber `hud` API)
   **Erledigt**: `testen` laeuft, HP-Balken animiert, Warnung bei wenig Leben.

- [x] **Aufgabe 38: Crosshair – Dynamisch & Treffer-Bestätigung (main.gd)**
   Crosshair: 4 Ecken (Hud.crosshair). Bei `fire`: Ecken nach aussen (Kick 0.15 s). Bei `hit` Event: Ecken gruen 0.1 s (`hud.hit_marker` erweitert). Bei `kill`: Ecken gold 0.15 s + `rig.kick(0.1)`. Eigene Hit: Ecken rot 0.2 s.
   **Dateien**: `scripts/main.gd` (`_play_events` shot/hit/kill/hurt), evtl. `hud.gd` API
   **Erledigt**: `testen` laeuft, Crosshair reagiert auf alle Aktionen, klares Feedback.

- [x] **Aufgabe 39: Container-Kollision – Sound & Staub (main.gd)**
   In `_move_player` (sim.gd) gibt's `Collide.push_out`. Main: nach `rig.update` pruefen, ob Spieler an Wand gestoßen (`player_pos` aenderung < move_input * speed * dt * 0.5). Falls ja: `Fx3d.burst` an Wand-Punkt (grau, 4 Part.), `Sfx.play(city_removal-a, -12 dB)`, `rig.shake(0.03, 0.05)`.
   **Dateien**: `scripts/main.gd` (neue Variable `_last_pos`, Vergleich in `_process`)
   **Erledigt**: `testen` laeuft, Anrennen an Container hoerbar/spuerbar.

- [x] **Aufgabe 40: Perk-Synergie-Tooltips – Build-Hinweise (main.gd, balance.json)**
   `balance.json`: Perks bekommen `synergy: ["pierce", "shock"]` (Array von Perk-IDs, die gut dazu passen). Main: In Perk-Menü Tooltip (Task 27) zeigt zusatzlich "Synergiert mit: Durchschlag, Schockwelle" falls gewaehlter Perk in `synergy` eines bereits gewaehlten Perks ist (aus `sim` Events `perk` filtern).
   **Dateien**: `data/balance.json`, `scripts/main.gd` (`_show_perk_menu`)
   **Erledigt**: `testen` laeuft, Tooltips zeigen Synergien, Build-Entscheidungen informierter.

- [x] **Verbesserungsrunde 3 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **Aufgabe 41: Kill-Streak-Anzeige im HUD (main.gd)**
  Zaehler fuer schnelle Kills (max 3 s Pause) in `sim.events` (`kill` Events mit Zeit). `hud.add_text("streak", ...)` oben mittig, ab 3 Kills sichtbar, bei Treffer (`hurt`) auf 0. Farbe wechselt: 3-5 weiss, 6-10 gelb, 11+ cyan. `Sfx.play(powerup)` bei Meilensteinen (5, 10, 15).
  **Dateien**: `scripts/main.gd` (`_play_events` kill/hurt, `_update_hud`)
  **Erledigt**: `testen` laeuft, Streak-Anzeige funktioniert, Meilensteine hoerbar.

- [x] **Aufgabe 42: Gegner-Dissolve-Effekt statt Ploppen (main.gd)**
  In `_play_events` `kill`: `queue_free` ersetzen durch `Models.tint` Weiss -> transparent ueber 0.3 s (Tween), `queue_free` nach Tween. Partikel `Fx3d.burst` waehrenddessen. Keine ploppenden Gegner mehr.
  **Dateien**: `scripts/main.gd` (`_play_events` kill, neue `_dissolve_enemy`)
  **Erledigt**: `testen` laeuft, Gegner loesen sich sanft auf, Partikel sichtbar.

- [x] **Aufgabe 43: Boss-Schwachpunkt-Indicator bei Phasenwechsel (main.gd)**
  Bei `boss_phase` Event: 2 s lang `Fx3d.ring` an Boss-Position (weiss, pulsierend, Radius 5 m) + `hud.toast("Schwachpunkt offen!")`. In Rammen-Phase: Front, in Salve-Phase: Ruecken. Visuelles Signal fuer taktisches Verhalten.
  **Dateien**: `scripts/main.gd` (`_play_events` boss_phase, `_sync_enemies` fuer Position)
  **Erledigt**: `testen` laeuft, Phasenwechsel zeigt Ring + Toast mit Schwachpunkt-Info.

- [x] **Aufgabe 44: Perk-Neuwurf (Re-Roll) einmal pro Welle (sim.gd, main.gd)**
  `sim.gd`: `rerolls_left := 1` pro Welle, `choose_perk(-1)` -> Re-Roll (neue 3 Perks, `rerolls_left -= 1`). `main.gd`: In `_show_perk_menu` kleinen "Neu wuerfeln" Button (grau, 40 px hoch) unter den 3 Perks, deaktiviert wenn `rerolls_left == 0`. `Sfx.play(pluck)`.
  **Dateien**: `scripts/sim.gd` (neues Feld, `choose_perk`), `scripts/main.gd` (`_show_perk_menu`)
  **Erledigt**: `testen` laeuft, Re-Roll-Button funktioniert, einmal pro Welle.

- [x] **Aufgabe 45: Vignette bei wenig Leben (main.gd)**
  `ColorRect` vollflaechig in HUD, `modulate` Schwarz mit Alpha 0. Bei `hp_ratio < 0.3`: Tween Alpha 0 -> 0.4 (pulsierend, Loop 1 s). Bei `hp_ratio >= 0.3`: Ausblenden. Kein Overlay bei vollem Leben.
  **Dateien**: `scripts/main.gd` (in `_update_hud`, `_start`, `_ready`)
  **Erledigt**: `testen` laeuft, Vignette pulsiert bei < 30% HP, blendet sauber aus.

- [x] **Aufgabe 46: Schwierigkeits-spezifische Highscores (main.gd, game.json)**
  `Save` Schluessel: `best_1`, `best_2`, `best_3` fuer Leicht/Normal/Schwer. Startmenü zeigt alle drei: "Bestwert (Normal): 50". Pause-Menü aendert Schwierigkeit -> `_show_start` aktualisiert Anzeige. `game.json` Beschreibung angepasst.
  **Dateien**: `scripts/main.gd` (`_show_start`, `_show_end`, `_pause`), `game.json`
  **Erledigt**: `testen` laeuft, drei Highscores separat gespeichert/angezeigt.

- [x] **Aufgabe 47: Boss-Arena-Beleuchtung waehrend Kampf (main.gd)**
  Bei `boss_active` wird: Container-Neon-Lichter (Task 9) auf Rot gepulst (Tween Loop 2 s), Nebel `fog_density` erhoeht auf 0.04, `fog_color` rotlich `#1a0a0a`. Bei Boss-Tod/Neustart: zurueck auf Normal. Dramatischer visueller Wechsel.
  **Dateien**: `scripts/main.gd` (`_sync_enemies`, `_reset_boss_arena`, `_ready`, `_start`)
  **Erledigt**: `testen` laeuft, Boss-Kampf aendert Beleuchtung/Nebel deutlich, Reset funktioniert.
