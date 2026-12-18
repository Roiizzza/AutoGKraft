# Optik-Pruefung durch die Bild-KI

## Startbildschirm

FEHLER:
- keine

IDEEN:
- Icons zu den vier Haupt-Buttons hinzufügen (z. B. Play-Symbol bei "Start").
- Hintergrund mit einem dezenten Muster oder Farbverlauf auflockern, statt einfarbig dunkelgrau.

## Laufendes Spiel

FEHLER:
- Buttons "Wohnturm 220" und "Park 40" berühren sich ohne sichtbaren Abstand (unten, Mitte)
- Spielfeld-Hintergrund ist komplett leer, kein 12x12-Gitter sichtbar (Mitte des Bildes)

IDEEN:
- Zwischen den unteren Werkzeug-Buttons sichtbare Abstände einfügen
- Dezentes Gitter im Spielfeld-Hintergrund anzeigen

## Pausenmenue

FEHLER:
- Pauseknopf (zwei senkrechte Striche) rechts oben sichtbar, obwohl das Pausenmenü geöffnet ist (Ort: oben rechts).

IDEEN:
- Zwischenraum zwischen den Menü-Buttons vergrößern für klarere Trennung.
- Schriftfarbe der hellgrauen Buttons ("Gitter aus", "Einstellungen") dunkler wählen für besseren Kontrast.

## Spielende (verloren)

FEHLER:
- Oben rechts: Pause-Button sichtbar, sollte laut Spezifikation im Menü ausgeblendet sein.
- Unten links: Tutorial-Text „Schritt 9/3: Öffne Laden...“ auf dem Niederlage-Bildschirm platziert.
- Oben links: HUD-Texte (Geld, Einwohner, Zeit) dunkel auf dunklem Grund, schlecht lesbar.
- Unten: Gebäude-Leiste (Straße, Haus, Laden...) hat geringen Kontrast, Texte kaum lesbar.

IDEEN:
- Endbildschirm-Overlay vollständig abdunkeln (90% Deckung), damit Hintergrund-UI verschwindet.
- Schriftfarbe der HUD- und Leisten-Texte für besseren Kontrast helleren Grund geben.
