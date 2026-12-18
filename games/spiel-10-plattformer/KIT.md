# Baukasten fuer 3D-Spiele (nicht aendern, nur benutzen)

Alles in `kit/` ist fertig getestet. Benutze es, statt Kamera, Eingabe, Kollision, Modelle, Effekte oder Menues selbst zu bauen.
Dein Spiel besteht aus `scripts/sim.gd` (Regeln), `scripts/bot.gd` (Testspieler), `scripts/main.gd` (Darstellung, Eingabe)
und `data/balance.json` (Zahlen, Levels). Ein lauffaehiges Beispiel-Genre liegt schon da: lies zuerst die Genre-Anleitung
weiter unten und dann `REZEPTE.md` (Schritt fuer Schritt: neuer Gegner, neue Waffe, neues Level, ...).

## Grundprinzip: Sim ist die Wahrheit, 3D ist die Darstellung
- `sim.gd` kennt keine Nodes, keine Kamera, keine Bilder. Nur Zahlen, Vector2/Vector3, Arrays, Dictionaries. Deterministisch
  (fester Zufalls-Seed, siehe `Spawner`). Dadurch kann der Bot das Spiel schnell testen.
- Auf dem Boden gilt: `Vector2(x, z)`. `yaw = 0` schaut nach -z. Vorwaerts = `Vector2(-sin(yaw), -cos(yaw))`,
  rechts = `Vector2(cos(yaw), -sin(yaw))`. Nach rechts drehen = yaw kleiner. Hoehe (y) ist eine eigene Zahl.
- `main.gd` liest Eingaben, schreibt sie in die Sim (`sim.move`, `sim.yaw`, ...), ruft `sim.step(dt)`, liest `sim.events`
  (Schuss, Treffer, Tod, Muenze, ...) fuer Ton und Effekte, leert die Liste und zeigt alles an.
- Vertrag fuer die Tests: `Sim.new(cfg)`, `step(delta)`, `score`, `status` ("playing" | "won" | "lost"), `Bot.act(sim)`.
  Der Bot muss gewinnen koennen, wer nichts tut gewinnt nicht, eine Partie dauert mindestens 20 Sekunden.
- Menues: Knopf "Start" (Startbildschirm), "II" (Pause) mit "Weiter", am Ende "Neu starten". `main.gd` braucht `var sim`.
  Laeuft ein Menue, darf `sim.step()` nicht laufen.

## Module in kit/ (alle per `const X = preload("res://kit/x.gd")`)

### Rechenkern fuer die Sim (ohne Nodes)
| Datei | Aufgabe |
|---|---|
| `collide.gd` | `Collide.push_out(p, r, boxes, half)` Kreis aus Kisten/Rand schieben; `ray_cast(o, d, boxes, circles, max)` Strahl (Waffen, Sicht) -> `{t, index, wall}`; `line_clear(a, b, boxes)`. Kisten: `{x, z, w, d}` |
| `nav.gd` | `Nav.new(half, cell, boxes, margin)`; `nav.step_toward(von, nach)` naechster Zwischenpunkt um Hindernisse (A*) |
| `spawner.gd` | `Spawner.new(seed, abstand, minimum, schrumpfung)`; `due(delta, lebende, max, welle)`; `point(liste)`; `pick_type(typen, welle)` |
| `steer.gd` | `seek`, `flee`, `strafe`, `separate`, `wander` fuer Bewegungsrichtungen |
| `perks.gd` | `Perks.pick(pool, n, rng)`, `Perks.apply(stats, perk)`, `Perks.show_menu(self, choices, callback)` |

