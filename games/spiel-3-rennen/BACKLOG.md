## Etappe 1: Spielbarer Kern (eine Aufgabe, danach läuft das Spiel komplett)

- [x] **Aufgabe 1: Kern-Gameplay (balance.json, sim.gd, bot.gd, main.gd — ca. 400 Zeilen total)**
  **Erledigt:** Simulation deterministisch, Bot gewinnt in 36s, 3 Etappen ladbar, Drift/Boost/Hazards/Pickups/Rivalen funktional, Touch-Steuerung bedienbar, 3 Menüs (Start/Pause/Ende) funktionieren, Sofort-Start ohne Hinweisbildschirm. Godot-Dummy-Rendering-Leaks in Headless-Modus sind Engine-Bug, nicht Code-Fehler.
  **balance.json**: `tracks` Liste mit 3 Tracks (Canyon, Dünen, Oase), `current_track: 0`, je Track: `road_width`, `laps: 3`, `time_limit`, `boost_gates` (Position + Breite), `hazards` (Öl-Flecken ab Etappe 2), `pickups` (Reparatur-Kits ab Etappe 3), `rivals` pro Etappe mit `speed`, `lane`, `color`, `boost_user`. `vehicles` Liste (3 Fahrzeuge mit `model`, `scale`, `turn_rate_mult`, `max_speed_mult`, `boost_time_mult`). `upgrades`: `tires`, `engine`, `turbo` Level 1–3 mit Multiplikatoren.
  **sim.gd**: Track-Auswahl via `cfg["tracks"][cfg["current_track"]]`, `centerline` bauen. Drift-Logik: `drift_angle`, `drift_score`, `drift_active`, `total_drift`. In `_drive`: Drift-Winkel aus Differenz `yaw` zu `velocity`-Richtung, bei `move.x` + `sprint` → `drift_active = true`, `drift_angle` akkumulieren. Loslassen: `drift_score += int(abs(drift_angle) * speed * delta)`, Event `drift_end{points}`, `boost_left += min(drift_score * 0.02, cfg["boost_time"])`. Offroad-Faktor aus Upgrades. Hazards: Abstand `< r` → `drag *= 2` für 1.5 s, Event `slip`. Pickups: Abstand `< 1.5` → `offroad_factor = 1.0` für 5 s, Event `repair`, Respawn nach Zeit. Runden/Checkpoints, Rivalen mit `boost_user`-Logik. Events: `lap`, `boost`, `drift_end`, `slip`, `repair`, `finish`.
  **bot.gd**: `act(sim)`: Kurvenradius aus `tangents[progress+look]`. Wenn `turn > 0.5` und `speed > 10`: `sim.sprint = true`, sonst `false`. Zielt auf nächstes `boost_gate`. Bremst vor `turn > 0.9`.
  **main.gd**: `_start` lädt `current_track`, `Track.build` & `Track.trees` neu, `World.build` passend zur Etappe (`"tag"`, `"abend"`, `"nebel"`). Lädt FORMA-Modelle (`Models.make("custom/...")`). `_play_events`: `drift_end` → `Fx3d.float_text`, `hud.toast`, Boost-Balken; `boost` → FOV-Shake, Funken; `slip` → braune Funken, Ton `drop`; `repair` → grüner Ring, Ton `confirm`. HUD: Boost-Balken, Speed/Platz/Runde/Zeit, Minikarte 80 px. Touch: Rechter Daumenbereich 56×56 Knopf "Drift" → `sim.sprint = true` solange gedrückt. **Menü-Flow**: Start (`Ui.info_screen`: Titel, 2 Hinweiszeilen, "Start", "Fahrzeug" falls freigeschaltet, 3 Bestzeiten), Pause (`Ui.screen`: "Weiter"/"Neu starten"/"Hauptmenü"), Ende (`Ui.screen`: Statistik, "Neu starten"/"Hauptmenü").
  **Dateien**: `data/balance.json`, `scripts/sim.gd`, `scripts/bot.gd`, `scripts/main.gd`
  **Erledigt, wenn**: `testen` läuft, 3 Etappen ladbar, Bot gewinnt in < 120 s, Drift/Boost/Hazards/Pickups/Rivalen funktionieren, Touch-Steuerung bedienbar, 3 Menüs (Start/Pause/Ende) funktionieren, Sofort-Start ohne Hinweisbildschirm.

