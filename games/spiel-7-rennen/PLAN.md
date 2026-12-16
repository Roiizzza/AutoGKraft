# Plan: Spiel 7 – Wüsten-Rally

## Spielprinzip
Ein Arcade-Offroad-Rennen durch drei verschiedene Wüstenstrecken. Der Spieler steuert ein Buggy per Ein-Finger-Steuerung (links/rechts lenken, Gas automatisch, nach unten bremsen). Ziel: 3 Runden pro Strecke schaffen, bevor die Zeit abläuft. Zwischen den Rennen wählt der Spieler Upgrades (Reifen, Motor, Federung). Rivalen fahren mit unterschiedlichen Stilen. Sandstürme und lose Sandflächen machen jede Runde anders.

## Ablauf einer Partie
1. **Startmenü**: Titel, Bestzeiten pro Strecke (3 Zeilen), Upgrade-Stand (3 Symbole), Knöpfe "Start", "Beenden". Kein eigenes Einstellungen-Menü – Kit-Dialog über Pause erreichbar.
2. **Streckenwahl**: Drei Karten zur Auswahl – Dünen-Meer, Canyon-Schlucht, Oase-Ring. Jeweils mit Vorschau-Bild und Kurzbeschreibung. Knopf "Zurück".
3. **Countdown**: 3–2–1 – Los!
4. **Rennen**: HUD zeigt Geschwindigkeit, Runde, Platz, verbleibende Zeit, Boost-Leiste, Minikarte, Hinweis-Text (erste 30 s).
   - Gelbe Boost-Fässer geben 1,2 s Nitro (Speed 45 → 55).
   - Lose Sandzonen (seitlich der Ideallinie) bremsen auf 40 % Speed.
   - Sandsturm-Ereignis (ab Runde 2): Sichtweite halbiert, seitlicher Wind schiebt das Auto.
   - Rivalen: 3 KI-Gegner mit eigener Linie, Speed-Faktor 0,8–1,0, können schubsen.
5. **Rundenende**: Toast "Runde X/3", Bestzeit wird gespeichert.
6. **Ziel / Zeit abgelaufen**: Sieg- oder Verlustbildschirm mit Statistik (Runden, Zeit, Platz, Boosts genutzt, Offroad-Zeit %). Knöpfe "Neu starten" und "Zurück zum Menü" (bzw. "Nächstes Rennen" / "Upgrade" / "Menü" bei Sieg).
7. **Upgrade-Bildschirm** (nach Sieg): 3 Karten (Reifen, Motor, Federung) mit Name, Kosten in Siegen, Effekt. Knopf "Kaufen" (grün wenn genug Siege), "Später". Wirkung hält für alle folgenden Rennen an (Save).

## Steuerung – ein Finger (Touch) / Maus-Tastatur
- **Touch**: Linker Daumenbereich (Kreis 80 px) = virtueller Stick. X = Lenken (-1..1), Y > -0,3 = Gas (1), Y ≤ -0,3 = Bremse (-1). Rechter Daumenbereich: Tap = Nitro manuell zünden (falls Boost geladen), Doppel-Tap = Hupe (nur Sound).
- **Tastatur**: W / Pfeil hoch = Gas, S / Pfeil runter = Bremse, A/D / Pfeil links/rechts = Lenken, Leertaste = Nitro, Esc = Pause.
- **Maus**: Nicht für Lenken (Querformat). Nur Menüs.
- **Empfindlichkeit**: Einstellbar 0,5–2,0 (Settings.value("sens")), wirkt auf `sim.move.x`.

## Gewinnen und Verlieren
- **Gewinn**: 3 Runden innerhalb des Zeitlimits (pro Strecke anders). Bestzeit wird gespeichert.
- **Verlust**: Zeit abgelaufen vor Rundenende. Kein Game-Over – sofort "Neu starten" möglich.
- **Bot-Vertrag**: `Bot.act(sim)` fährt sauber Runden, nutzt Boosts, vermeidet Offroad, gewinnt zuverlässig in < 120 s auf allen 3 Strecken.

## Inhalte

