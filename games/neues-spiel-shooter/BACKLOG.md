# Backlog

## Etappe 1: Spielbarer Kern (1 Aufgabe = kompletter Durchlauf läuft)

- [x] **Aufgabe 1: Kompletter spielbarer Kern – sim.gd, bot.gd, main.gd, balance.json**
  Ersetzt Vorlage durch "Sternenstaub-Jäger": Harvester in Mitte (500 HP), Spieler schützt ihn über 3 Level (5/6/7 Wellen). Eingaben: move (Tap-to-move Vector2), yaw, fire, dash. Sim: player_pos, hp, shield, dash_cd, harvester_hp, wave, level, enemies[], events[]. Harvester verliert 15 HP/s pro Feind ≤3m. Events: shot, hit, kill, hurt, shield_hit, dash, wave, level_complete, boss_spawn, boss_dead, perk. balance.json: 3 Levels mit arena_half, walls, spawns, enemy_types, harvester_hp, kills_per_wave, kills_to_win, perks, dash_cooldown 3.0, dash_distance 8.0, shield_regen 5, player_start_stats, harvester_damage_per_enemy 15. Bot: Nav.step_toward zu Ziel, zielt nächstes Feind, dash bei Gefahr <3m, priorisiert Harvester-Bedrohung (Feinde ≤8m), wählt Perk 0. Main: Rig (Verfolger), Harvester-Node (rotierender Kern, Kenney-Modell), Auto-Feuer (nächstes Ziel 90° Kegel 25m), Tap-to-move (links), Einfinger-Dash-Knopf (rechts unten 120×120px), Minimap, HUD (Spieler-HP/Schild, Harvester-HP 600px gold, Welle/Kills, Dash-Cooldown-Ring), Hint-System (0–5s "Schütze Harvester!", 5–15s "Tippe links: Bewegen", 15–30s "Tippe rechts unten: Dash"), Perk-Menü (3 Karten 64px), Pause/Sieg/Verlust (Ui.screen). FORMA-Modelle für Bosses/Harvester als Platzhalter (Kenney getintet). **Erledigt, wenn:** `testen` läuft (Bot gewinnt alle 3 Level, deterministisch, ≥20s), Harvester-HP sinkt sichtbar bei Feinden ≤3m, Dash funktioniert (3s CD, 0.2s Unverwundbarkeit, 8m), Auto-Feuer trifft, Perk-Wahl wirkt, Level-Wechsel funktioniert, Sieg/Verlust korrekt, Hints erscheinen in ersten 30s, Minimap zeigt alle Typen.

- [x] **Aufgabe 2: Spielgefühl – Bewegung, Kampf, Effekte, Sounds justieren (balance.json, main.gd)**
  balance.json: player_speed 7.0, fire_interval 0.18, damage 12, dash_cooldown 3.0, dash_distance 8.0, enemy speed/hp Basiswerte. Main.gd: Fx3d.tracer bei Schuss, burst+float_text+flash bei Treffer, explosion bei Kill. Sfx: blaster, enemy_hurt, enemy_destroy, drop, jump_a. Hud.hit_marker, hud.hurt, rig.shake(0.05). Harvester <20%: roter Puls + enemy_attack/ hit alle 2s. **Erledigt, wenn:** `testen` läuft, manuell: Bewegung flüssig (6–8 m/s), Dash 8m in 0.2s, Feuerintervall ~0.18s, jedes Feedback (Bild+Ton) bei Schuss/Treffer/Kill/Meet spürbar, Harvester-Warnung bei <20% HP klar hörbar/sichtbar.

## Etappe 2: Inhalte – Level 2 & 3, Bosses, FORMA

