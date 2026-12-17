# Optik-Pruefung durch die Bild-KI

## Startbildschirm

FEHLER:
- Oben links sind Spielwerte (Geld, Einwohner, Zeit) und Steuerpfeile sichtbar, obwohl es sich um den Startbildschirm handelt.
- Oben rechts ist ein Pause-Button sichtbar, obwohl das Spiel noch nicht gestartet ist.
- Unten ist eine Leiste mit Bau-Buttons (Straße, Haus, etc.) sichtbar, die das Menü überlagert.

IDEEN:
- Blende Spielwerte, Steuerpfeile und Bau-Leiste erst nach Klick auf "Spielen" ein.
- Entferne den Pause-Button vom Startbildschirm.

## Laufendes Spiel

FEHLER:
- Oben links unter "Zeit 585 s": Textzeile ist abgeschnitten und unlesbar.

IDEEN:
- Der gelbe Tutorial-Pfeil ist sehr groß und verdeckt einen Teil der Fahrbahn.
- Das Spielfeld-Hintergrund ist sehr einfarbig; mehr Boden-Textur oder Farbabstufung für Tiefe.

## Pausenmenue

FEHLER:
- Rechts oben ist ein Pause-Button ("||") sichtbar, obwohl das Spiel bereits pausiert ist.
IDEEN:
- Der Button "Tutorial überspringen" ist grau und wenig kontrastreich; er könnte farblich hervorgehoben werden.
- Die Menü-Buttons enthalten nur Text; ergänzende Icons könnten die Erkennbarkeit verbessern.

## Spielende (verloren)

FEHLER:
- Rechts im Hintergrund ist der verblasste Tutorial-Text "1/3 Bau hier eine Straße" sichtbar, während das Game-Over-Menü geöffnet ist.
- In der Mitte steht "Zeit abgelaufen", direkt darunter aber widersprüchlich "Zeit: 15 s".
- Unten ist die Leiste mit Bausteinen ("Straße 10", "Haus 50" usw.) während des Endbildschirms sichtbar.
- Unten ist der Button "Tutorial überspringen" sichtbar, obwohl das Spiel beendet ist.

IDEEN:
- Den Hintergrund komplett abdunkeln oder ausblenden, damit Spiel-UI und Tutorial-Texte im Game-Over-Menü nicht stören.
- Die widersprüchliche Zeitangabe "Zeit: 15 s" unter "Zeit abgelaufen" entfernen oder korrigieren.
