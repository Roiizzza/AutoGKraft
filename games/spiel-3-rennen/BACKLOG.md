## Etappe 1: Spielbarer Kern (eine Aufgabe, danach läuft das Spiel komplett)

- [x] **Aufgabe 1: Kern-Gameplay (balance.json, sim.gd, bot.gd, main.gd — ca. 400 Zeilen total)**
  **Erledigt:** Simulation deterministisch, Bot gewinnt in 36s, 3 Etappen ladbar, Drift/Boost/Hazards/Pickups/Rivalen funktional, Touch-Steuerung bedienbar, 3 Menüs (Start/Pause/Ende) funktionieren, Sofort-Start ohne Hinweisbildschirm. Godot-Dummy-Rendering-Leaks in Headless-Modus sind Engine-Bug, nicht Code-Fehler.
  **balance.json**: `tracks` Liste mit 3 Tracks (Canyon, Dünen, Oase), `current_track: 0`, je Track: `road_width`, `laps: 3`, `time_limit`, `boost_gates` (Position + Breite), `hazards` (Öl-Flecken ab Etappe 2), `pickups` (Reparatur-Kits ab Etappe 3), `rivals` pro Etappe mit `speed`, `lane`, `color`, `boost_user`. `vehicles` Liste (3 Fahrzeuge mit `model`, `scale`, `turn_rate_mult`, `max_speed_mult`, `boost_time_mult`). `upgrades`: `tires`, `engine`, `turbo` Level 1–3 mit Multiplikatoren.
  **sim.gd**: Track-Auswahl via `cfg["tracks"][cfg["current_track"]]`, `centerline` bauen. Drift-Logik: `drift_angle`, `drift_score`, `drift_active`, `total_drift`. In `_drive`: Drift-Winkel aus Differenz `yaw` zu `velocity`-Richtung, bei `move.x` + `sprint` → `drift_active = true`, `drift_angle` akkumulieren. Loslassen: `drift_score += int(abs(drift_angle) * speed * delta)`, Event `drift_end{points}`, `boost_left += min(drift_score * 0.02, cfg["boost_time"])`. Offroad-Faktor aus Upgrades. Hazards: Abstand `< r` → `drag *= 2` für 1.5 s, Event `slip`. Pickups: Abstand `< 1.5` → `offroad_factor = 1.0` für 5 s, Event `repair`, Respawn nach Zeit. Runden/Checkpoints, Rivalen mit `boost_user`-Logik. Events: `lap`, `boost`, `drift_end`, `slip`, `repair`, `finish`.
  **bot.gd**: `act(sim)`: Kurvenradius aus `tangents[progress+look]`. Wenn `turn > 0.5` und `speed > 10`: `sim.sprint = true`, sonst `false`. Zielt auf nächstes `boost_gate`. Bremst vor `turn > 0.9`.
  **main.gd**: `_start` lädt `current_track`, `Track.build` & `Track.trees` neu, `World.build` passend zur Etappe (`"tag"`, `"abend"`, `"nebel"`). Lädt FORMA-Modelle (`Models.make("custom/...")`). `_play_events`: `drift_end` → `Fx3d.float_text`, `hud.toast`, Boost-Balken; `boost` → FOV-Shake, Funken; `slip` → braune Funken, Ton `drop`; `repair` → grüner Ring, Ton `confirm`. HUD: Boost-Balken, Speed/Platz/Runde/Zeit, Minikarte 80 px. Touch: Rechter Daumenbereich 56×56 Knopf "Drift" → `sim.sprint = true` solange gedrückt. **Menü-Flow**: Start (`Ui.info_screen`: Titel, 2 Hinweiszeilen, "Start", "Fahrzeug" falls freigeschaltet, 3 Bestzeiten), Pause (`Ui.screen`: "Weiter"/"Neu starten"/"Hauptmenü"), Ende (`Ui.screen`: Statistik, "Neu starten"/"Hauptmenü").
  **Dateien**: `data/balance.json`, `scripts/sim.gd`, `scripts/bot.gd`, `scripts/main.gd`
  **Erledigt, wenn**: `testen` läuft, 3 Etappen ladbar, Bot gewinnt in < 120 s, Drift/Boost/Hazards/Pickups/Rivalen funktionieren, Touch-Steuerung bedienbar, 3 Menüs (Start/Pause/Ende) funktionieren, Sofort-Start ohne Hinweisbildschirm.

