# Plan: Canyon-Rally

## Spielprinzip
Arcade-Rennen durch Wüsten-Canyons mit Drift-Mechanik. Der Spieler fährt ein geländegängiges Fahrzeug über drei verschiedene Strecken (Canyon, Dünen, Oase). In Kurven driftet das Auto – je länger und kontrollierter der Drift, desto mehr Boost füllt sich. Boost gibt kurze Geschwindigkeitsstöße. Drei Rivalen fahren mit. Ziel: 3 Runden vor Ablauf der Zeit schaffen. Jede Etappe bringt neue Strecke, neues Wetter, stärkere Rivalen.

## Ablauf einer Partie
1. **Sofort-Rennen**: Tap "Start" → fährt los (Etappe 1, Wüstentruck). Kein Hinweisbildschirm, keine Fahrzeugwahl beim ersten Mal.
2. **Rennen**: 3 Runden, Zeitlimit 130–160 s. Minikarte oben rechts, Speed/Platz/Runde/Boost/Zeit links.
3. **Events**: Runden-Toast, Boost-Funken + Ton, Drift-Punkte als Float-Text, Öl-Flecken, Reparatur-Kits.
4. **Ziel / Zeit abgelaufen**: Statistik (Runden, Zeit, Platz, Drift-Punkte, Bestzeit-Vergleich), "Neu starten", "Hauptmenü".

## Steuerung (ein Finger / Maus & Tastatur)
- **Tastatur**: W / ↑ Gas, S / ↓ Bremse, A/D / ←/→ Lenken, Leertaste Drift (hält Drift-Winkel), Esc Pause.
- **Touch**: Linker Daumenbereich (Kreis 56 px) = virtueller Stick. Nach oben = Gas, unten = Bremse, links/rechts = Lenken. Tippen auf rechten Daumenbereich (56 px Knopf "Drift") = Drift gedrückt halten. "II" oben rechts = Pause.
- **Automatisches Gas** auf Handy: Stick leicht nach oben = Vollgas, Mitte = Ausrollen, unten = Bremsen.

## Gewinnen und Verlieren
- **Gewonnen**: 3 Runden vor Zeitablauf (`status = "won"`).
- **Verloren**: Zeit abgelaufen (`status = "lost"`).
- **Wer nichts tut**: Auto rollt aus, kommt nicht ins Ziel → Test `wer nichts tut, darf nicht gewinnen` wird erfüllt.
- **Bot**: Nutzt Drift in Kurven, zielt auf Boost-Tore, gewinnt zuverlässig in < 120 s.

## Inhalte

### Strecken (3 Etappen = 3 Level)
| Etappe | Name | Thema | Wetter in `World.build` | Besonderheit |
|--------|------|-------|---------------------------|--------------|
| 1 | **Canyon-Run** | Enge Felsenschlucht, rot-orange Felsen | `"tag"` (Standard) | Eng, viele 90°-Kurven, wenig Boost-Tore |
| 2 | **Dünen-Sprint** | Weite Sanddünen, offene Kurven | `"abend"` (warmes Licht, lange Schatten) | Breitere Strecke, Sand-Verlangsamung offroad, mehr Boost-Tore, Öl-Flecken |
| 3 | **Oase-Finale** | Palmen, Wasser, Felsbögen, Tunnel | `"nebel"` (leichter Dunst, Sonnenstrahlen) | Mischung, enge Tunnel-Abschnitte, beste Rivalen, Reparatur-Kits |

Jede Strecke: eigener `track` in `balance.json` (Liste von 3 Tracks), `road_width` 10–14 m, `laps` 3, `time_limit` 130–160 s.

### Fahrzeuge (freischaltbar, Standard: Wüstentruck)
- **Wüstentruck** (ausgeglichen, Start): `rennen/vehicle-truck-red` 1.3×
- **Buggy** (wendig, niedrig): `rennen/vehicle-motorcycle` 1.1×, höher `turn_rate` — freigeschaltet nach Etappe 1 Sieg
- **Schwerlaster** (stabil, viel Boost): `rennen/vehicle-truck-green` 1.5×, mehr `boost_time` — freigeschaltet nach Etappe 2 Sieg

### Rivalen (pro Etappe stärker)
- Etappe 1: 3 Rivalen `speed` 0.75–0.90, `lane` -3..3
- Etappe 2: 4 Rivalen `speed` 0.85–1.00, einer `boost_user: true`
- Etappe 3: 4 Rivalen `speed` 0.95–1.05, zwei `boost_user: true`, aggressiveres Überholen

