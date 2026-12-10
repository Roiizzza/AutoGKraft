# Rezepte: so erweiterst du dein 3D-Spiel Schritt fuer Schritt

Jedes Rezept ist klein genug fuer eine Runde. Reihenfolge immer: Daten (`balance.json`) -> Regeln (`sim.gd`) -> Bot (`bot.gd`)
-> Darstellung (`main.gd`). Nach jedem Schritt `testen` aufrufen.

## 1. Neuen Gegnertyp einbauen (Shooter-Vorlage)
1. `balance.json` -> `enemy_types` ein Dictionary anhaengen: `{"name": "Schleicher", "hp": 40, "speed": 5.0, "radius": 0.4,
   "damage": 6, "weight": 2, "from_wave": 2, "color": "#3fa0a0", "height": 1.6}`. Mit `"model": "shooter/enemy-flying"` und
   `"fly": 1.2` schwebt er (ignoriert Waende). `weight` ist die Haeufigkeit, `from_wave` das erste Auftreten.
2. Ein neues Verhalten (z. B. Fernkaempfer) kommt in `_move_enemies()` in `sim.gd`: lies `type["behavior"]` und waehle `Steer.seek`,
   `Steer.strafe` oder bleibe auf Abstand. Neue Felder immer mit `type.get("feld", standard)` lesen.
3. `main.gd` braucht nichts: `_make_enemy()` baut jeden Typ aus den Daten.
4. Pruefe: `.loop/tests.txt` zeigt, dass der Bot weiter gewinnt. Wird es zu schwer, senke `hp` oder `weight`.

## 2. Neue Waffe
1. `balance.json` -> `weapons`: Liste mit `{"name", "damage", "fire_interval", "range", "spread", "pellets", "model"}`.
2. `sim.gd`: `var weapon := 0`, `_shoot()` ruft pro `pellets` einen `Collide.ray_cast` mit leicht gedrehter Richtung
   (`forward().rotated(angle)`, Winkel aus dem Sim-Zufall). `fire_interval` aus der Waffe statt aus `stats`.
3. Wechsel: Taste 1/2/3 in `main.gd` -> `sim.weapon = i`, `Sfx.play(self, "weapon_change")`,
   `rig.set_viewmodel(Models.make("shooter/blaster-repeater", 0.32))`.
4. Bot: bleibt bei Waffe 0, es sei denn die neue ist besser (dann `sim.weapon = 1` im Bot).

## 3. Neues Level / neue Arena
- Shooter: `walls` (Kisten `{x, z, w, d}`), `spawns`, `arena_half` in `balance.json`. Mehrere Levels: `levels: [ {...}, {...} ]` und `sim.level`;
  nach `status = "won"` des letzten Levels erst `Neu starten`. Level wechseln heisst in main.gd `Level.build` neu aufrufen (alte Nodes mit `queue_free()`).
- Plattformer: Eintraege in `platforms` (Raster von Hand: Luecke zwischen Kanten hoechstens 2.5 m, Hoehenstufe hoechstens 1.2 m)
  und `coins`. Reihenfolge in der Liste = Weg des Bots. Pruefe mit dem Test, dass der Bot gewinnt.
- Rennen: `track` ist eine Liste von Eckpunkten, die Sim glaettet sie. Weite Kurven (Abstand der Punkte mindestens 25 m).
- Stadtbau: `grid`, `types`. Neuer Gebaeudetyp = neuer Eintrag in `types` und `order`; Regeln in `_recompute()`.

## 4. Einsammelbare Gegenstaende (Heilung, Munition, Schild, Zeit)
1. `balance.json`: `"pickups": [{"type": "heal", "x": 4, "z": -3, "amount": 25, "respawn": 20}]`.
2. `sim.gd`: Liste `pickups` mit `taken_at`; in `step()` Abstand zum Spieler pruefen (`player_pos.distance_to(Vector2(x, z)) < 1.0`),
   Wirkung anwenden, `events.append({"t": "pickup", "type": ...})`.
3. `main.gd`: Modell hinstellen (`Models.make("plattformer/coin", 0.6, 1.0, true)`), drehen (`rotation.y = _clock * 3.0`), bei Event
   `Fx3d.ring`, `Sfx.play(self, "powerup")`, `hud.toast("+25 Leben")`.

## 5. Endgegner
`enemy_types`-Eintrag mit `"boss": true`, viel `hp`, grosser `radius`/`height`. In `sim.gd`: erscheint, wenn `score >= boss_at`, einmal;
Sieg erst, wenn er tot ist (`status = "won"` bei seinem Tod). Eigene Angriffsmuster: Zeitgeber in seinem Dictionary
(`e["phase_t"]`), abwechselnd `Steer.seek` (Rammen) und `Steer.strafe` (Kreisen) plus Schuss auf den Spieler
(`Collide.ray_cast` vom Boss zum Spieler, Schaden bei Treffer, Event `"boss_shot"` fuer eine Leuchtspur in `main.gd`).
HUD: `hud.add_bar("boss", Rect2(340, 660, 600, 22), Color("#c03030"))`, nur sichtbar waehrend der Kampf laeuft.

## 6. Verbesserungen ("Perks") und Fortschritt
- Daten: `perks` in `balance.json`, Wirkung ueber `stats` in der Sim (siehe Shooter). Ein neuer Perk braucht nur einen Eintrag,
  wenn `stat` schon in `stats` existiert; sonst Wert in `stats` anlegen und an der richtigen Stelle der Sim lesen.
