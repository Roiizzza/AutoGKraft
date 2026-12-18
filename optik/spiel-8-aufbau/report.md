# Optik-Pruefung durch die Bild-KI

## Startbildschirm

FEHLER:
- Oben links: Ein grüner Balken ist am linken Bildrand abgeschnitten.
- Oben rechts: Ein Pauseknopf ist auf dem Startbildschirm sichtbar.
- Mitte: Bei den Schwierigkeitsgraden stehen nur "---" statt Zeiten (leere Anzeige).

IDEEN:
- Den abgeschnittenen Balken oben links entfernen oder vollständig anzeigen.
- Den Pauseknopf vom Startbildschirm entfernen.

## Laufendes Spiel

FEHLER:
- Fortschrittsbalken oben links beginnt direkt am Bildrand (fehlender Randabstand)
- Spielfeld ist leer, obwohl Einwohner (35 / 80) angezeigt werden (fehlende Gebäudeanzeige)

IDEEN:
- Gitterlinien im Spielfeld dezent sichtbar machen
- Tutorial-Text unten links in ein leicht abgedunkeltes Feld setzen

## Pausenmenue

FEHLER:
- Oben rechts ist ein Pauseknopf (`||`) sichtbar, obwohl er im Pausemenü ausgeblendet sein sollte.

IDEEN:
- Pauseknopf oben rechts ausblenden.
- Hintergrund des Menüs etwas dunkler abdunkeln für besseren Fokus auf die Buttons.

## Spielende (verloren)

FEHLER:
- Widersprüchliche Texte: Links "Einwohner: 55 / 80", in der Mitte "Einwohner: 35 / 80" (Ort: links oben und Bildmitte).
- Technischer Text: "Schritt 9/3" ist logisch inkonsistent (Ort: unten links).
- Sichtbarer Pause-Button (II) auf dem Endbildschirm (Ort: oben rechts).
- Abgeschnittener grüner Balken am oberen Rand (Ort: oben links).

IDEEN:
- HUD-Text links oben (z. B. "Geld: 32") heller gestalten für bessere Lesbarkeit auf dunklem Grund.
- Auf dem Endbildschirm "verbrauchte und verbleibende Zeit" separat ausweisen.
