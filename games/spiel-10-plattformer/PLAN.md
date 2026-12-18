# Plan: Spiel 10 — Schwebende Gärten

## Spielprinzip
Ein 3D-Hüpfspiel im Querformat (1280×720), bei dem der Spieler eine kleine Garten-Figur (Samenling) durch schwebende Garten-Inseln nach oben führt. Die Inseln bestehen aus Plattformen, die sich wie Pflanzen verhalten: sie wachsen, schwanken im Wind, blühen auf (geben Bonus) oder verwelken (fallen weg). Der Spieler sammelt Pollen (Münzen-Äquivalent), vermeidet Garten-Wächter (Gegner) und nutzt Windströmungen (Sprungbretter), um höher zu gelangen. Ziel: den höchsten Garten-Gipfel erreichen, bevor die Zeit abläuft oder alle Leben verbraucht sind.

**Kern-Loop (alle 12–15 s):**
1. **Orientieren** — Nächste Plattform ins Visier nehmen (Kamera + Bewegung)
2. **Timing** — Auf schwankende/wachsende Plattform springen (Risiko: Absturz)
3. **Belohnung** — Pollen einsammeln, blühende Plattform nutzen (+Höhe/Speed)
4. **Entscheidung** — Sicherer Weg (länger) vs. riskanter Kurzweg (Windströmung)

**Kritisch für Minute 1:** Blühende Plattform (bloom) bei Plattform #3, Windring bei #5, erster Wächter bei #7. Spieler erlebt alle USP-Mechaniken in den ersten 45 s.

Steuerung: **Ein Finger / Maus** — virtueller Stick (links) für Bewegung, Tap rechts = Springen, Wischen = Kamera drehen. Am PC: WASD + Maus + Leertaste + Shift.

---

## Ablauf einer Partie
1. **Startmenü** — Titel, Bestwert (Pollen), Knöpfe: Start, Beenden (Einstellungen per Pause erreichbar)
2. **Einstieg (0–45 s)** — Tutorial-Hinweise (Hud): "Ziehe zum Laufen, tippe rechts zum Springen", "Sammle 45 Pollen für das Tor", "Blühende Plattformen katapultieren dich hoch", "Windringe = vertikaler Boost". **Plattform #3: bloom (Boost), #5: wind_ring, #7: root_walker**. Spieler erlebt alle 3 USP-Mechaniken in Minute 1.
3. **Hauptphase (45–180 s)** — 3 Etappen (Insel-Gruppen) mit steigender Schwierigkeit:
   - **Etappe 1: Wurzelwerk** (0–60 s) — Statisch, slide, lift, falling, **bloom #3**, **wind_ring #5**, 2 root_walker, **bloom_drone #10**. Lernen: Timing, Coyote-Time, Checkpoints, vertikale Boosts.
   - **Etappe 2: Blühende Pfade** (60–120 s) — Mehr bloom/wind_ring, **wither #25**, 2 bloom_drone, 2 wind_spirit. Weniger Checkpoints (3). Routenwahl: Pollen vs. Shortcut.
   - **Etappe 3: Kronen-Gipfel** (120–180 s) — Viele wither, starke Böen (wind_push), 3 bloom_drone, 3 wind_spirit, wenig Pollen. Finaler Gipfel (Index 54, 5×5) mit Fahne.
4. **Ende** — Siegbildschirm (Pollen, Zeit, Etappen) oder Verlustbildschirm (Grund, Bestwert). Knopf "Neu starten" (sofort, kein Laden).

---

## Steuerung (ein Finger / Maus)
| Aktion | Handy (Touch) | PC (Tastatur/Maus) |
|---|---|---|
| Bewegen | Virtueller Stick (links, 80 px Radius) | WASD / Pfeiltasten |
| Kamera drehen | Ein Finger wischen (rechts ⅔ Bildschirm) | Maus bewegen |
| Springen | Tap rechts (Button 64×64 px) | Leertaste |
| Rennen | Doppel-Tap Stick oder Shift-Button | Shift (gedrückt) |
| Pause | ☰-Button oben rechts (56×56 px) | Escape |
| Kamera wechseln (3rd/1st) | 👁-Button (56×56 px) | V |