### Darstellung (main.gd)
| Datei | Aufgabe |
|---|---|
| `models.gd` | Kenney-Modelle: `Models.make("pack/name", hoehe)`, `make_sized(pfad, Vector3)`, `play(figur, "walk")`, `tint(figur, Color)` |
| `world.gd` | `World.build(self, "tag"|"abend"|"nacht"|"nebel"|"wueste", {Ueberschreibungen})`: Himmel, Sonne, Schatten, Nebel, Glow |
| `level.gd` | `Level.build(self, cfg)` Arena aus `walls`; `Level.ground`, `Level.box`, `Level.props(self, liste)` Deko aus Modellen |
| `rig.gd` | Ich-/Verfolger-Kamera mit Wechsel (V): `rig.update(pos, yaw, dt, y)`, `rig.pitch`, `rig.toggle()`, `rig.shake()`, `rig.kick()`, `set_hero()`, `set_viewmodel()` |
| `chase_cam.gd` | Modi "chase" (hinter Auto/Figur), "topdown", "orbit" (frei drehbar, zoomen, verschieben) |
| `input3d.gd` | Tastatur + Maus + Touch in einem: `move`, `fire`, `jump`, `jump_pressed`, `sprint`, `cam_pressed`, `pause_pressed`, `take_look()` |
| `hud.gd` | `add_bar`, `set_bar`, `add_text`, `set_text`, `add_pause`, `add_hint`, `crosshair`, `toast`, `hurt`, `hit_marker` |
| `minimap.gd` | Karte von oben: Kisten, Punkte, Linie (`polyline`) |
| `actors.gd` | Figuren aus Formen (`make_enemy`, `make_hero`) und `flash(node)` Treffer-Aufblitzen fuer jedes Modell |
| `track.gd` | Strasse/Strecke aus einer Linie (`Track.build`), Baeume am Rand (`Track.trees`) |
| `fx3d.gd` | `burst` Funken, `tracer` Leuchtspur, `float_text` Zahlen, `ring` Welle, `explosion` |
| `sfx.gd` | `Sfx.play(self, "name", db)`; `Sfx.muted` |
| `save.gd` | `Save.store("key", wert)`, `Save.read("key", standard)` |
| `ui.gd` | `Ui.button`, `Ui.label`, `Ui.screen` (Vollbild-Menue), `Ui.menu_button`, `Ui.info_screen(self, titel, zeilen, knopf, callback)` |

Alle Menues und Anzeigen passen sich an Querformat 1280x720 an. Texte auf Deutsch.

## Fertige Kenney-Modelle (assets/models/<pack>/<name>.glb, lizenzfrei)
- **shooter**: blaster, blaster-repeater, enemy-flying, wall-high, wall-low, platform, platform-large-grass, grass, grass-small, cloud
- **plattformer**: character (Animationen idle, walk, jump), platform (2x2), platform-medium (3x3), platform-large (5x5), platform-falling,
  platform-grass-large-round, coin, block-coin, brick, brick-particle, flag, cloud, dust, grass, grass-small
- **stadt**: building-small-a/b/c/d, building-garage, road-straight, road-corner, road-split, road-intersection, road-straight-lightposts,
  pavement, pavement-fountain, grass, grass-trees, grass-trees-tall (Raster 1x1, bei Bedarf mit `Models.make(pfad, 0.0, 2.0)` auf 2 m)
- **rennen**: vehicle-truck-red/green/purple/yellow, vehicle-motorcycle, track-straight, track-corner, track-finish, track-bump,
  decoration-forest, decoration-tents, decoration-empty (Kacheln 10x10)
Nicht vorhandene Modelle werden zu einem pinken Wuerfel. Eigene Modelle koennen nicht hinzugefuegt werden: kombiniere,
skaliere (`Models.make_sized`), tinte (`Models.tint`) und drehe die vorhandenen. Formen aus Code (BoxMesh, SphereMesh, CylinderMesh,
CapsuleMesh, TorusMesh) gehen immer.

## Toene (assets/sounds, mit Sfx.play)
click, confirm, error, drop, hit, break, powerup, lose, back, pluck, blaster, blaster_repeater, enemy_attack, enemy_destroy,
enemy_hurt, weapon_change, jump_a, jump_b, jump_c, land, walking, plat_coin, plat_fall, plat_jump, plat_land, plat_walking,
city_placement-a, city_placement-b, city_removal-a, city_rotate, city_toggle.

## Grenzen, an die du dich halten musst
- Aenderbar: `scripts/*.gd`, `data/*.json`, `main.tscn`, `BACKLOG.md`, `PLAN.md`, `game.json`. Nicht `kit/`, `assets/`, `tests/`.
- Keine weiteren `.tscn`-Dateien: alles wird per Code erzeugt. Dateien unter 500 Zeilen; teile grosse Dateien in mehrere
  Skripte unter `scripts/` (`preload("res://scripts/ding.gd")`).
- Keine Godot-3-Syntax. Kein `a ? b : c`, kein `++`. Typen bei Werten aus Dictionaries nennen: `var x: int = cfg["a"]`.
  `Vector2` (Boden) und `Vector3` (Welt) nie mischen: `Vector3(p.x, hoehe, p.y)`.
- Die Sim bleibt ohne Nodes und ohne Zufall ausser ueber einen Seed.
- Neue Ideen zuerst in `data/balance.json` (Zahlen, Listen), dann in `sim.gd`, zuletzt in `main.gd`.

