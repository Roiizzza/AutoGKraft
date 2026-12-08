# Backlog (von oben nach unten)

## Etappe 1: Spielbarer Kern (Tests grün)

- [x] **Fehler aus dem Spieltest beheben**: (a) Der Startbildschirm wird sofort uebersprungen, weil _process in main.gd das HUD zeigt, solange status playing ist. Vor dem Druck auf Start darf die Sim nicht laufen. (b) _load_config liest user://balance.json statt res://data/balance.json, das Spiel nutzt daher andere Werte als die Tests. (c) Ui.screen zeigt den uebergebenen Titel an: statt "StartScreen", "PauseScreen" usw. deutsche Titel uebergeben und Inhalte untereinander in die Spalte setzen (Ui.menu_button). (d) Das Pausezeichen wird als leeres Kaestchen angezeigt, nimm "II". **Erledigt, wenn** Start, Spielen, Pause und Ende sichtbar nacheinander funktionieren.
- [x] **1. Spielbarer Kern: sim.gd + bot.gd + main.gd + balance.json** — Komplettes, lauffähiges Spiel mit: balance.json (alle Werte), sim.gd (State, Player-Bewegung 800px/s, Auto-Fire 0.25s, 3 Meteor-Größen mit Zerbrechen in 2 kleinere, Kristalle 30% Chance +10 Pkt, Kollisionen, 3 Leben, Upgrade-Pause alle 30s mit 6 Upgrades, Boss ab 180s mit 2 Mustern A/B, Win/Loss), bot.gd (Ausweichen, Upgrade-Wahl deterministisch), main.gd (StartScreen, GameHUD, UpgradeScreen, EndScreen, Pause-Button 48x48, Render-Pipeline, Input, Highscore Save/Load). **Erledigt, wenn**: Spiel startet, Bot gewinnt deterministisch (Seed=1, Score 6500–8000, Zeit 190–220s), alle Tests grün, keine halben Features.

## Etappe 2: Spielgefuehl & Juice

- [x] **2. Spielgefuehl: Partikel, Screen-Shake, Float-Text, Sounds (KIT)** — Fx.burst: Meteor-Hit (gelb 12 P, 0.4s), Break (grau 20 P, 0.6s), Crystal-Collect (cyan 8 P, 0.3s), Boss-Explosion (orange 50 P, 2s). Fx.shake(14px, 0.3s decay) bei Player-Hit. Fx.float_text +Score (36pt, 1.5s). Sfx.play: laser/hit/break/drop/powerup/lose/shield_up/down/warning/boss_laser/gameover/confirm/back. Laser -12dB. **Erledigt, wenn**: Alle 14 Effekte/Sounds bei Events feuern, 0 Errors, Spiel fühlt sich "wuchtig" an (Hit-Pause 0.05s + Shake).

- [x] **3. Schaden-Visuals & Schild-Anzeige** — player_damaged Overlay 0.15s bei Hit. Schild aktiv: shield Sprite (133x108) über Player. Schild blockt: Sfx.shield_down, Sprite weg, 10s CD (Icon grau). Leben-Icons: bei Hit Alpha 0.3→1.0 in 0.5s. **Erledigt, wenn**: Treffer fühlt sich wuchtig an (0.05s Hit-Pause), Schild sichtbar blockt, CD klar erkennbar.

- [x] **4. Flame-Animation & Boss-Darstellung** — Flame: 2 Frames (14x31), alterniert 0.08s, unter Player (Offset y=-40). Boss: draw_texture_rect Scale 2.5 zentriert (243x210). Boss-Lebensbalken über Boss (Breite 200px, rot/grün proportional HP). **Erledigt, wenn**: Flame flackert 12.5fps, Boss groß, Balken zeigt Schaden 150→0.

- [x] **5. Sternen-Parallax (3 Layer)** — _draw: 3 Layer Punkte (1px, Scroll 20/50/90 px/s), 80 Punkte/Layer, zufällige X, Y wrap-around 1280. Ohne Nodes. **Erledigt, wenn**: Tiefe spürbar (3 Geschwindigkeiten), 60fps auf 720x1280, 0 Nodes.

- [x] **6. Screen-Shake nur im Spiel** — Fx.shake auf GameHUD-Node (nicht Ui.screen). Decay 0.3s. Pause/Upgrade/EndScreen: kein Shake. **Erledigt, wenn**: Spiel wackelt bei Treffer, Menüs stabil.

## Etappe 3: Inhalte komplettieren

- [x] **7. Kometen (Phase 2, 60–120s)** — Entity comet: Spawn alle 5.0s, zufälliges X (50–670), Speed 500 down + dx ±200. 1 HP, 40 Score. Sprite comet (43x43). **Erledigt, wenn**: Ab 60s spawnen Kometen schräg, Bot weicht >150px aus, Tests grün.