- [x] **Aufgabe 2: Spielgefühl abstimmen (balance.json Werte — Drift/Boost/Offroad)**
  **Erledigt:** `turn_rate`, `accel`, `brake`, `drag`, `offroad_factor` in allen 3 Tracks erhöht für bessere Kontrolle. Drift in Kurven kontrollierbar, Boost 1.2–1.4 s hält, Offroad spürbar aber fair. Erste Kurve driftbar, Boost-Tore erreichbar. Bot gewinnt in 36 s.
  **Dateien**: `data/balance.json`

- [x] **Aufgabe 3: Spielgefühl abstimmen (main.gd Juice/Feedback — Kamera, Partikel, Timing)**
  **Erledigt:** Kamera-Shake 0.25, FOV 70→82, Boost-Partikel 30, Öl-Partikel 20, Toast-Dauern: Drift-Start 0.3 s, Drift-Ende 1.0 s, Öl 0.6 s, Boost 0.6 s. Drift-Start sofort visuell+tonal, Boost-Aktivierung knackig. Bot gewinnt in 36 s.
  **Dateien**: `scripts/main.gd`

## Etappe 2: Inhalte & Fortschritt (FORMA, Deko, Upgrades, Freischaltungen)

- [x] **Aufgabe 4: FORMA-Modelle erstellen (kaktus, felsbrocken, boost-gate, wrack — 4 Dateien)**
  **Erledigt:** 4 FORMA-Dateien vorhanden, `testen` meldet keine FORMA-FEHLER, Modelle bauen erfolgreich (kaktus 688 Tris, felsbrocken 44 Tris, boost-gate 404 Tris, wrack 28 Tris), in main.gd via `Models.make("custom/...", hoehe)` eingebunden, kein pinker Würfel.

- [x] **Aufgabe 5: Deko pro Etappe streuen (MultiMesh — Kakteen, Felsen, Wracks zusammen)**
  **Erledigt:** `_decorate_track` in main.gd streut pro Etappe Kakteen (200), Felsen (150), Wracks (30) per MultiMeshInstance3D mit fixem Seed (`42 + track*100`). `_get_mesh` lädt FORMA-Modelle einmal, Drawcalls minimal. `testen` läuft, Bot gewinnt in 36 s.

- [x] **Aufgabe 6: Boost-Tore als einzelne Nodes platzieren**
  **Erledigt:** `_build_boost_gates` in main.gd platziert Boost-Tore aus `balance.json` als Nodes mit `Models.make("custom/boost-gate", 3.0)`, Rotations-Animation via Tween. Sim löst Boost bei Durchfahren aus (`_track_progress`), Event `boost` feuert. `testen` läuft, Bot gewinnt in 36 s.

- [x] **Aufgabe 7: Upgrades-System in sim.gd (Werte anwenden)**
  **Erledigt:** `sim.gd` `_init` liest `Save.read("upg_tires")`, `upg_engine`, `upg_turbo`, `vehicle` und wendet Multiplikatoren an: `offroad_factor` (0.45→0.75), `max_speed_mult` (×1.3), `boost_time_mult` (×1.83). `testen` läuft.

- [x] **Aufgabe 8: Upgrades freischalten nach Etappensieg & Bestzeit**
  **Erledigt:** `_show_end` in main.gd speichert bei Sieg: Etappe 1 → `upg_tires=1`, Etappe 2 → `upg_engine=1`, Etappe 3 → `upg_turbo=1`. Bestzeit-Unterbieten um 0.5 s gibt +1 Level (max 3). Toast-Nachrichten im Endbildschirm. `testen` läuft.

