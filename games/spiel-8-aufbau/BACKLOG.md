# Backlog (von oben nach unten)

## Etappe 1: Spielbarer Kern (EINE Aufgabe → Spiel läuft komplett)

- [x] **Spielbarer Kern: Sim + Bot + Darstellung + erste Minute spielbar** – 
  `data/balance.json`: grid 12, cell 2.0, money 300, pop_goal 80, time_limit 600, refund 0.5, order (road, house, shop, tower, park, fountain), types mit Kosten, Modell, pop/income, needs_road, jobs_pop, bonus, difficulties (easy/normal/hard), tutorial_steps.
  `scripts/sim.gd`: State (grid, money, income, score, time, status, version, events, cfg), `place`, `remove`, `step`, `_recompute` (Straßen-Check, Park/Brunnen-Bonus, Laden-Skalierung, income_mult, Meilenstein alle 10 Ew.), Events (build, remove, deny, milestone). Sieg: score>=pop_goal. Niederlage: time>=time_limit. Deterministisch.
  `scripts/bot.gd`: `plan(sim)`: Hauptstraße horizontal Mitte (Zeile 6), abwechselnd Häuser (oben) + Läden/Türme (unten). `act(sim)`: ersten freien Schritt wenn Geld reicht. Nutzt cfg.jobs_pop, cfg.pop_goal.
  `scripts/main.gd`: Orbit-Kamera, Werkzeugleiste (7 Knöpfe), Cursor grün/rot, `_rebuild_city` (Straßen drehen, inaktive grau), HUD (Balken Ew., Geld+Rate, Ew./Ziel, Zeit, Schwierigkeit), Pause-Knopf, Menüs (Start, Schwierigkeit, Pause, Sieg, Niederlage), **interaktives Tutorial (3 Schritte, skipbar, Save-Fortschritt)**.
  **Abnahme**: `testen` → Bot gewinnt Normal in 66 s (Score 82), Easy in < 90 s, Hard in < 120 s. Passiv verliert nach 600 s. Spiel startet, Tutorial führt durch Straße→Haus→Laden, erste Entscheidung nach 30 s, Meilenstein bei 10 Ew., Sieg/Verlust-Screens funktionieren, Neustart < 0.5 s.

## Etappe 2: Spielgefühl (direkt nach Kern)

