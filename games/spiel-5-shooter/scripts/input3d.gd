extends RefCounted
## Eine Eingabe fuer alle Geraete: Tastatur, Maus und Touch. main.gd ruft
##   input.event(event) in _unhandled_input und input.poll() einmal pro Bild, danach liest es:
##   input.move (x rechts, y vor), input.sprint, input.fire, input.jump (gehalten), input.jump_pressed,
##   input.cam_pressed (V), input.pause_pressed (Esc), input.take_look() -> Vector2 (Bogenmass), input.mouse_pos
## Aufbau:  var input := Input3D.new(hud, ["fire", "jump", "cam"], [KEY_SPACE], [], 15.0, 80.0)  (Touch-Knoepfe, Feuer-Tasten, Sprung-Tasten, deadzone, max_radius)
## input.capture(true) sperrt die Maus fuer den Blick (nur Desktop); false gibt sie frei.

const Touch = preload("res://scripts/touch.gd")
const Settings = preload("res://kit/settings.gd")
const SENSITIVITY := 0.003

var move := Vector2.ZERO
var sprint := false
var fire := false
var jump := false
var jump_pressed := false
var cam_pressed := false
var pause_pressed := false
var mouse_look := true
var touch
var _look := Vector2.ZERO
var _fire_keys: Array
var _jump_keys: Array


func _init(parent: Node, touch_buttons: Array = ["fire", "jump", "cam"], fire_keys: Array = [KEY_SPACE],
		jump_keys: Array = [], deadzone: float = 15.0, max_radius: float = 80.0) -> void:
	_fire_keys = fire_keys
	_jump_keys = jump_keys
	touch = Touch.new(touch_buttons)
	touch.deadzone = deadzone
	touch.max_radius = max_radius
	parent.add_child(touch)


func capture(on: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if (on and mouse_look and not touch.enabled) else Input.MOUSE_MODE_VISIBLE


func take_look() -> Vector2:
	var v := _look
	_look = Vector2.ZERO
	return v


func event(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var look: Vector2 = e.relative * SENSITIVITY * float(Settings.value("sens"))
		if bool(Settings.value("invert_y")):
			look.y = -look.y
		_look += look
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_V:
			cam_pressed = true
		elif e.keycode == KEY_ESCAPE:
			pause_pressed = true
		elif e.keycode in _jump_keys:
			jump_pressed = true
	elif e is InputEventMouseButton and e.pressed and mouse_look and not touch.enabled \
			and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func poll() -> void:
	var m := Vector2.ZERO
	m.x = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) \
		- float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	m.y = float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) \
		- float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	sprint = Input.is_key_pressed(KEY_SHIFT)
	fire = false
	jump = false
	for k: int in _fire_keys:
		fire = fire or Input.is_key_pressed(k)
	for k: int in _jump_keys:
		jump = jump or Input.is_key_pressed(k)
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		fire = true
	if touch.enabled:
		m += touch.move
		_look += touch.take_look() * SENSITIVITY
		fire = fire or touch.held("fire")
		jump = jump or touch.held("jump")
		sprint = sprint or touch.held("sprint")
		cam_pressed = cam_pressed or touch.take_press("cam")
		jump_pressed = jump_pressed or touch.take_press("jump")
	move = m.limit_length(1.0)


## Am Ende jedes Bildes aufrufen, damit einmalige Tasten nur einmal zaehlen.
func end_frame() -> void:
	jump_pressed = false
	cam_pressed = false
	pause_pressed = false