extends CanvasLayer
## Anzeige fuer alle Genres: Balken, Texte, Fadenkreuz, Meldungen, roter Rand, Pause-Knopf.
## var hud := Hud.new(); add_child(hud)
## hud.add_bar("hp", Rect2(24, 24, 320, 26), Color("#58c46a"))   hud.set_bar("hp", 0.7)
## hud.add_text("score", Vector2(24, 60), 30)                      hud.set_text("score", "Punkte 12")
## hud.add_pause(_pause)        # Knopf "II" oben rechts
## hud.crosshair(true)          hud.hit_marker()      hud.hurt()      hud.toast("Welle 2!")
## hud.add_hint("V: Kamera")    # kleine Zeile unten links
## hud.add_child(Touch...) ist nicht noetig: Input3D baut die Touch-Steuerung selbst.

const Ui = preload("res://kit/ui.gd")

var _bars := {}
var _texts := {}
var _cross: Control
var _vignette: ColorRect
var _toast: Label
var _hint: Label
var _hurt := 0.0
var _hit := 0.0
var _toast_time := 0.0


class Cross extends Control:
	var hit := 0.0

	func _draw() -> void:
		var c := size / 2.0
		var col := Color.WHITE.lerp(Color("#ff5a4d"), clampf(hit * 4.0, 0.0, 1.0))
		for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_line(c + d * 8.0, c + d * 18.0, col, 3.0)
		draw_circle(c, 2.0, col)


func _ready() -> void:
	layer = 5
	_vignette = ColorRect.new()
	_vignette.color = Color(0.9, 0.05, 0.05, 0.0)
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vignette)
	_cross = Cross.new()
	_cross.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cross.visible = false
	add_child(_cross)
	_toast = Ui.label(self, "", Vector2(0, 150), 56)
	_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.size = Vector2(1280, 80)
	_toast.position = Vector2(0, 150)
	_toast.modulate.a = 0.0
	_hint = Ui.label(self, "", Vector2(24, 668), 20)


func add_bar(key: String, rect: Rect2, color: Color) -> void:
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.45)
	back.position = rect.position
	back.size = rect.size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var fill := ColorRect.new()
	fill.color = color
	fill.position = rect.position + Vector2(3, 3)
	fill.size = rect.size - Vector2(6, 6)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fill)
	_bars[key] = {"fill": fill, "full": rect.size.x - 6.0, "color": color}


func set_bar(key: String, ratio: float, low_color := Color("#e2503f")) -> void:
	if not _bars.has(key):
		return
	var b: Dictionary = _bars[key]
	ratio = clampf(ratio, 0.0, 1.0)
	b["fill"].size.x = float(b["full"]) * ratio
	b["fill"].color = Color(b["color"]).lerp(low_color, 1.0 - ratio)


func add_text(key: String, pos: Vector2, font_size := 28) -> void:
	_texts[key] = Ui.label(self, "", pos, font_size)


func set_text(key: String, text: String) -> void:
	if _texts.has(key):
		_texts[key].text = text


func add_pause(callback: Callable) -> Button:
	var b := Ui.button(self, "II", Rect2(1176, 16, 84, 64), "grey")
	b.pressed.connect(callback)
	return b


func add_hint(text: String, y := 668.0) -> void:
	_hint.text = text
	_hint.position.y = y


func crosshair(on: bool) -> void:
	_cross.visible = on


func toast(text: String, seconds := 1.6) -> void:
	_toast.text = text
	_toast.set_meta("toast", true) # kurze Einblendung, darf Knoepfe kurz verdecken
	_toast_time = seconds


func hurt() -> void:
	_hurt = 0.35


func hit_marker() -> void:
	_hit = 0.15


func _process(delta: float) -> void:
	_hurt = maxf(0.0, _hurt - delta)
	_hit = maxf(0.0, _hit - delta)
	_vignette.color.a = _hurt
	_cross.hit = _hit
	if _cross.visible:
		_cross.queue_redraw()
	_toast_time = maxf(0.0, _toast_time - delta)
	_toast.modulate.a = clampf(_toast_time * 2.0, 0.0, 1.0)