### Hindernisse / Pickups (ab Etappe 2)
- **Öl-Flecken** (Sim: `hazards` Liste, Radius 2 m): `drag` verdoppelt für 1.5 s, Event `slip` → `Fx3d.burst` braun, Ton `drop`.
- **Reparatur-Kits** (Pickup, `type: "repair"`): Setzen `offroad_factor` zurück auf 1.0 für 5 s, Event `repair` → `Fx3d.ring` grün, Ton `powerup`.
- **Boost-Tore** (statt flacher Felder): Bogen-Modell `custom/boost-gate`, beim Durchfahren `boost_left = boost_time`, Event `boost`.

### Upgrades (Dauerhaft via `Save`)
- **Reifen** (Level 1–3): `offroad_factor` 0.45 → 0.60 → 0.75
- **Motor** (Level 1–3): `max_speed` +10 % → +20 % → +30 %
- **Turbo** (Level 1–3): `boost_time` +0.3 s → +0.6 s → +1.0 s
Freischaltung: Nach Sieg Etappe 1 → Reifen 1, Etappe 2 → Motor 1, Etappe 3 → Turbo 1. Weitere Level durch Wiederholung (Bestzeit unterbieten).

### Eigene Modelle (FORMA)
| Datei | Zweck | Details |
|-------|-------|---------|
| `data/models/kaktus.forma` | Deko am Streckenrand | `cyl(0.15, 2.5) + add(cyl(0.1, 0.8) at=(0,1.2,0))` × 3 Arme, `mat(color=(0.2,0.5,0.1))` |
| `data/models/felsbrocken.forma` | Hindernis / Deko | `box(2,1.5,2) | bevel(0.2) | scale(1,0.7,1.2)`, `mat(color=(0.5,0.4,0.3), roughness=0.9)` |
| `data/models/boost-gate.forma` | Boost-Tor (Pickup) | `arc_tube` Bogen 4 m breit, 3 m hoch, `mat(emissive=(1,0.7,0), emissive_strength=2.0)` |
| `data/models/wrack.forma` | Verunfalltes Auto (Deko) | `box(2.5,1,4.5) | cut(box(1,0.5,2) at=(0,0.5,0))`, `mat(color=(0.3,0.2,0.2))` |

## Was den Reiz ausmacht
- **Drift als Kernmechanik**: Belohnt Risiko (kurz vor Kurvenrand) mit Boost → "Flow"-Gefühl.
- **Drei atmosphärisch verschiedene Etappen**: Tag → Abend → Nebel, each feels distinct.
- **Sichtbare Fortschritts**: Upgrades bleiben, Bestzeiten jagen, freigeschaltete Fahrzeuge.
- **Knappe Zeit**: 130–160 s zwingen zu optimalen Linien und Boost-Nutzung.
- **Faire Rivalen**: Kein Gummiband, aber stärkere KI pro Etappe → lernbare Muster.

## Grafikstil
- **Low-Poly Wüste**: Kenney `rennen/track-*` für Straße, `stadt/grass-trees-tall` als Kakteen-Ersatz (getintet), eigene FORMA-Modelle für Felsen, Kakteen, Wracks.
- **Licht/Stimmung pro Etappe**: `World.build(self, "tag")` / `"abend"` / `"nebel"` mit angepassten `fog_density` (0.001 / 0.003 / 0.008) und `sun_energy` (1.2 / 0.9 / 0.7).
- **Boden**: `Level.ground` Sandfarbe `#c9a876` (Etappe 1), `#d4b88a` (Etappe 2), `#b8a080` (Etappe 3).
- **Schatten**: Sonnen-Schatten an, `World.build` kümmert sich um Grafikstufe.
- **Kein Pink**: Alle Modelle existieren oder werden per FORMA gebaut.

## Sound (Baukasten `Sfx.play`)
| Aktion | Sound | Lautstärke |
|--------|-------|------------|
| Boost aktivieren | `powerup` | 0 dB |
| Drift starten | `pluck` | -6 dB |
| Öl-Fleck / Rutschen | `drop` | -3 dB |
| Reparatur / Pickup | `confirm` | 0 dB |
| Runde | `confirm` | 0 dB |
| Sieg | `confirm` | +3 dB |
| Niederlage | `lose` | 0 dB |
| Menü-Navigation | `click` | -6 dB |
| Pause | `back` | -6 dB |

`Settings.value("volume")` wird von `Sfx.play` automatisch angewendet.

