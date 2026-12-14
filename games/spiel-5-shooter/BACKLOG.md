# Backlog (von oben nach unten)

## Etappe 1: Spielbarer Kern (EINE Aufgabe) + Spielgefühl + Bot

- [x] **Kern: balance.json + sim.gd komplett** – In `data/balance.json`: `levels` (2 Einträge), `enemy_types` (4: Splitter, Prisma, Monolith, Boss), `weapons` (1), `perks` (5), Globale Werte (`kills_to_win: 40`, `boss_at: 35`, `fire_interval: 0.16`, `damage: 38`, `player_speed: 6.5`, `spawn_interval: 1.4`, `spawn_interval_min: 0.45`, `max_alive: 12`, `enemy_hit_interval: 0.75`, `wave_speed_bonus: 0.07`, `kills_per_wave: 10`). In `scripts/sim.gd`: `stats` (damage, fire_interval, player_speed, hp_max, range), `first_kill_done`, `shots_fired`, `step(delta)` mit Bewegung, `_shoot()` (1 Strahl, `shots_fired++`, `first_kill` Event), `_spawner.due`, `_move_enemies` (Nav + Steer.separate), Welle/Perk/Boss/Level-Logik, `choose_perk(index)`. **Erledigt, wenn:** `testen` läuft, Bot gewinnt, 2 Arenen spielbar, 40 Kills = Sieg, Boss bei 35 Kills, Perks alle 10 Kills, Events: shot/hit/kill/hurt/wave/perk/first_kill/level_complete.

- [x] **Spielgefühl: Balance & Feedback abstimmen** – In `data/balance.json`: Werte für `fire_interval`, `damage`, `player_speed`, `spawn_interval`, `max_alive`, `enemy_hit_interval` feintunen (Ziel: Bot 85 ± 10 s, erster Kill ~12 s, 4 Kills in 30 s). In `scripts/main.gd` `_play_events()`: `rig.kick(0.08)` bei Schuss, `rig.shake(0.15)` + `explosion` Scale 2.0 + Sound 0 dB bei `first_kill`, `rig.shake(0.08)` + `explosion` Scale 1.0 bei weiteren Kills, `Sfx.play` Lautstärken exakt laut PLAN.md. Touch-Stick in `Input3D` (deadzone 15, max_radius 80) prüfen. **Erledigt, wenn:** `testen` läuft, Bot gewinnt in 85 ± 10 s, Spiel fühlt sich "knackig" an (kein schwammiges Schiessen, Treffer-Feedback sofort, erster Kill "wumms").

- [x] **Bot: act(sim) für 3 Gegner + Boss** – In `scripts/bot.gd`: `act(sim)` wählt Perk 0, zielt auf nächsten Gegner (`sim.yaw`), feuert, hält Abstand (Seek + Strafe), weicht Wänden aus (`Nav.step_toward`). Bei Boss (`type["boss"]`): Priorität höchster Target, hält 10 m Abstand, seitlich strafen. **Erledigt, wenn:** `testen` läuft, Bot gewinnt in 85 ± 10 s deterministisch.

## Etappe 2: Main-Darstellung & 3 FORMA-Modelle

- [x] **Main: FORMA-Modelle laden (Splitter, Monolith, Prismatiker)** – In `scripts/main.gd` `_make_enemy()`: `Models.make("custom/<name>", hoehe)` für 3 Typen, Fallback `Actors.make_enemy` bei Fehler. Prisma nutzt `shooter/enemy-flying` (tint `#00ffe1`). **Erledigt, wenn:** `testen` ohne `FORMA-FEHLER`, Modelle laden (kein Pink).

- [x] **Main: Boss-HP-Balken anzeigen** – In `scripts/main.gd` `_sync_enemies()`: Boss-Node bekommt `hud.add_bar("boss", ...)` bei Erscheinen (400 HP), Update HP, Remove bei Tod. **Erledigt, wenn:** `testen` läuft, Boss-HP-Balken zeigt, verschwindet bei Tod.

