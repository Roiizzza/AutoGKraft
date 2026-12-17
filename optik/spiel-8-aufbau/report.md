# Optik-Pruefung durch die Bild-KI

## Startbildschirm

FEHLER:
- Obere linke Ecke: Die HUD-Texte (Geld, Einwohner, Zeit, Schwierigkeit) sind dunkelgrau auf sehr dunklem Hintergrund und kaum lesbar.

IDEEN:
- HUD-Texte links oben in Weiß statt Dunkelgrau für bessere Lesbarkeit.
- Zentralen Textblock mit leichtem Hintergrund oder Schatten vom dunklen Hintergrund abheben.

## Laufendes Spiel

FEHLER:
- Die blaue Straße überlappt das blaue Gebäude im Hintergrund (Mitte des Bildes).
- Der obere Fortschrittsbalken läuft am linken Bildrand aus und ist dort abgeschnitten.
- Die Navigationstasten (< >) im Gebäude-Info-Panel stehen direkt am linken Bildrand.

IDEEN:
- Straßenplatzierung so begrenzen, dass sie nicht durch bestehende Gebäude gebaut werden kann.
- Abstand der UI-Elemente (Balken, Tasten) zum linken Bildrand vergrößern.

## Pausenmenue

FEHLER:
- keine

IDEEN:
- Den zentralen Statistik-Text ("Geld: 111...") optisch stärker vom Button "Weiter" absetzen (z. B. durch Hintergrund oder Abstand)
- Die redundanten HUD-Infos links oben im Pausenmenü ausblenden, um visuelle Unordnung zu vermeiden

## Spielende (verloren)

FEHLER:
- Überlappender Text "Tutorial abgeschlossen! Baue weiter." im Hintergrund (Mitte des Bildes).
- Widersprüchliche Zeitangaben: "Zeit 584 s" oben links vs. "Spielzeit: 15 s" in der Mitte.
- HUD-Texte links oben (Geld, Einwohner, Schwierigkeitsgrad) sind grau und auf dunklem Grund schlecht lesbar.

IDEEN:
- Halbtransparentes dunkles Overlay über den Spielhintergrund beim Game-Over-Screen einfügen.
- Eine der beiden Zeitanzeigen entfernen oder angleichen, um Verwirrung zu vermeiden.
