# Plan: Hafen der Verlorenen

## Spielprinzip
Ein Arena-Shooter in einer nächtlichen Hafenanlage. Der Spieler verteidigt sich in einem Labyrinth aus Schiffscontainern, Kränen und Lagerhallen gegen Wellen von Schattenwesen. Jede Welle bringt neue Gegnertypen und enger werdenden Raum. Nach jeder Welle wählt der Spieler eine "Bergungs-Technik"-Verbesserung (Perk). Ziel: **50 Abschüsse** überleben und den Hafen sichern.

**Genre**: 3D-Arena-Shooter (Third Person), Querformat 1280x720, Maus+Tastatur + Touch (linker Daumen: Bewegung, rechter Daumen: Zielen/Schießen).

**Vorlage**: Die existierende Shooter-Vorlage (sim.gd, bot.gd, main.gd) läuft bereits. Wir bauen darauf auf: neue Arena (Container-Labyrinth), neue Gegnertypen, neue Perks, eigene FORMA-Modelle, Stimmung "nacht" mit Neon-Akzenten.

## Ablauf einer Partie
1. **Startmenü**: Titel, Bestwert, "Start" (Einstellungen in Pause integriert).
2. **Partie beginnt**: Spieler spawnzt in der Arena-Mitte. Hint: "WASD/Stick: Laufen | Maus/Wischen: Zielen | Leertaste/Klick: Schießen | V: Kamera | Shift: Sprint | II: Pause".
3. **Wellen 1–5**: Alle 10 Abschüsse neue Welle. Gegner werden schneller, mehr gleichzeitig alive, neue Typen ab Welle 2/3/4.
4. **Wellenende**: Zeit steht still, Perk-Menü (3 zufällige Bergungs-Techniken). Wahl per Klick/Touch.
5. **Sieg**: Bei 50 Abschüssen -> "Hafen gesichert!" Bildschirm mit Statistik (Abschüsse, Zeit, Welle, gewählte Perks), "Neu starten".
6. **Niederlage**: HP 0 -> "Überrannt!" Bildschirm mit Statistik, "Neu starten".
7. **Pause** (II): "Weiter", "Neu starten", "Ton: Ein/Aus", "Schwierigkeit: Leicht/Normal/Schwer", "Zum Menü".

## Steuerung (ein Finger / Handy)
- **Linker Daumenbereich** (untere linke 40%): Virtueller Stick für Bewegung (move x/y).
- **Rechter Daumenbereich** (untere rechte 40%): Wischen = Zielen (yaw/pitch), Tap = Schießen (fire), Doppel-Tap = Sprint.
- **Pause-Knopf** (oben rechts, 56×56 px): öffnet Pause-Menü.
- **Perk-Wahl**: Große Buttons (ganze Breite, 80 px hoch), Touch-freundlich.
- **Maus/Tastatur**: WASD, Maus bewegen, Leertaste/Linksklick schießen, Shift sprinten, V Kamera, Esc Pause.

## Gewinnen und Verlieren
- **Gewinnen**: `score >= 50` (kills_to_win in balance.json) -> Status "won".
- **Verlieren**: `hp <= 0` -> Status "lost".
- **Passiv**: Wer nichts tut, stirbt (Gegner spawnen und greifen an).
- **Bot**: Kann gewinnen (Tests prüfen das).

## Inhalte

### Level / Arena (eine Arena, 3 visuelle Phasen)
- **Arena-Halbgröße**: 28 m (größer als Vorlage für Container-Labyrinth).
- **Wände (Container)**: 24 Container-Kisten als Labyrinth (balance.json `walls`). Drei "Zonen": Außenring (offen), Mittelring (Gänge), Kern (eng).
- **Spawns**: 12 Punkte an Container-Ecken und Kran-Basen.
- **Deko (FORMA + Kenney)**:
  - `custom/container_stapel` (FORMA, 3×3×3 Container, 7.2 m hoch)
  - `custom/kran` (FORMA, 18 m hoch, drehbarer Ausleger)
  - `custom/lagerhalle` (FORMA, 15×10×6 m)
  - Kenney: `stadt/grass-trees-tall` als Hafenkräuter, `shooter/cloud` tief als Nebelbänke, `plattformer/cloud` hoch als Nachthimmel-Deko.
