# Plan: Meteor-Sturm

## Spielprinzip
Weltraum-Shooter im Hochformat (720x1280). Der Spieler steuert ein Raumschiff per Fingerzug nach links/rechts. Das Schiff schießt automatisch nach oben. Meteoriten fallen von oben, Kometen rasen schnell schräg herein, Minen folgen langsam. Zerstörte Meteoriten lassen Kristalle fallen (Punkte). Alle 30 Sekunden pausiert das Spiel für eine Upgrade-Wahl (3 zur Auswahl). Nach ca. 3 Minuten (180s) erscheint ein Boss mit zwei Angriffsmustern. 3 Leben. Boss besiegt = Gewinn. Keine Leben mehr = Verlust.

## Ablauf einer Partie
1. **Startbildschirm**: Titel, kurzer Hinweis "Ziehen zum Steuern, Schiff schießt automatisch", Start-Button, Highscore.
2. **Spielphase**: Schiff unten mittig. Gegner spawnen nach Zeit/Wellen. Automatisches Feuern. Fingerzug bewegt Schiff horizontal (Clamp an Bildschirmrand). Kollision Schiff↔Gegner/Geschoss = Leben -1, kurzes Blinken (player_damaged), Screen-Shake. Kristalle einsammeln = Punkte. Alle 30s: Upgrade-Pause (3 Buttons, z. B. Doppelschuss, Schild, Magnet, schnelleres Feuer, Durchschlag). Wahl wird sofort aktiv.
3. **Boss-Phase** (ab ~180s): Warnung, Boss spawnet oben Mitte. Zwei Muster: (A) Fächer-Schüsse, (B) gezielte Salven + Minen ablegen. Boss hat Lebensbalken. Bei Tod: Explosion, Gewinnbildschirm.
4. **Ende**: Gewinn- oder Verlustbildschirm mit Punkten, Highscore-Vergleich, "Neu starten"-Button.

## Steuerung (ein Finger)
- **Drag/Slide** horizontal: Schiff folgt Finger-X (geclampet auf Schiff-Breite/2 ... 720 - Breite/2).
- Kein Tap-Schießen (automatisch). Keine Buttons im Spiel außer Pause (oben rechts, kleiner Hitbereich).
- Upgrade-Wahl: Tap auf einen der 3 Buttons.

## Gewinnen und Verlieren
- **Gewinnen**: Boss-Leben <= 0 → Status "won".
- **Verlieren**: Leben <= 0 → Status "lost".
- Passives Spielen (keine Eingabe) führt zu "lost" (Test: wer nichts tut, gewinnt nicht).

## Inhalte

### Level / Wellen
- Keine festen Level, sondern endloser Wellen-Spawner bis Boss-Zeit.
- **Phase 1 (0–60s)**: Nur Meteoriten (alle 3 Größen).
- **Phase 2 (60–120s)**: + Kometen (schnell, schräg).
- **Phase 3 (120–180s)**: + Minen (langsam folgend).
- **Boss (ab 180s)**: Boss spawnet, normale Spawner pausieren.

### Gegner
| Typ | Größe | Verhalten | Zerbricht in | Leben | Punkte |
|-----|-------|-----------|--------------|-------|--------|
| meteor_big | 101x84 | Gerade fallend, langsam | 2× meteor_medium | 3 | 50 |
| meteor_medium | 43x43 | Gerade fallend, mittel | 2× meteor_small | 2 | 30 |
| meteor_small | 28x28 | Gerade fallend, schnell | – | 1 | 10 |
| comet | 43x43 | Schräg schnell (dx ≠ 0) | – | 1 | 40 |
| mine | 91x91 | Folgt Spieler langsam (seek) | – | 2 | 60 |
| boss | 97x84 (×2.5) | Muster A/B, Lebensbalken | – | 150 | 1000 |

### Upgrades (Upgrade-Pause alle 30s, 3 zufällige zur Wahl)
1. **Doppelschuss** (player_double_shot): Zwei parallele Laser.
2. **Schild** (player_shield): Einmalig einen Treffer blocken, 10s Cooldown.
3. **Magnet** (player_magnet): Kristalle im Radius 150px werden angezogen.
4. **Schnelleres Feuer** (player_fire_rate): Schussintervall -20% (Stackbar bis -60%).
5. **Durchschlag** (player_pierce): Laser durchdringen 1 Gegner.
6. **Breitenschuss** (player_spread): 3-Schuss-Fächer (-15°, 0°, +15°).

### Kristalle & Powerups
- **Kristall** (crystal): Fällt von Meteoriten (Chance 30%), driftet langsam nach unten. Einsammeln = +10 Punkte.
- **Upgrade-Symbole** (powerup_bolt, powerup_shield, powerup_star): Werden nur im Upgrade-Menü angezeigt, nicht im Spielfeld.

