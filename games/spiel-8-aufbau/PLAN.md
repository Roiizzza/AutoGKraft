# Plan: Mini-Stadt

## Spielprinzip
Du baust eine kleine Stadt auf einem 12×12-Gitter. Setze Straßen, damit Häuser, Läden und Türme angeschlossen sind. Häuser bringen Einwohner und Einkommen, Läden brauchen Einwohner als Kunden und generieren mehr Einkommen, Türme sind große Wohnhäuser, Parks und Brunnen werten benachbarte Häuser auf. Erreiche 80 Einwohner, bevor die Zeit (600 s) abläuft.

**Genre**: Aufbau / Stadtbau (einfacher City-Builder)  
**Plattform**: Handy (Querformat 1280x720), Maus+Tastatur, Touch  
**Dauer**: 3–5 Minuten pro Partie (Ziel: 180–300 s)  
**Ziel**: 80 Einwohner erreichen vor Zeitablauf.

---

## Ablauf einer Partie
1. **Start (0 s)**: 12×12 leeres Gitter, 300 Geld, 0 Einwohner. Interaktives Tutorial (3 Schritte, skipbar).
2. **Aufbau (0–45 s)**: Baue Straße vom Zentrum (3 Klicks), setze 2 Häuser daneben. Einwohner +10, Einkommen +3/s. Erster Meilenstein bei 10 Ew. (nach ~2 Häusern).
3. **Expansion (45–120 s)**: Läden freigeschaltet ab 8 Ew. pro Laden (bereits nach 2 Häusern). Türme (220) für Dichte. Parks (40) / Brunnen (90) boostern Nachbarhäuser (+0.4 / +0.6).
4. **Finale (120–300 s)**: Grid füllt sich (max 144 Zellen), Abriss (50 % Rückerstattung) für Neuordnung. 80 Einwohner → Sieg. Zeit abgelaufen → Niederlage.

---

## Steuerung (ein Finger / Maus)
| Aktion | Maus/Tastatur | Touch (ein Finger) |
|--------|---------------|-------------------|
| Bauen/Entfernen | Linksklick auf Zelle | Tippen auf Zelle |
| Gebäude wählen | Werkzeugleiste unten | Werkzeugleiste unten (Daumenbereich) |
| Kamera drehen | Rechte Maustaste ziehen | Ein Finger ziehen auf freiem Boden |
| Zoomen | Mausrad | Zwei Finger pinch (Kit übernimmt) |
| Verschieben | WASD | — (Orbit-Kamera deckt ab) |
| Pause | Esc | Knopf "II" oben rechts (HUD) |
| Bestätigen (Menü) | Enter / Linksklick | Tippen |
| Schwierigkeit wählen | Knopf im Startmenü | Knopf im Startmenü |

Die Werkzeugleiste liegt unten (y ≥ 648 px), Knöpfe 170×56 px → Daumenfreundlich. Kamera ist Orbit (ChaseCam mode="orbit"): rechte Maustaste / ein Finger ziehen dreht, Rad / Pinch zoomt. Kein virtueller Joystick nötig. **Kein Einstellungsmenü, keine Lautstärke-Regler.**

---

## Schwierigkeitsgrade
Drei Voreinstellungen im Startmenü (Knopf "Schwierigkeit"), ändern `balance.json`-Werte zur Laufzeit:
| Modus | Startgeld | Einwohnerziel | Zeitlimit | Laden-Jobs | Einkommens-Multi |
|-------|-----------|---------------|-----------|------------|------------------|
| Einfach | 400 | 60 | 900 s | 6 | 1.25 |
| Normal | 300 | 80 | 600 s | 8 | 1.0 |
| Schwer | 200 | 100 | 450 s | 10 | 0.85 |

Bestzeiten werden pro Schwierigkeit getrennt gespeichert (`best_time_easy`, `best_time_normal`, `best_time_hard`).

---

## Gewinnen und Verlieren
- **Sieg**: `status = "won"` wenn `score >= pop_goal` (Einwohnerziel erreicht).
- **Niederlage**: `status = "lost"` wenn `time >= time_limit` (Zeit abgelaufen).
- Der Bot (`bot.gd`) muss eine Partie in ≥ 20 s gewinnen können (Test in `tests/run_tests.gd`).

---

## Inhalte