- [x] **Main: Level-Wechsel (Level.build neu, alte Nodes queue_free)** – In `scripts/main.gd` `_process()`: bei `event["t"] == "level_complete"` → `Level.build(self, config["levels"][sim.level_index])`, alte Wände/Props `queue_free()`, `enemy_nodes` leeren, `sim = Sim.new(new_config)`. **Erledigt, wenn:** `testen` läuft, Level-Wechsel Hof → Kathedrale funktioniert, Sieg bei 40 Kills.

- [x] **Main: Musik (AudioStreamPlayer prisma.ogg)** – In `scripts/main.gd` `_ready()`: `AudioStreamPlayer` für `res://assets/music/prisma.ogg` (Loop). In `_start()`: `play()`, in `_show_end()`: `stop()`. Lautstärke per `Settings.value("master")`. **Erledigt, wenn:** `testen` läuft, Musik spielt in Partie, stoppt im Menü.

- [x] **Main: World.build pro Level (tag/abend)** – In `scripts/main.gd` `_ready()` und Level-Wechsel: `World.build(self, config["levels"][sim.level_index]["world_tag"])`. **Erledigt, wenn:** `testen` läuft, 2 Arenen haben verschiedene Stimmung (Himmel, Licht).

- [x] **Main: Deko-Props pro Level (_scatter_props, vereinfacht)** – In `scripts/main.gd`: `_scatter_props(level_index)` mit Seed 7/13, Props: Etappe 1 `shooter/grass` + `plattformer/grass-small`, Etappe 2 `stadt/grass-trees` + `shooter/cloud` hoch. **Erledigt, wenn:** `testen` läuft, 2 Arenen sehen verschieden aus, keine Überbelichtung.

- [x] **Main: Tracer, Burst, Kill-Effekte (explosion, float_text, shake)** – In `scripts/main.gd` `_play_events()`: `tracer` cyan, `burst` Partikel in Gegnerfarbe, `float_text` Schadenszahl, `explosion` farbig (Scale 2.0 bei `first_kill`, sonst 1.0), `rig.shake` (0.15 first_kill, 0.08 normal), `rig.kick(0.08)` bei Schuss. **Erledigt, wenn:** `testen` läuft, Schüsse/Treffer/Kills visuell klar, erster Kill "wumms".

- [x] **Main: Gegner-Puls & Flash + Hurt-Effekte** – In `scripts/main.gd` `_sync_enemies()`: Puls `scale = 1.0 + sin(_clock * 8 + id) * 0.08`, `Actors.flash` bei Treffer. In `_play_events()`: `hud.hurt()`, `rig.shake(0.05)`, `Sfx.play("drop")` bei Spieler-Treffer. **Erledigt, wenn:** `testen` läuft, Gegner pulsieren im Beat, flashen bei Treffer, Spielertreffer spürbar.

## Etappe 3: Menüs, Sound, Handy, Hinweise

- [x] **Startmenü: Titel, Bestwert, Start** – In `scripts/main.gd` `_show_start()`: `Ui.info_screen` mit 3 Hinweiszeilen, Knopf "Start". `Save.read("best", 0)` anzeigen. **Kein Einstellungen-Knopf.** **Erledigt, wenn:** Startmenü zeigt Bestwert, Start geht direkt ins Spiel.

- [x] **Pause-Menü: Weiter, Neu starten, Ton** – In `scripts/main.gd` `_pause()`: Knöpfe "Weiter" (grün), "Neu starten" (gelb), "Ton: Ein/Aus" (grau). `Settings.value("sens")` ändert Look-Geschwindigkeit, `Settings.value("vol")` ändert `AudioStreamPlayer.volume_db` und `Sfx.muted`. **Erledigt, wenn:** Empfindlichkeit & Lautstärke im Spiel sofort hör-/spürbar ändern.

