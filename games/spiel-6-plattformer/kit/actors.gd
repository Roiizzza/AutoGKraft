extends RefCounted
## Figuren aus einfachen Formen, mit Farbe und Treffer-Aufblitzen.
## Actors.make_enemy(Color) -> Node3D (Fuesse bei y=0, schaut nach -z)
## Actors.make_hero() -> Node3D (Spielerfigur fuer die Third-Person-Kamera, mit Waffe)
## Actors.flash(node) laesst jede Figur (auch Kenney-Modelle) kurz weiss aufleuchten.


static func _part(mesh: Mesh, color: Color, pos: Vector3, glow := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = glow
	m.material_override = mat
	m.position = pos
	return m


static func make_enemy(color: Color) -> Node3D:
	var root := Node3D.new()
	var body := CapsuleMesh.new()
	body.radius = 0.45
	body.height = 1.5
	root.add_child(_part(body, color, Vector3(0, 0.85, 0)))
	var head := SphereMesh.new()
	head.radius = 0.28
	head.height = 0.56
	root.add_child(_part(head, color.lightened(0.2), Vector3(0, 1.75, 0)))
	var eye := BoxMesh.new()
	eye.size = Vector3(0.36, 0.1, 0.1)
	root.add_child(_part(eye, Color("#ffe14d"), Vector3(0, 1.78, -0.24), 3.0))
	return root


static func make_hero() -> Node3D:
	var root := Node3D.new()
	var body := CapsuleMesh.new()
	body.radius = 0.35
	body.height = 1.4
	root.add_child(_part(body, Color("#3f7fd0"), Vector3(0, 0.8, 0)))
	var head := SphereMesh.new()
	head.radius = 0.24
	head.height = 0.48
	root.add_child(_part(head, Color("#f0c9a0"), Vector3(0, 1.65, 0)))
	var gun := BoxMesh.new()
	gun.size = Vector3(0.1, 0.12, 0.7)
	root.add_child(_part(gun, Color("#2b2f36"), Vector3(0.3, 1.2, -0.45)))
	return root


static func flash(node: Node3D) -> void:
	var overlay := StandardMaterial3D.new()
	overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	overlay.albedo_color = Color(1, 1, 1, 0.65)
	overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var meshes := node.find_children("*", "MeshInstance3D", true, false)
	for m: MeshInstance3D in meshes:
		m.material_overlay = overlay
	var tween := node.create_tween()
	tween.tween_interval(0.08)
	tween.tween_callback(func():
		for m: MeshInstance3D in meshes:
			if is_instance_valid(m):
				m.material_overlay = null)