> Eigene Modelle per Skript (Boss, Waffe, Gebaeude): siehe FORMA.md (`data/models/<name>.forma`, danach `Models.make("custom/<name>", hoehe)`).

## Qualitaet: was jedes Spiel erfuellen muss

Der Baukasten liefert schon: Startmenue mit Knopf "Einstellungen" (Lautstaerke, Empfindlichkeit, Sichtfeld, Grafikstufe, Bildrate,
Kamerawackeln), Pause, Entwicklermenue (Lastanzeige, Zeitlupe, Drahtgitter, Gott-Modus wenn `sim.god` existiert; eigene Hooks per
`var dev_hooks := {"Boss rufen": Callable}` in main.gd). Du musst sie nicht bauen, nur dein Spiel darin sauber aussehen lassen.
Lies Einstellungen mit `Settings.value("sens")`; `World.build` wendet Grafikstufe und Lautstaerke selbst an.

Nach jeder Runde misst die Pipeline Fotos und Last. Diese Befunde stehen in .loop/optik.md unter "Messwerte" und sind Pflicht-Aufgaben:
- Bild ueberbelichtet (mehr als 20 % fast weiss): nie `sun_energy` ueber 1.6 oder `ambient` ueber 0.9 (wird ohnehin begrenzt); Boden nicht weiss.
- Bild fast einfarbig oder eine Farbe fuellt mehr als die Haelfte: ein Modell steht vor der Kamera oder ist zu gross. `Models.make(pfad, hoehe)`:
  die Hoehe ist die echte Hoehe in Metern (Mensch 1.8, Gegner 0.6 bis 3, Boss hoechstens 6, Waffe in der Hand wird automatisch auf 0.45 m begrenzt).
- Zu viele Zeichenaufrufe (ueber 1200), Dreiecke (ueber 900000) oder Knoten (ueber 3500): gleiche Dinge mit MultiMesh, tote Gegner und
  Geschosse mit `queue_free()` freigeben, Partikel-Mengen klein halten.
- Knoepfe mindestens 56x56 Pixel, Text mindestens Schriftgroesse 18, nichts liegt uebereinander, kein Menue laenger als der Bildschirm.
- Dein Spiel braucht ein klares Ziel in den ersten 30 Sekunden (`Hud.add_hint`), Rueckmeldung bei jeder Aktion (Ton + Effekt + Zahl),
  eine spuerbare Steigerung und einen Sieg- und Verlustbildschirm mit Statistik (`Ui.screen`).

---
# Genre-Vorlage: 3D-Huepfspiel (Third Person)
Spielbar von Anfang an: Insel aus Plattformen (fest, pendelnd, hebend, fallend), Muenzen, Leben, Rastplaetze, Fahne als Ziel.

## Daten (`data/balance.json`)
`gravity`, `jump_speed`, `player_speed`, `player_radius`, `coyote_time`, `lives`, `time_limit`, `kill_y`, `coins_needed`,
`goal{x,y,z}`, `platforms[{x, z, w, d, y (Oberflaeche), model, kind: static|slide|lift|falling, range, speed, checkpoint}]`,
`coins[{x,y,z}]`, `fall_delay`, `fall_reset`. Reihenfolge von `platforms` = Weg des Bots: jede Luecke hoechstens 2.5 m, Stufe hoechstens 1.2 m.

## Sim (`scripts/sim.gd`)
Zustand: `player_pos` (x,z), `player_y`, `vy`, `on_ground`, `standing`, `last_standing`, `checkpoint`, `lives`, `coins_taken`.
Eingaben: `move`, `yaw`, `sprint`, `jump_request`. Events: `jump`, `land`, `coin{i}`, `fall`, `respawn`, `goal`.
`platform_pos(i)` = aktuelle Position (bewegte Plattformen), `supported_at(p)` = Boden unter diesem Punkt (fuer den Bot).
Neue Plattform-Art: neuer `match`-Zweig in `_update_platforms()`.

## Darstellung (`scripts/main.gd`)
`Rig` mit Figur `plattformer/character` (Animationen), Plattformen aus Modellen, drehende Muenzen, Fahne, Zeit-Balken,
Staubring beim Landen. Eigene Gegner (Stachelblobs, Patrouille) bauen: Liste in der Sim mit Position und Bahn,
Beruehrung von der Seite = Schaden, von oben = besiegt.

## Typische Ausbauten
Gegner, Federn (Sprung 2x), Wandsprung, Schluessel und Tueren, mehrere Inseln/Levels, Zeitrennen, Sammelsterne, Doppelsprung.
