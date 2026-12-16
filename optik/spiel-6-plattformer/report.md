# Optik-Pruefung durch die Bild-KI

## Startbildschirm

FEHLER:
- (Oben links) Statusanzeigen "Kristalle 0 / 12", "Leben: 3", "Etappe 1/3" haben geringen Kontrast und sind schlecht lesbar.
- (Mitte oben) Steuerungstexte "WASD: laufen", "Maus: umsehen", "Leertaste" sind PC-spezifisch und widersprechen der angekündigten Touch-Steuerung (unten links "Stick", "Tippen").

IDEEN:
- Kontrast der Statusanzeigen oben links erhöhen (z. B. weiße Schrift).
- PC-Steuerungstexte entfernen oder durch Touch-Icons ersetzen, um Konsistenz mit dem unteren Bereich herzustellen.

## Laufendes Spiel

FEHLER:
- Oben links: Text "Kristalle 28 / 12" ist logisch falsch (mehr gesammelt als insgesamt verfuegbar).
- Unten rechts: Gelbes UI-Element ist am Bildrand abgeschnitten.
- Unten: Steuerungstext steht direkt am unteren Bildrand und ist teils abgeschnitten.
- Hintergrund: Einfarbiger, leerer Himmel ohne Details.

IDEEN:
- Hintergrund mit einfachen Wolken oder einem Farbverlauf aufwerten.
- UI-Elemente am unteren Rand vom Bildrand abstandhalten.

## Laufendes Spiel (zweite Kameraansicht)

FEHLER:
- Text "Kristalle 29 / 12" wirkt wie fehlerhafter Zähler (oben links)
- Text "Stick: laufen..." nennt PC-Steuerung statt reiner Touch-Bedienung (unten links)
- Himmel ist komplett einfarbig und leer (Hintergrund)

IDEEN:
- Wolken oder einen Farbverlauf in den Himmel einfügen
- UI-Texte mit einem dezenten Hintergrund oder Schatten versehen

## Pausenmenue

FEHLER:
- Unlesbarer Text ("Kristalle 29 / 12", "Leben: 2", "Etappe 1/3") oben links wegen zu geringem Kontrast zum dunklen Hintergrund.
- Unlesbarer Text ("Sticks laufen | Tippen springen | Zwischen: Kamera") unten links wegen zu geringem Kontrast.
- Sehr dunkler, kontrastarmer Bildbereich links (UI und Hintergrund).
- Pause-Symbol-Button (||) oben rechts ist trotz geöffnetem Pausenmenü sichtbar.

IDEEN:
- Halbtransparentes dunkles Overlay über den Spielhintergrund legen, um Menü und Text besser lesbar zu machen.
- "Einstellungen"-Button farblich stärker vom Hintergrund abheben (z. B. durch Schatten oder Rahmen).

## Spielende (verloren)

FEHLER:
- Zu dunkle, kaum lesbare HUD-Texte (Kristalle, Leben, Etappe) und Steuerungshinweise auf der linken Bildseite.
- "Bestwert: 0" und "Bestzeit: 999s" in der Statistikzeile wirken wie uninitialisierte technische Platzhalterwerte (Bildmitte).
- Sehr dunkler, fast einfarbiger Hintergrund, die 3D-Spielwelt ist kaum erkennbar.

IDEEN:
- HUD- und Menütexte links heller gestalten oder mit einem dezenten Hintergrund unterlegen für besseren Kontrast.
- Platzhalterwerte wie "999s" durch tatsächliche Bestwerte oder Bindestriche ersetzen.