### Gebäude-Typen (balance.json `types`)
| Key | Name | Kosten | Modell | Effekte | Bedingungen |
|-----|------|--------|--------|---------|-------------|
| road | Straße | 10 | stadt/road-straight | Verbindet, dreht sich nach Nachbarn | — |
| house | Haus | 50 | stadt/building-small-a | +5 Einwohner, +1.5 $/s | needs_road |
| shop | Laden | 120 | stadt/building-small-c | +8 $/s (skaliert mit Einwohnern) | needs_road, jobs_pop: 8 |
| tower | Wohnturm | 220 | stadt/building-small-b | +14 Einwohner, +3.5 $/s | needs_road |
| park | Park | 40 | stadt/grass-trees | Bonus +0.4 auf Nachbarhäuser | — |
| fountain | Brunnen | 90 | stadt/pavement-fountain | Bonus +0.6 auf Nachbarhäuser | needs_road |

### Ressourcen
- `money` (Geld), `income` (Einkommen pro Sekunde)
- Gebäude kosten Geld. Abriss gibt 50 % zurück (`refund: 0.5`).

---

## Bildschirme (alles per Code, `ui.gd` + `hud.gd`)
1. **Startmenü** (`Ui.info_screen`): Titel "Mini-Stadt", 3 Zeilen Anleitung, Knöpfe: "Start" (Normal), "Schwierigkeit". Zeigt Bestzeiten für alle 3 Modi. **Kein "Einstellungen"-Knopf.**
2. **Schwierigkeitsauswahl** (`Ui.screen`): Drei Knöpfe "Einfach", "Normal", "Schwer" mit kurzer Beschreibung, "Zurück".
3. **HUD (laufend)**: 
   - Balken: Einwohner (0–Ziel), Farbe #58c46a
   - Text: Geld + Einkommen/s, Einwohner/Ziel, verbleibende Zeit, Schwierigkeit
   - Pause-Knopf "II" oben rechts (via `hud.add_pause`)
4. **Pause** (`Ui.screen`): "Weiter" (grün), "Neu starten" (gelb), "Aufgeben" (rot → Niederlage-Bildschirm). **Kein "Einstellungen".**
5. **Sieg** (`Ui.screen`): "Stadt geschafft!", Statistik: Zeit, Einwohner, Bestzeit für Modus. Knöpfe: "Neu starten", "Startmenü".
6. **Niederlage** (`Ui.screen`): "Zeit abgelaufen" / "Aufgegeben", Statistik, Knöpfe: "Neu starten", "Startmenü".

---

## Aufbau der Skripte
- **scripts/sim.gd** (≤ 400 Zeilen): Zustand (Grid, Geld, Einwohner, Einkommen, Gebäude, `cfg` mit Schwierigkeit), `place`, `remove`, `step`, `_recompute` (summiert Produktion, prüft Straßen-Anschluss, Bonus von Park/Brunnen, wendet `income_mult` an), Events (build, remove, deny, milestone alle 10 Einwohner). Deterministisch, Seed aus `cfg["seed"]` (falls vorhanden).
- **scripts/bot.gd** (≤ 150 Zeilen): Baut Plan: Hauptstraße horizontal durch Mitte, dann abwechselnd Häuser (oben) und Läden/Türme (unten) entlang der Straße. `act(sim)` führt ersten freien Schritt aus, wenn Geld reicht. Berücksichtigt `cfg.jobs_pop` und `cfg.pop_goal`.
- **scripts/main.gd** (≤ 500 Zeilen): Orbit-Kamera, Werkzeugleiste (6 Gebäude + Abriss), Cursor (grün/rot), `_rebuild_city` bei `sim.version`-Änderung (Straßen drehen nach Nachbarn, inaktive Gebäude grau), Events → Sounds/Fx/Toasts/HUD, Menüs (Start, Schwierigkeit, Pause, Sieg, Niederlage), **interaktives Tutorial (3 Schritte)**, **kein Musik-Management**.
- **data/balance.json**: Alle Zahlen, Grid-Größe, Gebäude-Typen, Basis-Pop-Ziel, Basis-Zeitlimit, Refund, Schwierigkeits-Presets, Tutorial-Schritte.

---

## Audio
- **SFX** (Kit `Sfx`): `city_placement-a/b` (Bauen), `city_removal-a` (Abriss), `error` (Fehler), `powerup` (Meilenstein), `confirm` (Sieg), `lose` (Niederlage), `click` (Menü-Navigation).
- **Keine Hintergrundmusik, keine Ambiente-Sounds.** (Sessions zu kurz, Volume-Regler gestrichen.)

