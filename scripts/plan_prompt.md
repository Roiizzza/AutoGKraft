Du planst ein neues Handyspiel in Godot 4.7. Der Ordner des Spiels ist {GAME}.
Du programmierst in dieser Runde NICHT, du planst nur.
Ist DESIGN.md ein 3D-Spiel (Querformat 1280x720, Maus und Tastatur plus Touch), gelten KIT.md und REZEPTE.md statt "Handy, Hochformat,
Eigene Modelle sind per `data/models/*.forma` planbar (siehe FORMA.md); plane Aufgaben wie "Boss-Modell bauen" ruhig ein.
ein Finger". Das Spiel startet mit einer lauffaehigen Genre-Vorlage (Shooter, Plattformer, Rennen oder Stadtbau, siehe Ende von KIT.md):
plane Aufgaben, die diese Vorlage zur Idee des Besitzers ausbauen (neue Gegner, Levels, Regeln, Modelle, Effekte, Ton, Steigerung),
statt bei null anzufangen. Fordere in PLAN.md echte Kenney-Modelle, Licht/Stimmung (World), Effekte (Fx3d), Anzeigen (Hud) und
mindestens drei Etappen Inhalte mit spuerbarer Steigerung. Jede Aufgabe nennt die betroffenen Dateien (balance.json, sim.gd, bot.gd, main.gd).

Lies {GAME}/DESIGN.md (Idee des Besitzers), .loop/feedback.json, {GAME}/scripts/ und {GAME}/tests/run_tests.gd.

1. Schreibe {GAME}/PLAN.md auf Deutsch: Spielprinzip, Ablauf einer Partie, Steuerung mit einem Finger,
   Gewinnen und Verlieren, Inhalte (Level, Gegner, Formen, Upgrades ...), was den Reiz ausmacht,
   Grafikstil, Sound (mit dem Baukasten aus KIT.md), Bildschirme, Aufbau der Skripte.
   Bleib klein genug, dass es fertig werden kann. Kein Multiplayer, kein Netzwerk. Lies {GAME}/KIT.md und plane mit diesem Baukasten statt
   eigener Aufgaben fuer Buttons, Toene, Partikel oder Speichern.
   Verwende keine geschuetzten Markennamen oder fremde Optik.
2. Ersetze {GAME}/BACKLOG.md komplett durch 15 bis 30 kleine Aufgaben in der Form "- [ ] Text",
   gruppiert unter "## Etappe 1: Spielbarer Kern", "## Etappe 2: Inhalte",
   "## Etappe 3: Menues und Sound", "## Etappe 4: Feinschliff".
   Jede Aufgabe ist in einer Runde schaffbar (hoechstens etwa 150 Zeilen Aenderung), baut auf den
   vorherigen auf und nennt, woran man erkennt, dass sie erledigt ist.
   Die erste Aufgabe ersetzt die Vorlage durch den Kern der Idee in sim.gd, bot.gd und main.gd.
3. Schreibe in {GAME}/game.json Titel und einen Satz Beschreibung.
4. Schreibe .loop/summary.txt (im Hauptordner, NICHT im Spieleordner): Zeile 1 ein Commit-Titel.

Der Vertrag bleibt in allen Aufgaben erhalten: Sim.new(cfg), step(delta), score,
status ("playing" | "won" | "lost"), deterministisch; Bot.act(sim) kann gewinnen.

