# Plan: Sternenposten

## Spielprinzip
Du baust einen wissenschaftlichen Außenposten auf einem fremden Planeten. Setze Module (Lebenserhaltung, Energie, Forschung, Verteidigung) auf ein Raster, verbinde sie mit Versorgungsleitungen, und halte Sauerstoff, Energie und Crew-Moral im Gleichgewicht. Umweltgefahren (Staubstürme, Sonnenausbrüche, einheimische Fauna) greifen die Anlage an. Ziel: Erreiche die Forschungsstufe 5, bevor die Zeit abläuft oder die Basis zusammenbricht.

Genre: Aufbau / Kolonie-Simulation. 3D, Querformat 1280x720, Maus+Tastatur+Touch. Orbit-Kamera wie in der Vorlage.

## Ablauf einer Partie
1. **Startbildschirm**: Titel, Bestzeit, Schwierigkeit (Einfach/Normal/Schwer), Knopf "Start", Knopf "Einstellungen".
2. **Tutorial-Hinweise** (erste 30 s, nur beim ersten Spiel oder per Einstellung): "Tippe ein Modul, dann ein freies Feld", "Leitungen verbinden Module automatisch", "Achte auf O₂ und Energie".
3. **Bauphase**: Spieler wählt Modul unten, tippt auf freies Rasterfeld. Kosten werden abgezogen. Leitung legt sich automatisch zu Nachbarmodulen.
4. **Simulation läuft kontinuierlich**: O₂ und Energie tickern pro Sekunde. Crew wächst bei genügend Lebenserhaltung. Forschung generiert Punkte. **Module zählen nur, wenn sie per Leitung mit dem Start-Habitat verbunden sind** (Ausnahme: Speicher puffert global).
5. **Ereignisse**: Alle 70–100 s triggert ein Hazard (Staubsturm → Solarpanele -50 %, Sonnenausbruch → Energie -30 %, Fauna → Modul-Schaden). Warnung 5 s vorher (Toast + Ton + pulsierender Rand).
6. **Meilensteine**: Bei Forschungs-Punkten 50/150/300/600/1000 → neue Module freigeschaltet (Toast + Sound + Leiste aktualisiert).
7. **Sieg**: Forschungsstufe 5 erreicht (1000 Punkte). Bildschirm: "Posten etabliert!", Statistik (Zeit, Module, max. Crew, überlebte Hazards, Seed), Knopf "Neu starten".
8. **Niederlage**: O₂ ≤ 0 oder Energie ≤ 0 oder Crew = 0 oder Zeit abgelaufen (600 s). Bildschirm: "Posten verloren", Grund, gleiche Statistik, Knopf "Neu starten".
9. **Neustart**: Knopf "Neu starten" auf Endbildschirmen und in Pause. Neuer zufälliger Seed (außer Bot-Test: fester Seed 42).

## Steuerung (ein Finger / Maus)
- **Modul wählen**: Unten Leiste tippen (Module scrollen per `<` `>` falls > 6).
- **Bauen**: Freies Feld tippen → Modul wird platziert (grüner Cursor = möglich, roter = blockiert/teuer). **Nur auf Felder, die an bestehende Leitungen angrenzen (außer erstes Habitat).**
- **Abriss**: "Abriss"-Knopf wählen, dann Modul tippen → 50 % Erstattung. Leitungen werden neu berechnet.
- **Kamera drehen**: Rechte Maustaste ziehen / ein Finger ziehen auf leerem Grund.
- **Zoom**: Mausrad / Zwei-Finger-Pinch.
- **Verschieben**: WASD / zwei Finger parallel verschieben.
- **Pause**: Esc / Knopf "II" oben rechts.
- **Menüs**: Nur Buttons (keine Tastenkürzel nötig). Alle Buttons ≥ 56×56 px.
- **Schwierigkeit**: Auf Startbildschirm wählbar (Einfach/Normal/Schwer) → justiert Hazard-Intervall, Ressourcen-Verbrauch, Startkapital.

## Gewinnen und Verlieren
- **Gewinnen**: Forschungs-Punkte ≥ 1000 (Stufe 5) → Status "won".
- **Verlieren**: O₂ ≤ 0 ODER Energie ≤ 0 ODER Crew = 0 ODER Zeit ≥ 600 s → Status "lost".
- **Kein Passiv-Sieg**: Ohne Eingriffe sinkt O₂/Energie, Crew stirbt → "lost".
- **Verbindungspflicht**: Module produzieren nur, wenn per Leitungsnetz mit dem Start-Habitat (0,0) verbunden. Getrennte Module → 0 Ertrag (Toast "Keine Verbindung!").