### Strecken (3, in `balance.json` als `tracks` Liste)
| Name | Thema | Länge | Zeitlimit | Besondere Merkmale |
|------|-------|-------|-----------|-------------------|
| Dünen-Meer | Weite Dünen, weicher Sand | ~900 m | 150 s | Viele Offroad-Zonen, wenige Kurven, lange Geraden für Boost |
| Canyon-Schlucht | Enge Felswände, harter Boden | ~750 m | 130 s | Scharfe Kurven, wenig Offroad, Windböen in Engpässen |
| Oase-Ring | Palmen, Wasser, fester Sand | ~800 m | 140 s | Wechselnd fester/loser Sand, Sprungschanzen (kleiner Luftzeit-Bonus) |

Jede Strecke: `track` (Eckpunkte), `road_width` (10–14 m), `laps` (3), `boosts` (Indizes), `offroad_factor` (0,3–0,5), `sandstorm_wave` (ab welcher Runde Sturm beginnt, 0 = nie), `wind_gusts` (bool, für Canyon), `jumps` (Indizes für Oase).

### Rivalen (3 pro Strecke, in `balance.json` unter `rivals` pro Track)
- Typ "Raser": hohes Speed-Faktor (0,95), mittlere Linie, riskiert Offroad.
- Typ "Techniker": Speed 0,85, ideale Linie, nie Offroad.
- Typ "Blocker": Speed 0,80, wechselt Linien, schiebt seitlich (Steer.separate).

### Upgrades (dauerhaft, in `balance.json` unter `upgrades`, Save-Slot `upgrades`)
| Name | Kosten (Siege) | Wirkung |
|------|----------------|---------|
| Sand-Reifen | 1 | `offroad_factor` +0,15 (max 0,7) |
| Turbolader | 2 | `max_speed` ×1,15, `boost_speed` ×1,15 |
| Sport-Federung | 3 | `turn_rate` ×1,2, `drag` ×0,9 |

### Eigene FORMA-Modelle (6, `data/models/*.forma`)
1. `kaktus.forma` – 3 Varianten (klein 1,5 m, mittel 2,5 m, gross 3,5 m), Material `rinde` + `stacheln`.
2. `palme.forma` – Stamm `cyl(0.3, 3.5)` + 6 Fächer `extrude2d` radial, Material `stamm` + `wedel`. Höhe 4 m.
3. `felsbogen.forma` – `tube` Bogen 6 m Spannweite, 3 m hoch, `bevel`, Material `fels`.
4. `ruine.forma` – `box` Grundmauer + `cut` Fenster + `add` Säulen, 3 m hoch.
5. `duenenrampe.forma` – Lange `box(8, 0.5, 3)` mit `rot(-15,0,0)` als Sprung, `bevel`, Material `sand`.
6. `fass.forma` – `cyl(0.5, 1.0)` gelb-orange `emissive=(1,0.6,0)`, `emissive_strength=0.8`, Deckel `cyl(0.55, 0.1)`.

### Kenney-Modelle (aus `assets/models/rennen/`)
- Spieler: `vehicle-truck-red` (Buggy-Look, 1,3 m hoch).
- Rivalen: `vehicle-truck-green`, `vehicle-truck-purple`, `vehicle-motorcycle`.
- Strecke: `track-straight`, `track-corner`, `track-finish`, `track-bump` (werden per `Track.build` aus Centerline erzeugt).
- Deko: `decoration-forest` (für Bäume/Felsen), `decoration-tents` (für Ruinen), `decoration-empty`.

### Effekte (Fx3d) & Sound (Sfx)
- **Boost**: `Fx3d.burst` goldene Funken, `cam.shake(0.15)`, `Sfx.play("powerup")`, FOV +8.
- **Offroad (Sand)**: `Fx3d.burst` sandfarben alle 0,08 s bei Speed > 5, `Sfx.play("walking", -15)` gedämpft.
- **Sandsturm**: `World.build(..., {"fog_density": 0.015, "fog_color": "#d9c49e"})`, `Fx3d.burst` weiss-gelb im Umkreis, `rig.shake(0.02)` kontinuierlich.
- **Rundenende**: `Sfx.play("confirm")`, `hud.toast`.
- **Sieg**: `Sfx.play("confirm")`, Konfetti `Fx3d.ring` + `float_text`.
- **Verlust**: `Sfx.play("lose")`, `rig.shake(0.2)`.
- **Motor-Sound**: `Sfx.play("blaster_repeater", -10)` bei Gas gedämpft wiederholen (alle 0,3 s bei Speed > 10).
- **Hupe**: `Sfx.play("blaster", -15)` bei Doppel-Tap.