## Bildschirme (nur 3: Start, Pause, Ende)
1. **Start**: `Ui.info_screen` mit Titel "Canyon-Rally", 2 Hinweiszeilen (Gas/Bremse+Lenken, Drift+Boost), "Start", "Fahrzeug" (falls freigeschaltet), "Bestzeiten". Keine Einstellungen.
2. **Pause**: `Ui.screen` "Pause", "Weiter" (grün), "Neu starten" (gelb), "Hauptmenü" (grau). Esc / "II" toggelt.
3. **Ende (Sieg/Niederlage)**: `Ui.screen` "Ziel!" / "Zeit abgelaufen", Statistik (Runden, Zeit, Platz, Drift-Punkte, Bestzeit-Vergleich), "Neu starten", "Hauptmenü".
4. **HUD** (immer): Links Balken Boost, Texte Speed/Platz/Runde/Zeit. Oben rechts Minikarte (80 px). Drift-Punkte als `hud.toast` bei Ende eines Drifts.

## Aufbau der Skripte
- **`data/balance.json`**: Alle Zahlen. `tracks: [track1, track2, track3]`, `current_track: 0`, `vehicles`, `upgrades`, `hazards`, `pickups`, `rivals` pro Etappe.
- **`scripts/sim.gd`** (ca. 250 Zeilen): Zustand, Physik, Drift-Logik (`drift_angle`, `drift_score`, `drift_active`, `total_drift`). In `_drive`: Drift-Winkel aus Differenz `yaw` zu `velocity`-Richtung, bei `move.x` + `sprint` → `drift_active = true`, `drift_angle` akkumulieren. Loslassen: `drift_score += int(abs(drift_angle) * speed * delta)`, Event `drift_end{points}`, `boost_left += min(drift_score * 0.02, cfg["boost_time"])`. Offroad-Faktor aus Upgrades. Hazards: Abstand `< r` → `drag *= 2` für 1.5 s, Event `slip`. Pickups: Abstand `< 1.5` → `offroad_factor = 1.0` für 5 s, Event `repair`, Respawn nach Zeit. Runden/Checkpoints, Rivalen mit `boost_user`-Logik. Events: `lap`, `boost`, `drift_end`, `slip`, `repair`, `finish`.
- **`scripts/bot.gd`** (ca. 50 Zeilen): `act(sim)`: Kurvenradius aus `tangents[progress+look]`. Wenn `turn > 0.5` und `speed > 10`: `sim.sprint = true`, sonst `false`. Zielt auf nächstes `boost_gate`. Bremst vor `turn > 0.9`.
- **`scripts/main.gd`** (ca. 300 Zeilen): `Track.build` für jede Strecke neu, `World.build` pro Etappe, FORMA-Modelle laden (`Models.make("custom/...")`), Deko streuen (Seed fix), `ChaseCam` mit FOV-Boost, `Fx3d.burst`/`ring`/`float_text` bei Events, HUD-Updates, Touch-Steuerung mit Drift-Knopf, Menü-Flow (3 Bildschirme).

## Spielspass

### Die ersten 30 Sekunden
- **Sieht (0–2 s)**: Startmenü "Canyon-Rally", 2 Hinweiszeilen, "Start" — tappt "Start".
- **Sieht (2–5 s)**: Wüsten-Canyon, rote Felsen, Straße, 3 Rivalen nebenan. Auto fährt automatisch los (Gas gehalten).
- **Tut (5–15 s)**: Lenkt in erste Kurve (A/D / Stick), merkt: Auto schiebt vorn raus → hält Drift (Leertaste / rechter Knopf) → Heck bricht kontrolliert aus, Boost-Balken füllt sich sichtbar.
- **Erreicht (10–20 s)**: Erste Boost-Tor passiert, Boost aktiviert automatisch, Geschwindigkeitssprung spürbar (FOV 70→78, Funken, Ton `powerup`). Versteht: "Drift = Boost = schneller".
- **Erreicht (20–30 s)**: Zweite Kurvenkombination gedriftet, 150+ Drift-Punkte als Float-Text, Boost-Balken fast voll. Flow-Gefühl entsteht.

### Entscheidungen (alle 3–5 Sekunden)
| Situation | Wahl | Risiko |
|-----------|------|--------|
| Schnelle 90°-Kurve | Drift halten (Taste gedrückt) vs. früh lösen | Zu lang → Ausbrechen, Offroad, 2–3 s Zeitverlust |
| Boost-Balken ≥ 80 % | Jetzt boostern vs. für nächste Gerade sparen | Zu früh → Boost in Kurve verschenkt (0.5 s verloren) |
| Öl-Fleck 3 m vor Kurve | Früher bremsen (1 s) vs. durchfahren & Drift korrigieren | Durchfahren → unkontrolliertes Rutschen, 3 s Zeitverlust |
| Rivale innen in Kurve | Innen riskieren (Kollision 50 %) vs. außen warten (1.5 s) | Innen → Kollision, 2 s Zeitverlust, Boost verloren |
| Upgrade nach Etappe 1 | Reifen (Offroad +15 %) vs. Motor (Speed +10 %) | Falsche Wahl → Etappe 2 im Sand 5 s langsamer |