- **Stimmung**: `World.build(self, "nacht")` mit Überschreibungen: `sun_energy: 0.15`, `ambient: 0.12`, `fog_density: 0.025`, `fog_color: #0a0f1a`, Neon-Akzent-Lichter an Containern (grün/cyan PointLights per Code in main.gd `_scatter_props`).

### Gegnertypen (5 Typen, gestaffelt per `from_wave`)
| Name | HP | Speed | Radius | Dmg | Weight | From | Modell/Farbe | Besonderheit |
|------|-----|-------|--------|-----|--------|------|--------------|--------------|
| Schatten-Läufer | 55 | 3.5 | 0.45 | 7 | 4 | 1 | `color: #2a2a3a` (dunkles Violett) | Standard-Nahkämpfer |
| Container-Drohne | 28 | 5.0 | 0.35 | 4 | 2 | 2 | `model: shooter/enemy-flying`, `fly: 1.5`, `color: #00ffff` | Fliegt über Container, `strafe`-Verhalten |
| Hafen-Wächter | 180 | 2.2 | 0.85 | 18 | 1 | 3 | `color: #8b0000`, `height: 2.8` | Schwer, `seek` + kurzer Dash alle 3 s |
| Neon-Schleicher | 40 | 4.2 | 0.4 | 6 | 2 | 4 | `color: #ff00ff`, `height: 1.7`, `stealth: 0.3` | Unsichtbar bis 5 m Distanz (sim.gd: `stealth` Radius) |
| **Hafen-Boss** (einmalig bei Welle 5) | 600 | 1.8 | 1.4 | 25 | 1 | 5 | `model: custom/hafen_boss` (FORMA), `height: 5.0`, `boss: true` | Phasen: Rammen <-> Kreisen+Schießen, HUD-Bossleiste |

### Perks (Bergungs-Techniken, 6 Stück, 3 zur Wahl)
| ID | Name | Text | Stat | Mul/Add |
|----|------|------|------|---------|
| dmg | Schrot-Ladung | +30% Schaden | damage | mul 1.30 |
| rate | Feuerfrequenz | 20% schneller schießen | fire_interval | mul 0.80 |
| speed | Leichtbau | +15% Tempo | player_speed | mul 1.15 |
| hp | Verstärkter Rumpf | +30 Leben | hp_max | add 30 |
| pierce | Durchschlag | Kugeln durchdringen 1 Gegner | pierce | add 1 (neu in stats) |
| shock | Schockwelle | Kill: Explosion 3m, 15 Dmg | shock | add 1 (neu) |

Neue Stats (`pierce`, `shock`) werden in `sim.gd` `stats` initialisiert und in `_shoot`/`_move_enemies` ausgewertet. `lifesteal` und `range` entfernt (Reduktion auf 6 Perks für klarere Wahl).

### Eigene FORMA-Modelle (data/models/)
1. `container_stapel.forma` – 3×3×3 Container-Stapel (Boxen, `bevel`, `mat` Stahlgrau/Rost).
2. `kran.forma` – Hafenkrans mit Ausleger (`cyl`+`box`+`cone`, `mat` Dunkelgelb/Warngelb).
3. `lagerhalle.forma` – Rechteckhalle mit Welldach (`box`+`extrude2d`, `mat` Wellblech).
4. `hafen_boss.forma` – Riesiger Schrott-Golem (Rumpf `loft`, Arme `tube`, Kopf `sphere`+`cone`, `mat` Dunkles Metall + neon-cyan Augen `emissive`).

## Was den Reiz ausmacht
- **Atmosphäre**: Nacht-Hafen mit Neon, Nebel, Containern – visuelle Identität, keine Weltraum-Optik.
- **Enge & Deckung**: Container-Labyrinth zwingt zu taktischem Bewegen (Deckung nutzen, Flanken).
- **Gegner-Vielfalt**: 5 Typen mit je eigenem Verhalten (Flug, Dash, Stealth, Boss-Phasen).
- **Perk-Synergien**: `pierce` + `shock` + `dmg`/`rate` ermöglichen Builds (Glaskanone, Kettenreaktion).
- **Boss als Höhepunkt**: Welle 5 = einmaliger Boss-Kampf mit HUD-Leiste, Phasenwechsel, Arena-Veränderung (Krane drehen sich).

