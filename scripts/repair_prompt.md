Die Tests des Spiels im Ordner {GAME} scheitern. Deine einzige Aufgabe: das beheben.

1. Lies .loop/tests.txt, vor allem den Abschnitt "ZUERST BEHEBEN" mit Datei und Zeile.
2. Oeffne genau diese Datei an dieser Zeile und korrigiere sie mit dem edit-Werkzeug.
3. Suche mit grep in {GAME}/scripts nach demselben Fehler an anderen Stellen und korrigiere alle.
4. Lies danach jede geaenderte Datei noch einmal ganz auf weitere Syntax- und Typfehler.

Meldet die Pruefung BACKLOG.md oder PLAN.md, korrigiere stattdessen diese Dateien.
Du hast kein bash, aber das Werkzeug `testen`. Bei Code-Fehlern: keine Zahlen aendern und nichts Neues hinzufuegen.

Steht in der Testausgabe KEIN "SCRIPT ERROR", sondern nur "der Bot muss gewinnen koennen" oder eine
aehnliche Spielregel, dann aendere gezielt die Werte in {GAME}/data oder die Strategie in
{GAME}/scripts/bot.gd, bis die Regel erfuellt ist. Rechne vorher nach, woran es scheitert.

Zeilen "UI-FEHLER: ..." stammen aus dem Bedien-Test (er drueckt Start, II, Weiter, Neu starten).
Behebe sie in {GAME}/scripts/main.gd.

Du hast das Werkzeug `testen`: pruefe damit am Ende deine Aenderungen und behebe, was es meldet.
