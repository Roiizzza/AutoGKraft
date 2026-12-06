# Plan: Krumme Klötze

## Spielprinzip
Ein fallendes-Blöcke-Puzzle im Hochformat (720×1280). Statt klassischer Tetrominos fallen **„krumme“ Formen** – zusammenhängende Zellen, die keine Standard-Tetris-Formen sind (z. B. L mit Zacke, T mit Loch, Z mit Überhang). Der Spieler steuert die fallende Form per Finger horizontal und kann sie rotieren. Ziel: vollständige Reihen füllen, diese verschwinden, Punkte sammeln. Das Spielfeld ist 10 Zellen breit, 20 Zellen hoch (Zellengröße 64 px). Nächstes Stück wird als Vorschau angezeigt.

## Ablauf einer Partie
1. Startbildschirm: Titel, Highscore, Buttons „Start“, „Anleitung“, „Optionen“, „Demo“.
2. Schwierigkeitsauswahl (leicht/mittel/schwer) vor Spielstart.
3. Neues Stück spawnen oben mittig. Es fällt mit konstanter Geschwindigkeit.
4. Spieler schiebt (Wischen links/rechts) und rotiert (Tippen).
5. Stück setzt auf Boden oder auf andere Stücke auf → fest.
6. Vollständige Reihen werden gelöscht, alles darüber rutscht nach unten (Kaskaden möglich).
7. Punkte: 1 Reihe = 100, 2 = 300, 3 = 600, 4 = 1000. Level steigt alle 10 Reihen → Fallgeschwindigkeit erhöht sich.
8. Neues Stück spawnen. Wenn Spawn-Position blockiert → Game Over.
9. Game-Over-Bildschirm: Endpunktzahl, Highscore (neu markieren), Buttons „Neu“, „Menü“.

## Steuerung (ein Finger)
- **Wischen** links/rechts im unteren Drittel → Form bewegt sich zellenweise (max. 1 Zelle pro 0,1 s, Repeater).
- **Tippen** irgendwo → Form rotiert 90° im Uhrzeigersinn (Wall-Kicks: versuche 0, ±1, ±2 Zellen horizontal).
- **Halten** (long press > 0,4 s) → Hard Drop (sofort aufsetzen, Punktebonus).
- Keine Swipe-Gesten nach oben/unten nötig.

## Gewinnen und Verlieren
- **Verlieren**: Neues Stück kann nicht spawnen (Spielfeld zu hoch).
- **Gewinnen**: Level 10 erreichen (oder 100 Reihen löschen) → „Gewonnen“-Bildschirm mit Endscore, Highscore, „Neu“, „Menü“.
- Test-Kriterium: Bot muss ≥ 20 s überleben und Punkte machen; passives Spiel (keine Eingabe) verliert schnell.

## Inhalte
- **Formen (7 Basis-Typen, alle „krumm“)**: je 4–6 Zellen, keine Standard-Tetrominos.
  - Beispiel: „Krummes L“ (4 Zellen + 1 Zacke), „Loch-T“ (5 Zellen mit Loch), „Schiefes Z“ (5 Zellen), „Treppe“ (6 Zellen), „Haken“ (5 Zellen), „Block mit Überhang“ (5 Zellen), „Schlange“ (6 Zellen).
- **Schwierigkeitsgrade** (Startbildschirm wählbar):
  - Leicht: `fall_speed_base` niedrig, `level_lines` = 15, `fall_speed_max` ×2
  - Mittel: Standardwerte
  - Schwer: `fall_speed_base` hoch, `level_lines` = 5, `fall_speed_max` ×6
- **Level**: alle `level_lines` gelöschten Reihen → Level +1, Fallgeschwindigkeit × 1,08 (begrenzt auf `fall_speed_max`).
- **Highscore**: in `user://highscore.save` (ein Integer pro Schwierigkeitsgrad).

## Reiz
- **Eigene Formen** → Muskelgedächtnis aus Tetris hilft nur bedingt, frische Lernkurve.
- **Kurze Partien** (1–3 Min), ideal für Handy.
- **Code-Grafik** → knackig, klein, keine Assets.
- **Bot schaut zu** → Demo-Modus im Menü.
- **Drei Schwierigkeitsgrade** → Wiederspielwert.