- [x] **Sieg-Bildschirm: Vollständige Statistik** – In `scripts/main.gd` `_show_end("Gewonnen!")`: `Ui.screen` mit "Abschüsse: X / 40", "Welle: Y", "Zeit: MM:SS" (aus `sim.time`), "Trefferquote: Z %" (berechnet aus `sim.shots_fired` / `sim.score`), "Bestwert: B". Knopf "Neu starten". **Erledigt, wenn:** Bildschirm zeigt alle Werte korrekt, Knopf startet neue Partie.

- [x] **Verlust-Bildschirm: Vollständige Statistik** – In `scripts/main.gd` `_show_end("Verloren")`: gleicher Aufbau wie Sieg. **Erledigt, wenn:** Bildschirm zeigt alle Werte korrekt, Knopf startet neue Partie.

- [x] **Handy: Touch-Stick Parameter (deadzone 15, max_radius 80)** – In `scripts/main.gd` `_ready()`: `Input3D` Parameter `deadzone=15`, `max_radius=80`. HUD-Buttons (Pause, V, Perk-Karten) mind. 56×56 px. **Erledigt, wenn:** Auf 1280×720 alle Bedienelemente daumenerreichbar, nichts überlappt.

- [x] **Perk-Menü: Touch-freundliche Karten** – In `scripts/main.gd` Perk-Wahl: Karten Höhe 120 px, Touch/Maus/Klick funktioniert. **Erledigt, wenn:** Perk-Wahl per Touch funktioniert, keine Fehlbedienung.

- [x] **Hinweise erste 30 Sekunden** – In `scripts/main.gd` `_process()`: Timer `_hint_timer` zählt hoch. Solange `< 30`: `hud.add_hint("Stick: Bewegen  |  Wischen: Zielen  |  Tippen: Schiessen  |  V: Kamera")`. Nach 30 s: `hud.add_hint("")`. **Erledigt, wenn:** Hinweis 30 s sichtbar, dann verschwindet, nicht stört.

- [x] **Wave-Toast & Perk-Toast** – In `scripts/main.gd` `_play_events()`: `hud.toast("Welle %d!" % n)` bei `wave`, `hud.toast(perk["name"])` bei `perk`, `ring`-Effekt. **Erledigt, wenn:** Toasts erscheinen passend, nicht überlappend.

- [x] **Sfx-Lautstärken exakt laut PLAN.md** – In `scripts/main.gd` `_play_events()`: `Sfx.play` Lautstärken: blaster -6, enemy_hurt -5, enemy_destroy -4 (first_kill: 0), drop -3, powerup -5, confirm -6, break -2, lose 0, click -10. **Erledigt, wenn:** `testen` läuft, Sounds passen zur Tabelle.

- [x] **Musik-Lautstärke & Mute** – In `scripts/main.gd`: `AudioStreamPlayer.volume_db = Settings.value("master") * -20`, `Sfx.muted` beachtet. **Erledigt, wenn:** Einstellungen-Lautstärke wirkt auf Musik & SFX, Mute schaltet beides aus.

## Etappe 4: Feinschliff, Leistung, Optik

- [x] **Leistung: MultiMesh für Props + queue_free** – In `scripts/main.gd` `_scatter_props()`: Gras/Wolken per `MultiMeshInstance3D`. In `_sync_enemies()`: tote Gegner `queue_free()` sofort. `Fx3d.burst`/`explosion` Partikel `amount` begrenzt (max 30 simultan). **Erledigt, wenn:** Draw Calls < 1000, Nodes < 2000, Tris < 700k in voller Action.

- [x] **Optik: World.build Parameter pro Level** – In `scripts/main.gd` Level-Wechsel: `sun_energy=1.3, ambient=0.5` (Tag), `sun_energy=1.0, ambient=0.4` (Abend). Bodenfarbe `#1a1a2e`. **Erledigt, wenn:** Pipeline-Messung: 0 % überbelichtet, keine Farbe > 50 %.

