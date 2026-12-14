# Optik-Pruefung durch die Bild-KI

## Startbildschirm

FEHLER:
- Unten links ist Text am unteren Bildrand abgeschnitten ("Leertaste: springen...").
- Oben links sind Spielanzeigen ("Münzen 0 / 22", "Leben 3") im Startmenü sichtbar.
- Der Text unten links ist sehr klein und kaum lesbar.

IDEEN:
- Menü-Hintergrund stärker abdunkeln für besseren Textkontrast.
- Abgeschnittene Steuerungstexte entfernen oder zentral im Menü platzieren.

## Laufendes Spiel

FEHLER:
- (oben links) Münzen 24 / 22 (falscher Zählerstand, gesammelt mehr als Gesamtzahl)
- (unten links) Leertaste: springen V: Kamera Shift: rennen (technische Tastatur-Texte trotz angekündigter Touch-Steuerung)
- (Hintergrund) leerer, einfarbiger Himmel

IDEEN:
- Hintergrund mit einfachen Wolken oder einem dezenten Farbverlauf auflockern.
- Münzzähler-Logik auf konsistente Werte prüfen (z. B. 22 / 22).

## Laufendes Spiel (zweite Kameraansicht)

FEHLER:
- Münzen 25 / 22 (falscher Wert, mehr gesammelt als Maximum), oben links.
- Einfarbiger, leerer Himmel ohne Wolken oder Details, Hintergrund.
- Weißer Würfel schwebt ohne Unterstützung im leeren Raum, unten links.
- Technischer Steuerungstext ("Leertaste: springen...") ist im Spielbild sichtbar, unten links.

IDEEN:
- Himmel mit Wolken oder Farbverlauf gestalten.
- Debug-Steuerungstext im fertigen Spiel ausblenden.

## Pausenmenue

FEHLER:
- (oben links: "Münzen 25 / 22" zeigt einen höheren Wert als das Maximum an)
- (unten links: Tastenbelegungen wie "Leertaste" und "Shift" sind technische Texte, die nicht zur Touch-Steuerung passen)
IDEEN:
- (Hintergrund des Spiels stärker abdunkeln, um die Lesbarkeit des Menüs zu verbessern)
- (Buttons mit einem leichten Schatten oder 3D-Effekt versehen, um die Interaktivität hervorzuheben)

## Spielende (verloren)

FEHLER:
- Oben links: "Münzen 25 / 22" (inkonsistenter Wert, mehr gesammelt als Maximum)
- Unten links: PC-Tastenhinweise ("Leertaste", "Shift") obwohl Touch-Steuerung utisiert werden soll (unpassender Text)
- Gesamter Hintergrund stark abgedunkelt (zu dunkel)

IDEEN:
- Hintergrund-Overlay heller gestalten für besseren Kontrast
- PC-Tastenhinweise entfernen oder durch Touch-Symbole ersetzen
