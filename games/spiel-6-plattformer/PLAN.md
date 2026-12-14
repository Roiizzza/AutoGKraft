# Plan: Wolken-Springer

## Spielprinzip
Ein 3D-Plattformer im Querformat (1280x720). Der Spieler steuert einen kleinen Windgeist, der über schwebende Inseln und Wolken springt, um den Gipfel zu erreichen. Plattformen sind fest, pendeln (Wind), heben/senken sich (Aufwinde) oder fallen weg (brüchige Wolken). Man sammelt Windkristalle (Münzen), nutzt Rastplätze (Checkpoints) und vermeidet Sturmwolken (Gegner). Steuerung per Maus/Tastatur oder Touch (ein Finger: virtueller Stick + Sprung-Knopf).

## Ablauf einer Partie
1. Startmenü: Titel, Bestwert (Münzen + Zeit pro Etappe), Knopf "Start", Etappen-Auswahl (freigeschaltet). Kein separates Einstellungen-Menü (Baukasten über Pause).
2. Spielstart: Kamera hinter Figur, **geführtes Tutorial** (erste 3 Sprünge markiert, 15 s), dann Hint "Stick: laufen | Tippen: springen | Wischen: Kamera" (15 s).
3. Spielphase: Laufe vorwärts, springe Lücken, nutze bewegte Plattformen, sammle ≥ Windkristalle, erreiche Fahne am Gipfel.
4. Bei Sturz: Respawn am letzten Rastplatz, Leben -1. 0 Leben = Verlustbildschirm mit Statistik.
5. Bei Ziel mit genug Kristallen: Siegbildschirm mit Zeit, Kristalle, Bestwert pro Etappe.
6. "Neu starten" führt sofort zur neuen Partie (neue zufällige Deko, gleiche Level-Struktur).

## Steuerung (ein Finger / Touch)
- **Virtueller Stick** (links, 56×56 px Daumenbereich): Bewegung vorwärts/rückwärts/seitwärts.
- **Sprung-Knopf** (rechts, 56×56 px): Springen (Cooldown 0,1 s, Coyote-Time 0,12 s).
- **Kamera**: Ein-Finger-Wischen im freien Bildschirmbereich (nicht über Stick/Knopf) dreht die Kamera um die Figur.
- **Pause**: Knopf "II" oben rechts (aus Baukasten `Hud.add_pause`, enthält Einstellungen).
- **Desktop**: WASD/Pfeile laufen, Maus umsehen, Leertaste springen, Shift rennen, V Kamera-Wechsel, Esc Pause.

## Gewinnen und Verlieren
- **Gewinnen**: Erreiche die Gipfel-Fahne **und** habe mind. `coins_needed` Windkristalle gesammelt. Status `"won"`.
- **Verlieren**: 3× abgestürzt (Leben = 0) **oder** Zeitlimit (pro Stage: 180/240/300 s) abgelaufen. Status `"lost"`.
- Bot muss gewinnen können (Test: `Bot.act(sim)`), passives Spiel darf nicht gewinnen.

## Inhalte

### Level (3 Etappen mit Steigerung)
| Etappe | Thema | Plattformen | Kristalle nötig | Besondere Mechanik |
|--------|-------|-------------|-----------------|-------------------|
| 1: Sanfte Brise | Helle Tageswolken, blauer Himmel | 20 (fest, slide, lift, falling, **1 Sturmwolke, 1 Pickup**) | 12 | Einführung: slide, lift, falling, **erster Gegner bei 0:45, erstes Pickup bei 1:00** |
| 2: Sturmfront | Dämmerung, Nebel, Windböen | 24 (+ rotating, 3 Gegner, 2 Pickups) | 18 | Rotierende Plattformen, patrouillierende Sturmwolken, Windböen |
| 3: Donnergipfel | Nacht, Gewitter, Blitze | 28 (+ Boss, Blitze, 2 Pickups) | 25 | Boss-Wolke (3 Phasen), Blitzschläge, enge Sprünge |

Plattform-Reihenfolge in `balance.json` = Bot-Pfad. Lücken ≤ 2,5 m, Höhendifferenz ≤ 1,2 m. **Stage 1: Erster Gegner bei Plattform 8 (ca. 45 s), erstes Pickup bei Plattform 12 (ca. 60 s).**