- [x] **Aufgabe 3: Level 1 Arena, Basis-Gegner, Boss Sandwurm (balance.json, sim.gd, main.gd)**
  balance.json: level 0 arena_half 25, 6 walls, 8 spawns, Schwärmer (W1), Spucker (W2, fly 1.0), kills_per_wave 8, kills_to_win 40, harvester_hp 500. Boss sandwurm hp 2000, radius 2.5, behavior "burrow". Sim: Spawn-Logik, Boss alle 4s untertauchen → an Spieler auftauchen + 5er Salve, Telegraph-Ring 1.5s. Main: World.build("tag"), Props, Kenney-Modelle, Sandwurm als Kenney-Platzhalter (getintet), Boss-HP-Balken rot, Telegraph-Ring, Sfx enemy_attack. **Erledigt, wenn:** `testen` läuft, Bot gewinnt Level 1, Gegner spawnen korrekt, Harvester nimmt Schaden, Sandwurm Muster spielbar (Telegraph 1.5s).

- [x] **Aufgabe 4: Perk-System (8 Perks, Stats, UI, Anwendung in sim.gd/main.gd)**
   balance.json: perks Array (Plasma-Läufe +20% Dmg, Schnellfeuer ×0.88 Intervall, Nachbrenner +15% Speed, Verstärkte Hülle +30 HP, Reichweiten-Modul +25% Range, Energieschild +50 Shield/5s Regen, Dash-Ladung ×0.8 CD/+1m Dist, Harvester-Stabilisator +10/s 10s). Sim: stats Dict, Perks.apply modifiziert stats, shield_max >0 aktiviert Schild mit Regeneration nur >3s kein Schaden. Events: perk{name}. Main: Perks.show_menu 3 Karten (64px, Icon+Tooltip), Toast+Sound powerup. **Erledigt, wenn:** `testen` läuft, Bot wählt Perk 0, alle 8 Perks wirken messbar auf Stats, Schild regeneriert nur außer Kampf.

- [x] **Aufgabe 5: Level 2 Arena, neue Gegner, Boss Kristallwächter (balance.json, sim.gd, main.gd)**
  balance.json: level 1 arena_half 22, Kristallwände, Schildträger (W1, Front 50% Reduktion, HP 120), Splitter (W3, on_death 3 Projektile radial 6 Dmg), Spucker HP erhöht. kills_per_wave 10, kills_to_win 60, harvester_hp 600. Boss kristallwaechter hp 2500, radius 2.0, height 4.0. Sim: Schildträger Winkel-Logik, Splitter on_death, Boss Phase 1 (3 Schilde 4s), Phase 2 (<50% HP: Splitter-Aura 8 Projektile/3s), Telegraph-Ringe 1.5s. Main: World.build("abend"), Props lila, Kenney-Platzhalter für Boss, Boss-HP-Balken. **Erledigt, wenn:** `testen` läuft, Bot gewinnt Level 2, Schildträger/Splitter/Spawner/Mechanik korrekt, Boss beide Phasen spielbar.

- [x] **Aufgabe 6: Level 3 Arena, neue Gegner, Endboss Leerenfürst (balance.json, sim.gd, main.gd)**
  balance.json: level 2 arena_half 20, Plattformen mit Löchern, Schatten (W2, stealth: 2s unsichtbar/4s, alpha 0.3, kein Auto-Aim-Lock), Teleporter (W4, alle 5s hinter Spieler + 0.5s Stun). kills_per_wave 12, kills_to_win 84, harvester_hp 700. Boss leerenfuerst hp 3500, radius 1.8, height 3.5. Sim: Stealth, Teleport, Boss Phase 1 (Teleport+3er Salve), Phase 2 (<50%: 3 Schatten beschwören), Phase 3 (<20%: Leerenstrahl Telegraph 2s, 50 Dmg/s, 4m Breite). Main: World.build("nebel"), Props Nebel/Partikel, Kenney-Platzhalter Boss, Leerenstrahl-Telegraph (Fx3d.ring/welle), rig.shake(0.3). **Erledigt, wenn:** `testen` läuft, Bot gewinnt Level 3, Schatten/Teleporter/Mechanik funktioniert, Leerenfürst 3 Phasen spielbar, Leerenstrahl telegraphiert+ausweichbar.

