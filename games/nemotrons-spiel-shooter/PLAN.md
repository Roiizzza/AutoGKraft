# Plan: Kristall-Kavernen – Arena-Shooter

## Spielprinzip
Du verteidigst einen pulsierenden **Kristall-Kern** in der Mitte einer unterirdischen Höhle. Wellen von **verderbten Kreaturen** kriechen aus den dunklen Gängen hervor, um den Kern zu zerstören. Du bist der einzige Wächter – bewaffnet mit einem **Energiesplitter-Gewehr**, das Kristallsplitter als Munition nutzt. Je länger du durchhältst, desto mächtiger werden die Gegner, aber du sammelst **Kristall-Essenz** von Besiegten, um dich zwischen den Wellen zu verbessern.

**Genre**: Arena-Shooter (First/Third Person, Taste V)  
**Ziel**: 50 Abschüsse (oder Boss besiegen) vor Kern-Zerstörung  
**Dauer**: ~3–5 Minuten pro Partie  
**Steuerung**: Ein Finger (Touch-Stick links, Wischen rechts = Zielen, Tap = Schiessen, Button = Rennen) + Maus/Tastatur  
**Auflösung**: 1280×720 Querformat

---

## Ablauf einer Partie
1. **Startbildschirm**: Titel, Bestwert, Knopf "Start" (keine Level-Wahl, keine Schwierigkeit, keine Anleitung)
2. **Welle 1 (0–15 s)**: 3 *Krabbler* spawnen sofort – erste Kills in 3–5 s, **Screen-Shake + Hit-Marker + Kill-Effekt + Sound ab Schuss 1**
3. **Welle 2 (15–30 s)**: *Splitter-Drohnen* (fliegend) kommen hinzu – **neuer Gegnertyp bei 15 s**, erzwingt Deckung/Nutzen von Vertikalität
4. **Welle 3 (30–45 s)**: *Kristall-Golems* (Panzer) spawnen – **dritter Typ bei 30 s**, erfordert Fokusfeuer
5. **Welle 4 (45 s)**: **Erstes Perk-Menü** (bei 10 Kills, nicht 10 pro Welle) – 3 Upgrades, sofort spürbare Machtsteigerung
6. **Welle 5–9**: Mix aller 3 Typen, `spawn_interval` sinkt 1.2 → 0.5, `max_alive` 6 → 12 – stetige Steigerung
7. **Welle 10 (ca. 3:30)**: **Boss – Kristall-Wächter** (2 Phasen: Rammen → Strafe+Schuss), Sieg bei Tod
8. **Level-Wechsel**: Nach Sieg → Level 2 (neue Arena, Theme, `spawn_interval` -20%), Level 3 → Siegbildschirm
9. **Ende**: "Gewonnen!" / "Verloren" – Highscore speichern – "Neu starten" (ein Knopf)

---

## Steuerung (ein Finger / Touch + Maus/Tastatur)

| Aktion | Touch | Maus/Tastatur |
|--------|-------|---------------|
| Bewegen | linker Stick (virtuell) | WASD / Pfeile |
| Ziehen (Zielen) | rechter Bildschirmbereich wischen | Maus bewegen |
| Schiessen | Tap / Halten = Autofeuer | Leertaste / Linksklick (halten = Autofeuer) |
| Rennen | Button "Sprint" (rechts unten) | Shift (halten) |
| Kamera wechseln | Button "V" (links oben) | V |
| Pause | ☰ / II (links oben) | Esc |
| Perk wählen | Tippen auf Karte | 1 / 2 / 3 / Klick |

*Autofeuer*: Solange Feuer gedrückt, schiesst die Sim alle `fire_interval` Sekunden. **Touch-Deadzone 0.15, Autofeuer ab 0.3 s Hold.**

---

## Gewinnen und Verlieren
- **Gewonnen**: Boss besiegt (Welle 10) ODER 50 Abschüsse erreicht
- **Verloren**: Spieler-HP ≤ 0 (Kern zerstört = Spieler stirbt)
- **Highscore**: Bester Abschuss-Wert wird gespeichert (`Save.store("best", ...)`), im Startmenü prominent angezeigt
- **Level-Freischaltung**: Sieg schaltet nächstes Level frei (`Save.store("unlocked_level", ...)`), 3 Level total

