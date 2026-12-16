# Backlog: Wüsten-Rally

## Etappe 1: Minimaler Kern + Spielgefühl (2 Aufgaben)

- [x] **Kern (MINIMAL): sim.gd + bot.gd + main.gd + balance.json (Track 0 only)** – Sim: 3 Runden, Zeitlimit 150 s, 4 Boost-Fässer, 3 Rivalen (Speed 0.85), Sandzonen (offroad_factor 0.3), Win/Loss-Events (lap, finish, timeout). Main: `World.build("tag")`, `Track.build`, Startmenü (Titel, Knöpfe Start/Beenden), Countdown 3–2–1, Steuerung (Touch-Stick links Radius 80: X=Lenken, Y> -0.3 Gas, Y≤-0.3 Bremse; Tastatur W/S/A/D/Leertaste/Esc), HUD (Speed, Runde, Zeit, Boost-Leiste, Minikarte 80 px), Sieg-Bildschirm (Zeit, Runden, Platz, "Neu starten"/"Menü"), Verlust-Bildschirm (Zeit, "Neu versuchen"/"Menü"), Pause (Weiter/Neu starten/Aufgeben). **Keine** Streckenwahl, Upgrades, Hints, Effekte, Sound, Deko, FORMA-Modelle, Einstellungen. *Erledigt, wenn `testen` grün, Bot gewinnt Track 0 in < 120 s, 3 Runden fahrbar, Win/Loss/Pause funktionieren.*
- [x] **Spielgefühl: Balance Track 0 tunen** – `balance.json` Track 0: `turn_rate`, `accel`, `drag`, `offroad_factor`, `boost_speed`, `boost_time` so dass Kurven fliessen (kein "Eckig"), Boost 1.2 s knackig spürbar, Offroad ×0.4 bestraft aber fahrbar. `Fx3d.burst` 8 Funken, `cam.shake` 0.18 bei Boost. Motor-Sound `blaster_repeater` -10 dB alle 0.3 s ab Speed > 10. *Erledigt, wenn Testrunde: 3 Runden fühlen sich rund an, Sound nicht nervt, Bot < 120 s.*

## Etappe 2: Content (Strecken, Rivalen, Upgrades, FORMA, Deko)

### Daten & Strecken
- [ ] **Balance: Tracks 1 & 2 + Rivalen definieren** – `balance.json`: `tracks[1]` Canyon (`wind_gusts=true`, `road_width` 10, `time_limit` 130, `sandstorm_wave=2`), `tracks[2]` Oase (`jumps[]`, `sandstorm_wave=0`, `road_width` 12, `time_limit` 140). `rivals` pro Track: 3× `{behavior: "racer"/"technician"/"blocker", speed_factor: 0.8–0.95, lane_offset, color}`. *Erledigt, wenn 3 Tracks + 9 Rivalen in balance.json, `testen` grün.*
- [ ] **Sim: Track-Index, wind_gusts, jumps** – `sim.gd`: `_init(config, track_index)`, `wind_force` nutzt `wind_gusts` (Canyon: Böe 12 m/s 1 s alle 15 s), `jumps` Indizes für visuelles Abheben (Y-Offset +0.5 m 0.8 s). *Erledigt, wenn Track-Wechsel funktioniert, Canyon-Wind spürbar, Oase-Rampen visuell.*
- [ ] **Main: Streckenwahl-Bildschirm** – `Ui.screen` Grid 3 Knöpfe (Bild + Name + Beschreibung), "Zurück". `_start(track_index)` → `sim = Sim.new(config, track_index)`, `World.build` passend (Tag/Abend/Tag+Nebel). *Erledigt, wenn Streckenwahl nach Startmenü, 3 Tracks spielbar, Optik pro Track stimmt.*

### Upgrade-System
- [ ] **Sim: Upgrades Save & Stats** – `sim.gd`: `upgrades` Dict (reifen/motor/federung 0/1), `_init()` liest `Save.read("upgrades", {...})`, modifiziert: Reifen `offroad_factor` +0.15 (max 0.7), Motor `max_speed` ×1.15 + `boost_speed` ×1.15, Federung `turn_rate` ×1.2 + `drag` ×0.9. *Erledigt, wenn Upgrades persistieren, Wirkung nächstes Rennen messbar (Offroad 0.3→0.45, Speed +15 %).*
- [ ] **Main: Upgrade-Bildschirm nach Sieg** – `Ui.screen`: 3 Karten (Name, Kosten Siege, Effekt), "Kaufen" (grün wenn `wins >= cost`), "Später". Kauf → `Save.store("upgrades", ...)`, `Save.store("wins", wins-1)`. *Erledigt, wenn Bildschirm nach Sieg erscheint, Kauf funktioniert, Wirkung messbar.*

