# Optik-Pruefung durch die Bild-KI

## Startbildschirm

FEHLER:
- (falscher Text: "Bauue" statt "Baue", Ort: Beschreibungstext unter dem Titel)
- (abgeschnittenes UI-Element: dunkle grüne Leiste, Ort: oberer linker Bildrand)

IDEEN:
- Rechtschreibfehler im Beschreibungstext korrigieren.
- Hintergrund mit einer dezenten Textur oder Illustration versehen.

## Laufendes Spiel

FEHLER:
- Fortschrittsbalken oben links hat keinen sichtbaren Randabstand zum oberen Bildrand.
- Spielfeld ist komplett leer, kein 12x12-Gitter oder Gebäude sichtbar.

IDEEN:
- Gitter-Linien im Hintergrund dezent anzeigen.
- Fortschrittsbalken mit einem kleinen Abstand zum oberen Bildrand platzieren.

## Pausenmenue

FEHLER:
- Pauseknopf oben rechts sichtbar (sollte im Pausemenü ausgeblendet sein)
- Werkzeugleiste am unteren Rand abgeschnitten (z. B. "Straße 10")
- Text "Einwohner-Zuwachs: 8.5/s" links oben sehr klein und schlecht lesbar

IDEEN:
- HUD-Infos links mit dunklem Hintergrund hinterlegen für besseren Kontrast
- Abstand zwischen den Menü-Buttons leicht vergrößern

## Spielende (verloren)

FEHLER:
- Oben links: HUD-Texte (Geld, Einwohner, Zeit, Modus, Zuwachs) sind dunkelgrau auf schwarzem Grund, kaum lesbar.
- Unten: Gebäudekosten-Leiste (Straße 10, Haus 50, Laden 120...) ist sehr dunkel und schlecht lesbar.
- Oben rechts: Pause-Button ist trotz Niederlage-Bildschirm sichtbar.
- Unten links: Tutorial-Text "Schritt 9/9: Eröffne Laden..." ist im Endbildschirm sichtbar.

IDEEN:
- Endbildschirm-Overlay komplett abdunkeln (90% Deckung), um Hintergrund-UI auszublenden.
- Auf dem Endbildschirm verbrauchte und verbleibende Zeit explizit anzeigen.