### Gegner / Hindernisse
- **Sturmwolke (patrouilliert)**: Bewegt sich auf festem Pfad hin/her. Berührung von der Seite = Schaden (Leben -1, Respawn). Von oben springen = besiegt (Kristall + Effekt).
- **Blitz (Etappe 3)**: Trifft zufällige Plattform alle 4–6 s. Vorwarnung: Blinken 0,5 s. Wer dort steht, verliert sofort 1 Leben.
- **Boss-Wolke (Etappe 3, einmal am Ende)**: Groß (FORMA-Modell), 3 Phasen: (1) Rammen, (2) Kreisen + Windstoß (schiebt Spieler), (3) Blitzsalve. Besiegen = Ziel freigeschaltet.

### Formen / Modelle (FORMA)
- `windgeist.forma` – Spielerfigur (Kugel 0,4 + 3 Schwänzchen `cone`, pastellblau emissive 0,2).
- `sturmwolke.forma` – Gegner (dunkle Wolke: `sphere(0,6)` + `box(0,2,0,1,0,6)` Augen, dunkelgrau).
- `bosswolke.forma` – Endgegner (groß: `sphere(1,2)` + 4 `cone` Arme, `emissive` gelb für Blitze).
- `windkristall.forma` – Sammelobjekt (leuchtender Kristall: `loft` 6-seitig, `emissive` gold, `rotation.y`).
- `rastplatz.forma` – Checkpoint (Ring `torus(0,8,0,1)` + `cylinder` Säule, cyan emissive + Partikel).

Kenney-Modelle als Basis/Fallback: `plattformer/character`, `plattformer/platform*`, `plattformer/coin`, `plattformer/flag`, `plattformer/cloud`, `plattformer/grass*`.

### Upgrades / Power-Ups (Pickups)
- **Windschub** (gelb): Nächster Sprung 1,5× Höhe (einmalig).
- **Schild** (blau): Nächster Schaden wird ignoriert (einmalig).
- **Zeitbonus** (grün): +30 s auf Zeitlimit.
- Spawnen an fixen Positionen (balance.json `pickups` pro Stage), Respawn nach 20 s.

## Was den Reiz ausmacht
- **Flow**: Rhythmus aus Laufen–Springen–Warten (bewegte Plattformen) – wie ein Tanz.
- **Risiko/Belohnung**: Kristalle liegen oft auf riskanten Pfaden (fallende Wolken, nahe Gegner).
- **Sichtbare Steigerung**: Drei stimmungsvolle Welten (Tag → Dämmerung → Nacht), neue Mechaniken pro Etappe.
- **Knappes Scheitern**: "Fast geschafft" motiviert zum sofortigen Neustart (Highscore, Bestzeit).
- **Erster Gegner bei 45 s, erstes Power-Up bei 60 s** – Mobile-Spieler sieht Vielfalt in Minute 1.

## Grafikstil
- Low-Poly, pastellige Farben (Tag: hellblau/weiß/gelb; Dämmerung: orange/lila; Nacht: dunkelblau/violett/leuchtend).
- Kenney-Modelle + eigene FORMA-Modelle für Identität.
- `World.build`: Etappe 1 `"tag"` (Sonne, weiche Schatten), Etappe 2 `"abend"` + `fog_density: 0.006`, Etappe 3 `"nacht"` + `ambient: 0.15` + Blitze (Custom Shader via `World` Overrides).
- Deko: `Level.props` mit `plattformer/cloud` (hoch), `plattformer/grass*` (auf Inseln), feste Seeds für deterministischen Look.
- Kein Pink (Modellnamen prüfen), keine Überbelichtung (sun_energy ≤ 1,6, ambient ≤ 0,9).

## Sound (Baukasten `Sfx`)
- **Aktionen**: `plat_jump` (Sprung), `plat_land` (Landen), `plat_coin` (Kristall), `powerup` (Pickup), `jump_a/b/c` (Varianten).
- **Gegner**: `enemy_hurt` (besiegt), `enemy_attack` (Sturmwolke rammt), `blaster` (Boss-Blitz).
- **UI**: `click` (Menü), `confirm` (Start/Sieg), `lose` (Verlust), `back` (Pause).
- **Atmo**: `walking` (leise Schritte, nur bei Bewegung), `wind` (Loop, per `AudioStreamPlayer3D` an Kamera).
- Lautstärke über Einstellungen (Baukasten `Settings.value("volume")`).