## Inhalte

### Module (Typen in `balance.json` → `types`)
| Key | Name | Kosten | Modell | O₂/s | Energie/s | Crew | Forschung/s | Besonderheit |
|-----|------|--------|--------|------|-----------|------|-------------|--------------|
| `habitat` | Habitat | 100 | `stadt/building-small-a` | +2 | -1 | +4 | 0 | Basis-Lebenserhaltung, Start bei (0,0) |
| `solar` | Solarpanele | 80 | `stadt/building-small-b` | 0 | +6 | 0 | 0 | Bei Staubsturm -50 % |
| `wind` | Windrad | 130 | `custom/wind_turbine` | 0 | +4 | 0 | 0 | Wetter-unabhängig |
| `greenhouse` | Gewächshaus | 150 | `stadt/building-small-c` | +2 | -2 | +2 | 0 | Braucht Habitat in Nähe (Dist ≤ 2) |
| `lab` | Forschungslabor | 220 | `custom/lab_module` | 0 | -4 | -1 | +1.5 | Braucht Crew, Verbindungspflicht |
| `relay` | Kommunikationsrelais | 180 | `custom/relay_tower` | 0 | -3 | 0 | +0.8 | Erhöht Forschungs-Radius, Verbindungspflicht |
| `turret` | Abwehrgeschütz | 250 | `custom/turret` | 0 | -5 | 0 | 0 | Schützt Radius 3 vor Fauna, Verbindungspflicht |
| `storage` | Speicher | 110 | `stadt/building-garage` | Puffer +50 | Puffer +100 | 0 | 0 | Puffert Spitzen global |
| `geothermal` | Geothermie | 350 | `custom/geothermal` | 0 | +10 | 0 | 0 | Teuer, stabil, Verbindungspflicht |
| `hydroponics` | Hydroponik | 200 | `custom/hydroponics` | +3 | -4 | +3 | 0 | Stufe 3, braucht Habitat in Nähe |

**Freischaltung**: Start: habitat, solar, wind, greenhouse, storage. Stufe 1 (50 FP): Hinweis auf Labor. Stufe 2 (150 FP): lab, relay. Stufe 3 (300 FP): turret, hydroponics. Stufe 4 (600 FP): geothermal.

### Raster & Basiswerte (`balance.json`)
- `grid`: 10 (kleiner = enger, schneller)
- `cell`: 2.5 m
- `money` (Startkapital): 300 (Normal), 400 (Einfach), 200 (Schwer)
- `time_limit`: 600 s
- `o2_start`: 100
- `energy_start`: 100
- `crew_start`: 4
- `research_goal`: 1000
- `hazard_interval`: [70, 100] (Sekunden, zufällig pro Partie per Seed; Einfach: [90,130], Schwer: [50,80])
- `hazard_types`: `["dust", "flare", "fauna"]` mit Gewichten [5,3,2]
- `refund`: 0.5
- `difficulty`: "normal" (Einfach/Normal/Schwer) → justiert Startkapital, Hazard-Intervall, O₂/Energie-Verbrauch pro Crew
- `o2_per_crew`: 0.5/s (Normal), 0.3/s (Einfach), 0.8/s (Schwer)
- `energy_per_crew`: 0.2/s (Normal), 0.1/s (Einfach), 0.4/s (Schwer)

### Hazards (Umweltgefahren)
1. **Staubsturm** (50 %): Alle `solar` Module produzieren 50 % weniger Energie für 20 s. Warnung: "Staubsturm naht!".
2. **Sonnenausbruch** (30 %): Alle **verbundenen** Module -30 % Energie für 15 s. Warnung: "Sonnenaktivität erkannt!".
3. **Fauna-Angriff** (20 %): Zufälliges **verbundenes** Modul im Radius 4 vom Zentrum nimmt 30 Schaden (wenn `turret` in Radius 3 → kein Schaden, Event "defended"). Warnung: "Bewegung am Perimeter!".
- **Schwierigkeit**: Einfach → Hazard-Intervall [90,130], Schaden ×0.7. Schwer → Intervall [50,80], Schaden ×1.3, Solar-Sturm -70%.