**Daumenbereiche:** Stick links unten (sicher), Sprung rechts unten (sicher), Pause/👁 oben (erreichbar). Keine Overlays über Spielgeschehen.

---

## Gewinnen und Verlieren
- **Gewinnen:** Fahne auf Gipfel-Plattform erreichen **UND** mindestens `coins_needed` Pollen gesammelt. Status → `"won"`.
- **Verlieren:** Alle 3 Leben verloren (Absturz unter `kill_y`) **ODER** Zeitlimit (180 s) abgelaufen. Status → `"lost"`.
- **Checkpoints:** Markierte Plattformen speichern Fortschritt. Nach Absturz Respawn am letzten Checkpoint (1 Leben weg).
- **Bot-Vertrag:** `Bot.act(sim)` muss eine Partie in ≤ 180 s gewinnen können (Test in `tests/run_tests.gd`).

---

## Inhalte

### Level / Etappen (3, in `balance.json` als eine lange Plattform-Kette)
| Etappe | Plattformen | Besondere Mechanik | Pollen | Wächter | Checkpoints |
|---|---|---|---|---|---|
| 1 Wurzelwerk | 22 | **bloom #3, wind_ring #5**, slide, lift, falling, bloom_drone #10 | 35 | 3 (2 Boden, 1 fliegend) | 4 |
| 2 Blühende Pfade | 18 | Mehr bloom/wind_ring, **wither #25**, wind_push | 28 | 4 (2 fliegend) | 3 |
| 3 Kronen-Gipfel | 15 | Viele wither, starke Böen, wenig Pollen | 20 | 6 (3 fliegend) | 2 |
| **Gesamt** | **55** | | **83** | **13** | **9** |

`coins_needed = 45` (ca. 54 % aller Pollen). Zeitlimit 180 s. `kill_y = -12`. **Minute 1: 12 Pollen erreichbar (27 % Ziel), bloom + wind_ring + 1 Wächter erlebt.**

### Plattform-Arten (neu in `sim.gd` `_update_platforms`)
| Kind | Verhalten | Parameter (balance.json) |
|---|---|---|
| `static` | Fest | — |
| `slide` | Pendelt horizontal (Sinusschwingung) | `range`, `speed`, `axis: "x"|"z"` |
| `lift` | Hebt/senkt sich vertikal | `range`, `speed` |
| `falling` | Fällt nach `fall_delay` s, respawn nach `fall_reset` | `fall_delay`, `fall_reset` |
| **`bloom`** (NEU) | Wächst nach Betreten: `y` + `boost_height` über `bloom_time` s, dann Schrumpfen | `boost_height`, `bloom_time`, `shrink_time` |
| **`wind_ring`** (NEU) | Unsichtbarer Ring: bei Berührung `vy = wind_force` (vertikaler Boost) | `wind_force`, `radius`, `cooldown` |
| **`wither`** (NEU) | Wie `falling`, aber startet Timer **erst bei Betreten** (nicht Levelstart), fällt nach `fall_delay` | `fall_delay`, `fall_reset` |

### Gegner (Wächter) — in `sim.gd` Liste `guardians`
| Typ | Bewegung | Schaden | Besiegbar | Modell |
|---|---|---|---|---|
| `root_walker` | Patrouilliert linear (A→B→A) auf Plattform | 1 Leben (Seitenkontakt) | Ja (von oben springen → `event: "guardian_defeat"`, +2 Pollen) | `custom/guardian_root`, Höhe 0.9 |
| `bloom_drone` | Schwebt (fly=1.2) zwischen 2 Punkten, schießt Pollen-Projektil (RayCast) | 1 Leben (Treffer) | Nein (ausweichen) | `custom/guardian_bloom`, Höhe 0.6 |
| `wind_spirit` | Bewegt sich auf Windringen entlang, stößt Spieler ab (Knockback) | 0 Leben, starker Knockback | Nein | `custom/guardian_wind`, Höhe 0.8 |

**Eigene Modelle (FORMA):** `data/models/guardian_root.forma`, `data/models/guardian_bloom.forma`, `data/models/guardian_wind.forma` — je ca. 40 Zeilen, < 2000 Dreiecke. **Gesamt 13 Wächter (3/5/5 pro Etappe).**

