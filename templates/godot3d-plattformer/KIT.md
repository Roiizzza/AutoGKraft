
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