### Upgrades / Forschung (Meilensteine)
- 50 FP: Toast "Forschungsstufe 1", Hinweis auf Labor.
- 150 FP: Stufe 2 → `lab`, `relay` freigeschaltet (Leiste aktualisiert).
- 300 FP: Stufe 3 → `turret`, `hydroponics`.
- 600 FP: Stufe 4 → `geothermal`.
- 1000 FP: Stufe 5 → **Sieg**.

### Eigene Modelle (FORMA → `data/models/*.forma`)
1. `wind_turbine.forma` – Mast + 3 Rotorblätter, `mat` weiß/hellgrau, `segs=8`, Höhe ~6 m.
2. `lab_module.forma` – Zylinder + Kuppel + Antenne, `mat` blau/weiß, Emissive für Kuppel.
3. `relay_tower.forma` – Hoher Mast + Schüssel + Streben, `mat` grau/orange, Höhe ~8 m.
4. `turret.forma` – Sockel + Drehturm + zwei Rohre, `mat` dunkelgrün, Höhe ~3 m.
5. `geothermal.forma` – Bohrkopf + Rohre + Dampfventil, `mat` rot/orange, Emissive Dampf.
6. `hydroponics.forma` – Regale + Rohre + LED-Leisten, `mat` grün/weiß, Emissive cyan.

### Levels / Steigerung (drei Etappen)
| Etappe | Dauer | Neue Inhalte | Schwierigkeit |
|--------|-------|--------------|---------------|
| 1. Ankunft | 0–150 s | Basis-Module, erste Hazards lernen, Verbindungspflicht verstehen | Niedrig: O₂/Energie puffernd, Hazards seltener (Einfach/Normal) |
| 2. Expansion | 150–350 s | Lab/Relay freigeschaltet (150 FP), Fauna-Hazards, Crew-Management | Mittel: Forschung nötig, Energie knapp, Turrets lohnen sich |
| 3. Etablierung | 350–600 s | Hydroponik (300 FP), Geothermie (600 FP), kombinierte Hazards, Speichermanagement | Hoch: O₂/Energie schwanken stark, Turrets Pflicht, Optimierung entscheidet |

## Was den Reiz ausmacht
- **Klares Ziel**: Forschungsstufe 5, sichtbar als Balken oben.
- **Echte Entscheidungen alle 10–20 s**: Solar (billig, wetteranfällig) vs. Wind (teurer, stabil) vs. Geothermie (spät, stark). Habitat vs. Greenhouse vs. Hydroponics für O₂. Turret bauen oder Risiko eingehen?
- **Sichtbare/audible Rückmeldung**: Jeder Bau → Ring-Effekt + Ton. Hazard-Warnung → Toast + Pulsierender Rand. Forschungsschritt → Powerup-Ton + Toast. Modul-Schaden → Rotes Blitzen + "break"-Ton.
- **Steigerung**: Erst nur Bauen, dann Hazards managen, dann Optimierung unter Druck. Neue Module ändern Strategie (Lab = Forschung, aber kostet Crew/Energie).
- **Wiederspielwert**: Bestzeit speichern, knappe Siege (O₂ bei 3 kurz vor Ende), verschiedene Builds (Solar-only vs. Wind+Geo), zufällige Hazard-Reihenfolge pro Seed.

## Grafikstil
- **Welt**: `World.build(self, "wueste")` → rötlicher Boden, klare Sonne, harte Schatten. Boden-Textur: `stadt/pavement` getönt rötlich (`Color(0.7, 0.4, 0.3)`).
- **Module**: Kenney `stadt` Gebäude getönt (Habitat weiß/blau, Solar cyan, Wind weiß, Storage grau). Eigene FORMA-Modelle in passenden Farben.
- **Leitungen**: Dünne Zylinder (`Models.make_sized`) zwischen Modulzentren, Farbe `#66aaff` (Energie) / `#44ff88` (O₂), nur bei `sim.version` Änderung neu gebaut.
- **Hazards**: Staubsturm → `Fx3d.burst` braun/orange am Boden, `fog_density` temporär +0.01. Sonnenausbruch → `World` Sonnenenergie kurz *1.5, Bildschirm-Glanz. Fauna → roter Ring um Zielzelle + `Fx3d.tracer` von Rand.
- **Kamera**: `ChaseCam` Orbit, Start-Distanz 25, Pitch 0.9. Kein Wackeln außer bei Fauna-Treffer (`cam.shake(0.08)`).