## Bildschirme
1. **Startmenü** (`Ui.info_screen`): Titel "Wolken-Springer", 4 Hinweiszeilen, Knopf "Start", Bestwert pro Etappe (Münzen + Zeit), "Etappe wählen" (wenn freigeschaltet).
2. **Pause** (`Ui.screen`): "Pause", Buttons "Weiter" (grün), "Neu starten" (gelb), "Einstellungen" (grau, Baukasten).
3. **Sieg** (`Ui.screen`): "Gipfel erreicht!", Statistik (Kristalle, Zeit, Bestwert pro Etappe, Bestzeit), "Neu starten", "Etappe wählen".
4. **Verlust** (`Ui.screen`): "Abgestürzt", Statistik, "Neu starten", "Etappe wählen".
5. **HUD** (laufend): Zeit-Balken (oben links), Kristalle "12/22" (Text), Leben "♥♥♥" (Text), Etappe "Etappe 1/3", Hint (erste 30 s: 15 s Tutorial, 15 s Text), Pause-Knopf "II" (oben rechts), Pickup-Icons.

## Aufbau der Skripte
- `scripts/sim.gd` (≤ 500 Zeilen): Spiellogik. Zustände: `player_pos`, `player_y`, `vy`, `on_ground`, `standing`, `last_standing`, `checkpoint`, `lives`, `coins_taken`, `pickups_taken`, `enemies[]`, `boss`, `stage` (1/2/3), `wind_gust_timer`, `shield_active`, `lightning_warn_pos`, `tutorial_step`. Events: `jump`, `land`, `coin`, `pickup`, `fall`, `respawn`, `hit`, `enemy_defeated`, `boss_hit`, `phase_change`, `lightning_warn`, `lightning_strike`, `goal`, `tutorial_done`. Funktionen: `_update_platforms`, `_move_enemies`, `_update_boss`, `_check_pickups`, `_check_enemies`, `_update_lightning`, `_load_stage`, `_update_tutorial`.
- `scripts/bot.gd` (≤ 200 Zeilen): `act(sim)` – folgt Plattform-Pfad, springt an Kanten, weicht Gegnern aus (seitlich), meidet Blitz-Warnzonen, nutzt Windschub-Pickup, bei Boss: Phase 1/2 auf Kopf springen, Phase 3 seitlich ausweichen.
- `scripts/main.gd` (≤ 500 Zeilen): Darstellung. `_ready`: `World.build` nach Etappe, `_build_level` (Plattformen, Kristalle, Gegner, Pickups, Deko, Flagge). `_process`: Input → Sim → Events abspielen (Sfx, Fx3d, HUD) → Rig/Animation/Props aktualisieren. `_play_events` mappt Sim-Events auf Effekte/Töne. `_load_stage(stage)` für Stufenwechsel.
- `data/balance.json`: Alle Zahlen, Plattformen, Kristalle, Gegner, Pickups, Etappen-Configs (`stages[]`).
- `data/models/*.forma`: 5 eigene Modelle (siehe oben).

## Spielspass
### Erste 30 Sekunden
- **Sieht (0–5 s)**: Schwebende Inseln im Sonnenlicht, rotierende Kristalle, Fahne am Horizont, **markierter erster Sprung (Pfeil + Leuchtspur)**.
- **Tut (5–20 s)**: **Geführte 3 Sprünge** (Plattform 1→2→3, jedes Mal `hud.toast "Springen!"` + `Fx3d.tracer`), sammelt ersten Kristall (+1, Ton, Funken).
- **Erreicht (20–30 s)**: Versteht Ziel (Fahne, Zähler "1/12") und Steuerung. **Erster Checkpoint bei Plattform 5 (ca. 10 s)**. Hint-Text erscheint erst **nach** Tutorial (15 s).

### Entscheidungen (alle 8–12 s, **5 pro Minute**)
- **Pfadwahl (Min 0:45, 1:15, 1:45, 2:15, 2:45...)**: Sicherer Weg (wenig Kristalle) vs. Risikoweg (fallende Wolke, mehr Kristalle).
- **Timing (Min 0:30, 1:00, 1:30...)**: Warten bis Lift oben ist (2 s) vs. Springen auf slide-Plattform im Pendel (1,5 s Fenster).
- **Gegner (ab Min 0:45, dann alle 30–40 s)**: Umrunden (3 s Zeitverlust) vs. Von oben springen (Risiko, Belohnung: 1 Kristall + `enemy_hurt` Ton).
- **Pickup (ab Min 1:00, dann alle 60–90 s)**: Abstecher für Windschub/Schild (braucht 1 Extrapung) vs. Geradeauslaufen.

