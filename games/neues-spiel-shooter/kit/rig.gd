extends Node3D
## Kamera-Rig mit First- und Third-Person-Ansicht. Rig.new() an die Szene haengen, dann pro Bild
## rig.update(sim.player_pos, sim.yaw, delta) aufrufen. Blickneigung: rig.pitch (Bogenmass).
## rig.third_person = true/false oder rig.toggle(). rig.shake(0.1) wackelt, rig.kick() gibt Rueckstoss.
## In Third Person stoesst die Kamera an Waenden an (SpringArm3D).
## rig.set_hero(Models.make("plattformer/character", 1.2)) ersetzt die Spielerfigur,
## rig.set_viewmodel(Models.make("shooter/blaster", 0.4)) die Waffe vor der Kamera (First Person).
## rig.update(pos, yaw, delta, y) mit y = Hoehe ueber dem Boden (Sprung). rig.hero() gibt die Figur zurueck.

const Actors = preload("res://kit/actors.gd")
const Settings = preload("res://kit/settings.gd")

const EYE := 1.6
const THIRD_DISTANCE := 3.6
const SHOULDER := 0.6

var third_person := false
var pitch := 0.0
var camera: Camera3D
var _arm: SpringArm3D
var _hero: Node3D
var _viewmodel: Node3D
var _mix := 0.0 # 0 = First Person, 1 = Third Person
var _shake := 0.0
var _kick := 0.0


func _ready() -> void:
	_arm = SpringArm3D.new()
	_arm.collision_mask = 1
	_arm.margin = 0.2
	_arm.position = Vector3(0, EYE, 0)
	add_child(_arm)
	camera = Camera3D.new()
	camera.fov = float(Settings.value("fov"))
	camera.current = true
	_arm.add_child(camera)
	_hero = Actors.make_hero()
	add_child(_hero)
	# Waffe, die man in First Person vor der Kamera sieht.
	_viewmodel = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.07, 0.09, 0.4)
	_viewmodel.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#2b2f36")
	_viewmodel.material_override = mat
	_viewmodel.position = Vector3(0.22, -0.2, -0.6)
	camera.add_child(_viewmodel)


func toggle() -> void:
	third_person = not third_person


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount * float(Settings.value("shake")))


func kick(amount := 0.03) -> void:
	_kick += amount


func hero() -> Node3D:
	return _hero


func set_hero(node: Node3D) -> void:
	var visible_before := _hero.visible
	_hero.queue_free()
	_hero = node
	_hero.visible = visible_before
	add_child(_hero)


func set_viewmodel(node: Node3D) -> void:
	var visible_before := _viewmodel.visible
	_viewmodel.queue_free()
	_viewmodel = node as Node3D
	_viewmodel.position = Vector3(0.22, -0.22, -0.55)
	_viewmodel.visible = visible_before
	camera.add_child(_viewmodel)
	if camera.is_inside_tree():
		_fit_viewmodel()
	else:
		camera.tree_entered.connect(_fit_viewmodel, CONNECT_ONE_SHOT)


## Die Waffe darf hoechstens 0.45 m lang sein, sonst verdeckt sie das halbe Bild.
func _fit_viewmodel() -> void:
	var to_camera := camera.global_transform.affine_inverse()
	var longest := 0.0
	for mesh: MeshInstance3D in _viewmodel.find_children("*", "MeshInstance3D", true, false):
		longest = maxf(longest, (to_camera * mesh.global_transform * mesh.get_aabb()).get_longest_axis_size())
	if longest > 0.45:
		_viewmodel.scale *= 0.45 / longest


func update(pos: Vector2, yaw: float, delta: float, y := 0.0) -> void:
	position = Vector3(pos.x, y, pos.y)
	rotation.y = yaw
	_mix = move_toward(_mix, 1.0 if third_person else 0.0, delta * 6.0)
	_kick = move_toward(_kick, 0.0, delta * 0.4)
	_shake = move_toward(_shake, 0.0, delta * 0.6)
	_arm.rotation.x = clampf(pitch + _kick, -1.3, 1.3)
	_arm.position = Vector3(SHOULDER * _mix, EYE, 0.0)
	_arm.spring_length = THIRD_DISTANCE * _mix
	# Nicht camera.position setzen: das gehoert dem SpringArm3D.
	camera.h_offset = randf_range(-1.0, 1.0) * _shake
	camera.v_offset = randf_range(-1.0, 1.0) * _shake
	_hero.visible = _mix > 0.3
	_viewmodel.visible = _mix < 0.3
