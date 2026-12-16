# Backlog: Wolken-Springer

## 1. Spielbarer Kern (EINE Aufgabe: alle 3 Stages spielbar, Sieg/Verlust, Bot gewinnt)
- [x] **Kern**: `sim.gd` (3 Stages mit Plattformen static/slide/lift/falling/rotating, 1 Gegner in Stage 1 bei Plattform 8, 1 Pickup in Stage 1 bei Plattform 12, Münzen, Leben, Respawn, Ziel, Blitze Stage 3, Boss 3 Phasen), `bot.gd` (Pfadfolge aller Stages, Sprung an Kanten, Gegner ausweichen, Blitz meiden, Boss besiegen), `main.gd` (Level-Aufbau aller 3 Stages, Input, HUD, Menüs Start/Pause/Sieg/Verlust, Effekte, Sounds, Stage-Wechsel), `balance.json` (Stages 1-3: Plattformen 20/24/28, Münzen 12/18/25 needed, Gegner, Pickups, Boss). Bot gewinnt alle 3 Stages, passiv verliert.
  - **Dateien**: `scripts/sim.gd`, `scripts/bot.gd`, `scripts/main.gd`, `data/balance.json`
  - **Erledigt**: `testen` läuft durch (RESULT: OK), Start → Stage 1 → 2 → 3 → Sieg → Bestwert gespeichert → Neustart → Stage 2 wählbar.
- [x] **Spielgefuehl**: Tempo, Steuerung, Effekte, Sounds abstimmen (DIREKT nach Kern)

## 2. Spielgefuehl: Tempo, Steuerung, Effekte, Sounds abstimmen (DIREKT nach Kern)
- [x] `balance.json`: `player_speed: 5.5`, `jump_speed: 10.0`, `gravity: 28.0`, `coyote_time: 0.14`, `sprint_factor: 1.35`, `fall_delay: 0.6`, `fall_reset: 2.5`. `main.gd`: Touch-Deadzone 0.15, `rig.kick(0.06)` bei Landung, `Fx3d.ring` Radius 1.0, `Sfx.play` Lautstärken: `plat_jump -4 dB`, `plat_land -6 dB`, `plat_coin -3 dB`, `powerup -2 dB`. **Geführtes Tutorial (erste 15 s): 3 markierte Sprünge mit `hud.toast "Springen!"` + `Fx3d.tracer`, dann Hint-Text 15 s**. Sprung-Varianten `plat_jump_a/b/c` zufällig.
  - **Dateien**: `data/balance.json`, `scripts/sim.gd` (tutorial_step), `scripts/main.gd`
  - **Erledigt**: `testen` läuft durch, Spiel fühlt sich "rund" an, Tutorial führt 3 Sprünge an, erstes Hindernis (Gegner) bei 45 s, erstes Pickup bei 60 s.

## 3. balance.json – Stages 1-3 komplette Datenstruktur
- [x] `stages[3]` je mit `platforms[]` (20/24/28), `coins[]`, `enemies[]` (Stage 1: 1 bei Plattform 8, Stage 2: 3, Stage 3: 0 + Boss), `pickups[]` (Stage 1: 1 bei Plattform 12, Stage 2: 2, Stage 3: 2), `world_tag` ("tag"/"abend"/"nacht"), `fog_density`, `ambient`, `lightning_interval` (Stage 3: 5.0), `coins_needed` (12/18/25), `time_limit` (180/240/300), `boss` (nur Stage 3: `{hp: 150, radius: 2.0, phases: 3}`). Plattform-Reihenfolge = Bot-Pfad, Lücken ≤ 2,5 m, Höhendifferenz ≤ 1,2 m.
  - **Dateien**: `data/balance.json`
  - **Erledigt**: `testen` läuft durch (alle 3 Stages), Struktur vollständig.

## 4. sim.gd – Stufen-System, Plattformen, Gegner, Blitze, Boss, Pickups, Tutorial
- [x] `stage := 1`, `_load_stage(stage)` lädt aus `cfg.stages[stage-1]`. `_update_platforms(delta)` für static/slide/lift/falling/rotating. `_move_enemies(delta)` patrouilliert, `_check_enemies()` Kollision Seite=Schaden/Respawn, Oben=besiegt+Münze+Event. `_update_lightning(delta)` Stage 3: zufällige Plattform alle 5 s, Warnung 0,5 s (`lightning_warn_pos`), Events `lightning_warn`/`lightning_strike`. `_update_boss(delta)` Stage 3: Phase 1 Rammen, Phase 2 Kreisen+Windstoß, Phase 3 Blitzsalve, Events `boss_hit`/`phase_change`/`goal`. `_check_pickups()` Kollision → Event `pickup{type}`, `wind_gust_timer` (nächster Sprung 1,5×), `shield_active` (nächster Schaden ignorieren), `time_bonus` (+30 s). `_update_tutorial()`: `tutorial_step` 0→3, markiert Sprünge 1-3 via Event `tutorial_done`.
  - **Dateien**: `scripts/sim.gd`
  - **Erledigt**: `testen` läuft durch, alle Mechaniken funktional, Bot meidet Blitze, besiegt Boss.