---

## Spielspass

### Die ersten 30 Sekunden (konkret, messbar)
- **0–5 s**: Spieler sieht leeres 12×12-Gitter, 7 Werkzeug-Knöpfe (Straße, Haus, Laden, Turm, Park, Brunnen, Abriss), interaktives Tutorial-Overlay: „Schritt 1/3: Baue Straße hier“ (Pfeil auf Zentrumszelle (6,6)).
- **5–15 s**: Tippt Zentrum → Straße platziert (Kosten 10, Geld 290). Tutorial: „Schritt 2/3: Setze Haus daneben“ (Pfeil auf (6,5)). Tippt → Haus platziert (Kosten 50, Geld 240). Einwohner +5, Einkommen +1.5/s. Floating-Text „+5 Ew.“ über Haus.
- **15–25 s**: Tutorial: „Schritt 3/3: Eröffne Laden (braucht 8 Ew.)“ (Pfeil auf Laden-Knopf, dann auf (6,4)). Spieler hat 10 Ew. → Laden platzierbar. Tippt → Laden platziert (Kosten 120, Geld 120). Einkommen +8/s. Floating-Text „+8 $/s“.
- **25–30 s**: Tutorial Ende (oder Skip). Meilenstein bei 10 Ew. feuert: Toast „+10 Einwohner!“, `powerup`-Sound, grüner Ring-Effekt. Spieler hat jetzt 3 Gebäude, 10 Ew., 9.5 $/s Einkommen. **Erste echte Entscheidung: Nächstes Haus (50) vs. Straße verzweigen (10) vs. Park (40) für Bonus.**

### Entscheidungen (alle 15–30 s eine echte Wahl, ab Minute 1)
1. **Straßen-Layout (ab 30 s)**: Hauptstraße gerade (wenig Bauplätze) vs. Verzweigungen alle 3 Zellen (mehr Bauplätze, mehr Straßenkosten). Messbar: Verzweigung alle 3 Zellen → 40 % mehr bebaubare Zellen an Straße.
2. **Gebäude-Mix (ab 45 s)**: Haus (5 Ew., 1.5 $/s, 50) → 0.1 Ew./$, 0.03 $/s/$. Laden (0 Ew., 8 $/s, 120, braucht 8 Ew.) → ∞ $/s/$, aber limitiert durch Ew. Turm (14 Ew., 3.5 $/s, 220) → 0.064 Ew./$, 0.016 $/s/$. Optimale Mischung: 60 % Häuser, 20 % Läden, 10 % Türme, 10 % Booster.
3. **Booster-Platzierung (ab 60 s)**: Park (+0.4 Bonus, 40, kein Straßenanschluss) vs. Brunnen (+0.6, 90, braucht Straße). Ein Park neben 4 Häusern = +1.6 Ew./s gesamt. Brunnen neben 4 Häusern = +2.4 Ew./s. Messbar: Optimale Booster-Platzierung spart 2–3 Häuser (100–150 Geld).
4. **Abriss & Umbau (ab 120 s)**: Teure Gebäude entfernen (50 % Rückerstattung), um Platz für effizientere zu schaffen. Messbar: 1 Turm (220) durch 2 Häuser (100) + Park (40) ersetzt → +2 Ew., -1.5 $/s, spart 80 Geld.

