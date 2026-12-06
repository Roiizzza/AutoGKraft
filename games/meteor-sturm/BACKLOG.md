# Backlog: Meteor-Sturm

## Etappe 1: Spielbarer Kern (1 Aufgabe - ganzes Spiel läuft, Tests grün)

- [ ] **Aufgabe 1.1: Kompletter spielbarer Kern (sim.gd, bot.gd, main.gd, balance.json)**
  Ersetze sim.gd vollständig durch deterministische Spiellogik: Spieler-Bewegung, Auto-Fire, Meteoriten 3 Größen mit Zerbrechen in kleinere, Kometen (schräg), Minen (suchen), Kristalle (Drop/Score), Boss (180s, 2 Muster, Lebensbalken), Upgrade-Pause alle 30s (6 Upgrades: double_shot, shield, magnet, fire_rate, pierce, spread), 3 Leben, Win/Loss. Ersetze bot.gd durch Bot, der bedrohliche Objekte ausweicht, Upgrades deterministisch wählt, Boss-Pattern erkennt. Passe balance.json an alle Werte an (Spawner, Geschwindigkeiten, Leben, Boss-Zeit 180s). main.gd: StartScreen, GameHUD (Punkte, Leben, Pause), PauseScreen, UpgradeScreen (3 Buttons), WinScreen, LoseScreen, Touch-Steuerung (Drag), Rendering (Hintergrund kacheln, 3 Sternen-Parallax, Entities, Partikel Fx.burst, Shake Fx.shake, Float-Text, Overlays damaged/shield/flame), Sound-Integration Sfx.play an allen Stellen (laser, hit, break, drop, powerup, shield_up/down, warning, boss_laser, gameover, lose, back), Highscore Save.read/store. **Erledigt, wenn:** `godot --headless -s tests/run_tests.gd` -> "RESULT: OK", BOT passiv -> lost, BOT aktiv -> won in 160-200s mit Score ~8000-12000, deterministisch (Seed=1), Partie >= 160s, Boss erscheint bei 180s, alle Bildschirme erreichbar, Neustart funktioniert, keine Fehler im Log.

## Etappe 2: Inhalte & Balancing (je eine kleine, testbare Aufgabe)

- [ ] **Aufgabe 2.1: Kristall-Mechanik prüfen & Punkte-Balance justieren**
  Meteoriten droppen Kristalle (crystal_chance 30%). Kristalle fallen langsam (crystal_speed), Magnet-Upgrade zieht im Radius (magnet_radius 150). Einsammeln -> Score + crystal_score, Fx.burst + Fx.float_text + Sfx drop. Balance in balance.json so dass 3 Min Partie ~8000-12000 Punkte ergibt. **Erledigt, wenn:** Kristalle spawnen/fallen, Magnet zieht, Punkte zählen, Highscore steigt plausibel, Tests grün.

- [ ] **Aufgabe 2.2: Phase 1 Spawn (0-60s) nur Meteoriten balancieren**
  Spawn-Intervalle in balance.json (meteor_big_spawn, meteor_med_spawn, meteor_small_spawn) so dass Dichte steigt aber spielbar bleibt. Nur Meteoriten 3 Größen, Zerbrechen funktioniert (big→2 medium, medium→2 small). **Erledigt, wenn:** 0-60s nur Meteoriten, Zerbrechen sichtbar, keine Spawn-Lücken/Überflutung, Bot überlebt 60s, Tests grün.

- [ ] **Aufgabe 2.3: Phase 2 Spawn (60-120s) + Kometen balancieren**
  Kometen hinzufügen (comet_spawn, comet_speed, comet_dx für schräge Bewegung). Spawn-Intervalle so dass Dichte spürbar steigt. **Erledigt, wenn:** 60-120s Kometen schräg schnell erkennbar, Bot überlebt 120s, Tests grün.

