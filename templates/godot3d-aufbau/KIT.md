
---
# Genre-Vorlage: Stadtbau (Orbit-Kamera, Mausbedienung)
Spielbar von Anfang an: Raster 12x12, Strassen (richten sich automatisch aus), Haeuser, Laeden, Tuerme, Parks, Brunnen, Abriss, Geld und Einwohner.

## Daten (`data/balance.json`)
`grid`, `cell`, `money`, `pop_goal`, `time_limit`, `refund`, `order[Typen in der Leiste]`,
`types{ name: {name, cost, model, pop?, income?, jobs_pop?, bonus?, needs_road?} }`.

## Sim (`scripts/sim.gd`)
Zustand: `grid[x][z]` (Typ oder ""), `money`, `income`, `score` (Einwohner), `version`. Aktionen: `place(Vector2i, typ)`, `remove(Vector2i)`
(geben `bool` zurueck, Event `deny` bei Fehlern). `_recompute()` berechnet Einwohner und Einkommen neu (hier neue Regeln).
Events: `build`, `remove`, `deny`, `milestone`.

## Darstellung (`scripts/main.gd`)
`ChaseCam` ("orbit": rechte Maustaste ziehen = drehen, Mausrad = zoomen, WASD = verschieben, Knoepfe < > + -), Zelle unter der Maus per
Strahl auf die Bodenebene, farbiger Cursor (gruen = geht, rot = geht nicht), Werkzeugleiste, Strassen-Teile je nach Nachbarn
(gerade, Kurve, T, Kreuzung) in `_road_tile()`. Die Stadt wird bei `sim.version`-Aenderung neu aufgebaut.

## Typische Ausbauten
Rohstoffe und Ketten (Holz -> Bretter), Bedarf (Strom, Wasser), Zufriedenheit, Ereignisse (Feuer, Boom), Forschung/Freischaltung,
mehrere Karten, Wirtschaftsziele statt Einwohnerzahl, Verkehr (Autos auf Strassen), Tag und Nacht.