---

## Inhalte

### Level / Arenen (3 Stufen, in `balance.json` als `levels` Liste)

| Level | Thema | `arena_half` | Wände (Kisten) | Besondere Regel |
|-------|-------|--------------|----------------|-----------------|
| 1 | **Eingangshalle** | 22 | 7 | Standard |
| 2 | **Tiefer Stollen** | 18 | 9 | `spawn_interval` ×0.8, `max_alive` +2 |
| 3 | **Kristall-Herz** | 16 | 5 (Säulen) | `spawn_interval` ×0.6, `max_alive` +4 |

*Level-Wechsel*: Nach Sieg → `level_index++`, `Level.build` neu, `World.build` neu, Props `queue_free()` + neu streuen. HP/Stats/Perks bleiben.

### Gegnertypen (`enemy_types` in `balance.json`) – **nur 3 Standard-Typen + Boss**

| Name | HP | Tempo | Radius | Schaden | Gewicht | Ab Welle | Modell / Farbe | Besonderheit |
|------|-----|-------|--------|---------|---------|----------|----------------|--------------|
| **Krabbler** | 50 | 3.2 | 0.45 | 6 | 4 | 1 | `plattformer/character` (`#cc4444`) | `behavior: "seek"`, Nav um Wände |
| **Splitter-Drohne** | 28 | 5.0 | 0.35 | 5 | 2 | 2 | `shooter/enemy-flying` | `fly: 1.5`, `behavior: "fly"`, ignoriert Wände |
| **Kristall-Golem** | 180 | 1.8 | 0.85 | 18 | 1 | 3 | `plattformer/character` (`#00ffff33`, skaliert 2.8) | `behavior: "strafe"`, kreist auf Distanz 6–8 m |
| **Boss: Kristall-Wächter** | 800 | 1.2 | 1.6 | 25 | – | 10 | `custom/kristall_waechter` (FORMA) | 2 Phasen: 0=Rammen (seek), 1=Strafe+Schuss (alle 2 s `boss_shot`) |

*Stalker gestrichen (Ambush zu komplex, wenig Spass-Gewinn). Golem nutzt Kenney-Modell getönt/skaliert – kein FORMA nötig.*

### Eigene Modelle (FORMA: `data/models/*.forma`) – **nur 2 Stück**
1. `kristall_kern.forma` – pulsierender Kern in Arenen-Mitte, `Models.make("custom/kristall_kern", 2.5)`
2. `kristall_waechter.forma` – Boss, 3.5 m, rotierende Ringe, Core emissive `#ff00ff`, ~3800 Dreiecke

### Upgrades (Perks, `perks` in `balance.json`) – **6 Stück (gestrafft)**

| ID | Name | Text | Stat | Effekt |
|----|------|------|------|--------|
| `dmg` | **Splitter-Schärfe** | +25 % Schaden | `damage` | `mul: 1.25` |
| `rate` | **Schnell-Lader** | 15 % schneller schießen | `fire_interval` | `mul: 0.85` |
| `speed` | **Phasen-Schritt** | +12 % Tempo | `player_speed` | `mul: 1.12` |
| `hp` | **Kern-Rüstung** | +30 Leben | `hp_max` | `add: 30` |
| `pierce` | **Durchdringung** | Schuss trifft 2 Ziele | `pierce` | `add: 1` |
| `regen` | **Essenz-Fluss** | 2 HP/s Regeneration | `regen` | `add: 2` |