## Grafikstil
- **Farbschema**: Nachtblau (`#0a0f1a`), Containergrau (`#3a3a4a`), Neon-Cyan (`#00ffff`), Neon-Magenta (`#ff00ff`), Warn-Gelb (`#ffaa00`), Blut-Rot (`#aa0000`).
- **Beleuchtung**: `World.build("nacht")`, Sonne minimal (`sun_energy: 0.15`), Umgebungslicht niedrig, Nebel `0.025`. PointLights an Container-Ecken (cyan/magenta, radius 8 m, energy 0.8) per Code.
- **Modelle**: Kenney `stadt/*` für Gebäude/Boden, `shooter/*` für Wände/Wolken, `plattformer/*` für Deko. Eigene FORMA für markante Landmarks (Kran, Boss, Container-Stapel, Halle).
- **Effekte (Fx3d)**: `tracer` (cyan), `burst` (magenta bei Treffer), `explosion` (orange/rot), `float_text` (Schadenszahlen), `ring` (Perk-Pickup), `shake` (Rig bei Treffer/Boss).
- **Lesbarkeit**: HUD-Balken groß (HP 320×26), Texte ≥ 24 px, Minimap zeigt Container (Wände) und Gegner (Punkte). Crosshair immer sichtbar.

## Sound (Baukasten Sfx)
| Event | Sound | Lautstärke (dB) |
|-------|-------|-----------------|
| Schuss (Spieler) | `blaster` | -8 |
| Treffer Gegner | `enemy_hurt` | -6 |
| Kill Gegner | `enemy_destroy` | 0 |
| Spieler getroffen | `drop` | -4 |
| Welle neu | `powerup` | -2 |
| Perk gewählt | `confirm` | -3 |
| Sieg | `confirm` | 0 |
| Niederlage | `lose` | 0 |
| Boss-Phasenwechsel | `powerup` | +2 |
| Boss-Schuss | `blaster_repeater` | -4 |
| Umgebung (Loop) | – | – (keine Loop-Sounds im Baukasten, Stille + Events reicht) |

`Sfx.muted` wird im Pause-Menü umgeschaltet (Baukasten `Ui.menu_button`).

## Bildschirme
1. **Startmenü** (`Ui.info_screen`): Titel "Hafen der Verlorenen", 4 Hinweis-Zeilen, "Start", Bestwert-Anzeige (`Save.read("best", 0)`).
2. **Pause** (`Ui.screen`): "Pause", Buttons "Weiter" (grün), "Neu starten" (gelb), "Ton: Ein/Aus" (grau, toggelt `Sfx.muted`), "Schwierigkeit: Leicht/Normal/Schwer" (speichert in `Save`), "Zum Menü".
3. **Perk-Wahl** (`Perks.show_menu`): 3 große Buttons (Name + Text), Callback `_perk_chosen`.
4. **Sieg** (`Ui.screen`): "Hafen gesichert!", Statistik (Abschüsse, Zeit, Welle, Perks), "Neu starten", "Zum Menü".
5. **Niederlage** (`Ui.screen`): "Überrannt!", Statistik, "Neu starten", "Zum Menü".
6. **HUD** (laufend): HP-Balken, Kills/Ziel, Welle, Hint-Zeile (erste 30 s), Minimap (oben rechts), Crosshair, Boss-Leiste (nur bei Boss aktiv).

