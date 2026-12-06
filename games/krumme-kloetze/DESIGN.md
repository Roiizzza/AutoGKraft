# Design: Krumme Klötze

## Idee des Besitzers
Ein Puzzle mit fallenden Blöcken (Spielprinzip wie bei Tetris), aber mit komischen Formen. Eigener Name und eigene Optik.

(Ursprüngliche Idee: "Tetris mit komischen formen." Der Titel wurde geändert, weil Tetris eine geschützte Marke ist.)

## Regeln fuer die Entwicklung
- Hochformat 720x1280, mit einem Finger bedienbar, Texte auf Deutsch.
- Spiellogik in scripts/sim.gd (ohne Grafik, deterministisch), Bot in scripts/bot.gd.
- Zahlenwerte in data/balance.json, Grafik per Code, Dateien unter 500 Zeilen.
- Wer nichts tut, gewinnt nicht; der Bot kann gewinnen.