- [x] **Spielgefühl: SFX & farbige Partikel pro Gebäude** – `scripts/main.gd`: `Sfx.play` für `city_placement-a/b`, `city_removal-a`, `error`, `powerup`, `confirm`, `lose`. `Fx3d.ring`/`burst` Farben: Straße weiß, Haus grün (#58c46a), Laden blau (#4a90d9), Turm gold (#ffd700), Park/Brunnen cyan. `Fx3d.float_text` für +Ew./+$/s über Gebäude (1.5 s). Volume respektiert `Sfx.volume`. **Abnahme**: Alle 7 Aktionen haben eindeutigen Sound+Farbe+Float-Text, kein Clipping.

- [x] **Juice: Meilenstein-Effekte & Screen-Juice** – `scripts/main.gd`: Meilenstein (alle 10 Ew.): Toast „+10 Einwohner!“, grüner Ring um Stadtzentrum (1 s), `powerup`-Sound. Sieg: Konfetti-Burst (30 Partikel, 2 s). Niederlage: roter Ring. Cursor grün/rot (Platzierbarkeit). **Abnahme**: Visuell/audio spürbar bei jedem Meilenstein, Sieg, Niederlage.

- [x] **HUD & Tutorial: Komplett & lesbar** – `scripts/main.gd`: HUD Balken Ew. (0–Ziel, #58c46a), Text Geld+Rate, Ew./Ziel, Zeit, Schwierigkeit. Pause-Knopf „II“ oben rechts. Tutorial-Overlay: 3 Schritte (Straße Zentrum → Haus daneben → Laden), Pfeil + Highlight, Skip-Knopf, Fortschritt in `Save` (nur einmal). Hinweis nach Tutorial ausgeblendet. **Abnahme**: Neuling baut in 30 s Straße+Haus+Laden ohne Lesen, HUD zeigt alle Werte, nichts überdeckt.

## Etappe 3: Schwierigkeit & Release

- [x] **Schwierigkeit in sim.gd & balance.json** – `data/balance.json`: `difficulties` mit easy/normal/hard (money, pop_goal, time_limit, jobs_pop, income_mult). `scripts/sim.gd`: `cfg` übernimmt Werte, `_recompute` wendet `income_mult` an, Bot nutzt `cfg.jobs_pop`/`cfg.pop_goal`. **Abnahme**: 3 Modi spielbar, Bot gewinnt Easy < 90 s, Normal 66 s, Hard < 120 s. Bestzeiten pro Modus gespeichert/angezeigt.

- [x] **End-to-End: Bot gewinnt alle Modi, Tests grün** – `testen` aufrufen. Unit-Tests: Determinismus, Bot Normal ≥ 20 s, Passiv verliert. Manuell: Bot Easy/Hard < 120 s. Alle Aufgaben bis hier [x]. **Abnahme**: Release-klar für Pflichtumfang.

## Etappe 4: Optionale Erweiterungen (sinnvoll, max 30 offene Tasks gesamt)

- [x] **Partikel-Verbesserungen** – `Fx3d.float_text` für +Ew./+$/s über Gebäude alle 2 s (laufend, nicht nur beim Bau). Rauch bei Abriss. **Abnahme**: Laufende Float-Texte sichtbar, Abriss hat Rauch.

- [x] **Undo-Button (letzter Bau rückgängig)** – Letzte `place`/`remove` in `sim.gd` History-Stack (1 Schritt). Undo-Knopf in Werkzeugleiste (neben Abriss). **Abnahme**: 1 Schritt rückgängig, Geld/Einwohner korrekt, Knopf daumenfreundlich.

- [x] **Gebäude-Info-Panel** – Klick auf bestehendes Gebäude zeigt Panel: Typ, Einwohner, Einkommen, Bonus-Wert. Panel seitlich (nicht modal). **Abnahme**: Panel öffnet/schließt, Werte korrekt, verdeckt nicht HUD.

- [x] **Speedrun-Modus** – Zusätzlicher Modus „Speedrun“: Ziel 80 Ew. in < 180 s, Startgeld 300, eigene Bestzeit. Knopf im Startmenü. **Abnahme**: Modus wählbar, Bestzeit separat gespeichert, Bot schafft < 180 s.

- [x] **Sparfuchs-Modus** – Zusätzlicher Modus „Sparfuchs“: Startgeld 100, Ziel 80 Ew., 600 s, eigene Bestzeit. Knopf im Startmenü. **Abnahme**: Modus wählbar, spielbar, Bestzeit separat.

- [x] **Kein-Abriss-Modus** – Zusätzlicher Modus „Kein Abriss“: Remove-Button deaktiviert, Ziel 80 Ew., 600 s, eigene Bestzeit. **Abnahme**: Remove geht nicht, Modus wählbar, Bestzeit separat.

- [x] **Tageszeit-Wechsel (optisch)** – Alle 60 s Ingame-Wechsel Tag/Nacht (Lichtrichtung, Farbe, Schatten). Kein Gameplay-Einfluss. `World.build` Update in `main.gd`. **Abnahme**: Licht wandert sichtbar, keine Performance-Einbuße.

- [x] **Gitternetz-Toggle** – Knopf in Pause-Menü: Grid-Linien auf Boden ein/aus (LineMesh). Hilft präzisem Bauen. **Abnahme**: Toggle funktioniert, Linien sichtbar/ausgeblendet, kein Lag.

- [x] **Bot-Strategie: Booster-Optimierer** – 4. Bot-Strategie: Setzt Parks/Brunnen optimal (neben max. Häusern). Test: gewinnt Normal in < 100 s. **Abnahme**: Strategie wählbar, Test grün.

- [x] **Bestzeiten-Export** – Knopf im Startmenü: Bestzeiten als Text kopieren (Format: „Easy: 142s, Normal: 168s, Hard: 210s, Speedrun: 155s…“). **Abnahme**: Text in Zwischenablage, Format korrekt.
- [x] **Verbesserungsrunde 1 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

## Etappe 5: Feinschliff & Polish (nach Review)

- [x] **Visuelles Feedback: Einnahmen-Float-Text nur bei aktiven Gebäuden** – Aktuell zeigt `_emit_building_float_texts` Einkommen für alle Gebäude alle 2 s, auch für Läden ohne genug Einwohner (0 $/s). Nur bei positivem Einkommen anzeigen. **Abnahme**: Keine "0.0 $/s" oder "+0 Ew." Texte mehr.
- [x] **Straßen-Modelle: Auch road-straight-lightposts nutzen** – `balance.json` listet `road-straight-lightposts` aber `_road_tile` nutzt es nicht. Gerade Straßen, die an Kreuzungen/T-Kreuzungen angrenzen, nutzen zufällig (30 %) `road-straight-lightposts`. Kenney-Pack enthält nur dieses Laternen-Modell; `road-split-lightposts`/`road-intersection-lightposts` nicht vorhanden. **Abnahme**: Nachts sichtbare Laternen an Hauptstraßen.
- [x] **HUD: Einkommensrate farbig bei Änderung** – Wenn `income` steigt (grün), fällt (rot), kurz farbig markieren (1 s). Hilft Spielern, Effekte von Parks/Brunnen/Läden sofort zu sehen. **Abnahme**: HUD-Geldzeile blinkt grün/rot bei Einkommensänderung.
- [x] **Tutorial: Visuelles Highlight für Werkzeugleisten-Knöpfe** – Schritt 3 zeigt Pfeil auf Zelle (6,4), aber Laden-Knopf wird nicht hervorgehoben. Knopf in Werkzeugleiste kurz aufleuchten lassen (Modulate-Tween). **Abnahme**: Neuling findet Laden-Knopf ohne Suchen.
- [x] **Siegesbildschirm: Strategie-Statistik anzeigen** – Anzahl Häuser/Läden/Türme/Parks/Brunnen, gesamte Straßenlänge, Endgeld. Gibt Spieler Vergleichswerte für nächste Runde. **Abnahme**: Stats im Sieg-Screen, Layout lesbar.
- [x] **Kamera: Sanfterer Orbit-Start** – Beim Spielstart springt Kamera sofort auf Position. 0.5 s Tween von höherer Distanz (35) auf 22, Pitch von 1.1 auf 0.95. **Abnahme**: Kein harter Kamerasprung beim Start.
- [x] **Sound: Unterschiedliche Placement-Sounds für Haus vs. Turm** – Beide nutzen `city_placement-b`. Turm bekommt `powerup` (höher, "größer") oder `city_placement-a` + `city_placement-b` nacheinander. **Abnahme**: Turm klingt distinctiver als Haus.
- [x] **Balance: Sparfuchs-Modus Bot-Test** – `tests/run_tests.gd` prüft nur Normal. Zusatz-Test: Bot schafft Sparfuchs (100 Startgeld) in < 300 s. Falls nicht: `jobs_pop` in Sparfuchs auf 6 senken oder Startgeld auf 150. **Abnahme**: Test grün für alle 6 Modi. (Startgeld auf 150, jobs_pop auf 6 gesetzt)

- [x] **Verbesserungsrunde 2 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **Tastatur-Shortcuts fuer Werkzeugleiste** – Zahlentasten 1–7 waehlen Strasse, Haus, Laden, Turm, Park, Brunnen, Abriss (Undo auf 0 oder Backspace). Ermoeglicht schnelles Bauen ohne Maus auf Toolbar. **Abnahme**: Tasten funktionieren, Tooltip auf Knopfen zeigt Taste.
- [x] **Tooltip bei Hover ueber Werkzeug-Knopf** – Zeigt Kosten, Effekt (Ew., $/s, Bonus) und Tastatur-Shortcut. Hilft Neulingen ohne Tutorial-Text lesen zu muessen. **Abnahme**: Hover ueber Knopf zeigt kleines Info-Panel.
- [x] **Kamera-Schuetteln bei Meilenstein** – Leichtes `rig.shake(0.15, 0.3)` beim +10-Ew.-Toast. Verstaerkt das Gefuehl von Fortschritt. **Abnahme**: Bei jedem Meilenstein spuerbares Wackeln, nicht uebertrieben.
- [x] **Gebaeude-Upgrade: Haus -> Turm** – Klick auf Haus mit gewaehltem Turm: zahlt Differenz (170), ersetzt Gebaeude, behalt Strassenanschluss. Spart Platz und Klicks. **Abnahme**: Upgrade funktioniert, Geld/Einwohner korrekt, Undo setzt zurueck.
- [x] **Siegesbildschirm: Konfetti laengere Zeit & mehr Partikel** – Aktuell 30 Partikel ueber 2 s. Erhoehen auf 60 Partikel ueber 4 s, zufaellige Farben (Gold, Gruen, Blau, Zyan). **Abnahme**: Sieg wirkt feierlicher, keine Performance-Einbusse.
- [x] **Pause-Menue: "Speichern & Beenden" Knopf** – Speichert aktuellen Spielstand (Grid, Geld, Zeit, Schwierigkeit) in Save. Beim naechsten Start "Fortsetzen"-Knopf im Startmenue. **Abnahme**: Spiel kann unterbrochen und spaeter fortgesetzt werden.
- [x] **Strassen-Upgrade: Laternen nachträglich** – Klick auf gerade Strasse mit Brunnen-Werkzeug (oder neuem "Laterne"-Tool): kostet 30, aendert Modell auf `road-straight-lightposts`. Nur optisch, kein Gameplay-Einfluss. **Abnahme**: Upgrade moeglich, Geld abgezogen, Modell wechselt, Undo funktioniert.
- [x] **HUD: Einwohner-Zuwachs pro Sekunde anzeigen** – Neben "Einwohner X / Y" kleine Zeile "+Z.Ew./s" (Summe aus Haeusern/Tuerme mit Bonus). Hilft Einschatzung, wann Ziel erreicht wird. **Abnahme**: Wert korrekt, aktualisiert sich live, lesbar klein.

- [x] **Verbesserungsrunde 3 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **Gebäude-Modell-Vielfalt** – Häuser nutzen zufällig `building-small-a/b/c/d` statt immer `a`. Türme nutzen `building-small-b` (bereits), Läden `building-small-c` (bereits). Kenney-Pack hat 4 Haus-Varianten. **Abnahme**: Stadt sieht abwechslungsreicher aus, keine zwei identischen Häuser nebeneinander.
- [x] **Einkommens-Sammel-Effekt** – Alle 2 s beim Geldeingang: `Fx3d.float_text` über Stadtzentrum (6,6) mit `+$X`, `Fx3d.ring` Gold, leiser `pluck`-Sound. **Abnahme**: Spieler spürt Einkommen auch ohne auf HUD zu schauen.
- [x] **Laden-Effizienz-Anzeige** – Gebäude-Info-Panel bei Laden zeigt "Auslastung: X / Y Ew." (aktuell / jobs_pop). HUD-Tooltip auf Laden-Knopf: "Einkommen: 8 $/s bei Y Ew., aktuell X Ew.". **Abnahme**: Spieler versteht Laden-Mechanik ohne Probieren.
- [x] **Statistik-Bildschirm im Pause-Menü** – Neuer Knopf "Statistiken" im Pause-Menü: zeigt Ew./s, $/s pro Gebäude-Typ, Straßenlänge, Bonus-Abdeckung (% Zellen mit Bonus), längste Straße. **Abnahme**: Knopf da, Werte korrekt, lesbar, schließt mit "Zurück".
- [x] **Kamera-Zentrum-Shortcut** – Taste `C` oder Doppelklick auf freien Boden: Kamera Tween (0.5 s) zu Stadtzentrum (6,6), Distanz 22, Pitch 0.95. **Abnahme**: Schnelles Navigieren, kein harter Sprung.
- [x] **Farbenblind-freundlicher Modus** – Einstellung "Farbenblind" in Startmenü (Save): Cursor Blau/Orange statt Grün/Rot, HUD-Balken Blau statt Grün, Meilenstein-Ring Blau. **Abnahme**: Umschaltbar, sofort wirksam, Einstellung bleibt gespeichert.
