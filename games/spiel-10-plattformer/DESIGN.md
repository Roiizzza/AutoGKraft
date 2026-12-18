# Design: Spiel 10

## Idee des Besitzers
Genre: plattformer

Freie Hand: Denk dir selbst eine Spielidee aus (Thema, Welt, Gegner oder Hindernisse, Regeln) und baue sie so ausgereift wie du kannst. Bereits vorhanden und NICHT zu wiederholen: Meteor-Sturm, Kristall-Kavernen, Sternenstaub-Jäger, Canyon-Rally, Sternenposten, Prisma Arena, Wolken-Springer, spiel-7-rennen, Mini-Stadt, Hafen der Verlorenen.
Anspruch: wie ein kleines fertiges Handyspiel aus dem Store. Pflicht: Startmenue, Einstellungen, Pause, Sieg- und Verlustbildschirm, klare Bedienung auf Handy und Computer, ausgewogene Schwierigkeit, Steigerung, Sound, Effekte, eigene Modelle per FORMA.md, gute Lesbarkeit der Anzeigen, flache Last (siehe KIT.md Abschnitt Qualitaet).

## Regeln fuer die Entwicklung
- 3D-Spiel im Querformat 1280x720 (Maus und Tastatur plus Touch), Ausgangspunkt: Vorlage "plattformer". Lies KIT.md, REZEPTE.md und FORMA.md: sie beschreiben Baukasten, Modelle (Kenney, lizenzfrei), Rezepte und eigene Modelle per Skript. Texte auf Deutsch.
- Das Spiel soll ausgereift wirken: echte 3D-Modelle, Licht und Schatten, Effekte, Ton, Anzeigen, Steigerung, Gegner/Hindernisse mit Abwechslung.
- Spiellogik in scripts/sim.gd (ohne Grafik, deterministisch), Bot in scripts/bot.gd.
- Zahlenwerte in data/balance.json, Grafik per Code, Dateien unter 500 Zeilen.
- Wer nichts tut, gewinnt nicht; der Bot kann gewinnen.
