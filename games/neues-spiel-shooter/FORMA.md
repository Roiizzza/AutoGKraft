# FORMA: eigene 3D-Modelle per Skript

Du hast keine Shell. Du schreibst Textdateien `data/models/<name>.forma` (nur a-z, 0-9, _ und -).
Beim Testen (Werkzeug "testen") baut die Pipeline daraus `assets/models/custom/<name>.glb`.
In Godot: `Models.make("custom/<name>", hoehe_in_metern)` (siehe KIT.md). Fehler stehen im Testergebnis als `FORMA-FEHLER <datei>: ...` mit Zeilennummer.
Benutze zuerst die Kenney-Modelle (KIT.md). FORMA ist fuer das, was es dort nicht gibt: Bosse, Waffen, Fahrzeuge, Hindernisse, Dekoration, Gebaeude.
Beispiele zum Abschauen: `data/models/baum.forma`, `kiste.forma`, `haus.forma`, `stein.forma`, `laterne.forma`.

## Regeln
- Z ist oben, Godot bekommt Y oben (wird umgerechnet). Masse in Metern. Jede Form ist um ihren Mittelpunkt zentriert: `cyl(0.25,1.4)` geht von z=-0.7 bis z=0.7. Soll etwas auf dem Boden stehen, mit `move(0,0,hoehe/2)` anheben. Aufgesetzte Teile am Rand der darunter liegenden Form ausrichten (bbox steht im Testergebnis nicht; rechne selbst).
- Jede Zeile `name = form | op | op` ist ein eigenes Teil; alle benannten Teile landen im Modell. Zwischenschritte mit Unterstrich vorn (`_tmp`) kommen nicht ins Modell.
- Farben gibt es nur ueber `mat(name, color=(r,g,b), roughness=, metallic=, alpha=, emissive=(r,g,b), emissive_strength=)` (genau diese Namen; `emission` gibt es nicht), Werte 0..1. Ohne `mat` wird das Teil grau. Gib jedem Teil ein anderes Material, sonst wird es eins.
- Nicht erlaubt: `load`, `import`, Pfade, `..`. Eine Datei maximal etwa 60 Zeilen; lieber mehrere Modelle.
- Kleine Teile (Augen, Zaehne, Nieten) erst am Ende; jede Form kostet Dreiecke, halte ein Modell unter ca. 5000 Dreiecken (`segs=12` reicht fuer Zylinder).

## Formen
`box(sx,sy,sz)  cyl(r,h,segs=32)  cone(r0,r1,h)  sphere(r)  torus(R,r)  pipe(ro,ri,h)  prism(segs,...)`
`revolve([(r,z),...])` Drehkoerper (Flaschen, Vasen, Tuerme)  `extrude2d([(x,y),...], z0, z1)` Umriss ziehen (Daecher, Fluegel, Schilder)
`loft([(z,[(x,y),...]),...])` Rumpf aus Querschnitten  `tube([(x,y,z),...], r=)` Rohr/Kabel/Ast  `arc_tube(...)` Bogen  `gear(...)` Zahnrad  `text3d("T",height=,depth=)`
Mit `at=(x,y,z)` oder `at=[(..),(..)]` mehrere Kopien setzen; `[box(..) for i in range(5)]` Listen.

## Operationen (mit | verketten)
`add(form, at=)` verschmelzen  `cut(form, at=)` ausschneiden (Fenster, Tueren, Loecher)  `intersect(form)`  `mirror(x|y|z)` spiegeln (Fluegel, Raeder)
`array(n, step)` / `radial(n, r=)` wiederholen (Zaun, Zinnen, Speichen)  `bevel(all, 0.05)` Kanten abrunden (macht Modelle sofort wertiger)  `shell(t)` aushoehlen
`move(x,y,z)  rot(rx,ry,rz)` (Grad)  `scale(sx,sy,sz)` (z.B. Kugel zu Fels oder Ei)  `smooth(35)` / `flat()` Schattierung  `subsurf(levels=1)` weicher
Volle Sprachreferenz: es gibt nur die Kurzform oben; im Zweifel eine Form klein ausprobieren, die Fehlermeldung nennt gueltige Namen.

## Rezept: neues Modell einbauen
1. `data/models/<name>.forma` schreiben (erst grobe Form, dann Details mit `cut`/`add`, Material pro Teil).
2. "testen" aufrufen: ohne `FORMA-FEHLER` ist es gebaut.
3. Im Spiel `Models.make("custom/<name>", 1.5)`; Gegner/Hindernisse mit `Models.tint` variieren.
4. Fuer Gegnerfamilien dieselbe Datei kopieren und Masse/Farben aendern (Variante statt neuem Entwurf).
5. Faellt das Modell weg (Fehler), zeigt `Models.make` einen pinken Wuerfel; das ist das Zeichen, die .forma zu pruefen.