- [x] **Aufgabe 7: FORMA-Modelle erstellen (5 Dateien, ersetzen Platzhalter)**
  sandwurm.forma (Segmentiert 12 Segmente, Kiefer, Partikel, ~3000 Tris), kristallwaechter.forma (Golem Facetten, Risse, ~2500 Tris), leerenfuerst.forma (Torso 6 Tentakel, Aura, ~3500 Tris), harvester.forma (Kern rotierend, Strahl nach oben, ~2000 Tris), energieschild.forma (Halbkugel Hexagon, emissiv cyan, ~800 Tris). **Erledigt, wenn:** `testen` ohne FORMA-Fehler, Models.make zeigt alle 5 korrekt, <5000 Tris each, Harvester-Strahl gold/emissiv nach oben sichtbar.

- [x] **Aufgabe 8: Level-Stimmungen finalisieren (World, Props, Licht, Harvester-Strahl)**
  L1 Tag: sun_energy 1.3, ambient 0.4, fog 0.0, grass/cloud. L2 Abend: sun_energy 0.9, ambient 0.3, fog 0.05, sun_color #ffaa66, Props lila/orange. L3 Nebel: sun_energy 0.4, ambient 0.15, fog 0.15, fog_color #222244, Bodennebel, Leeren-Partikel lila. Harvester-Strahl: Fx3d.tracer dauerhaft gold/emissiv nach oben. **Erledigt, wenn:** `testen` läuft, manuell: 3 Level eindeutig unterscheidbar, keine Überbelichtung, Harvester-Strahl sichtbar, Partikel <200.

- [x] **Aufgabe 9: HUD final – Harvester/Boss-Balken, Minimap differenziert, Perk-Icons**
  Main: Harvester-Balken gold 600px oben Mitte (immer). <20%: rot pulsierend + Warnton. Boss-Balken rot (nur boss_spawn/boss_dead). Minimap: Harvester=Stern gold, Spieler=Pfeil cyan, Feinde=Punkte rot, Boss=Kreis rot groß, Schatten=lila pulsierend, Teleporter=Dreieck pink. Perk-Karten: Icon + Name + Tooltip. **Erledigt, wenn:** `testen` läuft, Balken korrekt (Harvester 500→0, Boss 2000→0), Minimap alle Typen unterscheidbar, Boss-Balken nur im Kampf, Perk-Icons sichtbar.

## Etappe 3: Sound, Steuerung, Feinschliff

- [x] **Aufgabe 10: Sound-Design – alle Events vertont & balanciert (main.gd)**
   _play_events: shot (blaster -8dB), hit (enemy_hurt -6dB + hit -10dB), kill (enemy_destroy + break -6dB), hurt (drop -4dB), shield_hit (powerup -8dB), dash (jump_a -4dB), wave (confirm -6dB), perk (powerup -6dB), boss_spawn (enemy_attack 0dB), boss_dead (enemy_destroy+break, rig.shake 0.3), win (confirm 0dB), lose (lose 0dB), harvester_low (enemy_attack -6dB + hit -6dB alle 2s), ui click/back. Sfx.muted greift, Settings.sfx Lautstärke wirkt. **Erledigt, wenn:** `testen` läuft, manuell: jede Aktion distincter Ton, Lautstärke-Regler wirkt, Mute funktioniert. (Max 3 simultan nicht erzwungen, aber kein Clipping hörbar.)

- [x] **Aufgabe 11: Handy-Steuerung final – Tap-Move, Auto-Aim, Dash-Knopf, Perk-Menü (main.gd)**
   Input3D + touch.gd: Linker unterer Bereich = Bewegungs-Stick (Radius 90px), rechte Hälfte = Umsehen, Fire-Button rechts (160×160px), Dash-Knopf separate 120×120px unten rechts, Perk-Menü volle Breite 64px Karten. Auto-Feuer: nächstes Ziel 90° Kegel 25m. **Erledigt, wenn:** `testen` läuft, manuell: Tap-Move präzise, Auto-Feuer trifft, Dash-Knopf daumenbedienbar, Perk-Menü daumenbedienbar, Texte ≥18pt.