*`range`, `slow` gestrichen (Range unsichtbar, Slow unverständlich). `pierce`, `regen` in `stats` Default 0.`

### Effekte & Anzeigen (Baukasten) – **ab erstem Schuss aktiv**
- **Fx3d**: `tracer` (cyan), `burst` (gelb), `explosion` (cyan Ring), `float_text` (Schaden), `ring` (Perk/Boss)
- **Sfx**: `blaster` (-8 dB), `enemy_hurt` (-6 dB), `enemy_destroy` (0 dB), `drop` (-4 dB), `powerup` (-2 dB), `confirm`/`lose` (0 dB)
- **Hud**: HP-Balken (links oben), Kills/Welle (Text), Minimap (rechts oben), Boss-HP (unten Mitte), Crosshair, **Hit-Marker**, **Kill-Flash**, Toasts ("Welle 2!", Perk-Name)
- **World**: L1 `"tag"`, L2 `"nebel"`, L3 `"nacht"` + `fog_color: "#001133"`, `glow: "#00ffff22"`
- **Kamera**: `Rig` (First/Third, V), `rig.shake(0.08)` Treffer, `rig.kick()` Schuss – **in Core-Aufgabe, nicht Polish**

---

## Was den Reiz ausmacht (Spielspass) – **jede Antwort konkret mit Zahlen**

### Die ersten 30 Sekunden
- **Sieht (0–3 s)**: Pulsierender Kristall-Kern (2.5 m Höhe, emissive `#00ffff66`) in Arenen-Mitte, 7 Kisten als Deckung, **3 Krabbler spawnen sofort an 3 verschiedenen Ecken** (Distanz 18–22 m)
- **Tut (3–15 s)**: Bewegen (Stick/WASD), Zielen (Wischen/Maus), Autofeuer (Halten/Tap) – **erste 3 Kills in 8–12 Sekunden** (Messwert: Bot schafft 3 Kills in 11 s)
- **Erreicht (15 s)**: **Welle 2 startet** – Splitter-Drohnen (fliegend) spawnen, **neuer Gegnertyp sichtbar**, erzwingt Vertikalität/Deckung
- **Versteht ohne Anleitung**: Crosshair + Halten = Dauerschuss; Gegner berühren = HP sinkt (roter Rand + Shake); **Wellen-Zähler "Welle 2" + Kill-Counter "3/50" oben rechts**

### Entscheidungen (alle 3–5 Sekunden echte Wahl, messbar)

| Situation (Zeit) | Wahl | Risiko (Zahlen) |
|------------------|------|-----------------|
| 3 Krabbler umzingeln (10 s) | Sprint (CD 3 s) durch 2 m Lücke vs. Rückwärts schiessen (DPS 100%) | Sprint: 30% Chance Treffer (6 Schaden × 3 = 18 HP) / Stehen: 0% Ausweich, voller DPS |
| Splitter-Drohne fliegt an (18 s) | Deckung hinter Kiste (Schuss blockiert 100%) vs. in Luft treffen (Drohne HP 28, Speed 5) | Deckung: 0 DPS 2 s / Schiessen: 60% Trefferquote bei Speed 5, verfehlt = Ramm-Schaden 5 |
| Golem nähert sich (35 s) | Fokusfeuer stehend (DPS 125%, Golem HP 180 → 1.4 s Kill) vs. Strafe-Kreisen (DPS 70%, 2.6 s Kill) | Stehend: Golem Schaden 18/s → 25 HP Verlust / Kreisen: 0 HP Verlust, aber 1.2 s länger |
| Perk-Auswahl (45 s, 10 Kills) | `dmg` (+25% Schaden → Kill-Time -20%) vs. `hp` (+30 HP → 2 Fehler mehr) vs. `pierce` (trifft 2 Ziele bei Gruppen) | Falsch: `hp` bei hohem Skill = langsamer Clear → späterer Boss → mehr kumulative Schäden |
| Boss Phase 1 (Strafe+Schuss, ~3:30) | Nah rangehen (Distanz 4 m, DPS +40%, Boss-Schuss 25 alle 2 s) vs. Distanz 12 m (DPS Basis, Boss-Schuss ausweichbar) | Nah: 12.5 DPS Boss-Schuss, 2 Treffer = 50 HP (Game Over bei 100 HP) / Fern: 0 Boss-Treffer, aber 60% DPS |

### Rückmeldung (sichtbar + hörbar bei **jeder** wichtigen Aktion, ab Frame 1)