## Reiz (Game Feel)
- **Visuell**: Dunkler Weltraum (background kachelbar), 3 Sternen-Ebenen Parallax (langsam/mittel/schnell), leuchtende Neon-Farben (Laser, Schilde, Explosionen), viele Partikel (Fx.burst), Screen-Shake (Fx.shake) bei Treffern, Float-Text (+Punkte).
- **Akustisch**: Laser (leise), Explosionen (hit, break), Powerup-Sound, Shield up/down, Boss-Warnung, Gameover, Kristall-Plopp.
- **Flow**: Stetig steigende Dichte, alle 30s sinnvolle Wahl (Build-Vielfalt), Boss als Klimax.

## Grafikstil
- Kenney-Assets (CC0), siehe KIT.md Sprite-Liste.
- **Hintergrund**: `background` (256x256) kacheln, darüber 3 Sternen-Layer (weiß, kleine Kreise, verschiedene Scroll-Geschwindigkeiten).
- **Schiff**: `player` (nach OBEN), `flame` darunter (animiert), `player_damaged` OVERLAY bei Treffer (0.15s), `shield` OVERLAYER bei aktivem Schild.
- **Gegner**: `meteor_big/medium/small`, `comet`, `mine`, `enemy_fighter/bomber` (optional, nicht im Kern), `boss` (×2.5 Skalierung, nach UNTEN).
- **Projektile**: `laser_player` (gelb/grün), `laser_enemy` (rot).
- **Effekte**: Partikel per Fx.burst (Farbe passend zum Typ), Fx.float_text für Punkte.

## Sound (KIT.md Baukasten)
- `Sfx.play(self, "laser")` bei Spieler-Schuss (Volume -12 dB).
- `Sfx.play(self, "hit")` bei Gegner-Treffer.
- `Sfx.play(self, "break")` bei Meteor-Zerbrechen.
- `Sfx.play(self, "drop")` bei Kristall einsammeln.
- `Sfx.play(self, "powerup")` bei Upgrade-Wahl.
- `Sfx.play(self, "shield_up")` / `"shield_down"` bei Schild.
- `Sfx.play(self, "warning")` vor Boss.
- `Sfx.play(self, "boss_laser")` bei Boss-Schuss.
- `Sfx.play(self, "gameover")` bei Verlust.
- `Sfx.play(self, "lose")` bei Leben-Verlust.
- `Sfx.play(self, "back")` bei Menü-Schließen.
- `Sfx.muted` für Stummschaltung (optional Einstellung).

## Bildschirme (alles per Code in main.gd, keine .tscn)
1. **StartScreen**: Ui.screen, Titel-Label, Hinweis-Label, Start-Button (green), Highscore-Label.
2. **GameHUD**: Punkte-Label (oben links), Lebens-Anzeige (3 kleine Schiff-Icons oben rechts), Pause-Button (klein, grey, oben rechts).
3. **PauseScreen**: Ui.screen, "Pause", Weiter-Button (green), Neustart-Button (yellow), Hauptmenü-Button (grey).
4. **UpgradeScreen**: Ui.screen, "Upgrade wählen", 3 Buttons (je Label + Icon-Sprite), Auswahl per Tap.
5. **WinScreen**: Ui.screen, "Gewonnen!", Punkte, Highscore, Neustart-Button (green).
6. **LoseScreen**: Ui.screen, "Verloren", Punkte, Highscore, Neustart-Button (red).

## Aufbau der Skripte

### scripts/sim.gd (RefCounted, deterministisch, KEINE Grafik/Sound)
**State**:
- `cfg` (balance.json), `status`, `score`, `lives`
- `player_x`, `target_x`
- `entities: Array[Dictionary]` — alle aktiven Objekte (Schiff, Laser, Meteoriten, Kometen, Minen, Kristalle, Boss, Partikel-Requests)
- `upgrades: Dictionary` — aktive Upgrades mit Level/Timer
- `wave_timer`, `upgrade_timer`, `boss_timer`, `boss_spawned`, `boss_warned`
- `rng: RandomNumberGenerator` (Seed fix = 1)

**Vertrag**: `Sim.new(cfg)`, `step(delta)`, `score`, `status` ("playing"|"won"|"lost"), `lives`, `player_x`, `entities`, `upgrades`.

**step(delta)**:
1. Wenn status != playing: return.
2. Timer updaten (wave, upgrade, boss).
3. Spawn-Wellen nach Phase (Zeit-basiert).
4. Alle 30s: `status = "upgrade_pause"`, 3 zufällige Upgrades in `pending_upgrades` legen, warten bis `apply_upgrade(idx)` gerufen wird.
5. Boss bei 180s: Warnung (Flag), dann Boss spawnen, normale Spawner stoppen.
6. Input anwenden: `player_x = move_toward(player_x, target_x, speed * delta)` geclampet.
7. Auto-Fire: Schuss-Timer, bei Bereitschaft Laser-Entity spawnen (Upgrade beachten: double, spread, pierce, rate).
8. Entities updaten: Position, Leben, Kollisionen.
   - Laser ↔ Gegner: Leben -, Punkte +, bei 0: Entity entfernen, ggf. Zerbrechen (Meteorit → 2 kleinere), Kristall-Chance, Partikel-Request, Sound-Request.
   - Gegner/Gegner-Laser ↔ Spieler: Wenn kein Schild: Leben -, player_hit Flag, Screen-Shake-Request, Sound-Request. Schild: verbrauchen, Cooldown starten.
   - Kristall ↔ Spieler: Score +, Partikel, Sound.
