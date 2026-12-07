extends RefCounted
## Effekte in 3D. Aufruf mit dem Knoten, an den sie gehaengt werden (meist self in main.gd).
## Fx3d.burst(self, Vector3, Color)         Funken
## Fx3d.tracer(self, Vector3 von, Vector3 nach)  Leuchtspur eines Schusses


static func burst(parent: Node3D, pos: Vector3, color: Color, amount := 16) -> void:
	var p := CPUParticles3D.new()
	p.position = pos
	p.one_shot = true
	p.emitting = true
	p.amount = amount
	p.lifetime = 0.5
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.0
	p.gravity = Vector3(0, -9.0, 0)
	var mesh := SphereMesh.new()
	mesh.radius = 0.06
	mesh.height = 0.12
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	mesh.material = mat
	p.mesh = mesh
	parent.add_child(p)
	parent.get_tree().create_timer(1.0).timeout.connect(p.queue_free)


static func tracer(parent: Node3D, from: Vector3, to: Vector3, color := Color("#ffd86b")) -> void:
	var length := from.distance_to(to)
	if length < 0.1:
		return
	var m := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.015
	cyl.bottom_radius = 0.015
	cyl.height = length
	m.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	m.material_override = mat
	parent.add_child(m)
	m.global_position = (from + to) / 2.0
	var dir := (to - from).normalized()
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT
	m.look_at(to, up)
	m.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	var tween := m.create_tween()
	tween.tween_interval(0.05)
	tween.tween_callback(m.queue_free)


## Aufsteigender Text ueber einer Stelle (Schaden, Punkte). Fx3d.float_text(self, Vector3, "+10", Color)
static func float_text(parent: Node3D, pos: Vector3, text: String, color := Color.WHITE) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = 0.008
	l.modulate = color
	l.outline_size = 16
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = pos
	parent.add_child(l)
	var tween := l.create_tween()
	tween.set_parallel(true)
	tween.tween_property(l, "position:y", pos.y + 1.2, 0.7)
	tween.tween_property(l, "modulate:a", 0.0, 0.7)
	tween.chain().tween_callback(l.queue_free)


## Sich ausdehnender Ring am Boden (Druckwelle, Aufprall, Einsammeln).
static func ring(parent: Node3D, pos: Vector3, color := Color("#ffffff"), radius := 2.0) -> void:
	var m := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.45
	torus.outer_radius = 0.5
	m.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	m.position = pos
	m.scale = Vector3.ONE * 0.2
	parent.add_child(m)
	var tween := m.create_tween()
	tween.set_parallel(true)
	tween.tween_property(m, "scale", Vector3.ONE * radius * 2.0, 0.45)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.45)
	tween.chain().tween_callback(m.queue_free)


## Grosse Explosion: Funken, Ring und kurzes Licht.
static func explosion(parent: Node3D, pos: Vector3, color := Color("#ff8a3d")) -> void:
	burst(parent, pos, color, 40)
	ring(parent, Vector3(pos.x, 0.05, pos.z), color, 3.0)
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = 4.0
	light.omni_range = 8.0
	parent.add_child(light)
	var tween := light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.3)
	tween.tween_callback(light.queue_free)