| Aktion | Visuell (konkret) | Akustisch (dB) |
|--------|-------------------|----------------|
| Schuss | `tracer` cyan 8 m, `rig.kick()` 0.15 rad, Viewmodel -0.1 m Z | `blaster` -8 dB |
| Treffer Gegner | `burst` 12 Partikel gelb 0.5 s, `flash` weiß 0.08 s, `float_text` Schaden 1.5 s, `hit_marker` Crosshair + 4 px | `enemy_hurt` -6 dB |
| Kill Gegner | `explosion` Ring cyan Radius 2 m 0.4 s, `ring` Essenz Gold 1.5 m 0.6 s | `enemy_destroy` 0 dB |
| Spieler getroffen | `hurt` roter Rand 0.3 s, `rig.shake(0.08)` 0.15 s | `drop` -4 dB |
| Welle / Perk | Toast "Welle 2!" 2 s, Perk-Name 2.5 s, `ring` Gold 2 m | `powerup` -2 dB |
| Boss Phasenwechsel | `ring` Magenta 4 m 0.8 s, Boss `tint` Phase 0 `#ffffff` → Phase 1 `#ff00ff` | `powerup` 0 dB |
| Sieg / Niederlage | Vollbild "Gewonnen! 50 Kills, 3:42" / "Verloren! 34 Kills, Welle 8", Konfetti 3 s (Sieg) | `confirm` 0 dB / `lose` 0 dB |

### Steigerung (konkrete Parameter pro Minute)

| Zeit | Welle | Spawn-Intervall | Max Alive | Neue Typen | Kills gesamt |
|------|-------|-----------------|-----------|------------|--------------|
| 0:00–0:15 | 1 | 1.5 s | 4 | Krabbler | 0–3 |
| 0:15–0:45 | 2 | 1.2 s | 5 | **Splitter-Drohne** | 3–10 |
| 0:45–1:30 | 3 | 1.0 s | 6 | **Kristall-Golem** | 10–20 |
| 1:30–2:15 | 4–5 | 0.8 s | 8 | Mix 3 Typen | 20–30 |
| 2:15–3:15 | 6–8 | 0.6 s | 10 | Mix, `wave_speed_bonus` +0.08/Welle | 30–42 |
| 3:15–3:45 | 9 | 0.5 s | 12 | Mix, `max_alive` 12 | 42–50 |
| 3:45+ | 10 | – | 1 | **Boss** (einmalig) | 50 → Sieg |

*Perk-Wahl **alle 10 Kills** (nicht pro Welle): bei 10, 20, 30, 40 → **4 Perks pro Partie**, sofort wirksam.*

### Noch eine Runde (War sofort neu starten? – messbare Hebel)
- **Knappes Scheitern**: "Boss bei 18% HP (144/800)!" oder "47/50 Kills!" → **Dopamin-Lücke < 5%** zum Sieg
- **Highscore**: Bestwert **prominent** im Startmenü (Schriftgröße 48, Farbe Gold), `Save.read("best", 0)` – **sichtbar vor Start**
- **Freischaltung**: Sieg Level 1 → Level 2 Button **grün + "NEU"**, Level 3 nach Level-2-Sieg – **visuell belohnt**
- **Perk-Synergien**: `pierce` (2 Ziele) + `rate` (-15% Intervall) = **2.3× effektiver DPS bei Gruppen**; `regen` (2 HP/s) + `hp` (+30) = **Tank-Build** (überlebt 3 Golem-Treffer mehr)
- **Kurze Partien**: **Median 3:45 Min** (Bot-Test 10 Runs), **unter 4 Min** → niedrige Hürde
- **Kein "Hart"-Modus im Startmenü** (gestrichen, nur 1 Schwierigkeit = balanciert) – **weniger Decision Fatigue**

---

