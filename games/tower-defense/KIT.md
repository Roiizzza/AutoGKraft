# Baukasten (nicht aendern, nur benutzen)

Nutze diese fertigen Teile, statt Buttons, Sound, Partikel oder Speichern selbst zu bauen.

```gdscript
const Ui = preload("res://kit/ui.gd")
const Sfx = preload("res://kit/sfx.gd")
const Fx = preload("res://kit/fx.gd")
const Save = preload("res://kit/save.gd")

var b := Ui.button(self, "Start", Rect2(160, 900, 400, 96), "green") # blue, green, red, grey, yellow
b.pressed.connect(_start)
var points := Ui.label(self, "Punkte 0", Vector2(24, 24), 36)

var menu := Ui.screen(self, "Pause")             # Vollbild-Menue
Ui.menu_button(menu, "Weiter", "green").pressed.connect(func(): menu.get_meta("screen").queue_free())

Sfx.play(self, "drop")   # click, confirm, error, drop, hit, break, powerup, lose, back, pluck
Sfx.muted = true

Fx.burst(self, Vector2(360, 640), Color.YELLOW)  # Partikel
Fx.shake(self, 14.0)                              # Wackeln (Node2D)
Fx.float_text(self, Vector2(300, 600), "+100")    # aufsteigender Text

Save.store("highscore", 500)
var best: int = Save.read("highscore", 0)
```

Effekte und Sounds gehoeren in main.gd, nie in sim.gd.
Alle Grafiken und Sounds sind von Kenney (CC0), siehe assets/LICENSE-kenney.txt.

## Bilder dieses Spiels: res://assets/sprites/<name>.png (alle 64x64)
- Boden (kachelbar): grass, dirt (Weg), sand
- Deko: bush, shrub, rock
- Turm-Sockel: base_square, base_round
- Turm-Aufsaetze (zeigen nach OBEN, ueber den Sockel zeichnen): turret_gun, turret_double, turret_missile, turret_cannon, turret_heavy
- Gegner (schauen nach RECHTS): enemy_green, enemy_grey, enemy_brown (Soldaten, klein: gern 1.5-fach), tank_body, plane_green, plane_grey
- Geschosse: bullet, missile, flame
Zeichnen in _draw(): draw_texture_rect(TEXTUR, Rect2(pos - Vector2(32, 32), Vector2(64, 64)), false)

## Menues richtig bauen
```
var column := Ui.screen(self, "Pause")          # Der Text ist die sichtbare Ueberschrift (deutsch!)
Ui.menu_button(column, "Weiter", "green").pressed.connect(_resume)
column.get_meta("screen").queue_free()          # Menue wieder schliessen
```
`column` ordnet seine Inhalte selbst untereinander an: keine eigenen Positionen darin vergeben.
Die eingebaute Schrift hat keine Symbole wie das Pause-Zeichen: nimm "II" oder Woerter.