## Sound (Baukasten `Sfx`)
- Bauen: `city_placement-a` (Module), `city_placement-b` (Leitungen/Verbindungen).
- Abriss: `city_removal-a`.
- Fehler: `error`.
- Hazard-Warnung: `powerup` (höher), `confirm` (tiefer).
- Hazard-Eintritt: `enemy_attack` (Fauna), `blaster` (Staub/Flare).
- Forschungsschritt: `powerup`.
- Sieg: `confirm`.
- Niederlage: `lose`.
- Kamera drehen: `city_rotate` (leise).
- UI-Klicks: `click`.

## Bildschirme (alle per `Ui` aus Baukasten)
1. **Start**: `Ui.info_screen` mit Titel "Sternenposten", 3 Zeilen Erklärung, Bestzeit (aus `Save.read("best_time")`), Knopf "Start".
2. **Pause**: `Ui.screen` "Pause", Buttons "Weiter" (grün), "Neu starten" (gelb), "Einstellungen" (grau, öffnet Baukasten-Einstellungen).
3. **Sieg**: `Ui.screen` "Posten etabliert!", Statistik: Zeit, Module, max. Crew, überlebte Hazards, Forschungs-Punkte. Knopf "Neu starten".
4. **Niederlage**: `Ui.screen` "Posten verloren", Grund (O₂/Energie/Crew/Zeit), gleiche Statistik. Knopf "Neu starten".
5. **Hinweise**: `Hud.add_hint` zeigt kontextuelle Tipps (erste 30 s: "Wähle Modul, tippe Feld", "Verbinde Module für O₂/Energie", "Achte auf Warnungen").

## Aufbau der Skripte

### `scripts/sim.gd` (Regeln, deterministisch, keine Nodes)
- **Zustand**: `grid[x][z]` (Modul-Key oder ""), `money`, `o2`, `energy`, `crew`, `research`, `time`, `status`, `version`, `events[]`, `hazard_timer`, `hazard_seed`, `difficulty`, `unlocked_modules` (Set), `module_defs` (aus cfg), `connections` (Leitungen: Set von `(x1,z1,x2,z2)`), `connected_cells` (Set von Zellen mit Pfad zu Start-Habitat (0,0)).
- **Aktionen**: `place(c, type)`, `remove(c)` → bool, Events `build`/`remove`/`deny`/`milestone`/`hazard_warn`/`hazard_start`/`hazard_end`/`defended`/`damage`/`no_connection`.
- **step(delta)**: Zeit + Geld, O₂/Energie/Crew/Forschung ticken pro Sekunde. `_recompute()`: 1) BFS von (0,0) über `connections` → `connected_cells`. 2) Summiere Erträge **nur** von Modulen in `connected_cells` (Ausnahme: `storage` puffert global). 3) Ziehe Crew-Verbrauch (O₂/Energie pro Crew nach Schwierigkeit). 4) Hazard-Timer runterzählen, bei 0 → zufälliges Hazard aus `hazard_types` gewichtet (per `RandomNumberGenerator` mit `hazard_seed`), Warn-Event 5 s vor Start, dann Start-Event. 5) Prüfe Meilensteine [50,150,300,600,1000] → `milestone` Event mit `tier` + `new_modules`.
- **Gewinn**: `research >= research_goal` → "won".
- **Verlust**: `o2 <= 0` or `energy <= 0` or `crew <= 0` or `time >= time_limit` → "lost", `loss_reason` gesetzt.
- **Deterministisch**: `RandomNumberGenerator` mit `hazard_seed` (Bot: fester Seed 42 aus cfg, Spieler: zufälliger Seed pro Partie).
- **Schwierigkeit**: Einfach/Normal/Schwer → justiert `hazard_interval`, `o2_per_crew`, `energy_per_crew`, `money_start`, Hazard-Schaden-Multiplikator.

