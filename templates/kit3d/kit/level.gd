extends RefCounted
## Baut Welt-Teile aus Daten. Alles hier ist Darstellung; die Regeln stehen in sim.gd.
## Level.build(self, cfg)        Arena: Boden, Rand, Waende aus balance.json
##     arena_half, wall_height, walls: [{x, z, w, d}], optional wall_model: "shooter/wall-high"
## Level.ground(self, groesse, Color)                grosser Boden ohne Kollision
## Level.box(self, mitte, groesse, Color, solid)     einzelne Kiste (solid = Kamera/Strahlen stossen an)
## Level.props(self, [{"model": "stadt/grass-trees", "x": 3, "z": 4, "h": 2.0, "ry": 90}])   Deko aus Modellen

const Models = preload("res://kit/models.gd")
const COLORS := [Color("#d0694a"), Color("#4f86c6"), Color("#6fae5b"), Color("#d2a03c")]


static func grid_texture() -> ImageTexture:
	var image := Image.create(64, 64, true, Image.FORMAT_RGB8)
	image.fill(Color("#8d949c"))
	for i in 64:
		for line in [0, 1, 63]:
			image.set_pixel(i, line, Color("#767e88"))
			image.set_pixel(line, i, Color("#767e88"))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func material(color: Color, texture: Texture2D = null, scale := 0.25) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if texture != null:
		m.albedo_texture = texture
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * scale
	m.roughness = 0.85
	return m


static func box(root: Node3D, center: Vector3, size: Vector3, mat: Material, solid := true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	body.collision_layer = 1 if solid else 0
	var mesh := MeshInstance3D.new()
	var shape_mesh := BoxMesh.new()
	shape_mesh.size = size
	mesh.mesh = shape_mesh
	mesh.material_override = mat
	body.add_child(mesh)
	if solid:
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)
	root.add_child(body)
	return body


static func ground(root: Node3D, size: float, color: Color) -> void:
	color.v = minf(color.v, 0.42) # ein weisser Boden brennt im Licht aus
	box(root, Vector3(0, -0.5, 0), Vector3(size, 1.0, size), material(color, grid_texture(), 0.25), false)


static func props(root: Node3D, list: Array) -> void:
	for p: Dictionary in list:
		var node := Models.make(String(p["model"]), float(p.get("h", 0.0)), float(p.get("s", 1.0)))
		node.position = Vector3(float(p["x"]), float(p.get("y", 0.0)), float(p["z"]))
		node.rotation_degrees.y = float(p.get("ry", 0.0))
		root.add_child(node)


static func build(root: Node3D, cfg: Dictionary) -> void:
	var half := float(cfg["arena_half"])
	var height := float(cfg["wall_height"])
	var texture := grid_texture()
	box(root, Vector3(0, -0.5, 0), Vector3(half * 2.0 + 20.0, 1.0, half * 2.0 + 20.0),
		material(Color("#4a5848"), texture, 0.25))
	var rim := material(Color("#4a5666"), texture, 0.15)
	for side in [-1.0, 1.0]:
		box(root, Vector3(0, height / 2.0, side * (half + 0.5)), Vector3(half * 2.0 + 2.0, height, 1.0), rim)
		box(root, Vector3(side * (half + 0.5), height / 2.0, 0), Vector3(1.0, height, half * 2.0 + 2.0), rim)
	var model := String(cfg.get("wall_model", ""))
	var index := 0
	for w: Dictionary in cfg["walls"]:
		var size := Vector3(float(w["w"]), height, float(w["d"]))
		var center := Vector3(float(w["x"]), height / 2.0, float(w["z"]))
		if model != "":
			# Kollision unsichtbar, Aussehen aus dem Kenney-Modell (so lang wie die laengere Seite).
			var body := box(root, center, size, material(Color.WHITE), true)
			body.get_child(0).visible = false
			var long_x: bool = size.x >= size.z
			var look := Models.make_sized(model, size if long_x else Vector3(size.z, size.y, size.x))
			look.position = Vector3(center.x, 0.0, center.z)
			if not long_x:
				look.rotation_degrees.y = 90.0
			root.add_child(look)
		else:
			box(root, center, size, material(COLORS[index % COLORS.size()], texture, 0.3))
		index += 1
