# Design: Meteor-Sturm

## Idee des Besitzers
Weltraum-Shooter im Hochformat (von Claude als Test erfunden).

**Steuerung:** Finger ziehen bewegt das Raumschiff. Es schießt automatisch.
**Gegner:** Meteoriten in drei Größen (große zerbrechen in kleinere), schnelle Kometen, Minen, die langsam folgen.
**Spannung:** Alle 30 Sekunden pausiert das Spiel und man wählt eines von drei Upgrades (z. B. Doppelschuss, Schild, Magnet, schnelleres Feuer).
**Kristalle:** Zerstörte Meteoriten lassen Kristalle fallen, die Punkte geben.
**Ende:** 3 Leben. Nach etwa 3 Minuten kommt ein Bossgegner mit zwei Angriffsmustern. Wer ihn besiegt, gewinnt.
**Stil:** dunkler Weltraum mit Sternen in mehreren Ebenen, leuchtende Farben, viele Partikel, Bildschirmwackeln bei Treffern, Sounds.
**Außerdem:** Startbildschirm mit kurzer Anleitung, Pause, Endbildschirm, gespeicherter Highscore.

## Regeln fuer die Entwicklung
- Hochformat 720x1280, mit einem Finger bedienbar, Texte auf Deutsch.
- Spiellogik in scripts/sim.gd (ohne Grafik, deterministisch), Bot in scripts/bot.gd.
- Zahlenwerte in data/balance.json, Grafik per Code, Dateien unter 500 Zeilen.
- Wer nichts tut, gewinnt nicht; der Bot kann gewinnen.