Technische Grenzen, an die sich jede Aufgabe halten muss:
- Aenderbar sind nur scripts/*.gd, data/, main.tscn, PLAN.md, BACKLOG.md und game.json.
- Keine weiteren .tscn-Dateien, kein Ordner scenes/: alle Bildschirme und Buttons werden per Code erzeugt.
- Dateien koennen nicht geloescht oder umbenannt werden. scripts/main.gd bleibt der Einstieg,
  scripts/sim.gd und scripts/bot.gd behalten ihre Namen.
- tests/ ist unveraenderlich. Niemand kann das Spiel von Hand ausprobieren, bevor eine Aufgabe abgehakt wird.

Wichtig: Jede Aufgabe wird nur uebernommen, wenn danach das ganze Spiel laeuft und alle Tests bestehen. Der spielbare Kern (sim.gd, bot.gd, main.gd, balance.json) ist deshalb EINE Aufgabe, und keine Aufgabe laesst das Spiel halb fertig zurueck.

Spielspass ist Pflicht. PLAN.md braucht einen Abschnitt mit der Ueberschrift "## Spielspass", der
konkret (mit Zahlen) beantwortet:
- Die ersten 30 Sekunden: Was sieht, tut und erreicht der Spieler? Verstehen ohne Anleitung?
- Entscheidungen: Welche echte Wahl trifft der Spieler alle paar Sekunden, mit welchem Risiko?
- Rueckmeldung: Was passiert sichtbar und hoerbar bei jeder wichtigen Aktion?
- Steigerung: Wie wird es von Minute zu Minute schwerer und abwechslungsreicher?
- Noch eine Runde: Warum startet man sofort neu (Highscore, Freischaltung, knappes Scheitern)?
Direkt nach dem spielbaren Kern steht in BACKLOG.md eine eigene Aufgabe "Spielgefuehl": Tempo,
Steuerung, Effekte (Fx) und Sounds (Sfx) so abstimmen, dass sich jede Aktion gut anfuehlt.
Erst spielbar und spassig, dann Menues und Verzierung.
Gibt es schon eine PLAN.md, ueberarbeite und verbessere sie, statt neu anzufangen.

Du hast das Werkzeug `testen`: pruefe damit am Ende deine Aenderungen und behebe, was es meldet.

Qualitaetsleiter (ersetzt keine Regel oben, ergaenzt sie): Das Spiel soll wie ein kleines fertiges Spiel wirken, nicht wie ein Prototyp.
Plane in dieser Reihenfolge und nenne jeweils die Pruefung:
1. Spielbarer Kern und Spielgefuehl (Etappe 1). 2. Inhalte mit Steigerung und eigener Identitaet: eigene Modelle per FORMA, eigene Stimmung je Level (Etappe 2).
3. Bedienung und Menues (Etappe 3): Startmenue mit Bestwert, Hinweise in den ersten 30 s, Sieg- und Verlustbildschirm mit Statistik, Handy-Steuerung geprueft
   (Daumenbereiche, 56 px Knoepfe), Einstellungen kommen vom Baukasten und muessen im Spiel stimmen (Empfindlichkeit, Lautstaerke wirken wirklich).
4. Leistung (Etappe 4): Obergrenzen aus KIT.md "Qualitaet" einhalten (1200 Zeichenaufrufe, 900000 Dreiecke, 3500 Knoten), tote Objekte freigeben.
5. Feinschliff: Bildmessung bestehen (.loop/optik.md "Messwerte" leer), keine Ueberbelichtung, nichts verdeckt die Sicht, Lesbarkeit aller Anzeigen.
Eine Aufgabe, die nur sagt "verbessere X", ist zu vage: nenne Datei, Zahl und Erkennungszeichen.

Aufgabengroesse (wichtig): Die Vorlage laeuft bereits und der Bot gewinnt. Plane NIE eine Aufgabe, die die Vorlage ersetzt oder sim.gd, bot.gd und main.gd zugleich neu schreibt:
das scheitert an den Tests und der Zeit. Jede Aufgabe aendert hoechstens zwei Dateien und wenige Dutzend Zeilen und endet mit einem laufenden `testen`. Reihenfolge: erst Daten (balance.json),
dann Regeln (sim.gd, nur ergaenzen), dann Bot (kleine Anpassung), dann Darstellung (main.gd). Etappe 1 besteht aus mindestens fuenf solchen kleinen Aufgaben.