### HUD-Anzeigen (Hud)
- Boost-Leiste (unten links, gelb, 260×20 px).
- Geschwindigkeit (km/h, unten links, 34 pt).
- Runde X/3 (unten links, 26 pt).
- Platz Y/4 (unten links, 26 pt).
- Verbleibende Zeit (oben rechts, 26 pt, rot bei < 30 s).
- Minikarte (oben links, 80 px Radius, Strecke weiss, Spieler rot, Rivalen grün).
- Hint-Text oben mittig (erste 30 s, nacheinander: "Lenke mit dem Stick", "Gas ist automatisch", "Boost: Leertaste / Tap rechts", "Vermeide Sand am Rand", "Sandsturm ab Runde 2").

## Grafikstil
- **Welt**: `World.build(self, "tag")` für Tag (Dünen, Oase), `"abend"` für Canyon, `"nebel"` für Sandsturm (überschreibt Fog).
- **Boden**: `Level.ground` mit Sand-Textur (Farbe `#d9c49e` Tag, `#b8a07a` Abend, `#8a7a5a` Sturm).
- **Himmel**: Sonnenrichtung tief bei Abend, hoch bei Tag. `sun_energy` max 1,4 (niemals 1,6+).
- **Schatten**: Sonnen-Schatten an, Kaskade 40 m.
- **Farben**: Warme Wüstenpalette (Sand, Ocker, Terrakotta, Blau-Himmel, Grün-Palmen). Kein Pink.
- **Modell-Höhen**: Auto 1,3 m, Kaktus 1,5–3 m, Palme 4 m, Felsbogen 6 m, Ruine 3 m, Rampe 0,5 m hoch. Alles im vernünftigen Massstab.

## Bildschirme (alle per Code, `Ui` aus Kit)
1. **Startmenü** (`Ui.info_screen`): Titel, Steuerungshinweis, Bestzeiten pro Strecke (3 Zeilen), Upgrade-Stand (3 Symbole), Knöpfe Start/Einstellungen/Beenden.
2. **Streckenwahl** (`Ui.screen` + Grid 3 Knöpfe): Bild + Name + Beschreibung pro Track. Knopf "Zurück".
3. **Pause** (`Ui.screen`): Weiter (grün), Neu starten (gelb), Einstellungen (blau), Aufgeben (rot → Verlustbildschirm).
4. **Sieg** (`Ui.screen`): "Ziel!", Statistik (Runden, Zeit, Platz, Boosts genutzt, Offroad-%), Bestzeit, Knöpfe "Nächstes Rennen" / "Upgrade" / "Menü".
5. **Verlust** (`Ui.screen`): "Zeit abgelaufen", Statistik, Knöpfe "Neu versuchen" / "Menü".
6. **Upgrade** (`Ui.screen`): 3 Karten (Reifen, Motor, Federung) mit Name, Kosten (Siege), Effekt, Knopf "Kaufen" (grün wenn `wins >= cost`), "Später".
7. **Einstellungen**: `kit/ui.gd` Einstellungen-Dialog (Lautstärke, Empfindlichkeit, FOV, Grafikstufe, Kamerawackeln). Werte wirken sofort.

## Aufbau der Skripte
- `scripts/sim.gd` (~250 Zeilen): Reine Logik. Keine Nodes. Zustände: player_pos, yaw, speed, progress, score, time, boost_left, offroad, rivals[], place, events[], wind_force, current_track. Tracks als Array, aktueller Track-Index. Upgrades wirken auf Stats. Sandsturm-Logik (Timer, Wind-Vektor). Deterministisch per Seed.
- `scripts/bot.gd` (~30 Zeilen): `act(sim)` zielt auf Lookahead-Punkt, bremst in Kurven, nutzt Boosts, weicht Offroad aus, kompensiert Wind, schubst Rivalen leicht.
- `scripts/main.gd` (~350 Zeilen): Darstellung, Eingabe, Menüs, Events→Effekte/Sound. Nutzt `Track.build`, `World.build`, `Models.make`, `ChaseCam`, `Hud`, `Minimap`, `Input3D`, `Fx3d`, `Sfx`, `Save`, `Ui`. Alle Bildschirme per Code.
- `data/balance.json`: tracks[], rivals[], upgrades[], boosts[], global settings (max_speed, accel, brake, drag, turn_rate, boost_speed, boost_time, time_limit, road_width, laps, subdivide).
- `data/models/*.forma`: 6 eigene Modelle.

## Spielspass