- [x] **Lesbarkeit: HUD & Minimap** – HP-Balken 320×26 px, Text 24–30 px, Kontrast. Minimap 180×180 px, Punkte 4 px, Wände grau. **Erledigt, wenn:** Auf 1280×720 alles lesbar, WCAG AA Kontrast.

- [x] **Lesbarkeit: Kreuzhaar & Toasts** – Kreuzhaar 24 px, Weiss mit schwarzem Rand. Toasts 28 px, 2 s Anzeige, nicht überlappend. **Erledigt, wenn:** Kreuzhaar immer sichtbar, Toasts nicht stören.

- [x] **Feinschliff: Kein Pink, deterministisch, Speichern** – Suche nach `pink` / `FORMA-FEHLER` in Testergebnis → 0. `sim.events.clear()` in `_play_events`. `sim` deterministisch: 2× `play(config, true)` identisch. `Save.store("best", sim.score)` bei Sieg. **Erledigt, wenn:** `testen` → OK, keine Fehler, Pipeline-Messung grün.

- [x] **FORMA: Splitter-Modell (data/models/splitter.forma)** – 3 Prismen `cyl(0.12, 1.2) | move(0,0,0.6) | rot(90,0,0)` radial 3-fach, Material `mat("splitter", color=(1,0.42,0.21), emissive=(1,0.42,0.21), emissive_strength=0.8, roughness=0.2)`, `bevel(0.03)`. **Erledigt, wenn:** `testen` ohne `FORMA-FEHLER`, `Models.make("custom/splitter", 1.4)` zeigt 3 leuchtende Stäbe.

- [x] **FORMA: Monolith-Modell (data/models/monolith.forma)** – Sechseck-Prisma `prism(6, 0.7, 2.6) | cut(box(1.5, 3, 0.2), at=(0,0,1.3))` für Rille, Material `mat("mono", color=(0.72,0.23,1), emissive=(0.72,0.23,1), emissive_strength=0.6, roughness=0.3)`, `bevel(0.04)`. **Erledigt, wenn:** `testen` ohne Fehler, Modell 2.8 m hoch, violett leuchtend.

- [x] **FORMA: Prismatiker-Boss-Modell (data/models/prismatiker.forma)** – Kern `sphere(0.6) | mat("core", emissive=(1,1,1), emissive_strength=1.2)` + 6 Segmente `radial(6, r=1.5) | box(0.4, 3.0, 0.4) | move(0,0,1.5) | mat("seg", emissive=(1,1,1), emissive_strength=0.8)`. **Erledigt, wenn:** `testen` ohne Fehler, 4.5 m, weiss pulsierend, 6 Segmente schweben.
- [x] **Verbesserungsrunde 1 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **Viewmodel-Animation beim Schiessen** – In `scripts/main.gd` `_play_events()` bei `shot`: Viewmodel (Blaster) kurz zurückschnellen lassen per Tween `position.z: -0.05 → 0` über 0.05 s, zusätzlich zu `rig.kick(0.08)`. **Erledigt, wenn:** Waffe "atmet" beim Feuern, Schuss fühlt sich wuchtiger an.

- [x] **Gegner-Tod: Ausblenden statt sofort weg** – In `scripts/main.gd` `_sync_enemies()` beim Entfernen toter Nodes: `Tween` auf `modulate.a = 0` über 0.25 s, dann `queue_free()`. **Erledigt, wenn:** Getötete Gegner verblassen sauber, kein "Popping".

- [x] **Schadenszahlen schweben hoch & verblassen** – In `scripts/main.gd` `_play_events()` bei `hit`: `FX3D.float_text` prüfen (Position +Y über Zeit, Alpha 1→0 über 1 s). Falls Kit das nicht tut: eigenes `Label3D` mit Tween. **Erledigt, wenn:** Zahlen steigen sichtbar auf, verblassen, nicht starr stehen.