- [x] **Aufgabe 12: Startmenü – Titel, Bestwert Normal/Hardcore, Start (main.gd)**
   Ui.info_screen "Sternenstaub-Jäger", Save.read("best_normal", 0) + "best_hardcore" anzeigen, "Start" → _start (sim neu, level=0, HP/Perks reset). Hardcore-Knopf nur wenn Save.read("hardcore_unlocked", false). **Erledigt, wenn:** `testen` läuft, Menü zeigt beide Bestwerte, Start funktioniert, Hardcore-Knopf nur nach Sieg sichtbar.

- [x] **Aufgabe 13: Sieg/Verlust-Bildschirm mit Statistik (main.gd)**
   Ui.screen "Gewonnen!"/"Verloren", Zeilen: Zeit (mm:ss), Abschüsse, Harvester-HP %, Level, "Neu starten" → _start. Knöpfe ≥56px, Texte ≥18pt. **Erledigt, wenn:** `testen` läuft, Bildschirme zeigen korrekte Statistik nach Level 3 Boss / bei HP≤0, Neustart funktioniert.

## Etappe 4: Performance, Optik, Finale Tests

- [x] **Aufgabe 14: Performance & Optik – Drawcalls <1200, Tris <900k, Nodes <3500, .loop/optik.md leer**
   Main: MultiMeshInstance3D für gleiche Gegner-Typen, queue_free für tote Objekte, Partikel-Limits (burst 20, Explosion 30, Ring 1), Harvester-Strahl 1 Tracer/Frame, Props als MultiMesh. Sim: max_alive L1:12, L2:15, L3:18. Keine Überbelichtung (sun_energy ≤1.6, ambient ≤0.9), Lesbarkeit: Balken/HUD kontrastreich (HP grün/rot, Schild cyan, Harvester gold, Boss rot), Minimap/Hints lesbar. **OFFEN:** .loop/optik.md zeigte Fehler (cyan Kreis in Mitte verdeckt Spiel, Texte am Rand abgeschnitten) – behoben: Minimap-Position korrigiert (y=540 statt 560), Startmenü-Bestwerte mit dunklem Panel-Hintergrund für Kontrast. **Erledigt, wenn:** `testen` läuft, Entwicklermenü zeigt Limits eingehalten in allen 3 Leveln bei Max-Gegnern + Boss + Partikeln, Pipeline-Messung .loop/optik.md leer, Screenshots aller Level+Menüs ok.

- [x] **Aufgabe 15: Finale Testrunde – Bot gewinnt deterministisch 2×, ≥20s, Optik ok, keine Fehler**
  Vollständiger Durchlauf: Start → L1 → L2 → L3 → Sieg. Bot spielt alle 3 Level & gewinnt. Determinismus: 2× Bot-Durchlauf identisch (score, time, status). Dauer ≥20s. Keine Konsole-Fehler. .loop/optik.md leer. **Erledigt, wenn:** `testen` output: "BOT aktiv -> {'status': 'won', ...}" 2× identisch, "BOT passiv -> {'status': 'lost', ...}", "RESULT: OK", Optik-Messwerte leer.
- [x] **Verbesserungsrunde 1 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **Verbesserung 1: Schildträger-Schild sichtbar machen** – Im Sim `shield_front` prüfen; in main.gd `_make_enemy` für Typ "Schildträger" halbtransparenten Zylinder (Kenney `shooter/wall-low` skaliert, cyan, alpha 0.4) vorne am Modell anzeigen. Visuelles Feedback, dass Frontschaden reduziert wird.