### FORMA-Modelle (6 Dateien, `data/models/*.forma`)
- [ ] **kaktus.forma** – 3 Varianten (1.5/2.5/3.5 m), Material `rinde` + `stacheln`, `bevel`. *Erledigt, wenn `Models.make("custom/kaktus", 2.5)` sichtbar, keine FORMA-Fehler.*
- [ ] **palme.forma** – Stamm `cyl(0.3, 3.5)` + 6 Fächer `extrude2d` radial, Material `stamm` + `wedel`, 4 m. *Erledigt, wenn in Oase per MultiMesh.*
- [ ] **felsbogen.forma** – `tube` Bogen 6 m Spannweite, 3 m hoch, `bevel`, Material `fels`. *Erledigt, wenn in Canyon 2× pro Runde.*
- [ ] **ruine.forma** – `box` Grundmauer + `cut` Fenster + `add` Säulen, 3 m. *Erledigt, wenn 6× pro Track per MultiMesh.*
- [ ] **duenenrampe.forma** – `box(8, 0.5, 3)` `rot(-15,0,0)`, `bevel`, Material `sand`. *Erledigt, wenn Oase 2×, Auto hebt visuell ab.*
- [ ] **fass.forma** – `cyl(0.5, 1.0)` gelb-orange `emissive=(1,0.6,0)` `emissive_strength=0.8`, Deckel `cyl(0.55, 0.1)`. *Erledigt, wenn Boost-Fässer Modell nutzen, pinker Würfel weg.*

### Welt & Deko
- [ ] **Welt: Track-spezifisch + Deko MultiMesh** – Track 0: `"tag"` `#d9c49e` + Kaktus 80×. Track 1: `"abend"` `#b8a07a` + Felsbogen 4× + Ruine 6×. Track 2: `"tag"` + `fog_density=0.002` `#c9b896` + Palme 30× + Rampe 2× + Ruine 6×. Seed 7. `sun_energy` ≤ 1.4. *Erledigt, wenn 3 Tracks optisch distinct, Drawcalls < 1200, Tris < 900k, Nodes < 3500.*

## Etappe 3: Menüs, HUD, Sound, Feinschliff

- [ ] **Startmenü: Bestzeiten + Upgrade-Symbole** – `Ui.info_screen`: 3 Zeilen "Dünen-Meer: 54.321 s" (aus `Save.read("best_time_track_0")`), Upgrade-Reihe "Reifen ✓ Motor ○ Federung ○" (aus `Save.read("upgrades")`). *Erledigt, wenn Daten korrekt, aktualisiert nach Rennen.*
- [ ] **Sieg/Verlust: Volle Statistik & Navigation** – Runden, Zeit (ms), Platz, Boosts genutzt, Offroad-% (`sim.offroad_time/sim.time*100`, 1 Dezimal). Sieg: "Nächstes Rennen"/"Upgrade"/"Menü". Verlust: "Neu versuchen"/"Menü". Knappes Scheitern (≤ 3 s): Toast "Nur 2.1 s fehlten!" + `pluck`. *Erledigt, wenn Werte stimmen, Navigation fehlerfrei, Nah-Treffer feedbackt.*
- [ ] **Hinweise erste 30 s (Hud.add_hint)** – 0–5 s "Lenke mit dem Stick", 5–10 s "Gas ist automatisch", 10–15 s "Boost: Leertaste / Tap rechts", 15–20 s "Vermeide Sand am Rand", 20–30 s "Sandsturm ab Runde 2". *Erledigt, wenn nacheinander, nach 30 s keine mehr.*
- [ ] **Pause nutzt Kit-Einstellungen** – Kein eigenes Einstellungen-Menü. Pause-Knopf "Einstellungen" öffnet `Ui.settings_dialog()` (Kit: Lautstärke, Empfindlichkeit, FOV, Grafikstufe, Kamerawackeln). Werte wirken sofort via `Settings.value()`. *Erledigt, wenn Regler im Dialog sofort im Spiel hör-/spürbar ändern.*
- [ ] **Sound & Effekte voll** – Motor-Loop (`blaster_repeater` -10 dB 0.3 s bei Speed > 10 & Gas), Hupe (Doppel-Tap `blaster` -15 dB), Sandsturm: Event `"storm_start"` → Fog 0.015 `#d9c49e`, Partikel 20/s ringförmig, `rig.shake(0.02)` Loop, Wind-Sound `blaster` -20 dB Loop, Toast "Sandsturm! Gegenlenken!" 3 s. Boost: Funken 8, FOV +8, Shake 0.15, `powerup`. Offroad: Partikel 4/0.08 s, `walking` -15 dB. *Erledigt, wenn Sturm ab Runde 2 (Track 0/1) feuert, alle Effekte stimmen, Motor nicht nervt.*
- [ ] **Performance & Optik-Check** – Cleanup: Partikel `queue_free()` 1 s, Rivalen max 3 Nodes, Deko nur MultiMesh. Optik: `sun_energy` ≤ 1.4, Boden nie weiss, Höhen realistisch (Auto 1.3, Palme 4, Felsbogen 6). HUD: Positionen fix (Boost 24,24; Speed 24,50; Runde 24,94; Platz 24,128; Zeit 1010,24; Minikarte 1000,24 r=80), Text ≥ 18 pt, Buttons ≥ 56 px. *Erledigt, wenn Dev-Menü: Drawcalls < 1200, Tris < 900k, Nodes < 3500, `.loop/optik.md` "Messwerte" leer.*

## Etappe 4: Abschluss

- [ ] **Endtest: Vollständiger Durchlauf** – Startmenü → Track 0 (Sieg, Upgrade Reifen) → Track 1 (Sieg, Upgrade Motor) → Track 2 (Sieg, Upgrade Federung) → Startmenü zeigt 3 Bestzeiten + 3 Upgrades ✓. Bot gewinnt alle 3 Tracks nacheinander im Test (< 120 s each). *Erledigt, wenn `testen` grün, mentaler Playthrough keine Lücken.*