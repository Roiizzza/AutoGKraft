# Plan: Kristall-Kavernen

## Spielkonzept

**Genre:** Arena-Shooter (First/Third Person)  
**Setting:** Kristalline Höhlenwelten – der Spieler verteidigt den pulsierenden Kristall-Kern gegen Wellen verderbter Kreaturen.  
**Kernmechanik:** Wellenbasiertes Überleben mit Perk-Auswahl alle 10 Abschüsse, drei Level mit steigender Schwierigkeit, Endboss in jeder Stufe.

## Spielablauf

1. **Startbildschirm:** Titel, Bestwert (Highscore), Knopf "Start"
2. **Spielphase:** 
   - Level 1 (Tag): Weite Arena, 10 Wellen, Kristall-Wächter als Boss bei Welle 10
   - Level 2 (Nebel): Kleinere Arena, dichtere Spawns, neuer Boss
   - Level 3 (Nacht): Kompakte Arena, maximale Spawn-Rate, finaler Boss
   - Nach Level-3-Boss: Siegbildschirm
3. **Perk-System:** Alle 10 Kills Auswahl aus 3 zufälligen Perks (Schaden, Feuerrate, Tempo, HP, Durchdringung, Regeneration)
4. **Game Over:** Bei HP ≤ 0 → "Verloren"-Bildschirm mit "Neu starten"
5. **Sieg:** Nach Level-3-Boss → "Gewonnen"-Bildschirm mit Statistiken

## Gegner-Typen