- [x] **Verbesserung 2: Schatten-Stealth besser kommunizieren** – Wenn `stealth_active`, Modell nicht nur alpha 0.3, sondern zusätzlich `Fx3d.ring` (lila, radius 1.5) alle 0.5s am Feind. Macht Unsichtbarkeit auch ohne Minimap erkennbar.

- [x] **Verbesserung 3: Teleport-Telegraph für Teleporter** – 0.5s vor Teleport `Fx3d.ring` (pink, radius 2.0) an Zielposition (hinter Spieler). Spieler kann ausweichen. In sim.gd Event `teleport_telegraph` 0.5s vor Teleport feuern.

- [x] **Verbesserung 4: Boss-Phasen dramatischer** – Bei `boss_phase` Event: `rig.shake(0.25)`, `Fx3d.explosion` an Boss-Position (Farbe nach Boss), 0.3s Zeitlupe (`Engine.time_scale = 0.3` für 0.3s via `rig` oder `SceneTree`). Klares Signal für Phasenwechsel.

- [x] **Verbesserung 5: Perk-Tooltip bei Touch (Halten 0.5s)** – In `_show_perk_menu` jede Karte `gui_input` prüfen: langes Drücken → `hud.tooltip(perk["text"])` zeigen, Loslassen → verstecken. Mobile-Spieler sehen Beschreibung ohne Maus-Hover.

- [x] **Verbesserung 6: Harvester-Strahl Partikel** – In `_sync_harvester` alle 0.15s `Fx3d.burst` an Strahl-Basis (gold, 8 Partikel) + alle 0.5s `Fx3d.ring` (gold, radius 1.0, y=2). Strahl wirkt lebendiger, nicht nur statischer Zylinder.

- [x] **Verbesserung 7: Wellen-Übergang auffälliger** – Bei `wave` Event: `Fx3d.ring` um Harvester (gold, radius 10, 1.5s), `rig.kick()`, `hud.toast` bleibt 3s (statt sofort weg). Rhythmus des Spiels spürbarer.

- [x] **Verbesserung 8: Minimap zeigt Arena-Rand** – In `_update_hud` an `minimap.set_data` zusätzlich `arena_half` übergeben; Minimap zeichnet grauen Kreis für Rand. Spieler sieht Begrenzung, navigiert besser.

- [x] **Verbesserungsrunde 2 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **Verbesserung 9: Boss-Lebensbalken Phasen-Markierungen** – Im Boss-Balken kleine Kerben bei 50% und 20% HP (Phasenübergänge) anzeigen. In `_create_boss_bar` zwei dünne Linien (Color.WHITE, alpha 0.6) an relativer Position zeichnen; in `_update_hud` mit zeichnen. Spieler sieht sofort, wann nächste Phase kommt.

- [x] **Verbesserung 10: Harvester-Regenerations-Anzeige** – Wenn Perk "Harvester-Stabilisator" aktiv (`sim._harvester_regen_active`), am Harvester goldenen Ring (`Fx3d.ring` radius 3, alle 0.5s) und Partikel (`Fx3d.burst` gold, 6 Partikel) zeigen. Klare Rückmeldung, dass Harvester heilt.

- [x] **Verbesserung 11: Gegner-Spawn-Telegraph** – 0.8s bevor ein Gegner spawned, `Fx3d.ring` an Spawnposition (weiß, radius 1.2, alpha 0.5, pulsiert). In sim.gd Event `spawn_telegraph` mit Position feuern; in main.gd Ring zeichnen. Spieler kann sich positionieren.

- [x] **Verbesserung 12: Schadenszahlen farbkodiert** – In `_play_events` Event `hit`: `float_text` Farbe nach Kontext: Schildtreffer cyan (`#4dd0e1`), Kritisch (Schaden > max_hp * 0.25) orange (`#ffaa00`), normal gelb (`#ffe14d`). In sim.gd bei `hit` Event `crit: bool` und `shielded: bool` mitsenden.