## Grafikstil (alles per Code)
- Hintergrund: dunkler Farbverlauf (Code: `draw_rect` + `draw_rect_gradient`).
- Gitter: dezente Linien (1 px, Alpha 0,1).
- Formen: jede Zelle ein abgerundetes Rechteck (Radius 4), Farbe pro Formtyp (7 pastellige Farben, fest definiert).
- Ghost-Piece: Umriss der Landeposition (weiß, Alpha 0,3, Strich 2 px).
- Partikel: beim Reihenlöschen kleine Quadrate, die auffliegen und verblassen (max. 30 Partikel).
- UI: runde Buttons, Schrift `Theme.DEFAULT_FONT`, Größen 28–48.

## Sound
- Keine externen Dateien. Töne per `AudioStreamGenerator` (prozedural):
  - Move: kurzer Sinus 440 Hz, 0,05 s.
  - Rotate: Sinus 550 Hz, 0,07 s.
  - Lock: zwei Töne 330 + 440 Hz, 0,1 s.
  - Line clear: Akkord (C-E-G), 0,2 s; mehr Reihen = höherer Akkord.
  - Game Over: absteigender Dreiklang, 0,5 s.
  - Win: aufsteigender Dreiklang, 0,5 s.
- Lautstärke per Slider im Menü (0–1), in `user://settings.save`.

## Bildschirme (alle per Code, keine .tscn)
1. **MainMenu**: Titel, Highscores (3 Schwierigkeitsgrade), Buttons „Start“, „Anleitung“, „Optionen“, „Demo“.
2. **DifficultySelect**: Drei Buttons „Leicht“, „Mittel“, „Schwer“, „Zurück“.
3. **Instructions**: Spielregeln, Steuerung, „Zurück“.
4. **Game**: Spielfeld, Seitenleiste (Score, Level, Nächstes Stück, Hold), Pause-Overlay.
5. **Pause**: „Weiter“, „Neustart“, „Menü“.
6. **GameOver**: „Game Over“, Endscore, Highscore (neu markieren), Buttons „Neu“, „Menü“.
7. **Win**: „Gewonnen!“, Endscore, Highscore, Buttons „Neu“, „Menü“.
8. **Options**: Lautstärke-Slider (0–1), „Zurück“.

## Aufbau der Skripte (≤ 500 Zeilen pro Datei)
- `scripts/sim.gd` – reine Logik: `Sim.new(cfg)`, `step(delta)`, `move(dir)`, `rotate()`, `hard_drop()`, `hold()`, Eigenschaften: `field`, `current`, `next`, `held`, `can_hold`, `score`, `level`, `lines`, `status`, `rng` (deterministisch, Seed aus Config).
- `scripts/bot.gd` – `Bot.act(sim)`: einfacher Heuristik-Bot (bewertet alle Rotationen + X-Positionen nach Höhenunterschied, Löcher, vollständige Reihen).
- `scripts/main.gd` – Einstieg, Bildschirm-Manager, Input-Routing, Zeichnen (`_draw` pro Bildschirm), Sound-Generator.
- `scripts/shapes.gd` – Konstanten: Form-Definitionen (Array[Vector2i]), Farben, Spawn-Orientierung, Rotationstabellen (Wall-Kicks).
- `scripts/ui.gd` – Hilfsfunktionen: Buttons zeichnen/prüfen, Slider, Popups.
- `scripts/audio.gd` – `Audio` Klasse (kein Autoload): `play_move()`, `play_rotate()`, `play_lock()`, `play_clear(lines)`, `play_gameover()`, `play_win()`, `set_volume(v)`. Töne prozedural via `AudioStreamGenerator`.
- `data/balance.json` – Zahlenwerte: `fall_speed_base`, `fall_speed_max`, `level_lines`, `spawn_x`, `spawn_y`, `move_repeat_delay`, `hard_drop_bonus`, `line_scores`, `seed`, `win_level`, `win_lines`, `difficulty_presets`.
- `main.tscn` – bleibt unverändert (nur Node2D + main.gd).

## Technische Grenzen (Vertrag)
- `Sim.new(cfg)`, `step(delta)`, `score`, `status` (`"playing" | "won" | "lost"`), deterministisch.
- `Bot.act(sim)` kann gewinnen.
- Änderbar: `scripts/*.gd`, `data/`, `main.tscn`, `PLAN.md`, `BACKLOG.md`, `game.json`.
- Keine weiteren `.tscn`, kein `scenes/`, keine externen Assets.
- Dateien nicht löschen/umbenennen. `tests/` unveränderlich.