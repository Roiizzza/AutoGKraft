# Backlog: Schwebende Gärten

## Etappe 1: Spielbarer Kern (EINE Aufgabe)

### 1.1 Kern: sim.gd + bot.gd + balance.json + main.gd (komplett spielbar)
- [!] **Sim:** `_update_platforms` (7 Arten: static, slide, lift, falling, bloom, wind_ring, wither), `_update_guardians` (3 Typen: root_walker patrol, bloom_drone hover+shoot, wind_spirit follow rings), `_update_pickups` (3 Typen + Respawn), `supported_at()` für bloom/wind_ring. Sieg: Goal + score>=45. Verlust: lives<=0 ODER time>=180. Events: jump, land, pollen, bloom, wind_boost, guardian_defeat, hit, fall, respawn, goal, pickup.
- [!] **Bot:** Pfadfindung zu target_index. bloom → früh springen (Coyote-Time) für Boost. wind_ring in Reichweite → ziele darauf. root_walker: warte Lücke, springe von oben (defeat). bloom_drone: seitlich ausweichen bei Schuss. wind_spirit: ignorieren. Bevorzuge Routen mit bloom/wind_ring.
- [!] **Balance:** `data/balance.json` komplett: Basis (gravity=28, jump_speed=10, player_speed=5.5, sprint_factor=1.5, coyote_time=0.15, lives=3, time_limit=180, kill_y=-12, coins_needed=45, fall_delay=0.7, fall_reset=3.0). 55 Plattformen (Indices 0-21 Et1, 22-39 Et2, 40-54 Et3) mit Kinds + Parametern. **bloom #3, wind_ring #5, root_walker #7, bloom_drone #10**. 9 Checkpoints (0,3,6,10,15,21,28,36,44). 83 Pollen (35/28/20). 13 Wächter (3/5/5). 15 Pickups. Goal Index 54 (5×5). phase_indices: [22, 40].
- [!] **Main:** `_build_level`: 55 Plattform-Nodes (Models.make_sized je Kind, bloom Tint #ffb347, wither Tint #8b5e3c, wind_ring unsichtbar + Preview tracer). 13 Wächter-Nodes (FORMA custom/guardian_root/bloom/wind). 15 Pickup-Nodes. Fahne plattformer/flag auf Goal. Windring-Previews. Deko pro Etappe. World.build("tag") Start.
- [!] **Main:** `_play_events`: Alle Sim-Events → Sfx/Fx3d/HUD (bloom→explosion pastell+powerup+Toast "Boost!", wind_boost→tracer blau+kick+jump_a+Toast "Wind!", guardian_defeat→burst grün+flash+enemy_destroy+Toast "+2 Pollen", hit→hurt+shake+drop, pickup→burst+float_text+powerup, pollen→plat_coin+float_text, land→ring+plat_land). `_animate`: Wächter-Animationen, Figur jump/walk/idle. `_update_view`: Positionen sync, HUD (time bar, pollen "Pollen %d/45", leben), Etappen-Wechsel bei Index 22/40 (World.build abend/nacht + Toast). `_gather_input`: Touch-Stick (80px links), Sprung (64×64 rechts), Pause/👁 (56×56 oben), Maus/Tastatur, Autoplay deaktiviert Touch.
- **Dateien:** `scripts/sim.gd`, `scripts/bot.gd`, `data/balance.json`, `scripts/main.gd`
- **Erledigt, wenn:** `testen` läuft, Bot gewinnt in 120–150 s mit 45–60 Pollen, **Mensch spielt erste Minute: 12 Pollen, bloom+wind_ring+Wächter erlebt, fühlt sich knackig an**.

### Spielgefuehl
- [ ] Spielgefuehl: Gesamt-Abstimmung aller Parameter (gravity, jump_speed, player_speed, coyote_time, sprint_factor, bloom/wind_ring/wither Parameter, Wächter-Geschwindigkeiten, rig.shake Stärken, Fx3d Partikel-Anzahlen, Touch-Stick/Button-Größen). Ziel: "knackiges" Gefühl, **sofortige Sprung-Reaktion (< 50 ms)**, spürbare Coyote-Time (0.15 s), deutlicher Windring-Boost (vy=18), keine Eingabe-Lag. Bot gewinnt zuverlässig in 120–150 s mit 45–60 Pollen.
- **Dateien:** `data/balance.json`, `scripts/main.gd`
- **Erledigt, wenn:** `testen` läuft, Bot gewinnt in ~130 s, Spiel fühlt sich rund an, keine harten Kanten.

## Etappe 2: Eigene Modelle (FORMA) — nur 3 Wächter, 1 Powerup

### 2.1 FORMA: guardian_root.forma
- [ ] Erstelle `data/models/guardian_root.forma`: Humanoid (box Torso 0.4×0.6×0.3, cyl Beine 0.12×0.5, cyl Arme 0.1×0.4, sphere Kopf 0.18), move(0,0,0.9), mat body (0.55,0.37,0.24, rough 0.9), mat accent (0.2,0.4,0.15, rough 0.7), bevel 0.03. <1500 Dreiecke.
- **Dateien:** `data/models/guardian_root.forma`
- **Erledigt, wenn:** `testen` ohne FORMA-Fehler läuft, `Models.make("custom/guardian_root", 0.9)` zeigt Modell.

### 2.2 FORMA: guardian_bloom.forma
- [ ] Erstelle `data/models/guardian_bloom.forma`: sphere 0.15 Kern, 6 cone Blütenblätter radial(6, r=0.4) height 0.5, move(0,0,0.35). mat core (1,0.7,0.28 emissive 0.3 rough 0.3), mat petal (1,0.8,0.4 rough 0.6), bevel 0.02. <1800 Dreiecke.
- **Dateien:** `data/models/guardian_bloom.forma`
- **Erledigt, wenn:** `testen` ohne FORMA-Fehler läuft, Modell leuchtet leicht.

### 2.3 FORMA: guardian_wind.forma
- [ ] Erstelle `data/models/guardian_wind.forma`: 3 torus radial(3, r=0.6) R=0.5 r=0.08 rot(90,0,0) Y-versatz 0.2/0.5/0.8, tube verbindend. mat wind (0.66,0.82,0.9 alpha 0.4 rough 0.2), smooth 35. <2000 Dreiecke.
- **Dateien:** `data/models/guardian_wind.forma`
- **Erledigt, wenn:** `testen` ohne FORMA-Fehler läuft, semi-transparenter Wirbel sichtbar.

### 2.4 FORMA: powerup_wings.forma
- [ ] Erstelle `data/models/powerup_wings.forma`: 2 extrude2d Flügel (Umriss 7 Punkte, z0=-0.02 z1=0.02), move(±0.25,0,0.9), rot(0,0,±15). mat wings (1,1,1 emissive 0.5 alpha 0.8 rough 0.2). <800 Dreiecke.
- **Dateien:** `data/models/powerup_wings.forma`
- **Erledigt, wenn:** `testen` ohne FORMA-Fehler läuft, Flügel erscheinen an Figur bei double_jump.

### 2.5 balance.json: Level-Polish (Lücken, Checkpoints, Pollen-Verteilung)
- [ ] Prüfe alle 55 Plattformen: Lücken ≤2.5 m, Höhenstufen ≤1.2 m (außer Boost). 9 Checkpoints bei 0,3,6,10,15,21,28,36,44. 83 Pollen so dass Hauptweg 45+ sammelt. **Minute 1: 12 Pollen erreichbar.** Gipfel Index 54 groß (5×5), Fahne. `kill_y=-12`.
- **Dateien:** `data/balance.json`
- **Erledigt, wenn:** `testen` läuft, Bot gewinnt in ~130 s, keine unlösbaren Sprünge.

## Etappe 3: Menüs & Sound — nur Start, HUD, Sieg/Verlust, Pause (Einstellungen per Baukasten)

### 3.1 Startmenü: Titel, Bestwert, Start, Beenden
- [ ] In `_show_start`: `Ui.info_screen(self, "Schwebende Gärten", ["Ziehe zum Laufen, tippe rechts zum Springen", "Sammle 45 Pollen und erreiche die Gipfel-Fahne", "Blühende Plattformen katapultieren dich hoch", "Windringe geben vertikalen Boost"], "Start", _start)`. Bestwert `Save.read("best_pollen", 0)` anzeigen. Knopf "Beenden" → `get_tree().quit()`. **Einstellungen NICHT hier — nur per Pause (Baukasten).**
- **Dateien:** `scripts/main.gd`
- **Erledigt, wenn:** `testen` läuft, Startmenü zeigt Titel, Bestwert, 4 Hinweise, 2 Knöpfe funktionieren.

### 3.2 HUD: Zeitbalken, Pollen, Leben, Pause/👁, Hint (35 s)
- [ ] In `_ready`: `hud.add_bar("time", Rect2(24,24,320,22), Color("#4fa3ff"))`, `hud.add_text("pollen", Vector2(24,54), 30)`, `hud.add_text("lives", Vector2(24,94), 24)`. `hud.add_pause(_pause)`, `hud.add_button("cam", "👁", Vector2(1200,24), 56, rig.toggle)`. `hud.add_hint("Ziehe zum Laufen, tippe rechts zum Springen   Blühende Plattformen = Boost   Windringe = Hoch")`. In `_update_view`: HUD aktualisieren. **Nach 35 s `hud.add_hint("")` (länger wegen 3 USP-Mechaniken).**
- **Dateien:** `scripts/main.gd`
- **Erledigt, wenn:** `testen` läuft, HUD zeigt alle Werte, Hint verschwindet nach 35 s, Pause/👁 Buttons 56×56 px funktionieren.

### 3.3 Sieg- & Verlustbildschirm mit Statistik
- [ ] In `_show_end`: `Ui.screen(self, title)`. `Ui.label(menu, "Pollen: %d   Zeit: %d s   Etappen: %d/3" % [sim.score, int(sim.time), phase_reached], Vector2.ZERO, 28)`. Wenn won: `Save.store("best_pollen", max(sim.score, Save.read("best_pollen",0)))`, `Ui.label(menu, "Bestwert: %d" % Save.read("best_pollen",0), Vector2(0,40), 24)`. **Wenn score≥60 und erster Sieg: `hud.toast("Neuer Look freigeschaltet!")` (Skin-Flag in Save).** `Ui.label(menu, "Maximal möglich: 83 Pollen", Vector2(0,70), 20)`. Knopf "Neu starten" → `_start` (sofort).
- **Dateien:** `scripts/main.gd`
- **Erledigt, wenn:** `testen` läuft, Sieg/Verlust zeigt Statistik, Bestwert gespeichert/angezeigt, Skin-Unlock bei 60+, "Neu starten" sofort.

### 3.4 Pause-Menü: Weiter, Neu starten, Einstellungen (Baukasten), Beenden
- [ ] In `_pause`: `Ui.screen(self, "Pause")`. Knöpfe: "Weiter" (green) → `_close_menu`, "Neu starten" (yellow) → `_start`, "Einstellungen" (gray) → `Ui.settings_screen(self)` (schließt Pause, Baukasten liefert Sens/Vol/Grafik), "Beenden" (red) → `get_tree().quit()`.
- **Dateien:** `scripts/main.gd`
- **Erledigt, wenn:** `testen` läuft, Pause-Menü hat 4 Knöpfe, alle funktionieren, Einstellungen schließt Pause.

### 3.5 Menü-Sounds & Save-Skin
- [ ] In `_show_start`: wenn `Save.read("skin_unlocked", false)` → `hud.toast("Spezial-Look verfügbar!")`, Figur in `_build_level` `Models.tint(rig.hero(), Color("#ffd700"))`. In `_ready`: Menü-Navigation Sounds via `Ui.menu_button` pressed Signal → `Sfx.play(self, "click", -8)` in Callback.
- **Dateien:** `scripts/main.gd`
- **Erledigt, wenn:** `testen` läuft, Bestwert & Skin korrekt, Menü-Sounds hörbar.

## Etappe 4: Feinschliff & Qualität

### 4.1 Performance: MultiMesh, Draw calls ≤1100, Dreiecke ≤850k, Knoten ≤3000
- [ ] In `_build_level`: Pollen (83) → `MultiMeshInstance3D` mit `Models.make("plattformer/coin", 0.6)`, `multimesh.instance_count = 83`. Wächter (13) → je Typ ein `MultiMesh`. Deko → `MultiMesh` wo möglich. Tote Wächter/Pickups in `_update_view`: `queue_free()` + aus Array entfernen. Plattformen: 55 einzelne Nodes OK. In `_process`: `rig.update` nur wenn `menu==null`.
- **Dateien:** `scripts/main.gd`
- **Erledigt, wenn:** `testen` läuft, Dev-Menü "Lastanzeige": Draw calls ≤1100, Dreiecke ≤850k, Knoten ≤3000 (worst case).

### 4.2 Optik-Messung: .loop/optik.md "Messwerte" leer
- [ ] Prüfe: `World.build` `sun_energy` nie >1.6 (Tag 1.3, Abend 1.3, Nacht 0.6), `ambient` nie >0.9 (Tag 0.45, Abend 0.4, Nacht 0.25). Boden nicht weiß tinten. `rig.pitch` clamp -1.2..1.2. Wächter Höhe ≤0.9, Kamera 1.5–2.5 m. Partikel: burst max 12, explosion max 20, tracer kurz.
- **Dateien:** `scripts/main.gd`, `scripts/sim.gd` (nur Prüfung)
- **Erledigt, wenn:** Pipeline-Lauf (`.loop/optik.md`) zeigt "Messwerte" leer, keine Überbelichtung, Einfarbigkeit, Verdeckung.

### 4.3 Animationen & Kamera-Feedback feinjustieren
- [ ] In `_animate`: `rig.shake(0.05)` bei Pollen-Sammeln, `rig.kick(0.1)` bei Checkpoint. `Fx3d.ring` bei Landung auf `bloom` größer (1.2 m, pastell). `hud.toast` Dauer 1.5 s. Wächter-Animationen flüssig.
- **Dateien:** `scripts/main.gd`
- **Erledigt, wenn:** `testen` läuft, Bot gewinnt, Animationen flüssig, Kamera-Feedback spürbar aber nicht störend, Toasts lesbar.

### 4.4 Letzter Test: Komplettdurchlauf Bot & Mensch
- [ ] Starte `testen` mehrfach: Bot gewinnt zuverlässig in 120–150 s mit 45–60 Pollen. Manueller Code-Review: alle Bildschirme (Start, HUD, Pause, Sieg, Niederlage, Einstellungen) erreichbar, alle Knöpfe ≥56×56 px, Texte ≥18 pt, keine Überlappungen, Sound-Events vollständig, FORMA-Modelle laden, keine pinken Würfel.
- **Dateien:** (keine Änderungen, nur Prüfung)
- **Erledigt, wenn:** `testen` läuft grün, Spiel wirkt "fertig wie kleines Handyspiel aus dem Store".

(End of file - 24 tasks)