### Die ersten 30 Sekunden
- **Sehen (0–3 s)**: Countdown 3–2–1 gross zentriert, Buggy 3 m vor Startbogen, Minikarte 80 px Radius oben links zeigt kompletten Kurs als weisse Linie.
- **Tun (3–10 s)**: Daumen auf linken Stick (Radius 80 px) → Auto beschleunigt autonom auf 35 km/h, erste Kurve nach 4 s anlenken. Erstes Boost-Fass bei Streckenmeter 45 → Tap rechtes Daumenfeld → Nitro zündet.
- **Erreichen (10–30 s)**: Boost wirkt 1,2 s (Speed 45 → 55 km/h), FOV +8°, Cam-Shake 0,15, Sound `powerup`. Spieler merkt: Stick = Lenkung (Empfindlichkeit 1,0), Gas automatisch, Bremse nur unten am Stick (Y ≤ -0,3). Erste Runde bei ~55 s möglich.

### Entscheidungen (alle 3–5 Sekunden)
1. **Ideallinie vs. Abkürzen**: Innenradius 8 m (Kurvenzeit 2,1 s) vs. Aussenradius 14 m (Kurvenzeit 2,8 s, aber 15 % mehr Speed). Risiko: > 1,5 m neben Ideallinie = Sandzone → Speed ×0,4 (35 → 14 km/h).
2. **Boost nutzen oder sparen**: 4 Fässer pro Runde, jeder gibt 1,2 s Nitro (+10 km/h). Zünden auf Geraden (3 Stück à 80 m) bringt 3,6 s Zeitgewinn. Zünden in Kurve → Drift, 30 % Chance Wandkollision (Speed -50 %).
3. **Rivalen blockieren oder überholen**: Canyon-Engpass (Breite 10 m): Vor Rivalen setzen zwingt ihn auf 0,7× Speed (Platz +1), kostet selbst 0,15× Speed. Kontakt (Distanz < 2 m) → beide Speed ×0,6 für 0,5 s.
4. **Sandsturm (ab Runde 2, Track 0/1)**: Seitenwind 8 m/s seitlich → Gegenlenken (Steer 0,3) kostet 5 % Kurvengeschwindigkeit. "Mitgehen" spart Lenkarbeit, aber Kurvenausgang 2 m weiter aussen → 40 % Sand-Risiko.

### Rückmeldung bei jeder wichtigen Aktion
| Aktion | Visuell (ms/Stärke) | Akustisch (Sound, dB) | HUD/Zahl |
|--------|---------------------|----------------------|----------|
| Boost aktiv | Funken 8 Stück 400 ms, FOV +8°, Cam-Shake 0,15 | `powerup` 0 dB | Boost-Leiste 0→100 % in 1,2 s, Toast "Boost!" 1,5 s |
| Offroad (Sand) | Partikel 4/0,08 s hinter Reifen, braun | `walking` -15 dB | Speed Anzeige gelb→rot, kein Text |
| Rundenende | Konfetti-Ring 600 ms, float_text "+1 Runde" 2 s | `confirm` 0 dB | Runden 1→2→3, Zeit + Bestzeit-Vergleich |
| Gegner überholt | Hit-Marker 200 ms, Minikarte-Icon springt | `hit` -5 dB | Platz 4→3→2→1 |
| Kollision Wand | Rig-Shake 0,1 (100 ms), Auto wackelt 300 ms | `break` -10 dB | Speed -50 % für 0,5 s |
| Sandsturm beginnt | Fog 0→0,015 in 2 s, Partikel 20/s ringförmig, Shake 0,02 | `blaster` -20 dB (Loop) | Toast "Sandsturm! Gegenlenken!" 3 s |
| Sieg | Konfetti 30× 2 s, grosser Toast "Ziel!" 3 s | `confirm` + `powerup` | Sieg-Bildschirm: Zeit, Platz, Boosts, Offroad-% |
| Verlust | Rot-Schwarz Blend 500 ms, Rig-Shake 0,2 | `lose` 0 dB | Verlust-Bildschirm: "Zeit abgelaufen", Neu versuchen |

