
---
# Genre-Vorlage: Arena-Shooter (First/Third Person)
Spielbar von Anfang an: Wellen von Gegnern, drei Gegnertypen, Verbesserungen nach jeder Welle, Ich- und Verfolgerkamera (V).

## Daten (`data/balance.json`)
`arena_half`, `wall_height`, `wall_model`, `walls[{x,z,w,d}]`, `spawns[[x,z]]`, `player_*`, `fire_interval`, `damage`, `range`,
`enemy_types[{name, hp, speed, radius, damage, weight, from_wave, color|model, height, fly?}]`, `spawn_interval`, `spawn_interval_min`,
`max_alive`, `kills_per_wave`, `wave_speed_bonus`, `kills_to_win`, `perks[{id, name, text, stat, mul|add}]`.

## Sim (`scripts/sim.gd`)
Zustand: `player_pos`, `yaw`, `hp`, `stats`, `wave`, `enemies[{id, type, pos, hp, cd, wp}]`, `perk_choices`, `events`.
Eingaben: `move`, `yaw`, `fire`, `sprint`; Verbesserung waehlen: `choose_perk(i)`. Events: `shot{from,to,hit}`, `hit{id,pos,dmg}`,
`kill{id,pos,type}`, `hurt{pos}`, `wave{n}`, `perk{name}`.
Schuss = Strahl auf dem Boden (`Collide.ray_cast`), Gegner laufen per `Nav` um Waende (Drohnen fliegen drueber).

## Darstellung (`scripts/main.gd`)
Kamera `Rig` (Ich/Verfolger), Figur `plattformer/character`, Waffe `shooter/blaster`, Gegner aus Daten, Wellen-Anzeige, Perk-Menue,
Minikarte, Leuchtspuren, Zahlen ueber Gegnern, Explosionen. Neue Arten von Ereignissen: in `_play_events()` ein neuer `match`-Zweig.

## Typische Ausbauten
Neue Gegner, Waffen, Endgegner, Pickups, Levels, Fallen, Deckung (siehe REZEPTE.md 1 bis 6).