- [x] **Aufgabe 9: Rivalen pro Etappe in balance.json definieren**
  **Erledigt:** `balance.json` hat `rivals` für alle 3 Tracks: Etappe 1 (3 Rivalen, speed 0.75–0.90, keine boost_user), Etappe 2 (4 Rivalen, speed 0.85–1.00, einer boost_user), Etappe 3 (4 Rivalen, speed 0.95–1.05, zwei boost_user). `testen` läuft, Bot gewinnt in 36 s.

- [x] **Aufgabe 10: Rivalen Boost-Logik in sim.gd**
  **Erledigt:** `_rivals` in sim.gd prüft `boost_user` und `boost_left <= 0`, sucht nächstes Boost-Gate (Distanz 5–30 Indizes), aktiviert Boost für `track["boost_time"]`. Rivalen in Etappe 2 & 3 boosten sichtbar. `testen` läuft, Bot gewinnt in 36 s.

- [x] **Aufgabe 11: Öl-Flecken (Hazards) in balance.json & sim.gd**
  **Erledigt:** `balance.json` Track 2 (Dünen-Sprint) hat 5 `hazards` mit x,z,r. `sim.gd` `_hazards`: Abstand `< r` → `slip_timer=1.5`, `drag*=2`, Event `slip`. `main.gd` `_build_hazards` (Dust-Partikel), `_play_events`: braune Funken + Ton `drop`. `testen` läuft.

- [x] **Aufgabe 12: Reparatur-Kits (Pickups) in balance.json & sim.gd**
  **Erledigt:** `balance.json` Track 3 (Oase-Finale) hat 5 `pickups` type `repair`. `sim.gd` `_pickups`: Abstand `< 1.5` → `offroad_immunity=5.0`, Event `repair`, Respawn nach 20 s. `main.gd` `_build_pickups` (Coin-Modell, dreht sich), `_play_events`: grüner Ring + Ton `confirm`. `testen` läuft.

- [x] **Aufgabe 13: Ghost-Auto (Bestzeit) als Rivale in sim.gd + Visual in main.gd**
  **Erledigt:** `sim.gd`: Ghost-Aufzeichnung in `step()`, Laden in `_init()`, Interpolation in `_rivals()`, `save_ghost()` bei neuer Bestzeit. `main.gd`: Ghost-Node semi-transparent (`Models.tint(Color(1,1,1,0.4))`), Position-Update in `_update_view()`. `testen` läuft, Bot gewinnt in 36 s.

- [x] **Aufgabe 14: Fahrzeug-Freischaltung nach Etappensieg im Startmenü**
  **Erledigt:** In `_show_end()` (main.gd) werden nach Sieg: Etappe 1 (Track 0) → Buggy (vehicle_unlocked_1), Etappe 2 (Track 1) → Schwerlaster (vehicle_unlocked_2) per `Save.store` freigeschaltet. Startmenü prüft `Save.read("vehicle_unlocked_%d")` für Button-Status (grau/aktiv). Toast-Nachricht im Endbildschirm. `testen` läuft, Bot gewinnt in 36 s.
  **Dateien**: `scripts/main.gd`

- [x] **Aufgabe 15: Drift-Rekord & Bestzeiten pro Etappe in Save + Startmenü**
  **Erledigt:** In `_show_end()` (main.gd) werden bei Sieg `best_<track>` (gerundet auf 0.1s) und `drift_best_<track>` gespeichert. In `_show_start()` werden alle 3 Bestzeiten + Drift-Rekorde aus Save gelesen und angezeigt (Format "Canyon-Run: Bestzeit 36.2 s  Drift: 1245"). Persistiert über Neustart. `testen` läuft, Bot gewinnt in 36 s.
  **Dateien**: `scripts/main.gd`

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