- [x] **Bildschirmrand-Rot (Vignette) bei Spielertreffer** – In `scripts/main.gd` `_play_events()` bei `hurt`: `hud.hurt()` erweitert um roten Rand (z. B. `ColorRect` vollbild, `modulate:a` Tween 0.4→0 über 0.3 s). **Erledigt, wenn:** Treffer sofort spürbar, auch ohne HP-Balken-Blick.

- [x] **Boss-Intro dramatischer** – In `scripts/main.gd` `_play_events()` bei `boss`: `rig.shake(0.3)`, `FX3D.explosion` weiss Scale 3.0, Zeitlupe `Engine.time_scale = 0.3` für 0.5 s (dann 1.0), `hud.toast("BOSS: " + name, 3.0)`. **Erledigt, wenn:** Boss-Erscheinen "Event" wirkt, nicht nur Toast.

- [x] **Touch-Stick Visualisierung (on-screen)** – In `scripts/touch.gd` `_draw()`: Stick-Basis (Kreis, 120 px Radius) + Knopf (36 px) unten links per CanvasItem-Zeichenbefehle, `Input3D.move` daraus lesen. **Erledigt, wenn:** Auf Handy sichtbarer Stick, Daumenführung klar, keine Fehlbedienung.

- [x] **Verbesserungsrunde 2 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **Boss-Tod: Dramatisches Finale** – In `scripts/main.gd` `_play_events()` bei `kill` mit `type == "Prismatiker"`: `rig.shake(0.4)`, `Engine.time_scale = 0.2` für 0.6 s, grosses `FX3D.explosion` weiss Scale 4.0 + Ring, `hud.toast("PRISMATIKER BESIEGT!", 3.0)`, Sound `lose` 0 dB. **Erledigt, wenn:** Boss-Tod sich wie echtes Finale anfühlt, nicht wie normaler Kill.
- [x] **Niedrig-Leben-Warnung (Pulsierender Rand + Sound)** – In `scripts/main.gd` `_sync_hud()`: Wenn `sim.hp / sim.stats.hp_max < 0.3`, `_vignette` rot pulsieren lassen (Tween `modulate:a` 0.3↔0.1 im 1 s Takt) + leiser Heartbeat-Sound (`drop` -10 dB alle 1 s). **Erledigt, wenn:** Spieler spürt kritischen Zustand ohne auf HP-Balken zu schauen.
- [x] **Aktive Perks im HUD anzeigen** – In `scripts/main.gd` `_sync_hud()`: Unter "Trefferquote" Icons/Zeilen für jeden aktiven Perk (Name + kleiner Effekt-Indikator). In `sim.gd` `stats` um `active_perks: Array[String]` erweitern, `Perks.apply` fügt Namen hinzu. **Erledigt, wenn:** Spieler sieht jederzeit, welche Boni aktiv sind.
- [x] **Pause-Menü: "Hauptmenü"-Knopf** – In `scripts/main.gd` `_pause()`: Knopf "Hauptmenü" (grau) unter "Neu starten", führt zu `_show_start()` (Sim stoppen, Menü zeigen). **Erledigt, wenn:** Aus Pause ins Startmenü zurückkehren funktioniert, Musik stoppt.
- [x] **Combo-Zähler für schnelle Kills** – In `sim.gd`: `combo_count`, `combo_timer` (2 s Fenster). Kill setzt `combo_count++`, Timer restartet; Timeout setzt auf 0. Event `combo{n}` bei `combo_count >= 2`. In `main.gd`: Toast "Combo x{n}!" ab 3, `FX3D.ring` cyan, `Sfx.play("powerup", -8)`. **Erledigt, wenn:** Schnelles Töten belohnt sichtbar/akustisch, Anzeige bei 3+ Kills in 2 s.
- [x] **Treffer-Marker Richtung (Screen-Edge Indikator)** – In `scripts/main.gd` `_play_events()` bei `hurt`: `hud.hit_marker()` Richtung zum Angreifer (Pfeil am Bildschirmrand, 0.5 s). Kit `HUD.hit_marker` prüfen, falls nicht: eigener `TextureRect` an Rand. **Erledigt, wenn:** Spieler sieht sofort, woher der Schaden kam.
- [x] **Gegner-Spawn-Vorschau (kurzer Ring am Spawnpunkt)** – In `scripts/main.gd` `_spawn_enemies()` (neu in main.gd, Event von Sim): `FX3D.ring` am Spawnpunkt 0.8 s vor Erscheinen (Farbe = Gegner-Typ), Sound `pluck` -8 dB. In `sim.gd` Event `spawn_soon{pos, type}` 0.8 s vor Spawn. **Erledigt, wenn:** Spawns nicht "aus dem Nichts", fairere Vorwarnung.