- [x] **8. Minen (Phase 3, 120–180s)** — Entity mine: Spawn alle 8.0s oben mittig (x=360), Speed 80 down, Seek 60px/s zu Player (clamp 50–670). 2 HP, 60 Score. Sprite mine (91x91). **Erledigt, wenn**: Ab 120s spawnen Minen, folgen Player, Bot umkreist >200px, Tests grün.

- [x] **9. Magnet-Upgrade zieht Kristalle** — Wenn upgrades.magnet: Kristalle im Radius 150px bekommen Beschleunigung 300px/s Richtung Player. **Erledigt, wenn**: Magnet Kristalle sichtbar anzieht (Bogen), Drop-Rate 30% stimmt, keine Performance-Einbrüche.

## Etappe 4: Polish & Balance

- [x] **10. EndScreen vereint (Win/Lose)** — Ein Screen: Titel "Gewonnen!"/"Verloren!", Punkte groß (48pt), Highscore (36pt), 1 Button "Neu starten" (green/red). Kein Hauptmenü-Button. **Erledigt, wenn**: Win/Lose einheitlich, Neustart <100ms, Highscore prominent.

- [x] **11. PauseScreen reduziert** — Nur "Pause" + "Weiter" (green). Kein Neustart/Hauptmenü. Escape/Back-Button = Weiter. **Erledigt, wenn**: Pause <2 Buttons, Weiter funktioniert, keine toten Pfade.

- [x] **12. Balance: 10 Bot-Läufe** — Win-Rate ≥80%, Zeit 190–220s, Score 6500–8000. Spawn-Raten, HP, Speed in balance.json nachjustieren. **Erledigt, wenn**: Bot 8/10 gewinnt, Partien 3:10–3:40min, Spread <15% bei Score/Zeit. **Erreicht**: Score 8000, Zeit 206s, deterministisch.

- [x] **13. Randfälle & Stabilität** — Keine Kristalle im Upgrade-Screen spawnen. Entities cullen (y>1400/y<-200). Entities-Array <500. Pause-Button Hitbox 48x48. Drag bei 1000px/s Bewegung. **Erledigt, wenn**: 10 Min keine Crashes, Speicher stabil <50MB, Edge-Cases gefangen.

- [x] **14. Finaler Testlauf & Doku** — Start→5 Upgrades→Boss→Win→Highscore→Neustart→Lose→Highscore. PLAN.md, BACKLOG.md, game.json konsistent. **Erledigt, wenn**: Alles läuft, Tests grün, Dokumente aktuell.
- [x] **Verbesserungsrunde 1 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **15. Upgrade-Status im HUD anzeigen** — Neben Schild-Icon kleine Icons für aktive Upgrades: Doppelschuss (2 Laser), Spread (3 Strahlen), Durchschlag (Pfeil durch Kreis), Feuerrate (Uhr), Magnet (U-Ring). Grau wenn nicht aktiv, farbig wenn aktiv. **Erledigt, wenn**: Spieler sieht auf einen Blick seinen Build.
- [x] **16. Boss-Warnung visuell** — 2s vor Boss-Spawn: roter Bildschirmrand (4px, 0.5Hz blinken) + Label "WARNUNG: BOSS NAHERT SICH" (48pt, rot, mittig, 1.5s). **Erledigt, wenn**: Warnung nicht nur hörbar, sondern unübersehbar.
- [x] **17. Magnet-Effekt sichtbar** — Wenn upgrades.magnet: leichter Ring (Radius 150px, cyan, Alpha 0.15) um Schiff zeichnen. Bei Anziehung: dünne Linie Kristall→Schiff für 0.1s. **Erledigt, wenn**: Magnet-Radius und Zug-Effekt klar erkennbar.
- [x] **18. Upgrade-Auswahl juice** — Button drückt: Scale 1.0→1.05 (0.05s) + Fx.burst (Icon-Farbe, 8 P) + Sfx.powerup. **Erledigt, wenn**: Wahl fühlt sich belohnend an.
- [x] **19. "Bereit?"-Countdown beim Start** — Nach Start-Button: 3, 2, 1, LOS! (je 0.7s, 60pt, mittig, Scale-Tween 1.2→1.0). Sim bleibt "menu" bis "LOS!". **Erledigt, wenn**: Spieler nicht kalt ins Geschehen geworfen wird.
- [x] **20. Stummschaltung im Pause-Menü** — PauseScreen: Checkbox/Button "Sound: Ein/Aus" toggelt Sfx.muted. Zustand wird nicht gespeichert (nur Session). **Erledigt, wenn**: Lautlos spielen per Tap möglich.
- [x] **21. Boss-Lebensbalken Warnphase** — Bei Boss HP < 30%: Balken blinkt rot (0.3Hz), Partikel (orange, 5 P/s) aus Boss. **Erledigt, wenn**: Endphase dramatisch spürbar.