### `scripts/bot.gd` (Test-Spieler, gewinnt in 180–240 s)
- **Strategie**: Bauplan als Array `[Vector2i, type]`. Verbindet von (0,0) ausgehend: Habitat (0,0) → Solar (1,0) → Solar (2,0) → Wind (3,0) → Habitat (0,1) → Solar (1,1) → Greenhouse (2,1) → Storage (3,1) → Wind (0,2) → Lab (1,2, ab 150 FP) → Relay (2,2, ab 150 FP) → Turret (3,2, ab 300 FP) → Hydroponics (0,3, ab 300 FP) → Geothermal (1,3, ab 600 FP). Baut nur auf verbundenen/bezahlbaren Zellen.
- `act(sim)`: Iteriert Plan, baut erstes freies/bezahlbares/verbundenes. Kein Zustand zwischen Aufrufen.
- **Ziel**: Sieg in 180–240 s (Normal, Seed 42).

### `scripts/main.gd` (Darstellung, Eingabe, Events)
- **_ready**: Config laden, `Sim.new(cfg_with_difficulty)`, `World.build("wueste", {"fog_density": 0.002})`, Boden `stadt/pavement` rötlich (`Color(0.7, 0.4, 0.3)`), `ChaseCam` Orbit Distanz 25 Pitch 0.9, Cursor, `Hud` (Balken: O₂, Energie, Forschung; Texte: Geld, Crew, Zeit, Nächstes Hazard), Toolbar (Module + Abriss + `<` `>` Scroll), Pause-Button oben rechts, **Startbildschirm anzeigen**.
- **_world(c)**: Raster → Welt-Koordinaten.
- **_rebuild_city()**: Bei `version` Änderung → `_city` Kinder frei, Module + Leitungen neu bauen. Module: `Models.make(model, 0, cell)` + `Models.tint` (grün wenn verbunden, grau wenn getrennt). Leitungen: `Models.make_sized("custom/pipe", Vector3(cell, 0.1, dist))` gedreht zwischen verbundenen Zentren, Farbe `#66aaff` (Energie) / `#44ff88` (O₂). Relay-Ring (cyan, Radius 4) bei Freischaltung einmalig.
- **_cell_under(pos)**: Strahl von Kamera auf y=0 Ebene.
- **_unhandled_input**: Linksklick → `_act_on(cell)` (prüft Verbindung zu existierendem Netz), Rechtsziehen → Orbit, Rad → Zoom, WASD → Pan, Esc → Pause.
- **_play_events()**: Events abspielen → `Fx3d` + `Sfx` + `Hud.toast`. Hazard-Warn: Bildschirmrand 3× pulsieren rot, Ton `powerup` (hoch). Hazard-Start: dust → `Fx3d.burst` braun + `fog_density`+0.01, Solar-Module grau getönt; flare → `World.sun_energy` 2.0 kurz, Bildschirm-Glanz; fauna → `Fx3d.tracer` von Kartenrand, `cam.shake(0.1)` bei Treffer. `hazard_end` → Werte/Farben zurücksetzen. Forschung: `Fx3d.ring` cyan + `powerup`, `Fx3d.float_text` "+X Forschung/s" über Labor. Modul-Schaden: `Models.flash` rot + `Fx3d.burst` grau + `break`. Sieg: `Fx3d.explosion` Gold + Konfetti + `confirm`. Niederlage: `Fx3d.explosion` Rot + Kamera zoom + `lose`.
- **_update_hud()**: Balken O₂/Max, Energie/Max, Forschung/Goal (Max=200 für O₂/Energie). Texte: Geld + Einkommen/s, Crew, Zeit, Nächstes Hazard (Countdown), **Verbindungsstatus** (Toasts bei "Keine Verbindung!").
- **_show_start()**: `Ui.info_screen` "Sternenposten", 4 Zeilen Erklärung, Bestzeit, **Schwierigkeit-Auswahl (3 Buttons)**, Knopf "Start", Knopf "Einstellungen".
- **_pause()**: `Ui.screen` "Pause", Buttons "Weiter" (grün), "Neu starten" (gelb), "Einstellungen" (grau → Baukasten-Einstellungen). Sim pausiert.
- **_show_end(status)**: `Ui.screen` mit Statistik (Zeit, Module, max. Crew, überlebte Hazards, Forschung, Seed), Button "Neu starten". Bestzeit speichern bei Sieg.

