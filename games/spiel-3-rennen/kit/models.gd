extends RefCounted
## Kenney-Modelle laden und passend machen. Pfad = "<paket>/<name>" ohne ".glb", z. B. "shooter/blaster".
## Pakete: shooter, plattformer, stadt, rennen (Namen siehe KIT.md).
## Models.make("plattformer/character", 1.2)      -> Node3D, Fuesse bei y=0, mittig, 1.2 m hoch
## Models.make_sized("shooter/wall-high", Vector3(6, 3, 1))  -> auf genau diese Groesse gestreckt
## Models.play(figur, "walk")                     -> Animation abspielen (nur manche Modelle haben welche)
## Models.tint(figur, Color)                      -> einfaerben
## Fehlt ein Modell, entsteht ein bunter Wuerfel (kein Absturz).

const ROOT := "res://assets/models/"


static func make(path: String, height := 0.0, scale_factor := 1.0, center_y := false) -> Node3D:
	var inst := _instance(path)
	var box := _bounds(inst, Transform3D.IDENTITY)
	var s := scale_factor
	if height > 0.0 and box.size.y > 0.0001:
		s = height / box.size.y
	return _wrap(inst, box, Vector3.ONE * s, center_y)


static func make_sized(path: String, size: Vector3, center_y := false) -> Node3D:
	var inst := _instance(path)
	var box := _bounds(inst, Transform3D.IDENTITY)
	var s := Vector3(size.x / maxf(box.size.x, 0.0001), size.y / maxf(box.size.y, 0.0001),
		size.z / maxf(box.size.z, 0.0001))
	return _wrap(inst, box, s, center_y)


static func _instance(path: String) -> Node3D:
	var resource_path := ROOT + path + ".glb"
	if ResourceLoader.exists(resource_path):
		var scene: PackedScene = load(resource_path)
		var node := scene.instantiate() as Node3D
		if node != null:
			return node
	var fallback := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1, 1, 1)
	fallback.mesh = box
	fallback.position = Vector3(0, 0.5, 0)
	var holder := Node3D.new()
	holder.add_child(fallback)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.MAGENTA
	fallback.material_override = material
	return holder


static func _wrap(inst: Node3D, box: AABB, s: Vector3, center_y: bool) -> Node3D:
	var holder := Node3D.new()
	var center := box.position + box.size / 2.0
	var lift := center.y if center_y else box.position.y
	inst.scale = s
	inst.position = Vector3(-center.x * s.x, -lift * s.y, -center.z * s.z)
	holder.add_child(inst)
	return holder


static func _bounds(node: Node, xf: Transform3D) -> AABB:
	var result := AABB()
	var first := true
	var here := xf
	if node is Node3D:
		here = xf * (node as Node3D).transform
	if node is MeshInstance3D:
		result = here * (node as MeshInstance3D).get_aabb()
		first = false
	for child in node.get_children():
		var sub := _bounds(child, here)
		if sub.size == Vector3.ZERO and sub.position == Vector3.ZERO:
			continue
		result = sub if first else result.merge(sub)
		first = false
	return result


static func play(node: Node, animation: String, loop := true, speed := 1.0) -> void:
	for child in node.find_children("*", "AnimationPlayer", true, false):
		var player := child as AnimationPlayer
		if player.has_animation(animation):
			if loop:
				player.get_animation(animation).loop_mode = Animation.LOOP_LINEAR
			if player.current_animation != animation:
				player.play(animation, 0.15, speed)
		return


static func tint(node: Node, color: Color) -> void:
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		for i in mesh.get_surface_override_material_count():
			var base: Material = mesh.get_active_material(i)
			if base is StandardMaterial3D:
				var copy: StandardMaterial3D = base.duplicate()
				copy.albedo_color = copy.albedo_color * color
				mesh.set_surface_override_material(i, copy)
