# Design: Tower Defense fuers Handy

## Ziel
Ein fast fertiges, kleines Spiel: Hochformat, Bedienung mit einem Finger, eine Partie dauert 5 bis 10 Minuten.
Sprache im Spiel: Deutsch.

## Regeln fuer die Entwicklung
- Spiellogik in `src/scripts/sim.gd` (ohne Grafik, deterministisch, kein Zufall ohne festen Seed).
- Darstellung und Eingabe getrennt davon; Zahlenwerte in `src/data/balance.json`.
- Grafik wird per Code gezeichnet, solange es keine Assets gibt.
- Dateien unter 500 Zeilen.
- Der Vertrag in der Kopfzeile von `sim.gd` bleibt erhalten, sonst schlagen die Tests fehl.

## Balance-Ziele
- Wer nichts baut oder nur zwei Tuerme stellt, verliert.
- Gute Spieler gewinnen, verlieren dabei aber einige Leben (Ziel: der kluge Bot behaelt 3 bis 7 von 10).