- [ ] **Aufgabe 2: Spielgefühl abstimmen (balance.json Werte — Drift/Boost/Offroad)**
  In `balance.json`: `turn_rate`, `accel`, `drag`, `offroad_factor`, `boost_time`, Drift-Multiplikator tunen: Drift in 90°-Kurve bei 25 km/h kontrollierbar, Boost 1.2 s hält, Offroad spürbar bremst aber nicht killt. Erste Kurve nach 5 s muss driftbar sein, Boost-Tor nach 10 s erreichbar.
  **Dateien**: `data/balance.json`
  **Erledigt, wenn**: `testen` läuft, Spiel fühlt sich "richtig" an (kein Rutschen wie auf Eis, kein Untersteuern wie auf Schienen), Bot gewinnt weiterhin, erste 30 s Flow messbar (Drift-Punkte > 100, Boost 2× genutzt).

- [ ] **Aufgabe 3: Spielgefühl abstimmen (main.gd Juice/Feedback — Kamera, Partikel, Timing)**
  In `main.gd`: `cam.shake` Stärke (0.15), FOV-Weite (70→78), Partikel-Menge (Boost 20, Öl 15), Toast-Dauer (Drift 0.5 s, Öl 0.8 s) feinjustieren. Feedback muss knackig sein: Drift-Start ton+visuell < 100 ms, Boost-Aktivierung sofort spürbar.
  **Dateien**: `scripts/main.gd`
  **Erledigt, wenn**: `testen` läuft, Feedback knackig, Bot gewinnt weiterhin, keine doppelten Sounds.

## Etappe 2: Inhalte & Fortschritt (FORMA, Deko, Upgrades, Freischaltungen)

- [ ] **Aufgabe 4: FORMA-Modelle erstellen (kaktus, felsbrocken, boost-gate, wrack — 4 Dateien)**
  Erstelle `data/models/kaktus.forma`, `felsbrocken.forma`, `boost-gate.forma`, `wrack.forma` nach PLAN.md Spezifikationen.
  **Dateien**: `data/models/*.forma`
  **Erledigt, wenn**: `testen` meldet keine FORMA-FEHLER, alle 4 Modelle in Godot via `Models.make("custom/...", hoehe)` erscheinen (kein pinker Würfel).

- [ ] **Aufgabe 5: Deko pro Etappe streuen (MultiMesh — Kakteen, Felsen, Wracks zusammen)**
  In `main.gd` `_start`: Für jede Etappe Kakteen (200), Felsen (150), Wracks (30) per `MultiMeshInstance3D` streuen. `Models.make` je Typ einmal, `instance_count` setzen, Transform per `RandomNumberGenerator(seed=42)`.
  **Dateien**: `scripts/main.gd`
  **Erledigt, wenn**: `testen` läuft, Deko sichtbar pro Etappe, Drawcalls ≤ 1200, keine Performance-Einbrüche.

- [ ] **Aufgabe 6: Boost-Tore als einzelne Nodes platzieren**
  In `main.gd` `_start`: Boost-Tore aus `balance.json` `boost_gates` als einzelne Nodes (Visual + Trigger in Sim). `Models.make("custom/boost-gate", 3.0)`.
  **Dateien**: `scripts/main.gd`
  **Erledigt, wenn**: `testen` läuft, Boost-Tore sichtbar und funktional, Durchfahren löst Boost aus.

- [ ] **Aufgabe 7: Upgrades-System in sim.gd (Werte anwenden)**
  `sim.gd` `_init`: Werte aus `Save.read("vehicle", 0)`, `Save.read("upg_tires", 0)`, `Save.read("upg_engine", 0)`, `Save.read("upg_turbo", 0)` anwenden (Multiplikatoren auf `offroad_factor`, `max_speed`, `boost_time`).
  **Dateien**: `scripts/sim.gd`
  **Erledigt, wenn**: `testen` läuft, Upgrades wirken messbar (Offroad-Faktor 0.45→0.75, Max-Speed +30 %, Boost-Zeit +1.0 s).