## 5. bot.gd – Vollständige KI für alle 3 Stages
- [x] `act(sim)`: liest `sim.stage`, folgt Plattform-Pfad, springt an Kanten (`supported_at`). `_enemy_ahead(sim)` erkennt Sturmwolke vor Spieler → seitlich ausweichen oder von oben springen. Blitze: `sim.lightning_warn_pos` meiden. Boss: Phase 1/2 auf Kopf springen (`_can_jump_on_boss`), Phase 3 seitlich ausweichen (`_strafe_from_boss`), nutzt Windschub-Pickup. Stage-Wechsel: `sim.status=="won" && stage<3` → `stage+=1; _load_stage(stage)`.
  - **Dateien**: `scripts/bot.gd`
  - **Erledigt**: `testen` läuft durch, Bot gewinnt alle 3 Stages inkl. Boss deterministisch.

## 6. main.gd – Stage-Wechsel, Welt-Stimmung, Tutorial-Darstellung
- [x] `_load_stage(stage)`: alte Nodes `queue_free()`, `World.build` mit Stage-Config (`world_tag`, `fog_density`, `ambient`), `_build_level` neu für Stage-Daten. Deko: `Level.props` Stage-spezifisch (feste Seeds). **Tutorial: erste 3 Plattformen mit `Fx3d.tracer` Pfeil markiert, `hud.toast "Springen!"` bei jedem Sprung, nach 3 Sprüngen `hud.add_hint` 15 s**.
  - **Dateien**: `scripts/main.gd`
  - **Erledigt**: `testen` läuft durch, 3 Stages ladbar, Stimmung wechselt, Tutorial sichtbar.

## 7. main.gd – Gegner, Pickups, Boss-HUD, Blitze, Tutorial-Effekte (Darstellung)
- [x] Gegner: `Models.make("plattformer/cloud", 0.8)` dunkel getintet. Pickups: Kenney `plattformer/coin` getintet (gelb/blau/grün). Boss-HUD: `hud.add_bar("boss", Rect2(340, 660, 600, 22), Color("#c03030"))` nur bei Boss. Blitze: `Fx3d.tracer` (Warnung), `Fx3d.explosion` (Einschlag), `rig.shake(0.2)`. `_play_events`: Cases `pickup`, `hit`, `enemy_defeated`, `boss_hit`, `phase_change`, `lightning_warn`, `lightning_strike`, `tutorial_done` (Tracer-Pfeil zum nächsten Sprung).
  - **Dateien**: `scripts/main.gd`
  - **Erledigt**: `testen` läuft durch, alle Effekte/Töne sichtbar, Tutorial-Pfeile führen.

## 8. FORMA-Modelle erstellen (5 Dateien für Identität)
- [x] `data/models/windgeist.forma` (Spieler: Kugel 0,4 + 3 `cone` Schwänzchen, pastellblau emissive 0,2).
  - **Dateien**: `data/models/windgeist.forma`
  - **Erledigt**: `testen` zeigt keine `FORMA-FEHLER`, Modell ladbar.

- [x] `data/models/sturmwolke.forma` (Gegner: `sphere(0,6)` + `box(0,2,0,1,0,6)` Augen, dunkelgrau).
  - **Dateien**: `data/models/sturmwolke.forma`
  - **Erledigt**: `testen` zeigt keine `FORMA-FEHLER`, Modell ladbar.

- [x] `data/models/bosswolke.forma` (Boss: `sphere(1,2)` + 4 `cone` Arme, `emissive` gelb).
  - **Dateien**: `data/models/bosswolke.forma`
  - **Erledigt**: `testen` zeigt keine `FORMA-FEHLER`, Modell ladbar.

- [x] `data/models/windkristall.forma` (Kristall: `loft` 6-seitig, `emissive` gold, `rotation.y`).
  - **Dateien**: `data/models/windkristall.forma`
  - **Erledigt**: `testen` zeigt keine `FORMA-FEHLER`, Modell ladbar.

