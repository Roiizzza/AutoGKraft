# Optik-Pruefung durch die Bild-KI

## Startbildschirm

FEHLER:
- Oben links sind Spielstatusanzeigen ("Abschüsse 0 / 50", "Welle 1") auf dem Startbildschirm sichtbar (falsche Anzeige).
- Unten links ist Steuerungstext doppelt vorhanden (zentral und am unteren Bildrand).

IDEEN:
- Hintergrund stärker abdunkeln oder unschärfer stellen, um den Fokus auf die Buttons zu lenken.
- Buttons einen leichten Schatten oder Glow-Effekt geben, um sie besser vom dunklen Hintergrund abzuheben.

## Laufendes Spiel

FEHLER:
- leerer, einfarbiger Himmel (oberer Bildbereich)
- abgeschnittener grüner Balken (oben links)
IDEEN:
- Himmel mit Sternen oder Weltraum-Nebel gestalten
- Boden mit Texturen oder Schatten versehen

## Laufendes Spiel (zweite Kameraansicht)

FEHLER:
- Einfarbiger Himmel (oberer Bildbereich)
- Technische Texte (untere linke Ecke: "V: Kamera...")
- Abgeschnittener grüner Balken (obere linke Ecke)
- Gelber Strahl überlappt Charaktergesicht (Bildmitte)

IDEEN:
- Himmel mit Wolken oder Sternen gestalten
- Debug-Texte unten links entfernen

## Pausenmenue

FEHLER:
- Oben links: Grüner Fortschrittsbalken ist am linken Bildrand abgeschnitten.
- Unten links: Steuerungstext ("V: Kamera...") ist zu klein und kontrastarm, kaum lesbar.

IDEEN:
- Halbtransparentes dunkles Overlay hinter dem Menü hinzufügen für besseren Kontrast.
- Schriftgröße und Kontrast der Steuerungshinweise unten links verbessern.

## Spielende (verloren)

FEHLER:
- Zu dunkel / unterbelichtet: Gesamtszene und UI-Texte (außer grünem Button) sind sehr dunkel, besonders oben links und unten links.
- Unlesbarer Text: Steuerungshinweise unten links ("V: Kamera...") sind aufgrund des geringen Kontrasts kaum erkennbar.

IDEEN:
- Kontrast der UI-Texte erhöhen (z. B. weißer Text mit dunklem Untergrund oder Schatten).
- Einen leichten Glow oder Umrandung um den zentralen Text und Button hinzufügen, um den Fokus zu stärken.
