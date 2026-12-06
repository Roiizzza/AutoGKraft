## Etappe 1: Spielbarer Kern
- [ ] **Aufgabe 1: Kompletter spielbarer Kern in einem Schritt** – ersetze die Vorlage vollstaendig: scripts/shapes.gd (7 krumme Formen laut PLAN.md), data/balance.json, scripts/sim.gd (Feld 10×20, 7-Bag mit festem Seed, Fallen, Bewegen, Drehen, Hard Drop, Reihen loeschen, Punkte, Level, won/lost), scripts/bot.gd (probiert alle Drehungen und Spalten, kann gewinnen) und scripts/main.gd (Feld zeichnen, Touch-Steuerung, Neustart). Erledigt, wenn alle Tests bestehen und man spielen kann. Halte das Gewinnziel klein genug, dass der Bot es sicher erreicht, aber eine Partie mindestens 20 Sekunden dauert.
- [ ] **Aufgabe 1b: Hold-Feature** – `hold()` tauscht aktuelles und gehaltenes Stueck, einmal pro Stueck; Anzeige und Touch-Knopf in main.gd.

## Etappe 2: Inhalte & Partikel

- [ ] **Aufgabe 2.2: Partikel bei Line-Clear** – `clear_lines()` erzeugt Partikel-Array (Position, Velocity, Life), `_process` in main.gd updatet/zeichnet sie (max 30).
- [ ] **Aufgabe 2.3: Highscore speichern/laden** – `user://highscore.save` (JSON: `{"leicht": 123, "mittel": 456, "schwer": 789}`), in `main.gd` beim Game Over/Win prüfen & speichern.
- [ ] **Aufgabe 2.4: Demo-Modus im Menü** – `main.gd` startet mit `demo_mode=true`, `Bot.act(sim)` läuft automatisch, Touch bricht ab und geht zu Menu.

## Etappe 3: Menüs, Bildschirm-Manager, Sound

- [ ] **Aufgabe 3.1: Bildschirm-Manager Enum & State** – Enum `Screen { MENU, DIFFICULTY, INSTRUCTIONS, GAME, PAUSE, GAMEOVER, WIN, OPTIONS }`, `current_screen`, `selected_difficulty`, `demo_mode`, `change_screen(new)` in `main.gd`.
- [ ] **Aufgabe 3.2: Screen-Dispatch in _draw/_unhandled_input** – `main.gd` leitet `_draw` und `_unhandled_input` an screen-spezifische Funktionen weiter.
- [ ] **Aufgabe 3.3: MainMenu zeichnen & Input** – Titel „Krumme Klötze“, Highscores (3 Schwierigkeitsgrade), Buttons „Start“, „Anleitung“, „Optionen“, „Demo“.
- [ ] **Aufgabe 3.4: DifficultySelect zeichnen & Input** – Buttons „Leicht“, „Mittel“, „Schwer“, „Zurück“, setzt `selected_difficulty` und lädt Preset in Config.
- [ ] **Aufgabe 3.5: Instructions zeichnen & Input** – Text: Regeln, Steuerung (Wischen, Tippen, Halten), „Zurück“-Button.
- [ ] **Aufgabe 3.6: Game-Bildschirm – Zeichnen** – `_draw_game()`: Hintergrund, Gitter, `field`-Zellen, `current` + Ghost-Piece, `held`, Sidebar (Score, Level, Lines, Next).
- [ ] **Aufgabe 3.7: Game-Bildschirm – Touch-Handling** – `_unhandled_input_game()`: Wischen → `sim.move()`, Tippen → `sim.rotate()`, Halten (>0,4s) → `sim.hard_drop()`, Hold-Button → `sim.hold()`, Pause-Button → Pause-Overlay.
- [ ] **Aufgabe 3.8: Pause-Overlay** – Halbtransparenter Darken, Buttons „Weiter“, „Neustart“, „Menü“. ESC/Back-Button toggelt Pause.
- [ ] **Aufgabe 3.9: GameOver-Bildschirm** – „Game Over“, Endscore, Highscore (neu markieren), Buttons „Neu“, „Menü“.
- [ ] **Aufgabe 3.10: Win-Bildschirm** – „Gewonnen!“, Endscore, Highscore (neu markieren), Buttons „Neu“, „Menü“.
- [ ] **Aufgabe 3.11: Options-Bildschirm** – Lautstärke-Slider (0–1, Wert in `user://settings.save`), „Zurück“-Button.
- [ ] **Aufgabe 3.12: ui.gd anlegen** – Hilfsfunktionen: `draw_button(rect, text, pressed, hovered)`, `check_button(rect, touch_pos)`, `draw_slider(rect, value, dragging)`, `check_slider(rect, touch_pos)`.
- [ ] **Aufgabe 3.13: audio.gd anlegen** – Klasse `Audio` (RefCounted, kein Autoload): `set_volume(v)`, `play_move()`, `play_rotate()`, `play_lock()`, `play_clear(lines)`, `play_gameover()`, `play_win()`. Intern: `AudioStreamGenerator` pro Ton erzeugen.
- [ ] **Aufgabe 3.14: AudioStreamGenerator Töne implementieren** – Sinus/Summe mit Hüllkurve (Attack/Decay): Move 440 Hz 0,05s, Rotate 550 Hz 0,07s, Lock 330+440 Hz 0,1s, Clear Akkord C-E-G 0,2s (höher pro Reihe), GameOver absteigend 0,5s, Win aufsteigend 0,5s.
- [ ] **Aufgabe 3.15: Sound-Integration in main.gd** – `Audio`-Instanz halten, `set_volume` aus Settings, `play_*` an entsprechender Stelle aufrufen (Move, Rotate, Lock, Clear, GameOver, Win).

## Etappe 4: Feinschliff

- [ ] **Aufgabe 4.1: Farbverlauf-Hintergrund** – `_draw` in main.gd: `draw_rect_gradient` (oben `#0d1b2a` → unten `#1b2a3a`), kein Flackern.
- [ ] **Aufgabe 4.2: UI-Polish** – Buttons: Hover/Pressed-Zustand (Farbänderung), abgerundete Ecken (Radius 12), Schatten (Offset 2, Alpha 0,3), Schriftgrößen konsistent (Titel 48, Button 32, UI 28).
- [ ] **Aufgabe 4.3: Next-Piece-Vorschau zentriert** – `draw_next_piece()` berechnet Bounding-Box der Form, zentriert in Sidebar-Rechteck.
- [ ] **Aufgabe 4.4: Ghost-Piece nur im Spiel** – nicht im Demo-Menü, nicht im Pause/Win/GameOver-Overlay.
- [ ] **Aufgabe 4.5: Balance-Zahlen justieren** – `fall_speed_base`, `fall_speed_max`, `line_scores` in `balance.json` so anpassen, dass Partien 1–3 Min dauern, Bot bei Mittel ~50k Punkte macht, Win erreichbar.
- [ ] **Aufgabe 4.6: Code-Aufräumen** – alle Dateien ≤ 500 Zeilen, keine TODOs, konsistente Einrückung (Tabs), magische Zahlen in Konstanten/Config.
- [ ] **Aufgabe 4.7: Tests durchlaufen lassen** – `godot --headless -s tests/run_tests.gd` → „RESULT: OK“.