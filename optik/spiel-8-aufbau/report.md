# Optik-Pruefung durch die Bild-KI

## Startbildschirm

FEHLER:
- UI-Text oben links (Geld, Einwohner, Zeit, Schwierigkeit) ist zu dunkel und kaum lesbar.
- Pause-Symbol oben rechts ist kaum sichtbar wegen zu dunkler Gestaltung.

IDEEN:
- Einen semi-transparenten Hintergrund hinter den UI-Texten oben links einfügen.
- Den Pause-Button oben rechts kontrastreicher gestalten (z. B. heller Rahmen oder Symbol).

## Laufendes Spiel

FEHLER:
- Überlappend: Das Tutorial-Fenster "Schritt 1/3" überlagert das Spielraster und die linken Steuerungsknöpfe (Mitte/Links).
- Abgeschnitten: Der rechte Pfeil-Button neben "Schwierigkeitsgrad: Normal" ist am linken Bildrand abgeschnitten (Links).
- Zu dunkel: Die Hintergrundflächen in den Ecken sind fast schwarz und kaum unterscheidbar (Ecken).

IDEEN:
- Tutorial-Fenster halbtransparenter gestalten, damit das Spiel darunter erkennbar bleibt.
- Kontrast der dunklen Hintergrundflächen erhöhen für bessere Lesbarkeit der UI.

## Pausenmenue

FEHLER:
- Text oben links (Geld, Einwohner, Zeit, Schwierigkeitsgrad) ist dunkelgrau auf schwarzem Hintergrund kaum lesbar (obere linke Ecke).

IDEEN:
- Text oben links in Weiß oder mit semi-transparentem Hintergrund hinterlegen.
- Spielhintergrund im Pausenmenü zusätzlich abdunkeln, um Kontrast zu den Menü-Elementen zu erhöhen.

## Spielende (verloren)

FEHLER:
- (falsche oder technische Texte) "Verbrauchte Zeit: 15 s" und "Verbleibende Zeit: 584 s" widersprechen der Meldung "Zeit abgelaufen".
- (fehlende Anzeige / logischer Fehler) Bei abgelaufener Zeit sollte die verbleibende Zeit 0 sein.
- (Pause-Button sichtbar) Oben rechts ist ein Pauseknopf im Game-Over-Bildschirm zu sehen.
- (unlesbarer Text auf hellem/dunklem Grund) Die Spielstatistiken oben links (Geld, Einwohner, Zeit, Schwierigkeit) haben geringen Kontrast zum dunklen Hintergrund.

IDEEN:
- Einheitlicheres, dunkleres Hintergrund-Overlay für bessere Lesbarkeit der Statistiken.
- Verbleibende Zeit bei Spielende auf 0 setzen oder ausblenden, um Verwirrung zu vermeiden.