- [x] **Verbesserungsrunde 3 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **Pause-Menü: "Einstellungen"-Knopf** – In `scripts/main.gd` `_pause()`: Knopf "Einstellungen" (grau) unter "Ton", öffnet `Menu.settings_screen(self)` (Kit-Standard mit Lautstärke, Empfindlichkeit, Sichtfeld, Grafikstufe, Bildrate, Kamerawackeln). **Erledigt, wenn:** Aus Pause per Knopf ins volle Einstellungen-Menü, Rückkehr per "Zurück" klappt.

- [x] **Sieg Level 1: "Weiter zur Kathedrale"-Knopf** – In `scripts/main.gd` `_show_end()`: Wenn `sim.status == "won"` und `_level_index == 0`, zusätzlicher Knopf "Weiter zur Kathedrale" (grün) über "Neu starten", führt zu `_start_game(1)`. **Erledigt, wenn:** Nach Sieg in Hof direkt Level 2 startet, ohne Hauptmenü-Umweg.

- [x] **Boss-HP-Balken: Name "Prismatiker" anzeigen** – In `scripts/main.gd` `_ready()`: `hud.add_bar("boss", ..., label="Prismatiker")` oder `hud.add_text("boss_name", ...)` über dem Balken. In `_sync_enemies()` Text aktualisieren. **Erledigt, wenn:** Boss-Balken zeigt "Prismatiker" als Beschriftung.

- [x] **Perk-Karten: Farb-Icons passend zum Effekt** – In `scripts/main.gd` `_make_perk_card()`: Linker Rand 8 px farbig (dmg=#ff6b35, fir=#ffcc00, spd=#58c46a, hp=#40a0ff, rng=#00ffe1). **Erledigt, wenn:** Perk-Karten zeigen farbigen Streifen, Zuordnung intuitiv.

- [x] **Combo-Zähler im HUD sichtbar** – In `scripts/main.gd` `_sync_hud()`: Wenn `sim.combo_count >= 2`, `hud.set_text("combo", "Combo x%d" % sim.combo_count)` (gelb, 24 px), nach `combo_timer` Ablauf ausblenden. **Erledigt, wenn:** Combo-Zähler erscheint bei 2+ schnellen Kills, verblasst nach 2 s.

- [x] **Startmenü: Kamerahinweis präzisieren** – In `scripts/main.gd` `_show_start()`: Hinweiszeile "V: Kamera (1./3. Person)" statt "V: Kamera". **Erledigt, wenn:** Startmenü zeigt verständlichen Kamerahinweis.

- [x] **Pause: Hinweis auf Entwicklermenü (F1)** – In `scripts/main.gd` `_pause()`: Grauer Text "Entwicklermenü: F1" unter den Knöpfen (Kit hat Lastanzeige, Zeitlupe, Drahtgitter, Gott-Modus). **Erledigt, wenn:** Pause-Menü zeigt Tipp, F1 öffnet Dev-Menü.