| Name | HP | Speed | Radius | Schaden | Ab Welle | Verhalten | Modell |
|------|-----|-------|--------|---------|----------|-----------|--------|
| Krabbler | 110 | 3.0 | 0.45 | 2 | 1 | Seek (Boden) | Kenney Character |
| Splitter-Drohne | 80 | 4.5 | 0.35 | 1.5 | 2 | Fly (ignoriert Wände) | Kenney Enemy-Flying |
| Kristall-Golem | 300 | 1.8 | 0.85 | 6 | 3 | Strafe (Distanz 6-8m) | Kenney Character (skaliert 2.8, getönt #00ffff33) |
| Kristall-Wächter (Boss) | 1400 | 0.9 | 1.6 | 7 | 10 | Phase 0: Rammen 30s, Phase 1: Strafe + Schuss alle 2s | FORMA custom/kristall_waechter |

## Level-Design

| Level | Arena | Spawn-Intervall | Max Gegner | Thema | Boss bei Kill |
|-------|-------|-----------------|------------|-------|---------------|
| 1 | 44×44, 8 Wände | 1.5s | 5 | Tag | 15 |
| 2 | 36×36, 9 Wände | 1.2s | 6 | Nebel | 15 |
| 3 | 32×32, 5 Wände | 1.0s | 7 | Nacht | 15 |

## Perks (6 zur Auswahl, 3 pro Angebot)

| ID | Name | Text | Stat | Mul/Add |
|----|------|------|------|---------|
| dmg | Splitter-Schärfe | +25% Schaden | damage | mul 1.25 |
| rate | Schnell-Lader | 15% schneller schießen | fire_interval | mul 0.85 |
| speed | Phasen-Schritt | +12% Tempo | player_speed | mul 1.12 |
| hp | Kern-Rüstung | +30 Leben | hp_max | add 30 |
| pierce | Durchdringung | Schuss trifft 2 Ziele | pierce | add 1 |
| regen | Essenz-Fluss | 2 HP/s Regeneration | regen | add 2.0 |

## Spieler-Werte (Basis)

- HP: 250, Speed: 5.5, Sprint: ×1.4
- Feuerintervall: 0.35s, Schaden: 15, Reichweite: 45
- Pierce: 0, Regeneration: 2 HP/s
- Wellen-Speed-Bonus: +8% pro Welle

## Bot-Validierung (2 Runs, deterministisch)

| Metrik | Wert |
|--------|------|
| Sieg-Rate | 2/2 (100%) |
| Median-Gesamtzeit | 210 s |
| Kills pro Run | 59 |
| Status | Gewonnen (alle 3 Level + 3 Bosse) |
| Determinismus | 2× testen → identische Ergebnisse (210s, 59 Kills, won) |
| Spawn-Lücken | Keine >8s (konstante Spawn-Rate durch niedrige Intervalle) |

## Spielgefühl-Ziele (aus Etappe 2)

- Erste 15s → 3 Kills (Bot: ~11s)
- Welle 2 (ca. 15s): Drohne spürbar
- Welle 3 (ca. 30s): Golem fordernd, aber fair
- Boss-Kampf: ~60s (Phase 0: 30s Rammen, Phase 1: 30s Strafe+Schuss)
- Treffer-Feedback: Shake (0.08), Hit-Marker, Float-Text, Sound, Partikel
- Touch: Deadzone 0.15, Autofeuer bei Hold >0.3s
- Perk-Wirkung sofort spürbar (z.B. +25% Schaden → Kill-Time -20%)

## Technische Architektur

- **sim.gd** (~220 Zeilen): Reine Spiellogik, deterministisch, keine Nodes
- **bot.gd** (~50 Zeilen): Test-Spieler, priorisiert Boss, nutzt Steering
- **main.gd** (~420 Zeilen): Darstellung, Input, Events→Effekte, Menüs
- **balance.json**: Alle Zahlenwerte, Levels, Gegner, Perks
- **FORMA-Modelle:** `custom/kristall_kern` (Deko/Ziel), `custom/kristall_waechter` (Boss)
- **Kenney-Modelle:** Character (Golem/Krabbler), Enemy-Flying (Drohne), Blaster (Waffe), Wall-High (Wände)

## Menüs & HUD (aus Kit)

- Start: Ui.screen + Ui.menu_button "Start"
- Pause: "II"-Knopf → Ui.screen "Pause" mit "Weiter"/"Neu starten"
- Perk-Wahl: Perks.show_menu (3 Karten, Tasten 1/2/3 + Touch)
- Ende: Ein Bildschirm, bedingter Text Sieg/Niederlage, Stats, "Neu starten"
- HUD: HP-Balken, Boss-Balken (unten Mitte), Kill-Counter, Wellen-Anzeige, Minimap, Crosshair, Toasts

## Steuerung

- **Tastatur/Maus:** WASD/Pfeile bewegen, Maus umsehen, Leertaste/Linksklick schießen, Shift sprinten, V Kamera wechseln, Esc Pause
- **Touch:** Virtueller Stick (links), Wischen (rechts, Kamera), Feuer-Knopf (Autofeuer bei Hold), Kamera-Knopf, Pause-Knopf

## Optik & Atmosphäre

- World-Themes: "tag", "nebel", "nacht" (World.build)
- Kristall-Kern in Arenamitte (pulsierend, emissive #00ffff)
- 8 Kristall-Cluster als Deko (Seed 7, deterministisch)
- Partikel: Tracer (cyan), Boss-Tracer (magenta), Burst, Explosion, Ring, Float-Text
- Kamera-Shake auf Treffer (0.08), Kick auf Schuss
- Boss-Phasen visuell: Phase 0 weiß, Phase 1 magenta emissive

## Freischaltung & Highscore

- Bestwert (Kills) wird in Save.store("best") persistiert
- Startbildschirm zeigt Bestwert in Gold (48px)
- Nach Sieg: Highscore-Update, "Gewonnen"-Bildschirm

## Bekanntes Limit

- Keine weiteren .tscn-Dateien, alles per Code
- Dateien unter 500 Zeilen
- Kit-Module unverändert nutzen

## Nächste Schritte (Post-Launch)

- Weitere Enemy-Typen (Splitter, Scharfschütze, Schwarm)
- Mehr Perks (Lebensdiebstahl, Schild, Flächenangriff)
- Endlos-Modus nach Level 3
- Visuelle Upgrades: Partikel-Trails, Umgebungs-Details