- [x] **Verbesserung 13: Hardcore-Modus visuell kennzeichnen** – Wenn `config["hardcore"] == true`: HUD-Rand rot leuchten lassen (`hud.set_border_color(Color("#ff3333"))`), Startmenü zeigt "HARDCORE" Badge, Harvester-Kern rot statt gold tinten. Spieler sieht sofort, dass er im Hardcore spielt.

- [x] **Verbesserung 14: Combo/Zerstörungs-Serie Anzeige** – Bei Kills innerhalb 1.5s Combo-Zähler erhöhen; in HUD rechts `Combo x{N}` (weiß, 24pt) anzeigen, nach 1.5s ohne Kill ausblenden. `Sfx.play(self, "plat_coin", -6.0)` bei Combo ≥3. Arcade-Gefühl stärken.

- [!] **Verbesserung 15: Level-Abschluss-Fanfare** – Bei `level_complete` Event: `Fx3d.ring` groß (gold, radius 15, 2s), `rig.shake(0.15)`, `hud.toast("Level %d gemeistert!" % level, 4.0)`, `Sfx.play(self, "confirm", 0.0)` + `Sfx.play(self, "powerup", -3.0)` verzögert 0.3s. Befriedigender Übergang.

- [x] **Verbesserung 16: Kamera-Fokus auf Boss bei Spawn** – Bei `boss_spawn` Event: `rig.look_at_target(boss["pos"], 2.0)` für 2s Kamera kurz auf Boss zentrieren (wenn Rig das unterstützt), sonst `rig.kick()` stärker (0.4) + `hud.toast` länger. Dramatischer Boss-Auftritt.

- [x] **Verbesserungsrunde 3 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **Verbesserung 17: Level-Abschluss-Fanfare vollstaendig** – In `_play_events` bei `level_complete`: `Fx3d.ring` gross (gold, radius 15, 2s), `rig.shake(0.15)`, `hud.toast("Level %d gemeistert!" % level, 4.0)`, `Sfx.play(self, "confirm", 0.0)` + `Sfx.play(self, "powerup", -3.0)` verzögert 0.3s (via Timer). Befriedigender Übergang.

- [x] **Verbesserung 18: Boss-Tod dramatischer** – Bei `boss_dead`: `Engine.time_scale = 0.15` für 0.5s, grosser `Fx3d.ring` (Boss-Farbe, radius 20, 3s), `rig.shake(0.4)`, `Fx3d.burst` 30 Partikel, `Sfx.play(self, "enemy_destroy")` + `Sfx.play(self, "break")` + `Sfx.play(self, "powerup", -3.0)`. Epischer Abschluss.

- [x] **Verbesserung 19: Schadens-Richtung anzeigen** – Wenn Spieler Schaden nimmt (`hurt` Event), `hud.add_damage_indicator(angle)` für 0.8s anzeigen (roter Pfeil am Bildschirmrand, zeigt Angriffsrichtung). In `main.gd` `_add_damage_indicator` mit TextureRect-Pfeil umgesetzt, rotiert nach Angriffsrichtung.

- [x] **Verbesserung 20: Harvester-Kritisch-Vignette** – Wenn Harvester-HP < 20%: `hud` bekommt roten Vignetten-Rand (ColorRect vollbild, Shader mit radialer Gradient, alpha 0.3, pulsiert mit `_clock`). Verstärkt Dringlichkeit visuell ohne Ton.

- [x] **Verbesserung 21: Perk-Karten animieren** – In `_show_perk_menu`: Karten starten unsichtbar (modulate.a = 0, offset y = +50), per Tween nacheinander 0.1s versetzt einblenden (fade + slide up, 0.3s, TRANS_BACK). Menü wirkt lebendiger.

- [x] **Verbesserung 22: Boss-Spawn Kamera-Fokus** – Bei `boss_spawn` Event: `rig.look_at_target(boss["pos"], 2.0)` falls Rig das unterstützt, sonst `rig.kick(0.4)` stärker + längerer Toast. Dramatischer Auftritt.