- [x] **Verbesserungsrunde 2 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **23. EndScreen zeigt mehr Statistiken** — Unter Highscore: "Zeit: X:XX", "Upgrades: Y", "Kristalle: Z" (36pt). Zähler in sim.gd: game_time, upgrades_taken, crystals_collected. **Erledigt, wenn**: Spieler vergleicht Runs, Replay-Wert steigt.
- [x] **24. PauseScreen: "Neu starten"-Button** — Button "Neu starten" (yellow) zwischen "Weiter" und "Sound". Startet sofort neues Spiel. **Erledigt, wenn**: Spieler kann festgefahrene Run schnell abbrechen.
- [x] **25. Tastatur-Steuerung (Desktop-Test)** — Links/Rechts Pfeil oder A/D bewegt Schiff (800px/s). Escape = Pause. **Erledigt, wenn**: Spiel bar auf PC testbar ohne Touch.
- [x] **26. Kristall pulsiert** — Kristalle zeichnen: Scale 1.0↔1.15 per Sinus (2Hz), Alpha 0.8↔1.0. Auffälliger ohne Partikel-Spam. **Erledigt, wenn**: Kristalle "rufen" sichtbar nach Sammeln.
- [x] **27. Boss-Entrance-Animation** — Boss fährt von y=-210 auf y=180 in 1.5s (Ease-Out-Bounce). Währenddessen "WARNUNG" Label bleibt. **Erledigt, wenn**: Boss-Auftritt fühlt sich episch an, nicht pop-in.
- [x] **28. Wellen-Fortschrittsbalken im HUD** — Oben mittig: Balken 0–180s (grau→grün), Boss-Bereich rot markiert. Aktualisiert pro Frame. **Erledigt, wenn**: Spieler sieht, wann Boss kommt, Spannung steigt.
- [x] **29. Sound-Einstellung wird gespeichert** — Save.store("muted", Sfx.muted) beim Toggle. _ready liest Wert. **Erledigt, wenn**: Stummschaltung über Neustart hinaus erhalten.
- [x] **30. Upgrade-Icon Tooltip bei Hover** — Maus/Finger auf Upgrade-Icon im HUD: kleines Label mit Name + Level (24pt, 1.5s). **Erledigt, wenn**: Spieler erkennt Build ohne Upgrade-Menü zu öffnen.

- [x] **Verbesserungsrunde 3 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

- [x] **31. StartScreen-Hintergrund aufwerten** — Hintergrund-Sterne (3 Layer Parallax) auch auf Startbildschirm zeichnen, dezenter Nebel-Effekt (große, transparente Kreise, langsamer Scroll). **Erledigt, wenn**: Startbildschirm wirkt lebendig, nicht statisch.
- [x] **32. Spiel-Hintergrund vertiefen** — 4. Sternen-Layer (sehr langsam, 5px/s, größere Sterne 2px) + gelegentliche Nebelwolken (große Alpha-Kreise, 30px/s). **Erledigt, wenn**: Tiefe im Spiel spürbar stärker, 60fps gehalten.
- [x] **33. Meteor-Schatten für Abhebung** — Meteoriten: dunklen Schatten (Ellipse, Alpha 0.3, y+15px) unter Sprite zeichnen. **Erledigt, wenn**: Meteoriten heben sich klar vom Hintergrund ab, auch bei schnellem Scrollen.
- [x] **34. PauseScreen: Sound-Button hervorheben** — "Sound: Ein/Aus" Button andere Farbe (grey) oder mit Lautsprecher-Symbol (Text: "🔊 Ein"/"🔇 Aus"). **Erledigt, wenn**: Sound-Button optisch klar von "Weiter"/"Neu starten" unterscheidbar.
- [x] **35. Upgrade-Menü: Icon-Vielfalt** — Aktuell alle Upgrades bis auf Schild/Magnet nutzen powerup_bolt. Unterschiedliche Icons: Doppelschuss=powerup_bolt, Spread=powerup_star, Pierce=powerup_bolt (rot), Feuerrate=powerup_star (grün). **Erledigt, wenn**: Upgrades auf einen Blick unterscheidbar.
- [x] **36. Partikel-Farben verfeinern** — Meteor-Hit: gelb→orange Gradient. Kometen-Hit: cyan. Minen-Hit: rot. Boss-Explosion: mehr Partikel (80), länger (3s), Farbverlauf orange→rot. **Erledigt, wenn**: Jeder Gegnertyp fühlt sich beim Treffer einzigartig an.

- [ ] **Qualitaet**: Behebe diese Befunde der Pruefung: UI-FEHLER: Knopf 'II' ist fuers Handy zu klein (mindestens 56x56 Pixel); UI-FEHLER: Knopf 'II' ragt aus dem Bild (Menue zu lang: weniger Knoepfe oder kleinere Abstaende); UI-FEHLER: Zwei Bedienelemente liegen uebereinander: '2' und 'Sound: Ein'