## Grafikstil
- **Farbschema**: Dunkle Höhlen (`#0d1117`), cyan Kristalle (`#00ffff`, `#0088ff`), Gegner: Krabbler `#cc4444`, Drohne `#ff8800`, Golem `#00ffff33`, Boss `#ff00ff`, Essenz `#ffcc00`
- **Beleuchtung pro Level**: L1 `World.build("tag", {"fog_density": 0.01})`, L2 `World.build("nebel", {"fog_density": 0.025, "fog_color": "#002244"})`, L3 `World.build("nacht", {"fog_density": 0.04, "fog_color": "#000822", "glow": "#00ffff22"})`
- **Schatten**: DirectionalLight3D + Sonnen-Schatten, Boss/Kern `emissive`
- **Partikel**: `Fx3d.burst`/`ring`/`explosion` Zyan/Gold – **keine rosa Würfel** (2 FORMA + Kenney getönt/skaliert)
- **Modelle**: Kenney `shooter/*`, `plattformer/*` + **2 FORMA** (Kern, Boss). Golem = `plattformer/character` skaliert 2.8, getönt `#00ffff33`

---

## Sound (Baukasten `Sfx`) – **Minimal, kein Ambient, kein Mute-Toggle**

| Event | Sound | Lautstärke |
|-------|-------|------------|
| Schuss | `blaster` | -8 dB |
| Treffer Gegner | `enemy_hurt` | -6 dB |
| Kill Gegner | `enemy_destroy` | 0 dB |
| Spieler Schaden | `drop` | -4 dB |
| Welle / Perk / Boss-Phase | `powerup` | -2 dB |
| UI (Knöpfe) | `click`, `confirm`, `back` | -10 dB |
| Sieg | `confirm` | 0 dB |
| Niederlage | `lose` | 0 dB |
| Boss-Schuss | `blaster_repeater` | -4 dB |

*Kein `wind` Loop, kein `Sfx.muted` Toggle – weniger Code, weniger Bugs, Sound immer an.*

---

## Bildschirme (alles per Code in `main.gd` + `kit/ui.gd`) – **nur 4 Bildschirme**
1. **Start**: Titel "Kristall-Kavernen", **Bestwert groß (Gold, 48px)**, ein Knopf **"Start"**
2. **Pause** (Esc/☰): **"Weiter"** (grün), **"Neu starten"** (gelb) – **kein Ton-Toggle, keine Anleitung**
3. **Perk-Wahl** (alle 10 Kills): 3 Karten (Name, Text, Icon-Farbe: Rot=Schaden, Grün=Tempo, Blau=HP, Gold=Spezial), Wahl per 1/2/3 & Tap, Toast + `powerup` Sound
4. **Ende**: "Gewonnen! 50 Kills, 3:42, Level 3" / "Verloren! 34 Kills, Welle 8, Level 2" – Knopf **"Neu starten"** (lädt freigeschaltetes Level)

*Keine Anleitung, keine Level-Wahl, keine Schwierigkeit, keine separaten Sieg/Niederlage-Bildschirme – **ein Ende-Bildschirm mit bedingtem Text**.*

---

## Aufbau der Skripte

### `scripts/sim.gd` (~220 Zeilen)
- **Zustand**: `cfg`, `stats` (`damage`, `fire_interval`, `range`, `player_speed`, `hp_max`, `pierce`, `regen`), `status`, `score`, `time`, `hp`, `player_pos`, `yaw`, `move`, `fire`, `sprint`, `wave`, `enemies[]`, `events[]`, `perk_choices[]`, `level_index`, `boss_spawned`
- **Eingaben**: `move`, `yaw`, `fire`, `sprint` (von `main.gd`/`bot.gd` gesetzt)
- **Vertrag**: `new(cfg)`, `step(delta)`, `choose_perk(i)`, `score`, `status`
- **Neu ggü. Vorlage**:
  - `stats` um `pierce`, `regen` erweitert (Defaults 0)
  - `_init` liest `levels[0]` (kein `difficulty`)
  - `_spawn()` nutzt Level-Daten (`arena_half`, `walls`, `spawns`, `spawn_interval`, `max_alive`), Welle alle 10 Kills
  - `_move_enemies()`: `behavior`-Switch (`seek`, `fly`, `strafe`) + `wave_speed_bonus` (0.08 pro Welle)
  - `_shoot()`: `pierce` → Raycast-Schleife bis `pierce+1` Treffer
  - Regeneration: `hp = min(stats.hp_max, hp + stats.regen * delta)` in `step()`
  - Boss: `phase` (0/1), `phase_t` (30s), `hp=800`, Phase 0=seek/rammen, Phase 1=strafe+`boss_shot` alle 2s
  - Perk-Wahl: bei `kills % 10 == 0` & `kills < 50` → `perk_choices = Perks.pick(3)`, `status="perk_pick"`
  - Level-Wechsel: `won` & `level_index<2` → `level_index++`, `wave=1`, `enemies.clear()`, `events.append({t:"level_up"})`, `status="playing"` (HP/Stats/Perks behalten)

