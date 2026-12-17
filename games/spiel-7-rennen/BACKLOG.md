# Backlog (von oben nach unten)

- [x] Kern: Rennen-Sim laeuft (sim.gd, bot.gd, balance.json) - FERTIG
- [x] Kern: Darstellung laeuft (main.gd, Track, Modelle, Kamera) - FERTIG
- [x] Inhalte: Eigenes Thema "Wuesten-Rennen" (Stimmung, Deko, Fahrzeuge)
- [x] Inhalte: 2 weitere Strecken (balance.json tracks Liste, Auswahl im Menue)
- [x] Inhalte: Fahrzeugwahl (3 Typen mit verschiedenen Werten)
- [x] Menues: Startmenue mit Strecken- und Fahrzeugwahl
- [x] Menues: Einstellungen (Lautstaerke, Grafik, Kamera) funktionieren
- [x] Menues: Pause mit "Weiter", "Neu starten", "Einstellungen"
- [x] Menues: Sieg/Verlust-Bildschirm mit Statistik und Bestzeit
- [x] Sound: Motorengerausch, Boost, Rundenende, Sieg/Verlust
- [x] Effekte: Staub auf Sand, Boost-Funken, Ziellinien-Effekt
- [x] HUD: Rundenzeit, Bestzeit, Platz, Geschwindigkeit, Boost-Balken
- [x] Minikarte: Streckenverlauf, Spieler, Rivalen
- [x] Bot: faehrt alle Strecken sauber
- [x] Feinschliff: Balancing (Zeitlimit, Rivalen-Geschwindigkeit)
- [x] Feinschliff: Optik pruefen (.loop/optik.md Messwerte)
- [x] Feinschliff: Bedienung Handy + Tastatur testen (keine UI-Fehler)
- [x] Test: `testen` laeuft durch (Bot gewinnt, passiv verliert, >= 20s)
- [x] **Verbesserungsrunde 1 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.
- [x] Countdown 3-2-1 vor Rennstart anzeigen (gross zentriert, 1 s pro Zahl)
- [x] Motor-Sound-Loop (blaster_repeater gedämpft) bei Gas > 0 und Speed > 10 alle 0,3 s
- [x] Hints in den ersten 30 s nacheinander anzeigen: Lenken, Gas automatisch, Boost, Sand meiden, Sandsturm
- [x] Sandsturm ab Runde 2: Fog-Dichte erhöhen, seitlicher Wind, Partikel, Toast "Sandsturm! Gegenlenken!"
- [x] Rivalen-Verhalten differenzieren: Raser (risikiert Offroad), Techniker (ideale Linie), Blocker (seitlich schieben)
- [x] Startmenü: Bestzeiten aller 3 Strecken + Upgrade-Symbole (Reifen/Motor/Federung) anzeigen
- [x] Sieg/Verlust-Bildschirm: volle Statistik (Boosts genutzt, Offroad-%, Bestzeit-Vergleich)

- [x] **Verbesserungsrunde 2 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.
- [x] Himmel bei "wueste" mit Wolken/Verlauf gestalten (eigene Sky-Dome mit ProceduralSkyMaterial + Wolken-Ebenen)
- [x] Pause-Menue: Touch-Joystick ausblenden, Steuerungstexte groesser/kontrastreicher
- [x] Endbildschirm: HUD-Toasts vor Anzeige leeren, HUD im Hintergrund ausblenden, Statistik-Werte konsistent
- [x] Widerspruechliche Rundenanzeige beheben: Toast-Text angepasst auf "Runde %d beendet"
- [x] Upgrade-System funktional machen: Motor/Reifen/Federung Level beeinflussen max_speed/accel/turn_rate/offroad_factor
- [x] Eigenes Motor-Gerausch loadabhaengig (Intervall und Lautstaerke abhaengig von Gas/Last)
- [x] Staubwolken hinter Reifen bei starkem Lenken/Drift (seitliche G-Kraft > Schwelle)

- [ ] **Verbesserungsrunde 3 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.