- [x] `data/models/rastplatz.forma` (Checkpoint: Ring `torus(0,8,0,1)` + `cylinder` Säule, cyan emissive + Partikel).
  - **Dateien**: `data/models/rastplatz.forma`
  - **Erledigt**: `testen` zeigt keine `FORMA-FEHLER`, Modell ladbar.

## 9. main.gd – FORMA-Modelle einbinden & visuelle Rückmeldung
- [x] Ersetze Kenney durch FORMA: Spieler (`rig.set_hero(Models.make("custom/windgeist", 1.0))`), Gegner (`Models.make("custom/sturmwolke", 1.0)`), Boss (`Models.make("custom/bosswolke", 1.2)`), Kristalle (`Models.make("custom/windkristall", 0.5)` rotierend), Checkpoints (`Models.make("custom/rastplatz", 1.0)` mit Partikeln).
  - **Dateien**: `scripts/main.gd`
  - **Erledigt**: `testen` läuft durch, FORMA-Modelle sichtbar, Kenney-Fallback entfernt.

- [x] HUD: `add_text("stage", Vector2(24, 134), 20)` "Etappe 1/3". Leben: 3 Herzen ("♥♥♥"→"♥♥"→"♥"), `hud.hurt()` rot aufblitzen. Fallende Plattformen: `Fx3d.ring` beim Brechen. Checkpoint: `Fx3d.burst` cyan + `hud.toast "Rastplatz erreicht"`. **Pickup-Icons 32×32 px neben Leben**.
  - **Dateien**: `scripts/main.gd`
  - **Erledigt**: `testen` läuft durch, visuelle Rückmeldung bei allen Aktionen.

## 10. Startmenü – Bestwert pro Etappe, Etappen-Auswahl, Tagesziel
- [x] `_show_start`: `Ui.info_screen` Titel "Wolken-Springer", 4 Zeilen, Knopf "Start". **Bestwert pro Etappe: 3 Zeilen `Save.read("best_coins_1/2/3", 0)` + `Save.read("best_time_1/2/3", 999)`**. "Etappe wählen" (nur wenn `Save.read("unlocked", 1) > 1`) → Sub-Menü. **Tagesziel: "Sammle 50 Kristalle heute" → `Save.read("daily_coins", 0)` + `Save.read("daily_date", "")` (Reset 00:00), Belohnung: kosmetischer Trail-Farbe (Save `trail_color`)**.
  - **Dateien**: `scripts/main.gd`
  - **Erledigt**: Startmenü zeigt 3 Bestwerte, Etappen wählbar, Tagesziel mit Trail-Belohnung.

## 11. Sieg- & Verlustbildschirm mit Statistik, Persistenz, Knappes Scheitern
- [x] `_show_end(title)`: `Ui.screen` Titel ("Gipfel erreicht!" / "Abgestürzt"), Statistik: "Kristalle: X/Y  Zeit: Zs  Bestwert: X/Y  Bestzeit: Zs". **Knappes Scheitern: "Nur 2 Kristalle fehlten!" / "0,8 s zu langsam!"**. Knopf "Neu starten" (grün, groß) → Stage 1 oder gleiche Stage. Knopf "Etappe wählen" (gelb) → Sub-Menü. Bei Sieg: `Save.store("best_coins_<stage>", max(...))`, `Save.store("best_time_<stage>", min(...))`, `Save.store("unlocked", max(unlocked, stage+1))`, `Save.store("daily_coins", daily_coins + coins)`.
  - **Dateien**: `scripts/main.gd`
  - **Erledigt**: Sieg/Verlust zeigt Statistik, Bestwerte pro Etappe persistieren, knappes Scheitern-Text, Tagesziel zählt. "Neu starten"-Knopf funktioniert in UI-Test (lost & won).

## 12. Leistung – Drawcalls, Dreiecke, Knoten optimieren (MultiMesh, queue_free)
- [x] Kristalle: `MultiMeshInstance3D` (`_coin_multimesh`). Gegner: `MultiMeshInstance3D` (`_enemy_multimesh`). Tote Gegner/Pickups: `queue_free()` + aus Array entfernen. Partikel: `Fx3d.burst` `amount` ≤ 15, `lifetime` ≤ 0,8. Deko-Wolken: `MultiMesh` (`Level.props` konvertieren). Ziel: < 1200 Drawcalls, < 900k Tris, < 3500 Nodes (Dev-Menü Lastanzeige).
  - **Dateien**: `scripts/main.gd`
  - **Erledigt**: Dev-Menü Lastanzeige zeigt Werte im grünen Bereich.

