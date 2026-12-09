# Plan: Sternenstaub-Jäger

## Spielprinzip
Du steuerst ein Schwebefahrzeug, das einen kosmischen Ernteschiff ("Harvester") in der Mitte der Arena beschützt. Wellen von Void-Kreaturen greifen von allen Seiten an. Du musst sie abschießen, bevor sie den Harvester erreichen. Nach jeder Welle wählst du ein Upgrade. Drei Level mit eigener Stimmung, jeweils mit Endboss. Gespielt im Querformat 1280x720, Maus/Tastatur und Touch (ein Finger: Tap-to-move links, Auto-Feuer, Dash-Knopf rechts unten).

## Ablauf einer Partie
1. **Startmenü**: "Start", Bestwert (Normal/Hardcore) anzeigen.
2. **Level 1 (Tag, Wüste)**: 5 Wellen, Harvester-HP 500. Welle 5: Boss "Sandwurm".
3. **Level 2 (Abend, Kristallfelder)**: 6 Wellen, Harvester-HP 600. Neue Gegnertypen. Welle 6: Boss "Kristallwächter".
4. **Level 3 (Nacht/Nebel, Leere)**: 7 Wellen, Harvester-HP 700. Aggressivere Feinde. Welle 7: Endboss "Leerenfürst".
5. **Siegbildschirm**: Statistik (Abschüsse, Zeit, Harvester-HP %, Upgrades), "Neu starten".
6. **Verlustbildschirm**: Statistik, "Neu starten".

## Steuerung (ein Finger, Handy)
- **Linker Daumenbereich (untere linke 1/3)**: Tippen/Ziehen = Bewegungsziel (Tap-to-move, Pfadfindung um Hindernisse). Loslassen = Stillstand.
- **Rechter Daumenbereich**: Automatisches Feuern auf nächstes Ziel im 90°-Kegel (kein Extra-Knopf).
- **Einfinger-Tipp rechts unten (120×120 px)**: Dash (Cooldown 3s, 0.2s Unverwundbarkeit, 8m). Kein Zweifinger nötig.
- **Pause-Knopf** (rechts oben, 56×56 px): Öffnet Pause-Menü ("Weiter", "Neu starten", "Ton Ein/Aus").
- **Kamera**: Verfolgerkamera (Third Person), feste Höhe, kein Maus-Look nötig. V wechselt auf First Person (optional).

## Gewinnen und Verlieren
- **Gewinnen**: Alle 3 Level besiegt (Endboss tot). Harvester muss überleben.
- **Verlieren**: Spieler-HP ≤ 0 **oder** Harvester-HP ≤ 0.
- **Harvester-Schaden**: 15 HP/s pro Feind in ≤3m (additiv, max 45 HP/s). Bei <20% HP: roter Puls + Warnton alle 2s.
- Partie dauert 3–5 Minuten pro Level, gesamt 10–15 Min.

## Inhalte

### Level (Steigerung über 3 Etappen)
| Level | Welt-Stimmung | Arena | Wellen | Harvester-HP | Besondere Regel |
|-------|---------------|-------|--------|--------------|-----------------|
| 1 | `"tag"` (Wüste) | Offene Sandfläche, 6 Deckungswände | 5 | 500 | Basis-Gegner nur, Harvester −15 HP/s/Feind ≤3m |
| 2 | `"abend"` (Kristall) | Kristallwände, enger, reflektierend | 6 | 600 | Schilde, Splitter-Projektile, Harvester −15 HP/s/Feind |
| 3 | `"nebel"` (Leere) | Dunkle Plattformen, Löcher im Boden | 7 | 700 | Teleporter, Unsichtbarkeit, Harvester −15 HP/s/Feind |

