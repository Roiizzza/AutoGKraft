
---
# Genre-Vorlage: Arcade-Rennen (Verfolgerkamera)
Spielbar von Anfang an: geschlossene Strecke, Runden, Boost-Felder, drei Rivalen, Zeitlimit, Minikarte.

## Daten (`data/balance.json`)
`track[[x,z]]` (Eckpunkte, werden zu einer glatten Linie), `subdivide`, `road_width`, `laps`, `time_limit`, `max_speed`, `accel`, `brake`,
`drag`, `turn_rate`, `offroad_factor`, `boost_speed`, `boost_time`, `boosts[Index auf der Linie]`, `rivals[{speed, lane, color(Modell)}]`.

## Sim (`scripts/sim.gd`)
Zustand: `player_pos`, `yaw`, `speed`, `centerline`, `tangents`, `progress`, `score` (Runden), `boost_left`, `offroad`, `rivals`, `place`.
Eingaben: `move.x` lenken, `move.y` Gas/Bremse. Events: `lap{n}`, `boost`, `finish`.
Rivalen folgen der Linie (Faktor `speed`). Fuer echte Duelle: Rivalen mit `Steer`/`Collide.push_out` gegeneinander schieben.

## Darstellung (`scripts/main.gd`)
`Track.build` (Strasse, Randsteine, Mittelstrich), `Track.trees`, Ziel-Bogen `rennen/track-finish`, Autos `rennen/vehicle-*`,
`ChaseCam` ("chase"), Boost-Funken, Minikarte mit Streckenlinie.

## Typische Ausbauten
Mehrere Strecken (`tracks` Liste), Fahrzeugwahl, Drift, Hindernisse/Oele/Gegenstaende (`pickups` aus REZEPTE.md), Rundenzeit-Bestwerte,
Zeitrennen mit Geisterauto, Wetter (`World.build(self, "nebel")`), Tag/Nacht.