### Steigerung (Minute für Minute)
- **Min 0:00–0:55 (Runde 1)**: Kein Sturm, 4 Boost-Fässer, Rivalen Speed-Faktor 0,85. Zielzeit Dünen-Meer: ≤ 55 s. Spieler lernt Ideallinie, Boost-Timing.
- **Min 0:55–1:50 (Runde 2)**: Sandsturm startet (Sicht 50 %, Wind 8 m/s), Rivalen Speed-Faktor 0,90. Boost-Fässer: 3. Zeitlimit 150 s → bei 55 s noch 95 s für 2 Runden = Puffer 15 s.
- **Min 1:50–2:45 (Runde 3)**: Sturm voll (Sicht 40 %, Wind 10 m/s), Boost-Fässer: 2. Letzte 30 s Zeitanzeige rot. Druck: 0,5 s Fehler = Verlust.
- **Rennen 2 (Canyon, Abend)**: Engere Kurven (Radius 6 m), `wind_gusts` alle 15 s (Böe 12 m/s 1 s), keine Offroad-Zonen, Zeitlimit 130 s. Upgrade Reifen (falls gekauft) wirkungslos, Motor +15 % Speed entscheidend.
- **Rennen 3 (Oase, Tag+Nebel)**: Wechsel fester/loser Sand alle 200 m, 2 Rampen (Luftzeit 0,8 s, Bonus +0,3 s), `sandstorm_wave=0`. Zeitlimit 140 s. Upgrade Federung +20 % Turn-Rate hilft bei Schikanen.

### Noch eine Runde
- **Highscore**: Bestzeit pro Strecke gespeichert (ms Genauigkeit). Startmenü zeigt "Dünen-Meer: 54.321 s" – Ziel: < 54 s. 3 Bestzeiten = 3 Zahlen zum Jagen.
- **Freischaltung**: Sieg 1 → Reifen (1 Sieg), Sieg 3 → Turbolader (2 Siege), Sieg 6 → Federung (3 Siege). Kosten steigen linear, Nutzen: Reifen Offroad 0,3→0,45 (+50 %), Motor Speed ×1,15, Federung Turn ×1,2.
- **Knappes Scheitern**: Zeit abläuft ≤ 3 s vor Ziel → Toast "Nur 2,1 s fehlten!" + `Sfx.play("pluck")`. Knopf "Neu versuchen" startet Countdown in < 500 ms (kein Szenenwechsel).
- **Abwechslung**: 3 Strecken × 3 Rivalen-Typen × 4 Upgrade-Zustände (keins/Reifen/Motor/Federung/alle) = 36 Kombis. Bot gewinnt alle in < 120 s (Track 0: 29 s, Track 1: 38 s, Track 2: 42 s).

---

## Technische Grenzen (aus KIT.md)
- Max 1200 Drawcalls, 900 000 Dreiecke, 3500 Knoten.
- MultiMesh für Kaktus/Palmen/Ruinen (Deko). `queue_free()` für Boost-Partikel nach 1 s.
- `Models.make(pfad, hoehe)`: Höhen realistisch (Auto 1,3, Palme 4, Felsbogen 6).
- `sun_energy` ≤ 1,4, `ambient` ≤ 0,8. Boden nie weiss.
- Buttons ≥ 56×56 px, Text ≥ 18 pt.
- Keine `.tscn` außer `main.tscn`. Alles per Code.
- Tests in `tests/run_tests.gd` müssen nach jeder Aufgabe grün sein.