### Rückmeldung (jede wichtige Aktion, **≤ 100 ms Latenz**)
- **Sprung**: Ton `plat_jump` (-4 dB), Staubring `Fx3d.ring` Radius 1,0 m an Füßen, Animation "jump" (0,3 s).
- **Landen**: Ton `plat_land` (-6 dB), Ring-Effekt, Kamera `rig.kick(0.06)` (0,1 s).
- **Kristall**: Ton `plat_coin` (-3 dB), `Fx3d.burst` gold (12 Partikel, 0,5 s), `Fx3d.float_text "+1"` (1,5 s), Zähler update.
- **Pickup**: Ton `powerup` (-2 dB), Ring farbig (gelb/blau/grün), `hud.toast "Windschub!"` (2 s), Icon im HUD (neben Leben, 32×32 px).
- **Treffer (Gegner)**: `hud.hurt()` (rot aufblitzen 0,2 s), `rig.shake(0.1)` (0,3 s), Ton `drop` (-5 dB), Respawn-Toast "Respawn!" (1,5 s).
- **Gegner besiegt**: `Fx3d.burst` weiß (15 Partikel), `enemy_hurt` (-3 dB), Kristall droppt an Position.
- **Blitz-Warnung**: Plattform blinkt rot (0,5 s, 4 Hz), Ton `blaster` leise (-10 dB).
- **Boss-Phasen**: `hud.toast "Phase 2!"` (2 s), Boss-Farbwechsel (gelb→orange→rot), Kamera-Zoom `rig.distance 6.5→5.0` (0,5 s).

### Steigerung (Minute für Minute)
| Minute | Etappe | Neues Element | Schwierigkeit | Entscheidungen/Min |
|--------|--------|---------------|---------------|-------------------|
| 0:00–1:00 | 1 | Slide, Lift, Falling, **1 Gegner (0:45), 1 Pickup (1:00)** | Lernen: Timing, Coyote-Time, **erster Kampf** | 5 |
| 1:00–2:00 | 1→2 | Rotierend, 2. Gegner, Windböen, 2. Pickup | Reaktionszeit, Pfadplanung | 6 |
| 2:00–3:30 | 2 | 3. Gegner, Nebel, enge Sprünge | Präzision, Mustererkennung | 5 |
| 3:30–5:00 | 3 | Blitze (alle 5 s), Boss 3 Phasen, enge Sprünge | Meisterung: Ausweichen, Timing | 4 |

### Noch eine Runde
- **Highscore**: Bestwert pro Etappe (Münzen + Zeit) im Startmenü sichtbar (**3 Zeilen**).
- **Knappes Scheitern**: "Nur 2 Kristalle fehlten!" / "0,8 s zu langsam!" → sofort "Neu starten" (Knopf groß, grün).
- **Tagesziel**: Tägliches Ziel "Sammle 50 Kristalle" (Save `daily_coins`, Reset 00:00) → Belohnung: **kosmetischer Trail** (Farbe wählbar).
- **Freischaltung**: Sieg in Etappe 3 schaltet "Zeitrennen"-Modus frei (Save `unlocked = 2`), im Startmenü wählbar.

---

## Qualitäts-Checkliste (aus KIT.md)
- [ ] 1200 Drawcalls, 900k Dreiecke, 3500 Knoten nicht überschreiten (MultiMesh für Kristalle/Gegner, `queue_free` für tote Objekte).
- [ ] Buttons ≥ 56×56 px, Text ≥ 18 px, keine Überlagerung.
- [ ] `.loop/optik.md` Messwerte leer (keine Überbelichtung, keine einfarbigen Flächen, nichts verdeckt Sicht).
- [ ] Einstellungen (Empfindlichkeit, Lautstärke, Grafikstufe) wirken im Spiel (über Baukasten-Pause).
- [ ] Deterministische Sim (fester Seed für Deko/Spawner), Bot gewinnt Test.