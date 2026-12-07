# Optik-Pruefung durch die Bild-KI

## Startbildschirm

FEHLER:
- Unten links: Steuerungstext ist auf dunklem Grund kaum lesbar.
- Oben links: In-Game-HUD ("Abschüsse 0 / 50", "Welle 1") ist im Startmenü sichtbar.
- Oben rechts: Pause-Symbol ist im Startmenü sichtbar.

IDEEN:
- Menü-Hintergrund stärker abdunkeln für besseren Textkontrast.
- Duplizierten, schlecht lesbaren Steuerungstext unten links entfernen.

## Laufendes Spiel

FEHLER:
- (abgeschnittener grüner Fortschrittsbalken oben links)
- (schwebende blaue Würfel ohne sichtbare Stütze oben links und mittig)
- (technischer Text mit Tastenbelegung unten links)

IDEEN:
- (grüner Balken komplett ins Bild rücken)
- (technischen Text unten links entfernen)

## Laufendes Spiel (zweite Kameraansicht)

FEHLER:
- Schwebender weißer Block in der Luft (oben rechts)
- Einfarbiger, leerer Himmel (oberer Bildbereich)
- Technischer Debug-Text unten links ("V: Kamera...")

IDEEN:
- Himmel mit Wolken oder Farbverlauf gestalten
- Steuerungstext unten links entfernen

## Pausenmenue

FEHLER:
- Oben links: Grüne Leiste am oberen Bildrand abgeschnitten.
- Oben links: Text "Abschüsse 7 / 50" und "Welle 1" schlecht lesbar wegen geringem Kontrast auf dunklem Grund.
- Unten links: Technischer Steuerungstext ("V: Kamera...") sichtbar und kaum lesbar.
- Untere Mitte: Charakterkopf ragt unter dem Button "Ton: Ein" hervor.

IDEEN:
- Halbtransparentes dunkles Overlay hinter dem Menü hinzufügen, um Hintergrund und Charakter abzudunkeln.
- Technischen Debug-Text unten links im Pausenmenü ausblenden.

## Spielende (verloren)

FEHLER:
- Technische Steuerungstexte ("V: Kamera (First Person)...", "Shift: Rennen") sichtbar, unten links
- Sehr dunkler Hintergrund, Szenerie kaum erkennbar, zentraler Bildbereich
- Text "Abschüsse 7 / 50" und "Welle 1" oben links schlecht lesbar wegen geringem Kontrast

IDEEN:
- Halbtransparentes dunkles Overlay hinter dem Menü für bessere Textlesbarkeit einfügen
- Entwickler-/Steuerungstexte unten entfernen oder nur im Debug-Modus anzeigen