## Daten-Datei `data/balance.json`
```json
{
  "grid": 10,
  "cell": 2.5,
  "money": 300,
  "time_limit": 600,
  "o2_start": 100,
  "energy_start": 100,
  "crew_start": 4,
  "research_goal": 1000,
  "refund": 0.5,
  "hazard_seed": 42,
  "hazard_interval_min": 70,
  "hazard_interval_max": 100,
  "hazard_types": ["dust", "flare", "fauna"],
  "hazard_weights": [5, 3, 2],
  "difficulty": "normal",
  "o2_per_crew": 0.5,
  "energy_per_crew": 0.2,
  "o2_max": 200,
  "energy_max": 200,
  "order": ["habitat", "solar", "wind", "greenhouse", "storage", "lab", "relay", "turret", "hydroponics", "geothermal", "abriss"],
  "types": {
    "habitat": {"name": "Habitat", "cost": 100, "model": "stadt/building-small-a", "o2": 2, "energy": -1, "crew": 4, "research": 0, "color": "#88ccff"},
    "solar": {"name": "Solarpanele", "cost": 80, "model": "stadt/building-small-b", "o2": 0, "energy": 6, "crew": 0, "research": 0, "color": "#44ff88", "weather_affected": true},
    "wind": {"name": "Windrad", "cost": 130, "model": "custom/wind_turbine", "o2": 0, "energy": 4, "crew": 0, "research": 0, "color": "#aaaaff"},
    "greenhouse": {"name": "Gewächshaus", "cost": 150, "model": "stadt/building-small-c", "o2": 2, "energy": -2, "crew": 2, "research": 0, "color": "#44ff44", "needs_habitat_near": true},
    "storage": {"name": "Speicher", "cost": 110, "model": "stadt/building-garage", "o2": 0, "energy": 0, "crew": 0, "research": 0, "o2_buffer": 50, "energy_buffer": 100, "color": "#aaaa88"},
    "lab": {"name": "Labor", "cost": 220, "model": "custom/lab_module", "o2": 0, "energy": -4, "crew": -1, "research": 1.5, "color": "#ff88ff", "unlock_at": 150},
    "relay": {"name": "Relais", "cost": 180, "model": "custom/relay_tower", "o2": 0, "energy": -3, "crew": 0, "research": 0.8, "color": "#ffaa44", "unlock_at": 150},
    "turret": {"name": "Geschütz", "cost": 250, "model": "custom/turret", "o2": 0, "energy": -5, "crew": 0, "research": 0, "color": "#44aa44", "unlock_at": 300, "defense_radius": 3},
    "hydroponics": {"name": "Hydroponik", "cost": 200, "model": "custom/hydroponics", "o2": 3, "energy": -4, "crew": 3, "research": 0, "color": "#00ffaa", "unlock_at": 300},
    "geothermal": {"name": "Geothermie", "cost": 350, "model": "custom/geothermal", "o2": 0, "energy": 10, "crew": 0, "research": 0, "color": "#ff4400", "unlock_at": 600}
  }
}
```

## Qualitäts-Checkliste (aus KIT.md)
- **Startmenü, Einstellungen, Pause, Sieg/Verlust-Bildschirm**: Per `Ui` gebaut. **Startmenü hat Schwierigkeitswahl (Einfach/Normal/Schwer)**.
- **Klare Bedienung Handy+Desktop**: Buttons 56×56, Touch-Scroll `<` `>`, Hinweise erste 30 s (abschaltbar).
- **Ausgewogene Schwierigkeit**: Bot gewinnt in 180–240 s (Normal, Seed 42), Spieler braucht ~300–400 s. Drei Schwierigkeitsgrade justieren Hazard-Intervall, Startkapital, Crew-Verbrauch.
- **Steigerung**: 3 Etappen, neue Module alle ~150 FP. Verbindungspflicht als Kernmechanik.
- **Sound + Effekte**: Jede Aktion hat Ton + `Fx3d` + `Hud.toast`. Lautstärken normiert.
- **Eigene Modelle**: 6 FORMA-Dateien (`data/models/*.forma`), alle < 5000 Dreiecke.
- **Lesbarkeit**: HUD-Balken kontrastreich (Rand 2px schwarz, Schrift ≥22), Toasts 2.5s oben Mitte, Modul-Tooltip (Hover/langer Druck): Name, Kosten, Erträge.
- **Last**: < 1200 Drawcalls (Module + Leitungen als MultiMesh bei >5 Instanzen), < 900k Tris, < 3500 Nodes. Tote Hazards/Events bereinigt, `events` Liste max 100.
- **Bildmessung**: Keine Überbelichtung (>20% fast weiß), Boden rötlich (nicht weiß), Modelle Höhe ≤6m, kein rosa Würfel (alle FORMA getestet), Kamera sieht alles (Orbit, Distanz 25).

