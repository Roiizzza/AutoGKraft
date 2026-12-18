extends Node3D
## Kamera fuer Spiele ohne Ich-Sicht. Drei Modi:
##   "chase"   folgt hinter einem Ziel (Auto, Figur), weich und mit Blick nach vorn
##   "topdown" von schraeg oben auf ein Ziel (Twin-Stick, Aufbau)
##   "orbit"   frei drehen, kippen, zoomen und verschieben um einen Punkt (Stadtbau, Strategie)
## var cam := ChaseCam.new(); add_child(cam); cam.mode = "chase"
## cam.follow(ziel_position, ziel_yaw, delta)      jedes Bild (chase/topdown)
## cam.orbit_by(dyaw, dpitch); cam.zoom_by(0.9); cam.pan(Vector3)   (orbit)
## cam.shake(0.2)

var mode := "chase"
var distance := 7.0
var height := 3.0
var fov := 70.0
var orbit_yaw := 0.6
var orbit_pitch := 0.9
var orbit_target := Vector3.ZERO
var camera: Camera3D
var _shake := 0.0
var _yaw := 0.0


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = fov
	camera.current = true
	add_child(camera)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func orbit_by(dyaw: float, dpitch: float) -> void:
	orbit_yaw += dyaw
	orbit_pitch = clampf(orbit_pitch + dpitch, 0.25, 1.45)


func zoom_by(factor: float) -> void:
	distance = clampf(distance * factor, 4.0, 40.0)


func pan(delta: Vector3) -> void:
	orbit_target += delta


func follow(target: Vector3, yaw: float, delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 0.8)
	camera.h_offset = randf_range(-1.0, 1.0) * _shake
	camera.v_offset = randf_range(-1.0, 1.0) * _shake
	camera.fov = fov
	var k := clampf(delta * 5.0, 0.0, 1.0)
	match mode:
		"chase":
			_yaw = lerp_angle(_yaw, yaw, k)
			var back := Vector3(sin(_yaw), 0.0, cos(_yaw))
			var want := target + back * distance + Vector3.UP * height
			camera.global_position = camera.global_position.lerp(want, k) if camera.is_inside_tree() else want
			camera.look_at(target + Vector3.UP * 1.0 - back * 2.0, Vector3.UP)
		"topdown":
			var want := target + Vector3(0.0, height + distance, distance * 0.55)
			camera.global_position = camera.global_position.lerp(want, k)
			camera.look_at(target, Vector3.UP)
		_:
			orbit_target = orbit_target.lerp(target, k) if target != Vector3.ZERO else orbit_target
			_place_orbit()


func place_orbit() -> void:
	_place_orbit()


func _place_orbit() -> void:
	var offset := Vector3(sin(orbit_yaw) * cos(orbit_pitch), sin(orbit_pitch), cos(orbit_yaw) * cos(orbit_pitch)) * distance
	camera.global_position = orbit_target + offset
	camera.look_at(orbit_target, Vector3.UP)