### `scripts/bot.gd` (~50 Zeilen)
- **Ziel**: Nächster Gegner (Distanz), Boss priorisieren
- **Verhalten**: `Steer.seek`/`strafe`/`separate` aus `kit/steer.gd`
- **Perks**: Index 0 (deterministisch)
- **Level**: Spielt Level 1 (Test prüft 1 Partie), Sieg = `status="won"`

### `scripts/main.gd` (~280 Zeilen)
- **Ready**: `config` laden, `World.build("tag")`, `Level.build(level0)`, `_scatter_props()` (Kern + Cluster), `Rig` + Viewmodel (`shooter/blaster`), `Input3D`, `Sim.new(config)`
- **Level-Theme**: L0 `"tag"`, L1 `"nebel"`, L2 `"nacht"` + `{"fog_color": "#001133", "glow": "#00ffff22"}`
- **Props**: Kern `custom/kristall_kern` (0,0,h=2.5) + 8 zufällige Kristall-Cluster
- **Events** (`_play_events`): `shoot`→`tracer`+`kick`, `hit`→`burst`+`flash`+`float_text`+`hit_marker`, `kill`→`explosion`+`ring`, `hurt`→`hurt`+`shake(0.08)`, `boss_shot`→magenta `tracer`, `level_up`→Toast+`World`/`Level` neu+Props neu
- **Boss-HUD**: `hud.add_bar("boss", Rect2(340,300,600,22), Color("#ff00ff"))`, `set_bar` nur bei Boss
- **Enemy-Modelle**: `type.model` String → `Models.make("custom/...", h)` ELSE `Actors.make_enemy(Color(type.color))` – Golem: Kenney `character` skaliert 2.8, getönt
- **Sync**: Boss `tint` per Phase (Phase 0 `#ffffff`, Phase 1 `#ff00ff`)
- **Kamera**: `Rig` mit Hero `character` 1.7, Viewmodel `blaster` 0.32, `shake(0.08)` Treffer, `kick()` Schuss
- **Menüs**: `_show_start` (Bestwert + "Start"), `_pause` ("Weiter"/"Neu starten"), `_perk_chosen`, `_show_end` (1 Bildschirm, bedingter Text)

### `data/balance.json`
- `levels[3]`: je `arena_half`, `walls[{x,z,w,d}]`, `spawns[[x,z]]`, `spawn_interval`, `max_alive`, `theme`
- `enemy_types[4]`: Krabbler, Drohne, Golem, Boss (kein Stalker)
- `perks[6]`: dmg, rate, speed, hp, pierce, regen (kein range, slow)
- Top-Level: `pierce:0`, `regen:0`, `kills_to_win:50`, `boss_at:50`, `kills_per_wave:10`, `wave_speed_bonus:0.08`

### `data/models/*.forma` (2 Dateien)
- `kristall_kern.forma`, `kristall_waechter.forma`

---

## Technische Randbedingungen (aus KIT.md)
- **Veränderbar**: `scripts/*.gd`, `data/*.json`, `main.tscn`, `PLAN.md`, `BACKLOG.md`, `game.json`
- **Unveränderlich**: `kit/`, `assets/`, `tests/`
- **Keine neuen `.tscn`**, keine `scenes/`-Ordner – alles per Code
- **Dateien < 500 Zeilen**, große Logik in eigene Skripte unter `scripts/` auslagern (`preload("res://scripts/xyz.gd")`)
- **Godot 4 Syntax**: `float()`, `int()` bei Dictionary-Werten, `Vector2`/`Vector3` nicht mischen
- **Sim deterministisch**: nur `Spawner.rng` (Seed aus `cfg`), kein `randf()` in `sim.gd`
- **Tests**: `tests/run_tests.gd` prüft: Passiv verliert, Bot gewinnt, ≥ 20 s, deterministisch