---

## Spielspass

### Die ersten 30 Sekunden: Was sieht, tut und erreicht der Spieler? Verstehen ohne Anleitung?
- **0–5 s**: Startbildschirm "Sternenposten", Bestzeit sichtbar, **Schwierigkeit wählen (Normal voreingestellt)**, Knopf "Start". Spieler tippt Start.
- **5–10 s**: Welt lädt (roter Wüstenplanet, Kamera schwebt über 10×10 Raster). Unten Leiste: 5 Module + Abriss. HUD zeigt O₂ 100, Energie 100, Crew 4, Forschung 0/1000, Geld 300. Hinweis-Toast: "Wähle ein Modul, dann tippe ein freies Feld".
- **10–20 s**: Spieler tippt "Habitat" (blau), dann Feld (0,0) → grünes Cursor-Viereck, Bauen → Ring-Effekt, Ton `city_placement-a`, O₂ steigt +2/s, Crew +4. Toast: "Habitat gebaut. O₂ +2/s". **Start-Habitat bei (0,0) gesetzt**.
- **20–30 s**: Spieler tippt "Solarpanele" (grün), Feld (1,0) → Bauen, Energie +6/s. Leitung erscheint automatisch zwischen (0,0) und (1,0). Hinweis: "Module verbinden sich automatisch. **Nur verbundene Module produzieren!** Achte auf O₂ und Energie".
- **Ergebnis**: Spieler hat funktionierende Basis (O₂ +2/s, Energie +6/s), versteht Bauen, Leitungen, Verbindungspflicht, Ressourcen. **Ziel sichtbar: Forschungsbalken 0/1000**. Kein Text-Tutorial nötig.

### Entscheidungen: Welche echte Wahl trifft der Spieler alle paar Sekunden, mit welchem Risiko?
- **Modul-Wahl (alle 10–20 s)**: Solar (80, +6 E/s, wetteranfällig -50% bei Staub) vs. Wind (130, +4 E/s, stabil) vs. sparen für Geothermie (350, +10 E/s). Falsche Wahl → Energie-Crash bei Staubsturm (alle 70–100 s).
- **O₂-Strategie**: Habitat (100, +2 O₂/s, +4 Crew) vs. Greenhouse (150, +2 O₂/s, +2 Crew, braucht Habitat Dist≤2) vs. Hydroponics (Stufe 3, 200, +3 O₂/s, +3 Crew). Risiko: Jede Crew verbraucht 0.5 O₂/s + 0.2 E/s (Normal) → zu viel Crew ohne O₂ = Ersticken in <30 s.
- **Forschung vs. Überleben**: Lab (220, -4 E/s, -1 Crew, +1.5 FP/s) früh bauen → Sieg in ~300 s, aber Energie/Crew-Loch. Zu spät → Zeit abläuft bei 600 s.
- **Verteidigung**: Turret (250, -5 E/s) bauen oder Fauna-Schaden riskieren (30 Schaden × Schwierigkeit = Modul-Verlust + 125 Reparatur). Entscheidung alle 70–100 s bei Fauna-Warnung (20% der Hazards).
- **Speicher**: Storage (110, Puffer +50 O₂ / +100 E) früh kaufen → federt Hazard-Spitzen ab, aber kein direkter Ertrag. Ohne Puffer → 20s Staubsturm = Energie-Crash.
- **Verbindung**: Jedes Modul muss ans Netz (BFS von 0,0) → Platzierung strategisch. Getrenntes Modul = 0 Ertrag (Toast "Keine Verbindung!").