- Dauerhafter Fortschritt: `Save.store("unlocked", 3)` beim Sieg; beim Start `Save.read("unlocked", 1)`. Zeige den Stand im Startmenue.

## 7. Spielgefuehl ("Game Feel") - Checkliste
Jede wichtige Aktion braucht Bild, Ton und Rueckmeldung, alles in `main.gd` ueber Sim-Events:
- Treffer: `Fx3d.burst`, `Actors.flash(figur)`, `hud.hit_marker()`, `Fx3d.float_text`, Ton `hit`/`enemy_hurt`.
- Tod/Zerstoerung: `Fx3d.explosion`, `rig.shake(0.1)` bzw. `cam.shake(0.1)`, Ton `break`/`enemy_destroy`.
- Spieler getroffen: `hud.hurt()`, `rig.shake(0.05)`, Ton `drop`.
- Fortschritt: `hud.toast("Welle 3!")`, Ton `powerup`.
- Bewegung: Animationen (`Models.play(figur, "walk")`), Schatten (Sonne wirft sie), Staub/Funken (`Fx3d.burst`).
- Tempo: Kamera `fov` leicht groesser bei Boost; `cam.shake`.
Zahlen zum Abstimmen stehen in `balance.json`; aendere nur dort, nicht im Code.

## 8. Stimmung und Optik
- `World.build(self, "abend")` oder "nacht", "nebel", "wueste"; eigene Farben ueber das dritte Argument.
- Deko: `Level.props(self, [{"model": "stadt/grass-trees", "x": 3, "z": 4, "h": 2.0, "ry": 90}])`. Streue mit einem festen Seed
  (`RandomNumberGenerator.seed = 7`), damit es gleich aussieht.
- Himmel/Hintergrund niemals leer lassen: Wolken (`shooter/cloud`, `plattformer/cloud`) hoch oder tief, Baeume, Boden.
- Kein Pink: ein pinker Wuerfel heisst, dass ein Modellname falsch geschrieben ist.

## 9. Andere Kamera
- Draufsicht (Twin-Stick): `ChaseCam` mit `mode = "topdown"`; Eingabe: `sim.move` aus WASD, `sim.yaw` aus der Mausposition
  (Strahl auf den Boden wie in `godot3d-aufbau/scripts/main.gd` -> `_cell_under`).
- Verfolgerkamera hinter einer Figur: `ChaseCam` `mode = "chase"` (Auto) oder `Rig` (Figur mit Maus-Blick).
- Ich-Sicht ohne Wechsel: `rig.third_person = false` und `V` nicht auswerten.

## 10. Wellen, Zeit und Ziele abwechslungsreich machen
Das Spiel braucht alle 30 bis 60 Sekunden etwas Neues: einen neuen Gegnertyp (`from_wave`), eine neue Regel (Gegner schneller, enger
Raum), eine Belohnung (Perk, Pickup), ein Ziel (Zeit, Abschuesse, Sammeln). Lege die Staffelung in `balance.json` ab und schreibe sie
in `PLAN.md` unter "Steigerung".

## 11. Typische Fehler
- `Vector2`/`Vector3` mischen; `yaw`-Vorzeichen falsch (rechts = yaw kleiner).
- Werte aus `cfg[...]` ohne `float()` oder `int()` benutzen: Godot meldet sonst Typfehler.
- In `sim.gd` Nodes oder `Input` benutzen: verboten, gehoert nach `main.gd`.
- Events nicht leeren (`sim.events.clear()` am Ende von `_play_events`), dann wiederholen sich Toene.
- Ein Menue offen lassen, waehrend `sim.step()` laeuft.
- `var x := sim.irgendwas()` mit untypisiertem `sim` (in bot.gd) ist ein Parse-Fehler: immer `var x: float = ...` oder `var x: Vector2 = ...` schreiben.
- Nur Funktionen und Eigenschaften benutzen, die in KIT.md oder in kit/*.gd stehen. Erfundene Namen (`rig.distance`, `input.move_deadzone`) stuerzen ab; bei Zweifel `grep -n "func\|var" kit/rig.gd`.
- Vorlage NIE komplett neu schreiben: sim.gd, bot.gd, main.gd laufen schon. Kleine Aenderung, `testen`, naechste Aenderung. Grosse Umbauten in einem Schritt scheitern an Zeit und Tests.
- Eine Aufgabe gross anfangen: baue erst die Daten, dann die Regeln, dann die Darstellung; teste dazwischen.

## 12. Das Bild besteht die Messung
1. `.loop/optik.md` lesen, Abschnitt "Messwerte" zuerst abarbeiten.
2. Ueberbelichtet: Stimmung wechseln (`World.build(self, "abend")`) statt Zahlen zu raten; Bodenfarbe in den Level-Daten dunkler.
3. Etwas verdeckt die Sicht: Hoehen der Modelle pruefen (`Models.make(pfad, hoehe)`), Kameraabstand im Rig, Gegner nicht auf Kamerahoehe.
4. Zu schwer fuers Handy: Gegner mit `MultiMeshInstance3D`, Mauern aus einem Mesh, Schatten nur von der Sonne, Partikel unter 200.
5. Pruefen: Entwicklermenue, Lastanzeige einschalten; Zielwerte stehen oben in KIT.md.
