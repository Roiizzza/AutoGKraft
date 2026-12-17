# Optik-Pruefung durch die Bild-KI

## Startbildschirm

FEHLER:
- Text links oben ("Geld", "Einwohner", "Zeit", "Schwierigkeit") ist zu dunkel und kaum lesbar (Ort: oben links).
- Bestzeiten zeigen technische Platzhalter "--" statt Werte (Ort: Mitte unter dem Zieltext).
IDEEN:
- Kontrast des Textes links oben erhöhen oder Hintergrund hinter dem Text aufhellen.
- Buttons mit leichtem Schatten oder Hintergrund versehen, um sie besser vom dunklen Hintergrund abzuheben.

## Laufendes Spiel

FEHLER:
- keine

IDEEN:
- Hintergrund hinter dem Tutorial-Text für besseren Kontrast hinzufügen
- Leeres Gebäude-Info-Panel bei keiner Auswahl optisch dezentraler gestalten

## Pausenmenue

FEHLER:
- Text "Tutorial überspringen" ist zu dunkel und kaum lesbar (unten, zentriert)
- Text "...er eine Straße" ist am rechten Bildrand abgeschnitten
- Statuszeile "Geld: 111 Einwohner..." hat schlechten Kontrast zum dunklen Hintergrund (oben, zentriert)

IDEEN:
- Dunkles, halbtransparentes Overlay über den Hintergrund legen
- Abgeschnittenen Text rechts entfernen oder Container begrenzen

## Spielende (verloren)

FEHLER:
- Zu dunkel: Hintergrund und Spielbrett sind fast vollständig schwarz, Details kaum erkennbar.
- Überlappend: Zentraler Text "Einwohner: 15 / 80" überlappt mit Hintergrundtext links.
- Unlesbar: UI-Texte links oben ("Geld", "Zeit", "Schwierigkeit") sind durch Dunkelheit und Überlagerung schlecht lesbar.
- Verdeckt: Text im Hintergrund ("Tutorial...") wird von den Buttons verdeckt.

IDEEN:
- Halbtransparentes Dunkel-Overlay statt schwarzem Hintergrund, um Spielbrett sichtbar zu machen.
- Hintergrund-UI während Game-Over ausblenden, um Doppelanzeigen zu vermeiden.