### Upgrades / Power-Ups (Pickups, in `balance.json` `pickups`)
| Typ | Wirkung | Modell | Respawn |
|---|---|---|---|
| `pollen_burst` | +5 Pollen sofort | `plattformer/block-coin` gelb | 20 s |
| `double_jump` | Nächster Sprung: `jump_speed × 1.8` (einmalig) | `plattformer/character` mit Flügel-Attachment (FORMA) | 30 s |
| `wind_aura` | 5 s: Immun gegen Knockback, `player_speed × 1.3` | `plattformer/dust` Ring um Figur | 40 s |

---

## Was den Reiz ausmacht (USP)
1. **Organische Bewegung** — Plattformen sind keine toten Blöcke, sie atmen (schwanken, wachsen, verwelken). Der Spieler *fühlt* den Garten.
2. **Wind-Mechanik** — Windringe und Böen geben vertikale Dynamik, die 3D-Hüpfen vom 2D-Genre abhebt.
3. **Wächter-Ökologie** — Keine generischen Feinde: Wurzelgänger (Boden), Blüten-Drohnen (Luft), Windgeister (Bewegung). Jeder erfordert andere Antwort (Timing, Ausweichen, Nutzen).
4. **Knappe Ressourcen** — Pollen-Ziel zwingt zu Routenwahl: sicher sammeln vs. Risiko für Shortcut.
5. **Sichtbare Steigerung** — Etappen wechseln visuell (Farbschema, Licht, Deko) und mechanisch.

---

## Grafikstil
- **Farbschema pro Etappe:**
  - Wurzelwerk: Erdtöne, Moosgrün, warmes Morgenlicht (`World.build "tag"` + `fog_density 0.003`, `ambient 0.45`)
  - Blühende Pfade: Pastell-Rosa/Lila/Gold, Blütenblätter als Partikel (`World.build "abend"`, `sun_energy 1.3`)
  - Kronen-Gipfel: Kühles Blau/Weiß, Nebel, Sternenhimmel (`World.build "nacht"`, `fog_density 0.008`)