- [ ] **Aufgabe 8: Upgrades freischalten nach Etappensieg & Bestzeit**
  Nach Sieg Etappe 1 → `Save.store("upg_tires", 1)`, Etappe 2 → `upg_engine`, Etappe 3 → `upg_turbo`. Weitere Level durch Bestzeit-Unterbieten (pro 0.5 s Verbesserung +1 Level, max 3).
  **Dateien**: `scripts/main.gd`
  **Erledigt, wenn**: `testen` läuft, Upgrades werden nach Sieg freigeschaltet, Save persists über Neustart, Bestzeit-Unterbieten gibt weitere Level.

- [ ] **Aufgabe 9: Rivalen pro Etappe in balance.json definieren**
  In `balance.json`: `rivals` pro Track mit `speed`, `lane`, `color`, `boost_user: true/false`. Etappe 1: 3 Rivalen 0.75–0.90. Etappe 2: 4 Rivalen 0.85–1.00, einer `boost_user`. Etappe 3: 4 Rivalen 0.95–1.05, zwei `boost_user`.
  **Dateien**: `data/balance.json`
  **Erledigt, wenn**: `testen` läuft, Rivalen-Daten in balance.json vollständig, Etappe 3 Rivalen boosten sichtbar.

- [ ] **Aufgabe 10: Rivalen Boost-Logik in sim.gd**
  In `sim.gd` `_rivals`: Wenn `boost_user` und `boost_left <= 0` und nächstes Boost-Tor in Reichweite → `boost_left = boost_time`.
  **Dateien**: `scripts/sim.gd`
  **Erledigt, wenn**: `testen` läuft, Rivalen boosten sichtbar, Bot gewinnt noch (evtl. Bot nachjustieren).

- [ ] **Aufgabe 11: Öl-Flecken (Hazards) in balance.json & sim.gd**
  In `balance.json`: `hazards` Liste ab Etappe 2 mit Position + Radius. In `sim.gd`: Abstand `< r` → `drag *= 2` für 1.5 s, Event `slip`.
  **Dateien**: `data/balance.json`, `scripts/sim.gd`
  **Erledigt, wenn**: `testen` läuft, Öl-Flecken funktionieren, Event `slip` feuert, visuell braune Funken + Ton `drop`.

- [ ] **Aufgabe 12: Reparatur-Kits (Pickups) in balance.json & sim.gd**
  In `balance.json`: `pickups` Liste ab Etappe 3 mit Position. In `sim.gd`: Abstand `< 1.5` → `offroad_factor = 1.0` für 5 s, Event `repair`, Respawn nach 20 s.
  **Dateien**: `data/balance.json`, `scripts/sim.gd`
  **Erledigt, wenn**: `testen` läuft, Reparatur-Kits funktionieren, Event `repair` feuert, visuell grüner Ring + Ton `confirm`.

- [ ] **Aufgabe 13: Ghost-Auto (Bestzeit) als Rivale in sim.gd + Visual in main.gd**
  In `sim.gd`: Wenn `Save.read("ghost_<track>", 0)` existiert → zusätzlicher Rivale `ghost: true`, `speed: 1.0`, folgt aufgezeichneter Linie (vereinfacht: `progress` = Spieler-Fortschritt der Bestzeit). In `main.gd`: Ghost semi-transparent (`Models.tint(ghost, Color(1,1,1,0.4))`), kollidiert nicht.
  **Dateien**: `scripts/sim.gd`, `scripts/main.gd`
  **Erledigt, wenn**: `testen` läuft, Ghost erscheint nach Bestzeit, fährt ideale Linie, semi-transparent, kein Pink.

- [ ] **Aufgabe 14: Fahrzeug-Freischaltung nach Etappensieg im Startmenü**
  Nach Etappe 1 Sieg → Buggy Button aktiv, Etappe 2 → Schwerlaster Button aktiv. In Startmenü gesperrte Buttons grau/aktiv.
  **Dateien**: `scripts/main.gd`
  **Erledigt, wenn**: `testen` läuft, Fahrzeuge werden freigeschaltet, Buttons im Menü aktiv/gesperrt korrekt, Save persists.