## 13. Optik & Sound – .loop/optik.md beheben, Lautstärke-Balance, Wind-Loop
- [x] **Optik**: `.loop/optik.md` Messwerte → `World.build` `sun_energy: 1.4`, `ambient: 0.6`, Boden dunkler (`Models.tint` Plattformen). Kamera `rig.distance = 6.5`, `rig.height = 2.0`, Boss-Höhe ≤ 6 m. HUD-Schrift ≥ 22, Kontrastfarben (weiß + schwarzer Outline via `hud.add_text`). **Sound**: `AudioStreamPlayer3D` "wind_loop" an Kamera (rig), Volume `Settings.value("master") * -10 dB` (via `walking.ogg` Loop). `plat_jump_a/b/c` zufällig, `plat_land` + `walking` kurz. Boss-Blitze: `blaster` + `enemy_attack` layered. Master ≤ 0 dB. `sim.events.clear()`.
  - **Dateien**: `scripts/main.gd`, `data/balance.json` (Boden-Farben)
  - **Erledigt**: `.loop/optik.md` Messwerte leer, Sound angenehm, Einstellungen wirken, keine doppelten Töne. Wind-Loop nun implementiert.

## 14. Determinismus & Randfälle – Respawn, Coyote, Falling-Reset, Zeitlimit
- [x] Respawn: `player_y` exakt auf Plattform-Oberfläche (`platform_pos(checkpoint).y`), `vy = 0`, `on_ground = true`. Falling-Reset: `_fall_state = 0`, `_offsets = ZERO`, Spieler darauf → nicht hängen. Coyote: nur wenn `on_ground` wahr **war** (nicht bei Falling-Abgang). Zeitlimit pro Stage: 180/240/300 in `balance.json` `time_limit`.
  - **Dateien**: `scripts/sim.gd`, `data/balance.json`
  - **Erledigt**: `testen` läuft durch, keine hängenden Respawns, deterministisch (2× Bot = gleiches Ergebnis).

## 15. Finaler Test – Alles spielbar, Bot gewinnt, keine Fehler
- [x] Führe `testen` 3× aus. Prüfe: Start → Stage 1 → 2 → 3 → Sieg → Bestwerte pro Etappe gespeichert → Tagesziel aktualisiert → Neustart → Stage 2 wählbar → Spielen → Sieg. Pause/Weiter funktioniert. Handy-Steuerung (Simulator) funktioniert. Keine Fehler in Konsole. `PLAN.md` und `BACKLOG.md` aktuell.
  - **Dateien**: (keine Änderungen, nur Verifikation)
  - **Erledigt**: Alle Tests grün, Spiel fühlt sich fertig an.
- [!] **Verbesserungsrunde 1 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **Verbesserungsrunde 2 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **Wind-Loop-Sound einbauen**: `AudioStreamPlayer3D` als Kind der Kamera (rig) mit `walking.ogg` als Loop, Lautstärke `Settings.value("master") * -10 dB`, spielt während des Spiels (nicht in Menüs). Implementiert in `main.gd:_setup_wind_loop()` / `_stop_wind_loop()`.
- [x] **Trail-Effekt für tägliche Belohnung**: `trail_color` wird gespeichert aber nur einmal beim Start genutzt. Während des Laufens `Fx3d.tracer` alle 0,15 s an Füßen mit `trail_color`, nur wenn `daily_coins >= 50` (Belohnung freigeschaltet).
- [x] **FORMA-Modelle mit `bevel` aufwerten**: Alle 5 `.forma`-Dateien (`windgeist`, `sturmwolke`, `bosswolke`, `windkristall`, `rastplatz`) bekommen `| bevel(all, 0.05)` am Ende jedes Teils für abgerundete Kanten (FORMA.md: "macht Modelle sofort wertiger"). `windkristall` nutzt `0.02` wegen kleiner Geometrie.
- [x] **Boss-Phasen visuell stärker**: Phase 1→2: `Fx3d.burst` orange + `rig.shake(0.15)`. Phase 2→3: `Fx3d.burst` rot + `rig.shake(0.2)` + Boss `emissive_strength` 0,5→1,0. Blitze Phase 3: `Fx3d.tracer` vor jedem Schlag.
  - **Dateien**: `scripts/sim.gd` (boss_lightning_warn_timer, lightning_warn Event), `scripts/main.gd` (_increase_boss_emissive, phase_change handler)
  - **Erledigt**: `testen` läuft durch, Boss Phase 3 Blitze haben Warn-Tracer, Emissive erhöht sich in Phase 3.