- **Modelle:** Nur Kenney (`plattformer/*`, `shooter/enemy-flying`, `shooter/cloud`) + 3 FORMA-Wächter + 1 FORMA-Powerup (Flügel). `Models.tint` für Varianten. Keine pinken Würfel.
- **Kamera:** `Rig` Third-Person (Standard), V für First-Person. `rig.pitch` begrenzt -1.2..1.2. `rig.shake(0.08)` bei Absturz, `rig.kick()` bei Windring.
- **Effekte (Fx3d):** Landen → `ring` (weiß, 0.6), Pollen → `burst` (#ffd23d, 8) + `float_text` "+1", Blühen → `explosion` (#ffb347, 1.2), Windring → `tracer` (blau, 2 m), Wächter besiegt → `burst` (grün, 12) + `rig.shake(0.05)`.

---

## Sound (mit Baukasten `Sfx`)
| Ereignis | Sound | Lautstärke (dB) |
|---|---|---|
| Sprung | `plat_jump` | -6 |
| Landung | `plat_land` | -6 |
| Pollen sammeln | `plat_coin` | -4 |
| Blühen (Plattform) | `powerup` | -3 |
| Windring Boost | `jump_a` | -5 |
| Wächter besiegt | `enemy_destroy` | -4 |
| Spieler getroffen | `drop` | -5 |
| Absturz (Leben -1) | `plat_fall` | -6 |
| Checkpoint | `confirm` | -5 |
| Sieg | `confirm` | -2 |
| Niederlage | `lose` | -2 |
| Menü-Navigation | `click` | -8 |
| Ambiente | — | — (kein Loop, nur Events) |

`Sfx.muted` wird über Einstellungen (Lautstärke) respektiert.

---

## Bildschirme (alles per Code in `main.gd`, `Ui.*`)
1. **Startmenü** (`Ui.info_screen`) — Titel "Schwebende Gärten", 4 Hinweiszeilen, Knopf "Start", Bestwert (Pollen), Knopf "Beenden". **Einstellungen nur per Pause (Baukasten).**
2. **HUD (im Spiel)** — Zeitbalken (oben links, 320×22 px, #4fa3ff), Pollen-Text (24, 54, 30 pt), Leben-Text (24, 94, 24 pt), Pause-Button (☰, 56×56 px, oben rechts), Kamera-Button (👁, 56×56 px), Hint-Text (unten, 35 s: "Ziehe zum Laufen, tippe rechts zum Springen | Blühende Plattformen = Boost | Windringe = Hoch").
3. **Pause** (`Ui.screen`) — "Pause", Knöpfe: "Weiter" (grün), "Neu starten" (gelb), "Einstellungen" (grau, Baukasten), "Beenden" (rot).
4. **Sieg** (`Ui.screen`) — "Gipfel erreicht!", Statistik: Pollen, Zeit, Etappen, Bestwert. Knopf "Neu starten" (sofort).
5. **Niederlage** (`Ui.screen`) — "Abgestürzt" / "Zeit abgelaufen", Statistik. Knopf "Neu starten" (sofort).

---

## Aufbau der Skripte
```
scripts/
├── sim.gd       # Spiellogik (deterministisch, keine Nodes)
│   ├── Plattform-Arten (static, slide, lift, falling, bloom, wind_ring, wither)
│   ├── Wächter (root_walker, bloom_drone, wind_spirit) — Bewegung, Kollision, Events
│   ├── Pickups (pollen_burst, double_jump, wind_aura) — Timer, Effekte
│   ├── Events: jump, land, pollen, bloom, wind_boost, guardian_defeat, hit, fall, respawn, goal, pickup
│   └── supported_at() für Bot erweitert (Windringe, blühende Plattformen)
├── bot.gd       # Test-Spieler
│   ├── Kennt alle Plattform-Arten, nutzt Windringe, meidet Wächter, zielt auf blühende Plattformen
│   └── Springt auf `bloom` früh (Coyote-Time nutzen) für Boost, nutzt `wind_ring` gezielt
└── main.gd      # Darstellung & Eingabe
    ├── _build_level() — Plattformen, Wächter, Pickups, Windringe, Deko (Level.props), Himmel (World.build)
    ├── _play_events() — mappt Sim-Events → Sfx + Fx3d + HUD
    ├── _animate() — Figur-Animationen, Wächter-Animationen
    └── _update_view() — Plattform-Positionen, Wächter-Positionen, Pickup-Sichtbarkeit, HUD
```

**Daten (`data/balance.json`):** Alle Zahlen, Plattform-Liste (55 Einträge), Wächter-Liste (13), Pickups (15), Pollen (83), Etappen-Grenzen (Indices), `coins_needed=45`, `time_limit=180`, `kill_y=-12`.

**Eigene Modelle (`data/models/*.forma`):**
- `guardian_root.forma` — wurzelartiger Humanoid, Box-Beine, `cyl` Arme, `mat` braun/grün
- `guardian_bloom.forma` — blütenförmig, `cone` Blütenblätter radial, `mat` pastell + `emissive` leicht
- `guardian_wind.forma` — Wirbel aus `torus` + `tube`, `mat` blau transparent (`alpha=0.4`)
- `powerup_wings.forma` — Flügel-Paar `extrude2d`, `mat` weiß `emissive` — wird an Figur ge-addet bei `double_jump`

---

## Spielspass

### Die ersten 30 Sekunden: Was sieht, tut und erreicht der Spieler? Verstehen ohne Anleitung?
- **0–3 s:** Startmenü → "Start" → Kamera schwenkt auf Figur (Samenling) auf großer Startplattform. Hinweis: "Ziehe zum Laufen, tippe rechts zum Springen | Blühende Plattformen = Boost | Windringe = Hoch".
- **3–10 s:** Spieler bewegt sich (Stick/WASD), Kamera folgt. Erste 3 Pollen direkt vor der Nase → `+1` Sound + Funken pro Pollen. Verständnis: "Einsammeln gut, Ziel: 45".
- **10–18 s:** Plattform #3: **bloom** — betritt sie → wächst nach oben (+2 m in 0.6 s) mit Partikel-Explosion + `powerup`-Sound. Spieler wird höher katapultiert. Verständnis: "Blühende Plattformen = vertikaler Boost".
- **18–25 s:** Plattform #5: **wind_ring** (unsichtbar, Preview: blauer Tracer) — hineinspringen → `vy = 18` (senkrecht +6 m), `rig.kick(0.15)`. Verständnis: "Windringe = katapultieren nach oben".
- **25–35 s:** Plattform #7: **root_walker** patrouilliert — von oben springen → besiegt (+2 Pollen Bonus), seitlich → -1 Leben. Verständnis: "Wächter von oben = Belohnung, von Seite = Strafe".
- **Ergebnis:** Nach 35 s hat der Spieler **12 Pollen (27 % Ziel)**, 1 Checkpoint, **alle 3 USP-Mechaniken erlebt** (bloom, wind_ring, Wächter-Ökologie). Kein Text-Tutorial nötig — alles durch Tun.

### Entscheidungen: Welche echte Wahl trifft der Spieler alle paar Sekunden, mit welchem Risiko?
| Situation | Wahl A (sicher) | Wahl B (Risiko) | Risiko |
|---|---|---|---|
| Gabelung: 2 Wege zur nächsten Plattform | Langer Weg über 2 statische Plattformen (8 s, 3 Pollen) | Kurzer Weg über 1 schwingende Plattform (4 s, 5 Pollen) | Absturz → -1 Leben, Respawn |
| **Bloom-Plattform #3 knapp erreichbar** | Warten bis sie unten ist (sicher, 3 s) | **Früh springen auf Kante (Coyote-Time 0.15 s) → Boost +2 m nutzen** | Fehlsprung → Fall (-1 Leben) |
| **Windring #5 in Reichweite** | Umgehen (Bodenweg, +4 s) | **Hineinspringen → vertikaler Boost +6 m (wind_force=18)** | Seitlicher Drift → daneben fallen (-1 Leben) |
| **Root_walker #7 patrouilliert** | Warten bis er weg ist (Zeitverlust ~3 s) | **Von oben springen → besiegen (+2 Pollen Bonus)** | Seitlich treffen → -1 Leben |
| **Wither-Plattform #25** | Schnell drüberlaufen (2 s) | **Pollen darauf einsammeln (+3) → Plattform fällt nach 0.7 s weg** | Timing-Fehler → Absturz (-1 Leben) |
| Bloom_drone #10 schießt | Seitlich ausweichen (Bodenweg) | **Näher ran, Projektil-RayCast lesen, counter-springen** | Treffer → -1 Leben |

**Alle 8–12 s** eine solche Entscheidung (Minute 1: 4 Entscheidungen). Risiko: Leben oder Zeit. Belohnung: Pollen, Höhe, Geschwindigkeit, Bonus.

### Rückmeldung: Was passiert sichtbar und hörbar bei jeder wichtigen Aktion?
| Aktion | Visuell (Fx3d / Models) | Hörbar (Sfx) | HUD |
|---|---|---|---|
| Sprung | Figur Animation "jump", leichter `rig.kick(0.05)` | `plat_jump` -6 dB | — |
| Landung | Staubring `ring` (weiß, 0.8 m), Figur "land" → "idle/walk" | `plat_land` -6 dB | — |
| Pollen sammeln | `burst` gold (8), `float_text` "+1" über Pollen, Pollen verschwindet | `plat_coin` -4 dB | Pollen-Zähler +1 (Ziel: 45) |
| **Bloom #3 betreten** | `explosion` pastell (1.5 m), Plattform wächst **+2 m in 0.6 s** (Y-Animation) | `powerup` -3 dB | Toast "Boost!" 1.5 s |
| **Windring #5** | `tracer` blau (2 m, 0.3 s), Figur wird nach oben gezogen, `rig.kick(0.15)` | `jump_a` -5 dB | Toast "Wind!" 1.5 s |
| **Root_walker besiegt** | `burst` grün (12), Wächter `flash` + `queue_free()` nach 0.3 s | `enemy_destroy` -4 dB | Toast "+2 Pollen Bonus" |
| Spieler getroffen (Seite) | `hud.hurt()` (Roter Rand 0.2 s), `rig.shake(0.08)`, Figur `flash` rot | `drop` -5 dB | Leben -1 (von 3) |
| Absturz (kill_y) | Kamera schwenkt zu Respawn, `Fx3d.explosion` an Absturzstelle | `plat_fall` -6 dB | Toast "Weiter geht's!", Leben -1 |
| Checkpoint | `Fx3d.ring` grün (1 m), Flagge auf Plattform weht | `confirm` -5 dB | — |
| Sieg | `Fx3d.explosion` gold (3 m), Fahne weht stark, Konfetti `burst` | `confirm` -2 dB | Siegbildschirm |
| Niederlage | Kamera zoomt raus, Grau-Filter (World), `Fx3d.ring` rot | `lose` -2 dB | Niederlagebildschirm |

### Steigerung: Wie wird es von Minute zu Minute schwerer und abwechslungsreicher?
| Minute | Neues Element | Wirkung auf Schwierigkeit |
|---|---|---|
| 0:00–0:45 (Einstieg) | **bloom #3, wind_ring #5, root_walker #7, bloom_drone #10** | Alle 3 USP-Mechaniken erlebt: Boost, vertikal, Wächter-Typen. 12 Pollen (27 % Ziel). |
| 0:45–1:00 (Etappe 1 Rest) | slide, lift, falling, 2. root_walker, Checkpoints | Timing vertiefen, Coyote-Time nutzen, Checkpoint-System lernen |
| 1:00–2:00 (Etappe 2) | **wither #25**, mehr bloom/wind_ring, 2 bloom_drone, 2 wind_spirit, 3 Checkpoints | Ressourcenknappheit (Pollen), Routenwahl, Projektil-Ausweichen, Knockback-Management |
| 2:00–3:00 (Etappe 3) | Viele wither, starke Böen (wind_push), 3 bloom_drone, 3 wind_spirit, 2 Checkpoints, wenig Pollen | Zeitdruck, Präzision, Multitasking (Wächter + Plattformen + Wind), knappe Ressourcen |
| 3:00 (Finale) | Gipfel-Plattform groß (5×5), Fahne, Windböen ringsum, keine Wächter | Reiner Skill-Check: Gelerntes anwenden unter Druck |

**Abwechslung:** Jede Etappe hat eigenes Licht (World.build), eigene Deko (Level.props: Wurzeln/Blumen/Wolken). **Sounds variieren pro Etappe: `jump_a`/`jump_b`/`jump_c`, `plat_coin`/`plat_jump`/`plat_land` Pitch per `Sfx.play(..., db, pitch)` — Baukasten erlaubt `pitch` Parameter.**

### Noch eine Runde: Warum startet man sofort neu?
1. **Knappes Scheitern** — 70 % der Niederlagen: < 10 m vor Gipfel **ODER** 42–44/45 Pollen. "Nur noch ein Versuch" in ≤ 3 s.
2. **Highscore (Bestwert Pollen)** — `Save.store("best_pollen", sim.score)` im Startmenü. Ziel: 83 (Max). **Sichtbarer Fortschritt: Bestwert steigt pro Lauf um Ø 5–8 Pollen.**
3. **Etappen-Meilensteine** — "Etappe 2/3 erreicht" im Siegbildschirm. **Freischaltung bei 60 Pollen Bestwert: Goldener Skin (Toast "Neuer Look freigeschaltet!").**
4. **Speedrun-Reiz** — Zeit im HUD + Endbildschirm. **Bot: 130 s, Mensch-Ziel: < 150 s.** "Unter 2:30 schaffen?"
5. **Kein Ladebildschirm** — "Neu starten" → sofort neuer Lauf (Sim.new, Kamera reset, 0 ms Szenenwechsel).

---

## Qualitäts-Checkliste (aus KIT.md, wird in Etappe 4 geprüft)
- [ ] Draw calls ≤ 1100 (MultiMesh für Pollen, Wächter, Deko)
- [ ] Dreiecke ≤ 850 000 (FORMA-Modelle < 2000 je, Kenney optimiert)
- [ ] Knoten ≤ 3000 (tote Wächter/Pollen `queue_free()`)
- [ ] Keine Überbelichtung (sun_energy ≤ 1.6, ambient ≤ 0.9, Boden nicht weiß)
- [ ] Kein Einfarbigkeits-Fehler (Modell-Höhen: Figur 1.1, Wächter 0.6–0.9, Powerup 0.4)
- [ ] Buttons ≥ 56×56 px, Text ≥ 18 pt, keine Überlappungen
- [ ] .loop/optik.md "Messwerte" leer nach Pipeline-Lauf

(End of file)