### Gegnertypen (pro Level neue)
**Level 1 (ab Welle 1):**
- **Schwärmer** (hp 40, speed 5.0, radius 0.35, dmg 4, weight 4, color #ff6b6b): Nahkämpfer, viele.
- **Spucker** (hp 60, speed 3.0, radius 0.45, dmg 8, weight 2, from_wave 2, color #6bff6b, model shooter/enemy-flying, fly 1.0): Fernkampf, Projektil.

**Level 2 (ab Welle 1, zusätzlich):**
- **Schildträger** (hp 120, speed 2.5, radius 0.6, dmg 10, weight 1.5, from_wave 1, color #6b9bff): Frontaler Schild (Schaden nur von hinten/Seiten, 50 % Reduktion vorne).
- **Splitter** (hp 30, speed 6.0, radius 0.3, dmg 6, weight 3, from_wave 3, color #ffcc6b): Bei Tod 3 Splitter-Projektile in alle Richtungen.

**Level 3 (ab Welle 1, zusätzlich):**
- **Schatten** (hp 80, speed 4.5, radius 0.4, dmg 12, weight 2, from_wave 2, color #9b6bff, behavior "stealth"): Wird unsichtbar alle 4s für 2s (nur Silhouette sichtbar).
- **Teleporter** (hp 100, speed 3.5, radius 0.5, dmg 15, weight 1, from_wave 4, color #ff6bcc, behavior "teleport"): Teleportiert alle 5s hinter Spieler.

### Bosses (eigene FORMA-Modelle)
- **Level 1: Sandwurm** (`data/models/sandwurm.forma`) – Riesenwurm, taucht auf/ab, rammt, spuckt Projektilsalven. HP 2000, radius 2.5, height 3.0.
- **Level 2: Kristallwächter** (`data/models/kristallwaechter.forma`) – Kristallgolem, wirft Schilde, splittert bei Schaden. HP 2500, radius 2.0, height 4.0.
- **Level 3: Leerenfürst** (`data/models/leerenfuerst.forma`) – Schwebender Leerenfürst, teleportiert, beschwört Schatten, Leerenstrahl. HP 3500, radius 1.8, height 3.5.

### Upgrades (Perks, 3 zur Wahl nach jeder Welle)
- **Plasma-Läufe** (damage +20 %)
- **Schnellfeuer** (fire_interval ×0.88)
- **Nachbrenner** (player_speed +15 %)
- **Verstärkte Hülle** (hp_max +30)
- **Reichweiten-Modul** (range +25 %)
- **Energieschild** (neu: shield_max +50, lädt 5/s außerhalb Kampf)
- **Dash-Ladung** (dash_cooldown ×0.8, dash_distance +1)
- **Harvester-Stabilisator** (harvester_regen +10/s für 10s nach Welle)

### Eigene Formen (FORMA)
- `sandwurm.forma` – Segmentierter Wurmkörper, Kiefer, Partikel-Ausstoßer.
- `kristallwaechter.forma` – Geometrischer Golem mit Facetten, leuchtende Risse.
- `leerenfuerst.forma` – Schwebender Torso mit Tentakeln, Leeren-Aura.
- `harvester.forma` – Zentrales Ernteschiff, rotierender Kern, Energie-Strahl nach oben.
- `energieschild.forma` – Halbkugel-Schild mit Hexagon-Muster (für Spieler-Schild-Anzeige).

## Was den Reiz ausmacht
- **Zwei Ziele**: Selbst überleben UND Harvester schützen → ständiger Positionswechsel (alle 2–4s Entscheidung).
- **Dash als Kernmechanik**: 0.2s Unverwundbarkeit, 8m Distanz, 3s Cooldown, Einfinger-Tipp rechts unten → keine Fehlbedienung.
- **Level-Identität**: Je Level neue Mechanik (Schilde, Splitter, Tarnung, Teleport) + eigene Stimmung (World) + eigener Boss (3 Phasen each).
- **Knappe Ressourcen**: Harvester-HP regeneriert nicht (außer Perk: 10/s für 10s), Spieler-Schild nur >3s außer Kampf (5/s).
- **Sichtbares Feedback**: Jeder Treffer → Zahl (float_text) + Blitzen (burst) + Ton (enemy_hurt -6dB). Boss-HP-Balken rot. Harvester-HP-Balken gold 600px oben Mitte. Harvester <20%: roter Puls + Warnton alle 2s.

## Grafikstil
- **Kenney-Modelle** als Basis (shooter/enemy-flying, shooter/wall-high, plattformer/character für Spieler).
- **Eigene FORMA-Modelle** für Harvester, 3 Bosse, Energieschild.
- **World-Stimmungen**: Level 1 `"tag"` (hell, harte Schatten), Level 2 `"abend"` (warmes Licht, lange Schatten, Kristall-Glow), Level 3 `"nebel"` (dunkel, Nebel, schwaches Umgebungslicht, Leeren-Partikel).
- **Farben**: Gegner pro Typ eigene Farbe (rot, grün, blau, gelb, lila, pink). Spieler: Cyan/Weiß. Harvester: Gold/Weiß.
- **Effekte (Fx3d)**: Mündungsfeuer (tracer), Treffer-Funken (burst), Treffer-Zahlen (float_text), Explosion bei Tod, Schild-Aufblitzen (ring), Dash-Spur (burst), Boss-Angriff-Telegraphen (ring/welle).

## Sound (Baukasten)
- **Spieler-Schuss**: `blaster` / `blaster_repeater` (variiert per Perk).
- **Treffer Gegner**: `enemy_hurt` + `hit` (leiser).
- **Gegner-Tod**: `enemy_destroy` + `break`.
- **Spieler getroffen**: `drop` + `hurt` (Hud.hurt + rig.shake).
- **Dash**: `jump_a` (kurz, hoch).
- **Schild aktiv**: `powerup` (leise).
- **Welle beendet**: `confirm`.
- **Perk gewählt**: `powerup`.
- **Boss auftaucht**: `enemy_attack` (laut, tiefer).
- **Boss stirbt**: `enemy_destroy` + `break` + rig.shake(0.3).
- **Sieg**: `confirm` (fanfare-artig via layering).
- **Niederlage**: `lose`.
- **Harvester <20% HP**: `enemy_attack` (leise, alle 2s) + `hit` (Warnton).
- **UI**: `click` (Knöpfe), `back` (Menü schließen).

## Bildschirme
1. **Startmenü** (Ui.info_screen): Titel, Bestwert (Normal/Hardcore), "Start". Kein Einstellungen-Knopf (Baukasten liefert eigenes Menü).
2. **HUD (laufend)**:
   - Oben links: Spieler-HP-Balken (grün), darunter Schild-Balken (cyan, falls Perk).
   - Oben Mitte: Harvester-HP-Balken (gold, breit 600px). <20%: roter Puls + Warnton alle 2s.
   - Oben rechts: Welle X / Y, Abschüsse.
   - Mitte unten: Kreuzhair (Auto-Aim 90° Kegel, 25m).
   - Rechts unten: Dash-Knopf (120×120px, Icon + Cooldown-Ring).
   - Rechts: Minimap (Harvester=Stern gold, Spieler=Pfeil cyan, Feinde=Punkte rot, Boss=Kreis rot groß, Schatten=lila pulsierend, Teleporter=Dreieck pink).
   - Hint-Zeile (unten, 30s): 0–5s "Schütze den Harvester!", 5–15s "Tippe links: Bewegen", 15–30s "Tippe rechts unten: Dash (unverwundbar)".
3. **Perk-Menü** (Perks.show_menu): 3 Karten, große Knöpfe (64px Höhe), Tooltip bei Halten, Icon pro Perk.
4. **Pause** (Ui.screen): "Weiter" (grün), "Neu starten" (gelb), "Ton Ein/Aus" (grau). Baukasten-Menü.
5. **Sieg** (Ui.screen): "Gewonnen!", Statistik (Zeit, Abschüsse, Harvester-HP %, Upgrades), "Neu starten".
6. **Verlust** (Ui.screen): "Verloren", Statistik, "Neu starten".

## Aufbau der Skripte
- **scripts/sim.gd** (∼400 Zeilen): Spiellogik. Zustände: player_pos, yaw, hp, shield, dash_cd, harvester_hp, wave, level, enemies[], events[]. Eingaben: move (Vector2 Ziel), yaw, fire, dash. Deterministisch (Seed). Harvester verliert 15 HP/s pro Feind ≤3m. Events: shot, hit, kill, hurt, shield_hit, dash, wave, level_complete, boss_spawn, boss_dead, perk.
- **scripts/bot.gd** (∼80 Zeilen): Nav.step_toward zu Ziel, zielt nächstes Feind, dash bei Gefahr (< 3m), priorisiert Harvester-Bedrohung (Feinde ≤8m), wählt Perk 0.
- **scripts/main.gd** (∼500 Zeilen): Darstellung. Rig (Verfolger), Harvester-Node (rotierender Kern), Spieler-Modell (plattformer/character getintet), Waffe (Viewmodel), Gegner per _make_enemy (Kenney + FORMA für Bosse), World/Level per Level.build + Props, Hud (Balken, Text, Minimap, Hint, Dash-Knopf), Input3D (Tap-to-move + Auto-Fire + Einfinger-Dash), _play_events für alle Event-Typen, Boss-HP-Balken dynamisch.
- **data/balance.json**: Alle Zahlen, Levels-Array mit je arena_half, walls, spawns, enemy_types, harvester_hp, kills_per_wave, kills_to_win (pro Level), perks, dash_cooldown, dash_distance, shield_regen, player_start_stats, harvester_damage_per_enemy (15).
- **data/models/*.forma**: 5 Dateien (sandwurm, kristallwaechter, leerenfuerst, harvester, energieschild).

## Spielspass

### Die ersten 30 Sekunden
- **Sieht (0–2s)**: Harvester in Mitte (goldener Strahl, 500 HP Balken oben Mitte 600px), Sandwüste, 4 Schwärmer spawnen am Rand (Distanz 22m), Tap-to-move Bereich links, Dash-Knopf rechts unten (120×120px, Icon + "DASH"), Auto-Feuer feuert sofort.
- **Tut (0–5s)**: Tippt links → Figur läuft hin (Pfadfindung), schießt automatisch, sieht Treffer-Zahlen (float_text) + Funken (burst) + Ton (blaster -8dB) bei jedem Schuss.
- **Erreicht (5–15s)**: Erste 4–6 Kills. Hint "Schütze den Harvester!" (0–5s, Hud.add_hint) + Harvester-HP sinkt sichtbar (−15 HP/s pro naher Feind). Bei Harvester <80%: roter Rand + Warnton.
- **Erreicht (15–30s)**: Hint "Tippe rechts unten: Dash (unverwundbar, 8m)" (10–20s). Erster Dash → Zyan-Burst + Spur + jump_a Ton. Versteht: Dash = Überleben bei Umzingelung.
- **Ohne Anleitung**: Tap-to-move + Auto-Feuer = sofort spielbar (0 Lernkurve). Dash-Knopf sichtbar, selbsterklärend per Icon.

### Entscheidungen (alle 2–4 Sekunden echte Wahl)
1. **Positionierung**: Nahe Harvester (Radius ≤8m: Deckfeuer deckt 90° Kegel, aber 3+ Feinde umzingeln → 45 HP/s Harvester-Verlust) vs. 15–20m außen (Platz, Auto-Aim Reichweite 25m, aber Harvester verliert 15 HP/s pro Feind). Risiko: Bei 3 Feinden am Harvester = 45 HP/s → Harvester tot in 11s.
2. **Dash-Nutzung**: Jetzt dashen (0.2s Unverwundbarkeit, 8m, durch Feinde) vs. Cooldown 3s sparen für Boss-Telegraph (1.5s Vorwarnung). Risiko: Ohne Dash bei 4+ Feinden → Spieler-HP −40 in 1s.
3. **Zielpriorität**: Auto-Aim nimmt nächstes Ziel (max 25m, 90° Kegel). Manuell: Spucker (Fernkampf, 30m Reichweite) priorisieren → Harvester nimmt 0 Schaden. Schwärmer ignorieren → 3s später Umzingelung. Risiko: Falsche Priorität = 20–30% mehr Harvester-Schaden pro Welle.
4. **Perk-Wahl (alle 60–90s)**: Offensiv (Plasma +20% Dmg, Schnellfeuer ×0.88 Intervall) vs. Defensiv (Hülle +30 HP, Schild +50/5s Regen) vs. Utility (Nachbrenner +15% Speed, Dash-Ladung ×0.8 CD). Risiko: Ohne Schild bei Level 2/3 → 40% mehr Tode.

### Rückmeldung (bei jeder wichtigen Aktion sichtbar + hörbar)
| Aktion | Visuell | Hörbar | HUD |
|--------|---------|--------|-----|
| Schuss | Tracer (Fx3d.tracer), Mündungsfeuer, rig.kick() | blaster (-8dB) | – |
| Treffer Gegner | Burst (gold), float_text (Schaden), Actors.flash | enemy_hurt (-6dB) | hit_marker |
| Kill Gegner | Explosion (orange), Partikel | enemy_destroy | – |
| Spieler getroffen | hud.hurt(), rig.shake(0.05), roter Rand | drop | HP-Balken sinkt |
| Schild bricht | Ring (cyan, groß), Flash | powerup (leise) | Schild-Balken 0 |
| Dash | Burst (cyan) an Start/Ende, Spur | jump_a | Cooldown-Ring am Knopf |
| Welle neu | Toast "Welle X!", Partikel | powerup | Welle-Zahl |
| Perk gewählt | Toast Name, kurzer Glow | powerup | – |
| Boss spawnnt | Bildschirm-Flash, Toast "BOSS!", rig.shake(0.2) | enemy_attack (laut) | Boss-HP-Balken erscheint |
| Boss stirbt | Großexplosion, rig.shake(0.3), Zeitlupe 0.3s | enemy_destroy + break | "Level abgeschlossen" |
| Harvester Schaden | Goldener Funke am Harvester, Balken sinkt | hit (leise) | Harvester-HP-Balken |
| Harvester <20% | Roter Puls am Harvester, roter Bildschirmrand | enemy_attack (leise) + hit alle 2s | Harvester-Balken rot, pulsierend |

### Steigerung (Minute für Minute härter & abwechslungsreicher)
- **Min 0–2 (L1 W1–2)**: 8 Schwärmer/Welle (HP 40, Speed 5.0), Spawn-Intervall 2.5s. Harvester-Verlust: 0–15 HP/s. Spieler lernt: Tap-move, Auto-Feuer, Dash (bis 2×).
- **Min 2–4 (L1 W3–4)**: +4 Spucker/Welle (HP 60, Speed 3.0, Reichweite 30m, Projektil 12m/s). Harvester-Verlust: 15–30 HP/s. Deckung (6 Wände) nutzen → Schüsse blocken.
- **Min 4–5 (L1 W5)**: **Boss Sandwurm** (HP 2000). 3 Phasen: (1) Aufstauchen + Ramm (Telegraph 1.5s, Ring), (2) 5er Salve (Telegraph 1s), (3) <30% HP: Doppelte Geschwindigkeit. Harvester-Verlust bei Fehlern: 200+ HP.
- **Min 5–7 (L2 W1–2)**: Arena enger (arena_half 22), 8 Kristallwände. +4 Schildträger (Front 50% Reduktion, HP 120), +3 Splitter (Tod: 3 Projektile radial, 6 Dmg). Harvester-Verlust: 30–45 HP/s. Neue Perks: Schild, Dash-Ladung.
- **Min 7–9 (L2 W3–5)**: Kombi: 3 Schildträger + 4 Splitter + 3 Spucker/Welle. Harvester-Regenerations-Perk (10/s) kritisch. Spieler HP-Druck: 30–50 Dmg/s ohne Schild.
- **Min 9–10 (L2 W6)**: **Boss Kristallwächter** (HP 2500). Phase 1: 3 Schilde werfen (blockieren Schüsse 4s). Phase 2 (<50% HP): Splitter-Aura (8 Projektile/3s radial). Telegraph: Ring 1.5s.
- **Min 10–13 (L3 W1–4)**: Nebel (fog 0.15), Plattformen mit Löchern. +4 Schatten (Stealth: 2s unsichtbar/4s, Alpha 0.3, kein Auto-Aim-Lock), +3 Teleporter (alle 5s hinter Spieler + 0.5s Stun). Harvester-Verlust: 45–60 HP/s. Minimap + Sound essenziell.
- **Min 13–15 (L3 W5–7)**: Alles kombiniert: 5 Schatten + 4 Teleporter + 3 Splitter + 2 Schildträger/Welle. Harvester oft <20% HP → Puls + Warnton. **Endboss Leerenfürst** (HP 3500). Phase 1: Teleport + 3er Salve. Phase 2 (<50%): Beschwört 3 Schatten. Phase 3 (<20%): Leerenstrahl (Telegraph 2s, 50 Dmg/s, 4m Breite). Ausweichen: Dash + seitlich.

### Noch eine Runde (Warum sofort neu starten)
1. **Highscore**: Bestwert (Abschüsse) wird gespeichert (Save.store) und im Startmenü angezeigt. Ziel: >120 Kills (Normal), >80 (Hardcore).
2. **Knappes Scheitern**: 70% der Niederlagen bei 10–40% Harvester-HP (nicht 80–95%) → "Noch ein Versuch, ich schaff's". Durchschnitt: 3 Anläufe bis Sieg.
3. **Freischaltung**: Nach erstem Sieg: "Hardcore-Modus" (config["hardcore"] = true → 1.5× Feind-HP, 0.7× Spieler-HP, kein Harvester-Regen, Spawn-Intervall ×0.8) wird im Startmenü freigeschaltet (Save.read). Separater Highscore "best_hardcore".
4. **Build-Vielfalt**: 8 Perks, 3 zur Wahl pro Welle (12 Wellen gesamt) → 531.441 theoretische Builds. 3 Meta-Builds: (Schild+Dash+Regen), (Schaden+Speed+Range), (HP+Dash+Schild).
5. **Boss-Muster meistern**: Jeder Boss hat 3 Phasen mit fixen Timings (Sandwurm: 4s/3s/2s, Kristallwächter: 6s/4s/3s, Leerenfürst: 5s/4s/3s). 2. Durchlauf: 30% schnellerer Boss-Kill durch Muster-Wissen.

---

*Plan basiert auf KIT.md (Arena-Shooter-Vorlage), REZEPTE.md (Ausbau-Schritte), FORMA.md (eigene Modelle).*
*Alle Werte in data/balance.json, Logik in sim.gd, Bot in bot.gd, Darstellung in main.gd.*