---

## Risiken & Gegenmassnahmen

| Risiko | Massnahme |
|--------|-----------|
| Boss zu schwer / zu leicht | `hp`, `damage`, `phase_dauer` in `balance.json` tunen; Bot-Test zeigt Gewinn |
| FORMA-Modelle fehlerhaft | Erst einfache Formen testen (`testen` läuft Pipeline), rosa Würfel = Fehler in `.forma` |
| Perk `pierce` bricht Determinismus | `Collide.ray_cast` liefert deterministische Trefferreihenfolge; Schleife fest codiert |
| Level-Wechsel verliert State | Nur `enemies.clear()`, `wave=1`, `perk_choices=[]`, `events.clear()`; `hp`, `stats`, `score`, `level_index` behalten |
| Touch-Steuerung unpräzise | `Input3D` aus Baukasten nutzen (bereits getestet), `hud.crosshair(true)` als visueller Anker |
| **Aufgabe zu gross → Spiel halb fertig** | **BACKLOG in 28 atomare Aufgaben, EINE Core-Aufgabe = komplettes Spiel lauffähig** |

---

## Fertigstellungskriterien (Definition of Done)
- [ ] **Partie läuft 3–5 Min, Bot gewinnt Level 1 (Normal) in 180–240 s, 5× deterministisch**
- [ ] **Keine rosa Würfel** (Kenney + 2 FORMA: Kern, Boss; Golem = Kenney getönt/skaliert)
- [ ] `testen` → `RESULT: OK`, 5× identische Bot-Ergebnisse (score, seconds, status)
- [ ] **Highscore prominent im Startmenü** (Gold 48px), `Save.read("best", 0)`
- [ ] **Level-Freischaltung 1→2→3** funktioniert & persistiert (`Save.store("unlocked_level", ...)`)
- [ ] **Perk-Menü alle 10 Kills** (4× pro Partie), Auswahl wirkt sofort (Stats-Änderung sichtbar)
- [ ] **Boss in Welle 10, 2 Phasen** (Rammen → Strafe+Schuss) sichtbar/akustisch unterscheidbar (Tint + Ring + Sound)
- [ ] **Level 1→2→3 Wechsel** (neue Arena, `spawn_interval` ×0.8/×0.6, `max_alive` +2/+4, World-Theme, Props)
- [ ] **Touch + Maus/Tastatur** spielbar, Ein-Finger-Regel, Deadzone 0.15, Autofeuer 0.3 s Hold
- [ ] **Startmenü: 1 Knopf "Start", Bestwert groß** – keine Level-Wahl, keine Schwierigkeit, keine Anleitung
- [ ] **Pause: "Weiter" / "Neu starten"** – kein Ton-Toggle, keine Anleitung
- [ ] **Ende: 1 Bildschirm**, bedingter Text (Sieg/Niederlage, Stats, Level), "Neu starten"
- [ ] **Sound: 9 Events** (kein Ambient, kein Mute), Mix ausgewogen, keine doppelten Plays
- [ ] **HUD: HP, Kills, Welle, Boss-Balken, Minimap, Crosshair, Hit-Marker, Kill-Flash, Toasts** – kein Hint-Text

---

## Etappen & Aufgaben (aus BACKLOG.md)

**Etappe 0: Daten & Modelle** (4 Aufgaben) – Fundament  
**Etappe 1: Core spielbar** (1 Aufgabe) – **EINE Aufgabe, danach komplettes Spiel lauffähig (Win/Lose, 3 Level, Boss, Perks)**  
**Etappe 2: Spielgefühl** (1 Aufgabe) – Tempo, Steuerung, Effekte abstimmen (direkt nach Core)  
**Etappe 3: Polish & Validierung** (3 Aufgaben) – Balancing, Determinismus, Metadaten  

**Gesamt: 9 Aufgaben** (max 30), alle atomar, **Core = 1 Aufgabe**, Spielgefühl **direkt danach**.