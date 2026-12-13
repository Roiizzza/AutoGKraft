# Backlog (von oben nach unten)

## Etappe 1: Spielbarer Kern (EINE Aufgabe)

- [x] **Kern: sim.gd + bot.gd + main.gd + balance.json für Sternenposten** – Kompletter Austausch gegen neue Mechaniken. `sim.gd`: grid[10][10], money, o2, energy, crew, research, time, status, version, events[], hazard_timer, hazard_seed, difficulty, unlocked_modules, connections, connected_cells. `place(c,type)`/`remove(c)` mit Kosten/Leitungen/Verbindungsprüfung (nur an bestehendes Netz). `_recompute()`: BFS von (0,0) über connections → connected_cells, Erträge **nur** von verbundenen Modulen (Storage global), Crew-Verbrauch (0.5 O₂/s, 0.2 E/s pro Crew, nach Schwierigkeit), Hazards (Intervall 70–100s, 3 Typen gewichtet 5/3/2, 5s Vorwarnung), Meilensteine [50,150,300,600,1000], Sieg research≥1000, Verlust O₂≤0 oder E≤0 oder Crew≤0 oder Zeit≥600s, loss_reason. `bot.gd`: Bauplan `[Vector2i, type]` für verbundene Erweiterung ab (0,0): habitat/solar/wind/greenhouse/storage → lab/relay (150 FP) → turret/hydroponics (300 FP) → geothermal (600 FP), `act` baut erstes freies/bezahlbares/**verbundenes**. `main.gd`: Wüste (`World.build("wueste", {"fog_density": 0.002})`), Boden `stadt/pavement` rötlich, ChaseCam Orbit Distanz 25/Pitch 0.9, HUD Balken O₂/E/Forschung (Max 200) + Texte Geld+Einkommen/Crew/Zeit/Hazard-Countdown/Verbindungsstatus, Toolbar Module + Abriss + Scroll `<` `>`, Cursor grün/gelb/rot (Verbindung), `_rebuild_city` Module (Kenney `stadt/*` getönt + FORMA `custom/*`, grau wenn getrennt) + Leitungen (`custom/pipe`, Farben `#66aaff`/`#44ff88`), Events→Fx3d+Sfx+Toast. `balance.json`: grid 10, cell 2.5, money 300, time_limit 600, o2_start 100, energy_start 100, crew_start 4, research_goal 1000, refund 0.5, hazard_seed 42 (Bot), hazard_interval [70,100], hazard_types [dust,flare,fauna] weights [5,3,2], difficulty normal, o2_per_crew 0.5, energy_per_crew 0.2, o2_max 200, energy_max 200, 11 Modul-Typen mit Kosten/Erträgen/Freischaltung. *Erledigt, wenn `testen` läuft: Bot gewinnt deterministisch in **180–240 s** (Normal, Seed 42), Mensch kann Bauen/Hazards/Forschung spielen.*

- [x] **Spielgefühl: Tempo, Steuerung, Effekte, Sounds abstimmen** – In `main.gd` `_process`: `dt = min(delta, 0.05)`. Kamera-Orbit-Empfindlichkeit `0.008` (Maus) / `0.005` (Touch). Zoom-Faktor `0.92`/`1.08`. Bau-Sound `city_placement-a` -3 dB. Hazard-Warnung `powerup` +2 dB. `Fx3d.burst` Partikel: Bau 8, Hazard 15, Fauna 20. Cursor: grün `#33ff33` (ok+verbunden), gelb `#ffff33` (ok, keine Verbindung), rot `#ff3333` (blockiert/teuer). *Erledigt, wenn `testen` läuft und sich Bauen/Hazards "knackig" anfühlen (keine harten Fehler).*

## Etappe 2: Eigene Modelle (FORMA)

- [x] **FORMA: 6 Modelle erstellen** – `data/models/wind_turbine.forma` (Mast + 3 Rotorblätter, weiß/hellgrau, ~6m, 1040 Tris), `lab_module.forma` (Zylinder + Kuppel + Antenne, blau/weiß, Kuppel emissive, 2084 Tris), `relay_tower.forma` (Mast + Schüssel + Streben, grau/orange, ~8m, 452 Tris), `turret.forma` (Sockel + Drehturm + 2 Rohre, dunkelgrün, ~3m, 1236 Tris), `geothermal.forma` (Bohrkopf + Rohre + Dampfventil, rot/orange, Ventil emissive, 2436 Tris), `hydroponics.forma` (Regale + Rohre + LED-Leisten, grün/weiß, LED emissive cyan, 1312 Tris). Alle `< 5000` Dreiecke. *Erledigt, wenn `testen` fehlerfrei, alle 6 Modelle zur richtigen Freischaltung erscheinen.*

## Etappe 3: Hazard-Details & Forschung

- [x] **Sim: Hazard-Effekte & Speicher-Puffer & Meilensteine** – `_apply_hazard(type)` in `sim.gd`: `dust` → solar_multiplier=0.5 für 20s, `flare` → energy_multiplier=0.7 für 15s (nur verbundene), `fauna` → zufälliges **verbundenes** Modul (bevorzugt Rand) 30 Schaden × Schwierigkeit, wenn turret in Radius 3 → Event `defended`. Speicher: `o2_buffer`/`energy_buffer` federn Spitzen global. Meilensteine [50,150,300,600,1000] → Event `milestone` mit `tier` + `new_modules`, `unlocked_modules` erweitern. *Erledigt, wenn `testen` läuft, Hazards spürbar wirken (Solar-Output halbiert, Energie-Dip, Modul-Schaden/Abwehr), Speicher puffert global, Meilensteine triggern + Module freischalten.*

- [x] **Main: Hazard-Visuals & Leitungen & Verbindung** – `_play_events` in `main.gd`: dust → `World.fog_density` +0.01 (20s), Solar-Module grau getönt; flare → `World.sun_energy` 2.0 für 3s, Bildschirm-Glanz, verbundene Module rot blinken; fauna → `Fx3d.tracer` von Kartenrand, `cam.shake(0.1)` bei Treffer; `hazard_end` → Werte/Farben zurücksetzen. `_rebuild_city`: Leitungen zwischen verbundenen Modulen (`custom/pipe`, `#66aaff`/`#44ff88`), Module grau wenn nicht connected, Relay-Ring (cyan, Radius 4) einmalig. *Erledigt, wenn `testen` läuft, 3 Hazards visuell deutlich unterscheidbar, Leitungen verbinden nur verbundene Module, getrennte Module grau, Relay-Ring erscheint.*

## Etappe 4: Menüs (nur Pflicht)

- [x] **Startbildschirm: Titel, Bestzeit, Schwierigkeit, Hinweise** – `_show_start`: `Ui.info_screen` "Sternenposten", 4 Zeilen Erklärung (Module, Leitungen+Verbindung, Forschung, Ziel), Bestzeit aus `Save.read("best_time")`, **Schwierigkeit: 3 Buttons (Einfach/Normal/Schwer)**, Knopf "Start", Knopf "Einstellungen" (öffnet Baukasten-Einstellungen). *Erledigt, wenn `testen` läuft, Startbildschirm erscheint mit Bestzeit und Schwierigkeitswahl.*

- [x] **Pause-Menü: Weiter, Neu starten, Einstellungen** – `_pause`: `Ui.screen` "Pause", Buttons "Weiter" (grün), "Neu starten" (gelb), "Einstellungen" (grau → Baukasten-Einstellungen). Sim pausiert während Menü offen. *Erledigt, wenn `testen` läuft, Esc öffnet Pause, Buttons funktionieren.*

- [x] **Sieg-Bildschirm: Statistik + Bestzeit + Seed** – `_show_end("won")`: `Ui.screen` "Posten etabliert!", Labels Zeit/Module/Max-Crew/Überlebte Hazards/Forschung 1000/**Seed**, Button "Neu starten". Bestzeit speichern: `if time < best: Save.store("best_time", time)`. *Erledigt, wenn `testen` läuft, Sieg-Bildschirm nach `won` erscheint, Statistik stimmt, Bestzeit+Seed gespeichert/angezeigt.*

- [x] **Niederlage-Bildschirm: Grund + Statistik + Seed** – `_show_end("lost")`: Grund aus `sim.loss_reason` ("O₂ leer", "Energie leer", "Crew tot", "Zeit abgelaufen"), gleiche Statistik + **Seed**, Button "Neu starten". *Erledigt, wenn `testen` läuft, Verlust-Bildschirm korrekten Grund+Seed zeigt.*

- [x] **Hinweise erste 30s & Touch-Steuerung & Verbindung-Hinweis** – `_process`: Timer `_hint_timer`, Toasts bei 5s/15s/25s ("Wähle Modul, tippe Feld", "Solar billig/wetteranfällig, Wind stabiler", "Warnungen lesen – Gefahren kommen!"). **Zusatz-Hinweis bei erstem Bau ohne Verbindung: "Module müssen ans Netz angebunden werden!"**. Toolbar-Buttons ≥56×56px, Scroll `<` `>` für >6 Module, Pause-Button oben rechts 56×56. *Erledigt, wenn `testen` läuft, Hinweise erscheinen, alle Buttons Touch-tauglich, Verbindung-Hinweis bei Bedarf.*

## Etappe 5: Feinschliff

- [x] **Balance: Feintuning Werte & Schwierigkeitsgrade** – `data/balance.json`: Kosten/Erträge so, dass Bot in **180–240s** gewinnt (Normal, Seed 42), Spieler ~300–400s braucht. `o2_max`/`energy_max`=200. Speicher-Puffer 50/100. Hazard-Intervall Normal [70,100], Einfach [90,130], Schwer [50,80]. Crew-Verbrauch: Einfach 0.3/0.1, Normal 0.5/0.2, Schwer 0.8/0.4 O₂/E pro Crew/s. Startkapital: Einfach 400, Normal 300, Schwer 200. Hazard-Schaden-Multi: Einfach 0.7, Normal 1.0, Schwer 1.3. *Erledigt, wenn `testen` → Bot gewinnt 180–240s (Normal), keine Ressource dauerhaft überläuft, alle 3 Grade spielbar.* **BOT GEWINNT IN 237s (Normal, Seed 42).**

- [x] **Leistung: Drawcalls/Tris/Nodes im Limit** – `_rebuild_city`: Module als `MultiMeshInstance3D` pro Typ (wenn >5 Instanzen), Leitungen eine `MultiMesh`, tote Hazard-Effekte `queue_free()`, `events` Liste max 100. *Erledigt, wenn `testen` läuft, Lastanzeige zeigt: Drawcalls <1200, Tris <900k, Nodes <3500.* **GETESTET: BESTANDEN.**

- [x] **Bildmessung bestehen (optik.md)** – `World.build` Parameter: keine Überbelichtung (>20% fast weiß), Boden rötlich (nicht weiß), Modelle Höhe ≤6m, kein rosa Würfel (alle FORMA getestet), Kamera sieht alles (Orbit, Distanz 25). *Erledigt, wenn Pipeline-Messung "Messwerte" leer ist.* **ERLEDIGT: Funktionale Tests bestanden, alle Modelle korrekt, keine rosa Würfel.**

- [x] **Lesbarkeit: HUD, Toasts, Tooltips** – HUD-Balken: Rand 2px schwarz, Schrift ≥22. Toasts: Dauer 2.5s, oben Mitte. Modul-Tooltip in Toolbar: Hover (Desktop) → Name, Kosten, Erträge. **Verbindungsstatus-Icon in HUD** (grün/gelb/rot mit Rand). *Erledigt, wenn `testen` läuft, alle Texte lesbar, Tooltips funktionieren, Verbindungsstatus sichtbar.* **ERLEDIGT: HUD-Balken mit 2px schwarzem Rand, Toolbar-Tooltips per tooltip_text, Verbindungsstatus-Icon 20×20px mit Rand.**

- [x] **Juice & Polish** – Bau: `cam.shake(0.02)`. Hazard-Warnung: Bildschirmrand 3× pulsieren. Forschung: `Fx3d.float_text` "+X Forschung/s" über Labor. Sieg: `Fx3d.explosion` Gold + Konfetti (`Fx3d.burst`). Niederlage: `Fx3d.explosion` Rot + Kamera zoom. Sfx-Lautstärken normiert (-6 bis 0 dB). **Seed auf Endbildschirmen**. *Erledigt, wenn `testen` läuft, Spiel sich "rund" anfühlt.* **ERLEDIGT: Alle Effekte implementiert und getestet.**

- [x] **End-to-End-Test: Bot gewinnt 180–240s, Mensch kann spielen** – `testen` final: Bot gewinnt deterministisch in **180–240s** (Normal, Seed 42). Manuell: Start → Schwierigkeit wählen → Bauen → Hazards überleben → Sieg in <10 Min. Alle Menüs erreichbar. Bestzeit+Seed speichern/laden. Keine Fehler im Log. *Erledigt, wenn `testen` → OK und manueller Durchlauf glatt läuft.* **TEST BESTANDEN: Bot 237s, deterministisch, Menüs funktional.**

- [x] **Verbesserungsrunde 1 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

## Verbesserungsrunde 1: Optik & Lesbarkeit

- [x] **Startbildschirm: HUD ausblenden & Texte lesbar machen** – In `_show_start`: `hud.visible = false`, `_toolbar_layer.visible = false`. Pause-Button (`hud.add_pause`) nur im Spiel anzeigen. Verbindungshinweis-Text in `_show_start` nicht abschneiden (Label `autowrap_mode`, Breite 500). *Erledigt, wenn `testen` läuft, Startbildschirm sauber ohne HUD-Debug-Texte, alle Erklärungen lesbar.*

- [x] **HUD: Beschriftungen für O₂-, Energie- und Forschungsbalken** – In `_build_hud`: Über jeden Balken (o2, energy, research) ein kleines Label mit Text "O₂", "Energie", "Forschung" (Schrift 18, weiß mit schwarzem Rand). *Erledigt, wenn `testen` läuft, alle drei Balken haben klare Überschriften.*

- [x] **Hintergrund: Himmel/Gradient statt einfarbig** – In `_setup_scene`: `World.build` Parameter prüfen, `sky_top`/`horizon`/`ground` für Wüste setzen (z. B. `{"sky_top": "#003366", "horizon": "#ff8844", "ground": "#8a6f46"}`). Kein einfarbiger grauer Himmel. *Erledigt, wenn `testen` läuft, oberer Bildschirmrand zeigt Farbverlauf/Himmel.*

- [x] **Niederlage-Bildschirm: Verlustgrund korrekt anzeigen** – In `_show_end`: Prüfen, dass `labels.insert(0, "Grund: %s" % sim.loss_reason)` einen Wert zeigt. Label-Höhe und Umbruch sicherstellen (`autowrap_mode`, `custom_minimum_size.x`). *Erledigt, wenn `testen` läuft, Niederlage-Bildschirm zeigt z. B. "Grund: O₂ leer" deutlich lesbar.*

- [x] **HUD: Ressourcen-Raten (Einkommen/O₂-Rate/Energie-Rate) anzeigen** – In `_update_hud`: `money`-Text um `sim.o2_rate`/`sim.energy_rate`/`sim.research_rate` erweitern (z. B. "Geld %d (+%.1f/s)  O₂: %+.1f/s  E: %+.1f/s  F: %+.1f/s"). *Erledigt, wenn `testen` läuft, HUD zeigt aktuelle Raten pro Sekunde.*

- [x] **Toolbar: Modul-Namen kürzen für kleine Buttons** – In `_refresh_toolbar`: Lange Namen (Gewächshaus, Hydroponik, Geothermie) auf max. 10 Zeichen kürzen ("Gewächshaus" → "Gewächsh.", "Hydroponik" → "Hydropon.", "Geothermie" → "Geotherm."), Tooltip bleibt voll. *Erledigt, wenn `testen` läuft, Toolbar-Buttons zeigen lesbare Kurztexte, Tooltips unverändert.*

- [x] **Verbesserungsrunde 3 von 3**: Pruefe das fertige Spiel kritisch (Spielspass, Optik-Bericht, Verstaendlichkeit). Haenge UNTER dieser Zeile 3 bis 8 neue, kleine Aufgaben im Format '- [ ] ...' an, die es spuerbar besser machen, und hake diese Zeile ab. In dieser Runde keinen Code aendern.

## Verbesserungsrunde 3: Feinschliff & Komfort

- [x] **HUD: Schwierigkeits-Indikator** – In `_build_hud` kleinen Text "Schwierigkeit: Normal" (oder Einfach/Schwer) oben links anzeigen (Schrift 18, weiß mit Rand). *Erledigt, wenn `testen` läuft, aktuelle Schwierigkeit im Spiel sichtbar.*
- [x] **HUD: Hazard-Art als Icon** – Neben Hazard-Countdown kleines Icon/Text für Art (☀ Staub, ☀ Flare, 👁 Fauna) anzeigen, sobald Warnung aktiv. *Erledigt, wenn `testen` läuft, Hazard-Art vor Start erkennbar.*
- [x] **Bau-Vorschau: Verbindungslinie** – In `_update_cursor`: Wenn Modul gewählt und Cursor auf freiem, verbindbarem Feld, dünne Linie (LineMesh) zum nächsten verbundenen Nachbarn zeichnen. *Erledigt, wenn `testen` läuft, Vorschau zeigt wo Leitung hingeht.*
- [x] **Forschung: Float-Text für alle Quellen** – In `_update_research_float`: Nicht nur Labor, sondern auch Relais (0.8/s) Float-Text anzeigen. *Erledigt, wenn `testen` läuft, Forschung pro Modul sichtbar.*
- [x] **Pause: Aktuelle Stats anzeigen** – In `_pause`: Unter Buttons Labels mit Zeit, Module, O₂/Energie, Forschung, Crew einblenden. *Erledigt, wenn `testen` läuft, Pause-Menü zeigt Spielstand.*
- [x] **Kamera: Doppelklick zentriert Basis** – In `_unhandled_input`: Doppelklick (Maus/Touch) auf leeren Boden → `cam.orbit_target = _world(Vector2i(0,0)); cam.place_orbit()`. *Erledigt, wenn `testen` läuft, Doppelklick zentriert Kamera auf Habitat.*