### Rückmeldung: Was passiert sichtbar und hörbar bei jeder wichtigen Aktion?
| Aktion | Visuell | Hörbar | HUD |
|--------|---------|--------|-----|
| Bauen (verbunden) | `Fx3d.ring` weiß + `Fx3d.burst` gold, Leitung erscheint | `city_placement-a` / `city_placement-b` | Toast "X gebaut. O₂ +Y/s / Energie +Z/s" |
| Bauen (keine Verbindung) | Cursor rot, Modul grau, kurzes Ruckeln | `error` | Toast "Keine Verbindung zum Netz!" |
| Abriss | `Fx3d.burst` grau, Modul verschwindet, Leitungen neu | `city_removal-a` | Geld zurück (50 %) |
| Fehler (kein Geld/belegt) | Cursor rot, kurzes Ruckeln | `error` | Toast "Geht nicht" |
| Hazard-Warnung (5 s vor) | Bildschirmrand 3× pulsiert rot, Icon oben | `powerup` (hoch) | Toast "Staubsturm naht!" / "Sonnenaktivität!" / "Bewegung am Perimeter!" |
| Hazard-Start (Staub) | `Fx3d.burst` braun am Boden, Nebel +0.01, Solar-Module grau | `blaster` (dumpf) | Solar-Module gräulich getönt |
| Hazard-Start (Flare) | Sonnen-Glanz *2.0 kurz, Bildschirm-Glanz, verbundene Module rot blinken | `blaster` (hell) | Alle verbundenen Module leicht rot blinken |
| Hazard-Start (Fauna) | Roter Ring um Zielzelle, `Fx3d.tracer` von Kartenrand | `enemy_attack` | Toast "Fauna-Angriff!" |
| Turret abwehrt | Grüner Ring um Turret, `Fx3d.ring` cyan | `confirm` | Toast "Abgewehrt!" |
| Modul-Schaden | Modul rot aufblitzen (`Models.flash`), Rauch `Fx3d.burst` grau | `break` | Toast "Modul beschädigt!" |
| Forschungs-Meilenstein | `Fx3d.ring` cyan groß um Labor, Partikel aufsteigen, `Fx3d.float_text` "+X Forschung/s" | `powerup` | Toast "Forschungsstufe X! Neues Modul: Y" |
| Sieg | `Fx3d.explosion` Gold + Konfetti am Zentrum, Kamera leicht zoom | `confirm` | Endbildschirm mit Statistik + Seed |
| Niederlage | `Fx3d.explosion` Rot, Kamera shake 0.15 + zoom | `lose` | Endbildschirm mit Grund + Statistik + Seed |

### Steigerung: Wie wird es von Minute zu Minute schwerer und abwechslungsreicher?
| Minute | Phase | Neue Mechanik / Herausforderung |
|--------|-------|--------------------------------|
| 0–2.5 | Ankunft | Basis-Bauen, Verbindungspflicht, erste 2–3 Hazards (nur Staub/Flare), O₂/Energie positiv (+2 bis +5/s Netto) |
| 2.5–6 | Expansion | Fauna-Hazards starten (20% Chance), Turret relevant, Lab/Relay freigeschaltet (150 FP) → Forschung +1.5 bis +2.3 FP/s, Lab kostet -4 E/s / -1 Crew |
| 6–10 | Etablierung | Hydroponics (300 FP, +3 O₂/s), Geothermie (600 FP, +10 E/s). Kombinierte Hazards (Staub+Fauna gleichzeitig alle ~50 s). Speicher kritisch. Netz-Erweiterung. |
| 10–12 | Finale | Forschung 1000 → Sieg. Oder Kollaps durch falsche Prioritäten. Zeitdruck 600 s Hard-Limit. |

### Noch eine Runde: Warum startet man sofort neu?
- **Bestzeit jagen**: "Ich habe 4:12 (252 s) gebraucht, schaffe ich <240 s?" → `Save.read("best_time")` auf Start/Endbildschirm. Bot schafft 180–240 s (Normal, Seed 42).
- **Knappes Scheitern**: "O₂ bei 3, nur 10 s vor Sieg!" → "Nächstes Mal Hydroponics bei 250 FP statt 350 FP".
- **Verschiedene Builds**: Solar-only (schnell, riskant, ~200 s bei Glück) vs. Wind+Geo (stabil, ~350 s) vs. Turbo-Lab (früh Lab bei 50 FP, enges Überleben ~280 s).
- **Zufällige Hazard-Reihenfolge**: Gleicher Seed = identische Partie. Neuer Seed = neue Hazard-Folge (70–100 s Intervall, Gewichte 5/3/2). **Seed auf Endbildschirm**. Bot: fester Seed 42.
- **Freischaltungen sichtbar**: 4 Stufen (50/150/300/600 FP) → "Was kommt bei 600 FP?" Neugier treibt an.
- **Schwierigkeit meistern**: Normal (~300–400 s) geschafft → Schwer (200 Startkapital, Hazard 50–80 s, Crew-Verbrauch ×1.6) versuchen.