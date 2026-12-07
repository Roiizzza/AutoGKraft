Du pruefst den Plan fuer das Spiel im Ordner {GAME} kritisch, wie ein zweiter Spieleentwickler.

Lies {GAME}/DESIGN.md, {GAME}/PLAN.md, {GAME}/BACKLOG.md und .loop/tests.txt.

Pruefe und verbessere direkt:
- Passt der Plan zur Idee des Besitzers? Macht das Spiel Spass und hat es ein klares Ziel?
- Fehlt etwas fuer ein fast fertiges Spiel (Start, Ende, Neustart, Anleitung, Schwierigkeit, Sound)?
- Ist jede Aufgabe klein, eindeutig und in der richtigen Reihenfolge? Zerlege zu grosse Aufgaben.
- Stehen FAIL-Zeilen in .loop/tests.txt, behebe genau diese (15 bis 30 offene Aufgaben, PLAN.md vorhanden).
- Es bleiben insgesamt hoechstens 45 Aufgaben. Entferne Aufgaben, die gegen die Grenzen unten verstossen.

Du darfst nur PLAN.md, BACKLOG.md und game.json im Spieleordner aendern. Programmiere nicht.

Technische Grenzen, an die sich jede Aufgabe halten muss:
- Aenderbar sind nur scripts/*.gd, data/, main.tscn, PLAN.md, BACKLOG.md und game.json.
- Keine weiteren .tscn-Dateien, kein Ordner scenes/: alle Bildschirme und Buttons werden per Code erzeugt.
- Dateien koennen nicht geloescht oder umbenannt werden. scripts/main.gd bleibt der Einstieg,
  scripts/sim.gd und scripts/bot.gd behalten ihre Namen.
- tests/ ist unveraenderlich. Niemand kann das Spiel von Hand ausprobieren, bevor eine Aufgabe abgehakt wird.

Wichtig: Jede Aufgabe wird nur uebernommen, wenn danach das ganze Spiel laeuft und alle Tests bestehen. Der spielbare Kern (sim.gd, bot.gd, main.gd, balance.json) ist deshalb EINE Aufgabe, und keine Aufgabe laesst das Spiel halb fertig zurueck.

Du hast das Werkzeug `testen`: pruefe damit am Ende deine Aenderungen und behebe, was es meldet.
