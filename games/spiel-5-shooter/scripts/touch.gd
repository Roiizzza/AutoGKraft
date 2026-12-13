extends Control
## Touch-Steuerung: linke Haelfte = Bewegungs-Stick, rechte Haelfte = Umsehen (Wischen),
## dazu Knoepfe. Wird von Input3D gebaut. Sichtbar nur auf Touch-Geraeten (oder enabled = true).
## Knopfnamen: fire, jump, cam, sprint. touch.held("fire"), touch.take_press("cam")

var enabled := DisplayServer.is_touchscreen_available()
var move := Vector2.ZERO

@export var deadzone: float = 15.0
@export var max_radius: float = 80.0

const LAYOUT := {
	"fire": Rect2(1070, 500, 160, 160),
	"jump": Rect2(930, 560, 120, 120),
	"cam": Rect2(1110, 110, 130, 64),
	"sprint": Rect2(60, 520, 120, 120),
}
const LABELS := {"fire": "", "jump": "Sprung", "cam": "Kamera", "sprint": "Rennen"}

var _names: Array = []
var _held := {}
var _pressed := {}
var _button_touch := {}
var _stick_id := -1
var _look_id := -1
var _stick_origin := Vector2.ZERO
var _stick_pos := Vector2.ZERO
var _look := Vector2.ZERO


func _init(names: Array = ["fire", "jump", "cam"]) -> void:
	_names = names


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func held(name: String) -> bool:
	return _held.get(name, false)


func take_press(name: String) -> bool:
	var v: bool = _pressed.get(name, false)
	_pressed[name] = false
	return v


func take_look() -> Vector2:
	var v := _look
	_look = Vector2.ZERO
	return v


func _button_at(pos: Vector2) -> String:
	for n: String in _names:
		if LAYOUT[n].has_point(pos):
			return n
	return ""


func _input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch:
		var pos: Vector2 = event.position
		if event.pressed:
			var button := _button_at(pos)
			if button != "":
				_button_touch[event.index] = button
				_held[button] = true
				_pressed[button] = true
			elif pos.x < size.x * 0.5 and _stick_id == -1:
				_stick_id = event.index
				_stick_origin = pos
				_stick_pos = pos
			elif pos.x >= size.x * 0.5 and _look_id == -1:
				_look_id = event.index
		else:
			if _button_touch.has(event.index):
				_held[_button_touch[event.index]] = false
				_button_touch.erase(event.index)
			elif event.index == _stick_id:
				_stick_id = -1
				move = Vector2.ZERO
			elif event.index == _look_id:
				_look_id = -1
	elif event is InputEventScreenDrag:
		if event.index == _stick_id:
			_stick_pos = event.position
			var offset = _stick_pos - _stick_origin
			var dist = offset.length()
			if dist < deadzone:
				move = Vector2.ZERO
			else:
				var off = offset / max_radius
				move = Vector2(off.x, -off.y).limit_length(1.0)
		elif event.index == _look_id:
			_look += event.relative * 0.6
	queue_redraw()


func _draw() -> void:
	if not enabled:
		return
	if _stick_id != -1:
		draw_circle(_stick_origin, max_radius, Color(1, 1, 1, 0.12))
		draw_circle(_stick_origin + (_stick_pos - _stick_origin).limit_length(max_radius), 36.0, Color(1, 1, 1, 0.3))
	for n: String in _names:
		var rect: Rect2 = LAYOUT[n]
		var alpha := 0.35 if _held.get(n, false) else 0.2
		if n == "fire" or n == "jump" or n == "sprint":
			draw_circle(rect.get_center(), rect.size.x / 2.0, Color(1, 0.4, 0.3, alpha) if n == "fire" else Color(1, 1, 1, alpha))
		else:
			draw_rect(rect, Color(1, 1, 1, alpha))
		var label: String = LABELS[n]
		if label != "":
			draw_string(ThemeDB.fallback_font, rect.position + Vector2(10, rect.size.y / 2.0 + 8), label,
				HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 20.0, 22)