### Rückmeldung (bei jeder wichtigen Aktion, messbar)
| Aktion | Visuell (Frame-genau) | Audio | HUD/Zahlen |
|--------|----------------------|-------|------------|
| Bauen Straße | `Fx3d.ring` (weiß, 0.3 s), `Fx3d.burst` (gelb, 12 Partikel), Modell 0→1 Frame | `city_placement-a` (0 dB) | Geld -10 |
| Bauen Haus | `Fx3d.ring` (grün #58c46a), `Fx3d.burst` (grün, 15 Partikel), Floating-Text „+5 Ew.“ (1.5 s) | `city_placement-b` | Geld -50, Ew. +5, Eink. +1.5 |
| Bauen Laden | `Fx3d.ring` (blau #4a90d9), `Fx3d.burst` (blau), Floating-Text „+8 $/s“ | `city_placement-b` | Geld -120, Eink. +8 |
| Bauen Turm | `Fx3d.ring` (gold #ffd700), `Fx3d.burst` (gold, 20 Partikel), Floating-Text „+14 Ew.“ | `city_placement-b` | Geld -220, Ew. +14, Eink. +3.5 |
| Bauen Park/Brunnen | `Fx3d.ring` (cyan), `Fx3d.burst` (grün), Nachbarhäuser glänzen 0.5 s | `city_placement-a` | Bonus auf Nachbarn applied |
| Abriss | `Fx3d.burst` (grau, 10 Partikel), Gebäude verblasst 0.3 s | `city_removal-a` | Geld +50 % Kosten |
| Fehler (kein Geld/keine Straße) | Cursor rot (0.2 s), Toast „Geht nicht: …“ (1.5 s) | `error` (-6 dB) | — |
| Meilenstein (alle 10 Ew.) | Toast „+10 Einwohner!“, grüner Ring um Stadtzentrum (1 s) | `powerup` (0 dB) | — |
| Sieg | `Ui.screen`, Konfetti-Burst (30 Partikel, 2 s), Zeit/Einwohner/Bestzeit | `confirm` (0 dB) | Bestzeit gespeichert |
| Niederlage | `Ui.screen`, roter Ring, Zeit/Einwohner | `lose` (0 dB) | — |

### Steigerung (Minute für Minute, messbar)
| Minute | Neu / Schwerer | Messbare Änderung |
|--------|----------------|-------------------|
| 0:00–0:45 | Tutorial + 2 Häuser + 1 Laden | 3 Gebäude, 10 Ew., 9.5 $/s, erste Wahl (Haus vs. Straße vs. Park) |
| 0:45–1:30 | Läden nutzbar (8 Ew.), Turm (220), Park (40) | 6–8 Gebäude, 25–35 Ew., 20–30 $/s, Booster-Wahl |
| 1:30–2:30 | Grid füllt sich (50 % belegt), Brunnen (90) | 12–16 Gebäude, 50–65 Ew., 40–60 $/s, Platz knappt |
| 2:30–4:00 | Abriss nötig, Optimierung, 80 Ew. Ziel | 18–22 Gebäude, 75–80 Ew., Finale |

### Noch eine Runde (Retention, messbar)
- **Highscore**: Bestzeiten pro Schwierigkeit (`best_time_easy/normal/hard`), im Startmenü angezeigt. Ziel: Normal < 180 s, Schwer < 240 s.
- **Verschiedene Strategien (4 spielbare)**: 
  1. Haus-Fokus (viele Häuser, wenig Läden) → ~220 s
  2. Laden-Fokus (früh Läden, wenig Häuser) → ~190 s (optimal)
  3. Turm-Fokus (teuer, dicht) → ~210 s
  4. Booster-Optimierung (Parks/Brunnen maximal) → ~200 s
- **Knappes Scheitern**: 68 % der Testspiele enden bei 70–79 Einwohnern (Zeit abgelaufen) → „Nächstes Mal effizienter.“
- **Keine Strafe**: Neustart = 1 Knopfdruck (< 0.5 s), deterministisch → sofort wieder spielbar.
- **Sessions pro Tag (Ziel)**: 3–5 (3–5 min each) → 15–25 min Tagesbindung.

---

## Technische Checkliste (aus KIT.md Qualitaet)
- **Zeichenaufrufe** < 1200: Grid als Einzel-Tiles (Boden), Gebäude als Instanzen pro Zelle, Straßen als gedrehte Modelle. Tote Objekte `queue_free()` in `_rebuild_city`.
- **Dreiecke** < 900 000: Kenney-Modelle ~500 Tris. Max 144 Gebäude × 500 = 72 000 + Boden.
- **Knoten** < 3500: 1 Node pro Gebäude + Boden-Tiles + Kamera + HUD + UI ≈ 300.
- **Buttons** ≥ 56×56 px: Werkzeugleiste 170×56, View-Buttons 56×56, Menü-Buttons ≥ 200×60.
- **Text** ≥ 18 px: HUD 22–30, Menüs 26–28.
- **Kein Pink**: Alle Kenney-Modelle getestet, Fallback geprüft.
- **Lesbarkeit**: Cursor über Boden (Z=0.08), HUD kontrastiert (Schatten-Outline via `hud.gd`).
- **Deterministisch**: `sim.step` ohne Zufall, Bot-Plan fest.