- [ ] **Aufgabe 2.4: Phase 3 Spawn (120-180s) + Minen balancieren**
  Minen hinzufügen (mine_spawn, mine_speed, mine_seek für langsames Folgen). Spawn-Intervalle final für Klimax vor Boss. **Erledigt, wenn:** 120-180s Minen folgen Spieler, Dichte hoch aber fair, Bot erreicht Boss bei 180s, Tests grün.

- [ ] **Aufgabe 2.5: Boss-Phase (ab 180s) funktional & balanciert**
  Boss spawnet bei boss_time 180s, boss_warned Flag, Sfx warning. Muster A: Fächer-Schüsse (boss_pattern_a_interval 2s, 5 Schuss -30°..+30°). Muster B: 3 gezielte Laser + 2 Minen ablegen (boss_pattern_b_interval 4s). Boss hp 150, Lebensbalken sichtbar. Normale Spawner pausieren. Boss-Tod -> status="won", große Explosion, Shake, Partikel. **Erledigt, wenn:** Warnung hörbar, Boss erscheint, 2 Muster unterscheidbar schießen, Lebensbalken sichtbar, Treffer-Feedback (Flash, Partikel), Tod-Effekt, Bot besiegt Boss in 160-200s Gesamtzeit, Tests grün.

- [ ] **Aufgabe 2.6: Upgrade-Pool funktional & Beschreibungen korrekt**
  6 Upgrades: double_shot (2 parallele Laser), shield (1 Treffer blocken, 10s CD), magnet (Radius 150), fire_rate (-20% pro Level, max 3 Stacks), pierce (1 Gegner durchdringen), spread (3-Schuss-Fächer -15°/0/+15°). Icons: powerup_bolt, powerup_shield, powerup_star. UpgradeScreen zeigt Name + 1-Zeilen-Beschreibung. **Erledigt, wenn:** Alle 6 wählbar, Effekte sichtbar/kombinierbar, Beschreibungen passen, Bot wählt deterministisch erstes, Tests grün.

- [ ] **Aufgabe 2.7: Upgrade-Stacking & Limits prüfen**
  fire_rate stackt bis -60% (3 Level), spread/pierce/double_shot nur einmal, shield Cooldown 10s nach Verbrauch. Keine doppelten Upgrades im Pool pro Pause. **Erledigt, wenn:** Stacking funktioniert, Limits greifen, keine Duplikate im Menü, Tests grün.

## Etappe 3: Menüs, Sound & Juice (je eine kleine, testbare Aufgabe)

- [ ] **Aufgabe 3.1: StartScreen polieren (Animation, Highscore, Button-Feedback)**
  Animierter Sternen-Hintergrund (Parallax läuft), Titel größer, "Highscore: X" prominent, Start-Button pulsiert (Tween), Hinweistext "Ziehen zum Steuern, Schiff schießt automatisch". **Erledigt, wenn:** StartScreen wirkt fertig, Highscore korrekt, Button reagiert visuell, Übergang flüssig, Tests grün.

- [ ] **Aufgabe 3.2: Pause-Menü visuell abrunden (Overlay, Button-States)**
  Halbtransparenter Overlay (ColorRect), Buttons mit Hover/Tap-Farbe (modulate), "Weiter" fokussiert. Funktion: Weiter/Neustart/Hauptmenü. **Erledigt, wenn:** Pause-Menü "fertig", visuelle Hierarchie klar, alle 3 Buttons funktionieren, Tests grün.

- [ ] **Aufgabe 3.3: UpgradeScreen Layout & Feedback (3 Karten, Tap-Highlight)**
  3 Karten nebeneinander (Ui.panel oder Container), je Icon groß, Name, 1-Zeilen-Beschreibung, Tap-Highlight (modulate/scale Tween). **Erledigt, wenn:** UpgradeScreen übersichtlich, 3 Optionen klar unterscheidbar, Tap-Feedback, Tests grün.