### Rückmeldung (bei jeder wichtigen Aktion)
- **Drift startet (0.1 s)**: Ton `pluck` (-6 dB), Heck bricht sichtbar aus (`rotation.z` ±15°), `hud.toast("Drift!")` 0.5 s.
- **Drift endet**: `Fx3d.float_text` "+120 Drift" am Auto (1.5 s), Boost-Balken füllt sich animiert (0.3 s), Ton `powerup` (-10 dB).
- **Boost aktiviert**: `cam.shake(0.15)` (0.2 s), FOV 70→78 (0.15 s), gelbe Funken `Fx3d.burst` 20 Stück hinter Auto, Ton `powerup` (0 dB).
- **Öl-Fleck**: Braune Funken `Fx3d.burst` 15 Stück, Ton `drop` (-3 dB), Auto rutscht sichtbar (`rotation.z` wackelt ±10°), `hud.toast("Öl!")` 0.8 s.
- **Pickup (Reparatur)**: Grüner Ring `Fx3d.ring` Radius 3 m, Ton `confirm` (0 dB), Offroad-Faktor 1.0 für 5 s.
- **Runde**: Toast "Runde 2/3" (1.5 s), Ton `confirm` (0 dB), Minikarte blinkt 3× (0.5 s).
- **Sieg/Niederlage**: Großer Bildschirm, Statistik (Runden, Zeit, Platz, Drift-Punkte, Bestzeit-Vergleich ±0.1 s), Ton `confirm`/+3 dB / `lose`, Bestzeit gespeichert.

### Steigerung (Minute zu Minute)
| Minute | Etappe | Was neu / schwerer (messbar) |
|--------|--------|------------------------------|
| 0–1:30 | 1 Canyon | 90°-Kurven alle 8–12 s, Drift lernen, 3 Rivalen speed 0.75–0.90, 4 Boost-Tore |
| 1:30–3 | 2 Dünen | Kurvenradius +40 %, Speed +20 %, Sand offroad `factor` 0.45→0.35, 4 Rivalen speed 0.85–1.00, 6 Boost-Tore, 5 Öl-Flecken |
| 3–4:30 | 3 Oase | Tunnel (Sicht -60 %), Nebel `fog_density` 0.008, 4 Rivalen speed 0.95–1.05 (2 boosten), 5 Reparatur-Kits, 8 Boost-Tore |
| 4:30+ | Wiederholung | Upgrades wirken (Reifen L3: offroad 0.75), Ghost-Auto (Bestzeit ±1 s) als Rivale, Buggy/Schwerlaster freigeschaltet |

### Noch eine Runde
- **Highscore**: Bestzeit pro Etappe auf 0.1 s genau gespeichert, im Startmenü sichtbar (3 Zeilen).
- **Freischaltung**: Nach Etappe 1 Sieg → Buggy (Button aktiv), Etappe 2 → Schwerlaster, Etappe 3 → Turbo Level 1.
- **Knappes Scheitern**: Zeitlimit so knapp, dass 70 % der Niederlagen < 5 s Restzeit haben → sofort "Neu starten" (1 Tap).
- **Drift-Rekord**: Drift-Punkte pro Runde angezeigt, persönlicher Bestwert pro Etappe gespeichert (`Save.read("drift_best_<track>")`).

---

## Technische Checkliste (aus KIT.md Qualitaet)
- ≤ 1200 Drawcalls: MultiMesh für Deko (Kakteen, Felsen, Wracks), `queue_free` für temporäre Effekte.
- ≤ 900000 Dreiecke: FORMA-Modelle < 5000 Tris each, Kenney-Modelle low-poly.
- ≤ 3500 Knoten: Alle Deko als MultiMeshInstance3D, Rivalen 4 Stück, Effekte pooled.
- Bildmessung: `.loop/optik.md` Messwerte leer → keine Überbelichtung (`sun_energy` ≤ 1.6), keine einfarbigen Flächen, Modelle richtige Höhe (Auto 1.3–1.5 m, Kakteen 2.5 m, Tore 3 m).
- Buttons ≥ 56×56 px, Text ≥ 18 pt, nichts überdeckt Sicht.
- Deterministisch: `sim.gd` ohne Zufall (außer fester Seed für Deko), Bot gewinnt Test.