## Abhängigkeiten & Reihenfolge (Kritisch für Implementation)
1. **Kern (MINIMAL)** – `sim.gd` + `bot.gd` + `main.gd` + `balance.json` (nur Track 0). Sim: 3 Runden, Zeitlimit, Boost-Fässer, 3 Rivalen, Sandzonen, Win/Loss-Events. Main: Countdown, Track bauen, Auto steuern (Touch-Stick links + Tastatur), HUD (Speed, Runde, Zeit, Boost, Minikarte), Sieg/Verlust-Bildschirm (nur Zeit, Runden, Platz, Knöpfe "Neu starten"/"Menü"), Pause (Weiter/Neu/Aufgeben). **Keine** Streckenwahl, Upgrades, Einstellungen, Hints, Effekte, Sound, Deko, FORMA-Modelle. *Erledigt, wenn `testen` grün, Bot gewinnt Track 0 in < 120 s, Spiel startet, 3 Runden fahrbar, Win/Loss funktioniert.*
2. **Spielgefühl** – `balance.json` Track 0 tunen: `turn_rate`, `accel`, `drag`, `offroad_factor`, `boost_speed`, `boost_time` so dass Kurven fliessen (kein "Eckig"), Boost knackig (1,2 s spürbar), Offroad bestraft (×0,4) aber nicht frustriert. `Fx3d.burst` 8 Funken, `cam.shake` 0,18, Motor-Sound -5 dB. *Erledigt, wenn Testrunde: 3 Runden auf Dünen-Meer fühlen sich rund an, Sound nicht nervt, Bot immer noch < 120 s.*
3. **Tracks 1 & 2 + Rivalen (Daten)** – `balance.json`: `tracks[1]` (Canyon: `wind_gusts=true`, `road_width` 10, `time_limit` 130), `tracks[2]` (Oase: `jumps[]`, `sandstorm_wave=0`, `road_width` 12). `rivals` pro Track: 3× `behavior` (racer/technician/blocker), `speed_factor` 0,8–0,95, `lane_offset`, `color`. *Erledigt, wenn 3 Tracks + 9 Rivalen in balance.json, `testen` grün.*
4. **Sim: Track-Index, wind_gusts, jumps** – `sim.gd`: `_init(config, track_index)`, `wind_force` nutzt `wind_gusts` (Canyon: periodische Böen), `jumps` Indizes für visuelles Abheben. *Erledigt, wenn Track-Wechsel funktioniert, Canyon-Wind spürbar, Oase-Rampen visuell.*
5. **Main: Streckenwahl** – `Ui.screen` Grid 3 Knöpfe (Bild + Name + Beschreibung), "Zurück". `_start(track_index)` setzt `sim = Sim.new(config, track_index)`, Welt neu (`World.build` passend). *Erledigt, wenn Streckenwahl nach Startmenü erscheint, 3 Tracks spielbar, Optik pro Track stimmt.*
6. **Upgrades: Sim + Main** – Sim: `upgrades` Dict (reifen/motor/federung 0/1), Save lesen/schreiben, Stats modifizieren. Main: Upgrade-Bildschirm nach Sieg (3 Karten, Kauf loggt Siege ab). *Erledigt, wenn Upgrades persistieren, Wirkung im nächsten Rennen messbar (Offroad 0,3→0,45, Speed +15 %).*
7. **FORMA-Modelle (6 Dateien)** – `data/models/*.forma`: kaktus, palme, felsbogen, ruine, duenenrampe, fass. *Erledigt, wenn `Models.make("custom/<name>", hoehe)` sichtbar, keine FORMA-Fehler.*
8. **Welt/Deko pro Track** – Track 0: Kaktus 80× (MultiMesh), Track 1: Felsbogen 4× + Ruine 6×, Track 2: Palme 30× + Rampe 2× + Ruine 6×. Seed 7. *Erledigt, wenn Drawcalls < 1200, Tris < 900k, Nodes < 3500.*
9. **Menüs/HUD komplettieren** – Startmenü: Bestzeiten 3 Zeilen + Upgrade-Symbole. Sieg/Verlust: volle Statistik (Boosts, Offroad-%). Hints erste 30 s (5 Texte nacheinander). Pause nutzt Kit-Einstellungen (kein eigenes Menü). *Erledigt, wenn Daten korrekt, Navigation fehlerfrei, Hints timen.*
10. **Sound/Effekte voll** – Motor-Loop (`blaster_repeater` -10 dB alle 0,3 s bei Speed > 10), Hupe (Doppel-Tap `blaster` -15 dB), Sandsturm (Fog 0,015, Partikel 20/s, Shake 0,02, Wind-Sound `blaster` -20 dB Loop, Toast). *Erledigt, wenn Sturm ab Runde 2 feuert, alle Effekte stimmen, Motor nicht nervt.*
11. **Performance/Optik** – Cleanup: Partikel `queue_free()` nach 1 s, Rivalen max 3 Nodes, Deko nur MultiMesh. Optik: `sun_energy` ≤ 1,4, Boden nie weiss, Höhen realistisch. HUD: keine Überlappung, Text ≥ 18 pt, Buttons ≥ 56 px. *Erledigt, wenn Dev-Menü: Drawcalls < 1200, Tris < 900k, Nodes < 3500, `.loop/optik.md` leer.*
12. **Endtest: Vollständiger Durchlauf** – Startmenü → Track 0 → 3 Runden Sieg → Upgrade (Reifen) → Track 1 → Sieg → Upgrade (Motor) → Track 2 → Sieg → Upgrade (Federung) → Startmenü zeigt alle Bestzeiten & Upgrades ✓. Bot gewinnt alle 3 Tracks nacheinander im Test. *Erledigt, wenn `testen` grün, mentaler Playthrough keine Lücken zeigt.*