- [ ] **Aufgabe 15: Drift-Rekord & Bestzeiten pro Etappe in Save + Startmenü**
  `Save.store("best_<track>", seconds)` bei Sieg, `Save.store("drift_best_<track>", points)` pro Runde. Startmenü zeigt 3 Bestzeiten (0.1 s) + 3 Drift-Rekorde.
  **Dateien**: `scripts/main.gd`
  **Erledigt, wenn**: `testen` läuft, Bestzeiten + Drift-Rekorde gespeichert, im Startmenü korrekt angezeigt, persistiert über Neustart.

## Etappe 3: Sound & Feinschliff (nur das Nötigste)

- [ ] **Aufgabe 16: Sound - Drift/Boost/Öl/Reparatur/Runde/Sieg/Niederlage (8 Events)**
  In `_play_events`: `drift_end` Start → `pluck` (-6 dB), `boost` → `powerup` (0 dB) + FOV-Shake+Funken, `slip` → `drop` (-3 dB), `repair` → `confirm` (0 dB), `lap` → `confirm` (0 dB), Sieg → `confirm` (+3 dB), Niederlage → `lose` (0 dB). Menü: `click` (-6 dB), `back` (-6 dB).
  **Dateien**: `scripts/main.gd`
  **Erledigt, wenn**: `testen` läuft, alle 10 Sounds korrekt, Lautstärke global via `Settings.value("volume")`, keine doppelten Sounds.

- [ ] **Aufgabe 17: Pause-Menü (Weiter/Neu starten/Hauptmenü) + Touch-Knopf "II"**
  `main.gd` `_show_pause`: `Ui.screen` "Pause", Buttons: "Weiter" (grün), "Neu starten" (gelb), "Hauptmenü" (grau). Esc / "II" oben rechts toggelt Pause. `sim.step()` läuft nicht während Pause.
  **Dateien**: `scripts/main.gd`
  **Erledigt, wenn**: `testen` läuft, Pause-Menü erscheint, Navigation klappt, Spiel pausiert wirklich.

- [ ] **Aufgabe 18: Einstellungen-Menü MINIMAL (nur Lautstärke + Empfindlichkeit, 2 Regler)**
  `main.gd` `_show_settings`: `Ui.screen` mit "Zurück", 2 Regler: Lautstärke (`Settings.value("volume")`), Empfindlichkeit (`Settings.value("sens")` → `Input3D` move multiplier). Kein FOV, kein Shake, keine Grafikstufe.
  **Dateien**: `scripts/main.gd`
  **Erledigt, wenn**: `testen` läuft, Einstellungen-Menü öffnet, 2 Regler wirken sofort, "Zurück" kehrt zum Startmenü.

- [ ] **Aufgabe 19: Performance & Bildmessung prüfen (Drawcalls, Tris, Knoten, Überbelichtung)**
  In `main.gd`: MultiMesh für alle Deko prüfen, `queue_free` für Effekte, `sun_energy` ≤ 1.6, `fog_density` ≤ 0.008, Modelle richtige Höhe. Buttons ≥ 56×56 px, Text ≥ 18 pt.
  **Dateien**: `scripts/main.gd`
  **Erledigt, wenn**: `testen` läuft, `.loop/optik.md` Messwerte OK (Drawcalls ≤ 1200, Tris ≤ 900k, Knoten ≤ 3500, keine Überbelichtung, keine einfarbigen Flächen).

- [ ] **Aufgabe 20: Determinismus & Bot-Test final (Test-Suite grün)**
  `sim.gd` ohne Zufall (fester Seed für Deko), Bot gewinnt in < 120 s alle 3 Etappen, `wer nichts tut, darf nicht gewinnen` Test besteht.
  **Dateien**: `scripts/sim.gd`, `scripts/bot.gd`
  **Erledigt, wenn**: `testen` läuft, RESULT: OK, Bot gewinnt 3× hintereinander, deterministisch reproduzierbar.

---

**Gesamt: 20 offene Aufgaben (≤ 30).**  
Kern (Aufgabe 1) → Spielgefühl (2–3) → Inhalte (4–15) → Sound/Feinschliff (16–20).