9. Entities cullen (außerhalb Bildschirm + Margin).
10. Win/Loss prüfen: Boss tot → "won", Leben <= 0 → "lost".

**Methoden für main.gd**:
- `apply_upgrade(index: int)` — setzt Upgrade, `status = "playing"`.
- `get_upgrade_choices() -> Array[Dictionary]` — gibt 3 Optionen zurück (id, name, icon, desc).

### scripts/bot.gd (RefCounted, static act(sim))
**Strategie**:
- Nächstes bedrohliches Objekt finden (Gegner/Laser, das Spieler-Y kreuzt).
- `target_x` auf sichere X-Position setzen (Ausweichen).
- Bei Upgrade-Pause: erstes Upgrade wählen (deterministisch).
- Boss: Pattern erkennen, in Lücken bewegen.

### scripts/main.gd (Node2D, Einstieg, ALLE Grafik/Sound/Input/UI hier)
**Struktur**:
- `_ready`: config laden, `sim = Sim.new(config)`, `highscore = Save.read("highscore", 0)`, `show_start_screen()`.
- **Screen-Management**: `current_screen: Node` Reference. `clear_screen()` → `current_screen.queue_free()`. `show_*()` Funktionen bauen per Code (Ui.screen, Ui.button, Ui.label, Sprite2D).
- **Input**: `_unhandled_input` → Drag bewegt `sim.target_x`. Pause-Button → `show_pause_screen()`. Upgrade-Buttons → `sim.apply_upgrade(idx)`.
- `_process(delta)`: `sim.step(min(delta, 0.05))`. Dann **Render-Pipeline** aus `sim` State:
  - Hintergrund zeichnen (Sterne parallax).
  - Entities zeichnen per `_draw()`: Texturen zentriert (`pos - size/2`), Boss ×2.5, Flame animiert, Schild-Overlay, Damaged-Overlay (Timer).
  - HUD: Punkte, Leben-Icons.
  - Partikel-Requests aus sim abholen → `Fx.burst()`.
  - Screen-Shake-Requests → `Fx.shake()`.
  - Float-Text-Requests → `Fx.float_text()`.
  - Sound-Requests → `Sfx.play()`.
- `_draw`: Nur Hintergrund (Sterne), Rest per Code-Nodes oder draw_texture_rect in _draw für Performance.
- **Win/Loss**: Nach `sim.status` changed → `show_win_screen()` / `show_lose_screen()`, Highscore prüfen & `Save.store()`.

### data/balance.json
Alle Zahlenwerte (kein Code):
```json
{
  "lives": 3,
  "player_speed": 800,
  "player_width": 99,
  "fire_interval": 0.25,
  "laser_speed": 1200,
  "laser_width": 9,
  "meteor_big_hp": 3, "meteor_big_speed": 120, "meteor_big_spawn": 2.0, "meteor_big_score": 50,
  "meteor_med_hp": 2, "meteor_med_speed": 180, "meteor_med_score": 30,
  "meteor_small_hp": 1, "meteor_small_speed": 260, "meteor_small_score": 10,
  "comet_hp": 1, "comet_speed": 500, "comet_dx": 200, "comet_spawn": 5.0, "comet_score": 40,
  "mine_hp": 2, "mine_speed": 80, "mine_seek": 60, "mine_spawn": 8.0, "mine_score": 60,
  "crystal_chance": 0.3, "crystal_speed": 100, "crystal_score": 10,
  "upgrade_interval": 30.0,
  "boss_time": 180.0, "boss_hp": 150, "boss_speed": 50, "boss_score": 1000,
  "boss_pattern_a_interval": 2.0, "boss_pattern_b_interval": 4.0,
  "shield_cooldown": 10.0,
  "magnet_radius": 150.0
}
```

## Technische Grenzen (Einhaltung)
- Nur `scripts/*.gd`, `data/`, `main.tscn`, `PLAN.md`, `BACKLOG.md`, `game.json` veränderbar.
- Keine neuen `.tscn`, kein `scenes/`, alle UI per Code.
- `scripts/main.gd` Einstieg, `sim.gd`/`bot.gd` Namen bleiben.
- `tests/` unveränderlich.
- Jede Aufgabe: ganzes Spiel lauffähig, Tests grün.
- KIT.md nutzen (Ui, Sfx, Fx, Save), nichts selbst bauen.