- [x] **Screen-Shake bei Boss-Angriffen**: Phase 1 (Rammen): `rig.shake(0.1)` pro Ladung via `boss_charge_impact` Event. Phase 2 (Windstoß): `rig.shake(0.15)` bei Gust. Phase 3 (Blitze): `rig.shake(0.2)`.
- [x] **Sturmwolke-Tod mit Effekt**: `Fx3d.burst` grau/weiß (15 Partikel), `Actors.flash` rot, `queue_free()` nach 0,3 s, Node aus Array entfernt. Respawn erstellt neuen Node.
- [x] **Sprint-Visuelles Feedback**: Während `sim.sprint && sim.on_ground`: `Fx3d.ring` alle 0,3 s an Füßen (Radius 0,8, Farbe `trail_color`, alpha 0,3).
- [x] **Kristall-Magnet (Quality of Life)**: In `_update_visuals`: Münzen im Radius 2,5 m werden pro Frame 15 % zum Spieler gezogen (horizontal), erleichtert Einsammeln auf bewegten Plattformen.

- [x] **Verbesserungsrunde 3 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **Coyote-Time-Visualisierung**: Letzten 0,1 s vor Sprungende Fuss-Scheinwerfer (Ring) anzeigen, damit Spieler "letzten Moment" spueren. `main.gd:_update_visuals` prueft `sim.coyote_timer < 0.15 && sim.coyote_timer > 0`.
- [x] **Pickup-Dauer im HUD**: Icons fuer Windschub/Schild zeigen verbleibende Zeit (Balken oder Zahl) neben dem Icon. `hud.add_bar` fuer `pickup_wind`/`pickup_shield` mit Timer-Update in `_update_hud`.
- [x] **Perfekte Landung Bonus**: Landet Spieler innerhalb 0,1 s nach Sprunghohepunkt (vy ~ 0) auf Plattform -> `Fx3d.burst` weiss/gold, `hud.toast "Perfekt!"`, +1 Kristall (Event `perfect_land` in `sim.gd`).
  - **Dateien**: `scripts/sim.gd` (apex_timer, was_in_air, perfect_land Event), `scripts/main.gd` (Handler mit Burst, Toast, Bonus-Kristall)
  - **Erledigt**: `testen` läuft durch, perfekte Landungen werden belohnt.
- [x] **Checkpoint-Aktivierung sichtbarer**: Beim Erreichen `Fx3d.burst` cyan (bereits) + `rig.kick(0.1)` + Kamera zoomt kurz `rig.distance 6.5->5.5->6.5` (0,3 s). `sim.gd` Event `checkpoint_reached`.
  - **Dateien**: `scripts/sim.gd` (Event), `scripts/main.gd` (Handler mit rig.kick, Tween-Zoom, Sound, Toast)
  - **Erledigt**: `testen` läuft durch, Checkpoint-Event wird gefeuert, visuelle Rückmeldung sichtbar.
- [x] **Blitz-Warnung Bildschirm-Flash**: Bei `lightning_warn` ganzes Bild kurz rot aufblitzen (`ColorRect` Overlay via `_flash_screen`), nicht nur Tracer. `main.gd:_play_events` Case `lightning_warn` + `_setup_screen_flash` + `_flash_screen`.
- [x] **Camera Look-Ahead**: Bei Sprint & Geschwindigkeit > 4 leichtes Kamera-Vorausschauen in Blickrichtung (Offset in `rig.update`). `main.gd:_update_visuals`.
- [x] **Fallende Plattform Risse**: `falling` Plattform zeigt wachsende Risse (Decal/Textur) waehrend `fall_delay`, via `Models.tint` Rot-Anteil steigern. `main.gd:_update_visuals` Plattform-Update.
  - **Dateien**: `scripts/main.gd`
  - **Erledigt**: `testen` läuft durch, fallende Plattformen werden während `fall_delay` rot getönt (steigend).
- [x] **Boss Phase 3 Blitz-Telegraph**: Vor jedem Boss-Blitz `Fx3d.tracer` von Boss zu Zielposition (0,5 s), wie Umgebungs-Blitze. `sim.gd` `boss_lightning_warn` Event + `main.gd` Handler.
  - **Dateien**: `scripts/sim.gd`, `scripts/main.gd`
  - **Erledigt**: `testen` läuft durch, Boss Phase 3 Blitze haben Warn-Tracer vom Boss zur Zielposition.