- [ ] **Aufgabe 3.4: WinScreen mit Juice (Konfetti, Highscore-Meldung)**
  "Gewonnen!", Konfetti-Partikel (Fx.burst mehrfarbig), Punkte groß, "Neuer Highscore!" falls übertroffen, Neustart-Button green, Sfx powerup/gameover. **Erledigt, wenn:** WinScreen emotional befriedigend, Partikel/Sounds, Highscore-Logik korrekt, Neustart geht in neue Partie, Tests grün.

- [ ] **Aufgabe 3.5: LoseScreen mit Juice (Gameover-Sound, roter Neustart)**
  "Verloren", Punkte, Highscore, Neustart-Button red, Sfx gameover/lose. **Erledigt, wenn:** LoseScreen klar, Sounds, Highscore gezeigt, Neustart funktioniert, Tests grün.

- [ ] **Aufgabe 3.6: Sound-Lautstärken & Mute finalisieren**
  Laser -12dB, hit/break/drop/powerup/shield_up/down/warning/boss_laser/gameover/lose/back pegeln. Sfx.muted Toggle über Einstellungs-Button im Pause-Menü. **Erledigt, wenn:** Alle Sounds hörbar, Lautstärken passen, Mute funktioniert, keine fehlenden Sounds, Tests grün.

## Etappe 4: Visuelle Effekte & Feinschliff (je eine kleine, testbare Aufgabe)

- [ ] **Aufgabe 4.1: Partikel pro Ereignis-Typ differenzieren**
  Meteor-Zerbrechen: 2 Farb-Bursts (braun/orange, Fx.burst). Komet: blauer Schweif (Partikel-Trail per Fx). Mine: rotes Pulsieren. Laser-Treffer: gelber Blitz. Schild-Block: blaues Aufblitzen. Kristall-Sammeln: funkelnde Partikel. Boss-Treffer: eigene Farbe. Boss-Tod: große mehrfarbige Explosion. **Erledigt, wenn:** Jedes Event hat eindeutiges visuelles Feedback, Partikel nicht überladen, Performance ok, Tests grün.

- [ ] **Aufgabe 4.2: Screen-Shake & Hit-Pause feintunen**
  Fx.shake Stärke/Dauer: kleiner Meteorit 8/0.1s, großer 14/0.15s, Boss-Treffer 6/0.08s, Boss-Tod 20/0.3s, Leben-Verlust 18/0.2s. Hit-Pause (Engine.time_scale 0.05 für 0.05s) bei Spieler-Treffer & Boss-Tod. **Erledigt, wenn:** Treffer fühlen sich "knackig" an, Shake nicht übelkeitserregend, Hit-Pause spürbar aber nicht störend, Tests grün.

- [ ] **Aufgabe 4.3: Entity-Culling & Performance absichern**
  Entities cullen bei y < -100 oder y > 1380 oder x < -100 oder x > 820. Partikel-Requests pro Frame abarbeiten und löschen. Keine Node-Lecks (Ui.screen queue_free). 200 Entities max. **Erledigt, wenn:** 5 Min Lauf stabil, Speicher flach, FPS >= 55, keine Log-Fehler, Tests grün.

- [ ] **Aufgabe 4.4: Balance final & Bot-Test sichern**
  balance.json finale Werte: Bot gewinnt in 160-200s, Score ~8000-12000. Passiver Bot verliert. Deterministisch (Seed=1). Tests laufen durch. **Erledigt, wenn:** `godot --headless -s tests/run_tests.gd` -> OK, Bot gewinnt in Zielzeit, deterministisch, passive verliert, alle Tests grün.

- [ ] **Aufgabe 4.5: game.json, PLAN.md, BACKLOG.md final prüfen**
  game.json: Titel "Meteor-Sturm", Beschreibung 1 Satz. PLAN.md spiegelt finale Implementation. BACKLOG.md alle Aufgaben erledigt (Haken). Keine TODOs offen. **Erledigt, wenn:** Dateien konsistent, Commit-ready.

**Gesamt: 17 Aufgaben (0 erledigt, 17 offen) — innerhalb der Grenze von 45.**