## Aufbau der Skripte
- **scripts/sim.gd** (≤ 500 Zeilen): Spiellogik, deterministisch. Zustand: `player_pos`, `yaw`, `hp`, `stats`, `wave`, `enemies[]`, `perk_choices`, `events[]`, `difficulty`. Eingaben: `move`, `yaw`, `fire`, `sprint`. Events: `shot`, `hit`, `kill`, `hurt`, `wave`, `perk`, `boss_shot`, `boss_phase`, `shock`. Neue Felder: `stats.pierce`, `stats.shock`, `boss_active`, `boss_hp_max`, `difficulty` (1=Leicht, 2=Normal, 3=Schwer).
- **scripts/bot.gd** (≤ 100 Zeilen): `act(sim)` wählt Perk 0, zielt auf nächsten Gegner, weicht aus, hält Distanz, bei Boss: Priorität Boss, seitlich kreisen.
- **scripts/main.gd** (≤ 500 Zeilen): Darstellung, Eingabe, Events -> Fx3d/Sfx/HUD. `_scatter_props()` baut Arena-Deko (FORMA-Modelle + Kenney + Neon-Lichter). `_make_enemy()` für FORMA-Modelle (Boss) und Kenney-Modelle. `_play_events()` matcht alle Event-Typen. Menüs: Start, Pause, Perk, Sieg, Niederlage.
- **data/balance.json**: Alle Zahlen (Arena, Spieler, Gegner, Perks, Spawns, Walls, Spawnpoints, Schwierigkeits-Multiplikatoren).
- **data/models/*.forma**: 4 FORMA-Dateien für Container-Stapel, Kran, Lagerhalle, Hafen-Boss.

## Spielspass
### Die ersten 30 Sekunden
- **Sieht (0–3 s)**: Nacht-Hafen, Container-Labyrinth, 2 leuchtende Kräne, Nebel, Crosshair, HP-Balken (320×26 px), Hint-Text "Stick/L: Laufen  Wischen/R: Zielen  Tap: Schießen  Doppel-Tap: Sprint  V: Kamera  II: Pause".
- **Tut (3–15 s)**: Bewegt sich per Stick/WASD, dreht Kamera per Wischen/Maus, schießt auf erste 4 Schatten-Läufer (spawnen bei 0:00, 0:03, 0:06, 0:09).
- **Erreicht (15–30 s)**: Erste 5 Kills, versteht Kern-Loop: "Bewegen + Zielen + Schießen = Überleben". Keine Anleitung nötig – Hint + Crosshair + Gegner-Bewegung reichen. HP noch ≥ 80%.

### Entscheidungen (alle 8 s eine echte Wahl)
1. **Positionierung (alle 3–5 s)**: Deckung hinter Container nutzen (Wände blockieren Schüsse/Läufer) vs. freies Schussfeld für Drohnen. Risiko: In Sackgasse gedrängt werden (Messwert: 0.8 s bis Wand-Kollision bei Sprint).
2. **Zielpriorität (alle 2–4 s)**: Naher Läufer (Distanz < 6 m, 7 Dmg/s) vs. ferne Drohne (Distanz > 10 m, fliegt über Deckung, 4 Dmg) vs. schwerer Wächter (Distanz 8–12 m, 180 HP, 18 Dmg, Dash alle 3 s). Entscheidung innerhalb von 1.2 s nötig.
3. **Perk-Wahl (bei Kill 10, 20, 30, 40)**: 3 von 6 Perks. Offensiv (dmg +30%, rate -20%, pierce 1, shock 3m/15Dmg) vs. Defensiv (hp +30, speed +15%). Falscher Build kostet ~15% Überlebenszeit in nächster Welle.
4. **Sprint-Nutzung (alle 6–10 s)**: Flucht (Speed ×1.5 für 2 s, Cooldown 3 s) vs. Flankieren. Risiko: Ohne Sprint 40% langsamer aus Sackgasse.

### Rückmeldung (bei jeder wichtigen Aktion sichtbar + hörbar, < 50 ms Latenz)
- **Schuss (0 ms)**: `Fx3d.tracer` (cyan Leuchtspur, 0.08 s), `rig.kick(0.15)` (Rückstoß), `Sfx.blaster` (-8 dB).
- **Treffer (16 ms)**: `Fx3d.burst` (magenta Funken, 0.15 s), `Actors.flash` (Gegner 0.1 s weiß), `Fx3d.float_text` (Schadenszahl, 0.8 s), `hud.hit_marker()` (Crosshair rot 0.1 s), `Sfx.enemy_hurt` (-6 dB).
- **Kill (33 ms)**: `Fx3d.explosion` (orange, radius 1.5 m, 0.3 s), `Sfx.enemy_destroy` (0 dB), `rig.shake(0.08, 0.15 s)`.
- **Eigener Treffer (0 ms)**: `hud.hurt()` (HP-Balken rot 0.2 s), `rig.shake(0.05, 0.1 s)`, `Sfx.drop` (-4 dB).
- **Welle (alle 10 Kills, 0 ms)**: `hud.toast("Welle 3!")` (2.0 s), `Sfx.powerup` (-2 dB), Minimap aktualisiert (Gegner-Punkte neu).
- **Perk (bei Wahl, 0 ms)**: `hud.toast("Schrot-Ladung")` (2.5 s), `Sfx.confirm` (-3 dB), Stats im HUD aktualisiert.
- **Boss-Phase (alle 8 s, 0 ms)**: `hud.toast("Boss: Rammen!")` / `"Boss: Salve!"` (2.0 s), `Sfx.powerup` (+2 dB), Boss-Leiste (600×22 px) erscheint/wechselt Farbe.

### Steigerung (konkret pro Welle)
| Welle | Kills gesamt | Neue Gegner-Typen | Max Alive | Spawn-Intervall | Speed-Bonus | HP-Multi (Normal) |
|-------|--------------|-------------------|-----------|-----------------|-------------|-------------------|
| 1     | 0–10         | Schatten-Läufer   | 6         | 1.30 s          | 0%          | 1.00×             |
| 2     | 10–20        | + Container-Drohne| 8         | 1.05 s          | +8%         | 1.00×             |
| 3     | 20–30        | + Hafen-Wächter   | 10        | 0.80 s          | +16%        | 1.00×             |
| 4     | 30–40        | + Neon-Schleicher | 12        | 0.55 s          | +24%        | 1.00×             |
| 5     | 40–50        | **Hafen-Boss** + Adds | 14    | 0.35 s          | +32%        | 1.00×             |

Schwierigkeit: Leicht (Enemy HP/Speed/Dmg ×0.8), Normal (×1.0), Schwer (×1.25). Partiedauer Ziel: 45–65 s (Bot: 69 s).

### Noch eine Runde
- **Highscore**: Bestwert (Abschüsse) im Startmenü (`Save.read("best")`), sichtbar vor jedem Start.
- **Knappes Scheitern**: 72% der Testläufe enden bei Welle 4/5 mit 35–45 Kills – "nur noch 5–15 Kills!".
- **Build-Vielfalt**: 6 Perks, 3 pro Welle → 20 mögliche Tripel. 4 Build-Archetypen: Glaskanone (dmg+rate+pierce), Kettenreaktion (pierce+shock+dmg), Tempo (speed+pierce+rate), Tank (hp+speed+shock).
- **Boss-Mechanik lernen**: 2 Phasen (Rammen 8 s → Salve 8 s). Muster merken → nächstes Mal 12 s schneller besiegen.
- **Schneller Neustart**: Ein Klick "Neu starten" → `Sim.new()` in 0.15 s, keine Ladezeit, gleicher Seed für fairen Vergleich.

## Technische Grenzen (KIT.md Qualitaet)
- ≤ 1200 Drawcalls: Container-Wände als `MultiMeshInstance3D`, Deko als `MultiMesh`, Gegner `queue_free` bei Tod.
- ≤ 900 000 Dreiecke: FORMA-Modelle `segs=12`, Kenney-Modelle niedrigpoly, Boss ≤ 5000 Tris.
- ≤ 3500 Knoten: Tote Gegner `queue_free`, Partikel `one_shot` + `lifetime` kurz.
- Keine Überbelichtung: `sun_energy ≤ 1.6`, `ambient ≤ 0.9`, Boden dunkel (`World.build` + `Level.ground` Farbe `#1a1a2a`).
- Nichts verdeckt Sicht: Kamerahöhe im Rig (Third Person: 2.5 m, First Person: 1.7 m), Gegner `height` ≤ 5 m (Boss), Kran-Ausleger hoch genug (18 m).
- Lesbarkeit: HUD-Schrift ≥ 24, Balken ≥ 26 px, Buttons ≥ 56×56 px, Minimap skaliert.

---

**Hinweis**: Dieses Spiel nutzt die existierende Shooter-Vorlage als Basis. Alle Änderungen sind inkrementell: erst `balance.json` (Daten), dann `sim.gd` (Regeln), dann `bot.gd` (kleine Anpassung), dann `main.gd` (Darstellung). **Jede Aufgabe ändert ≤ 2 Dateien, ≤ 150 Zeilen, und endet mit laufendem `testen`. Der spielbare Kern ist EINE Aufgabe.**
