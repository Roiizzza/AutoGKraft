extends RefCounted
## Baut aus einer Linie (Weltpunkte x, z) eine Strasse, Randsteine und Mittelstreifen.
## Geeignet fuer Rennstrecken, aber auch fuer Wege in Tower-Defense oder Laufstrecken.
## Track.build(self, sim.centerline, 11.0)            -> Strasse + Rand + Streifen (ohne Kollision)
## Track.ribbon(punkte, breite, hoehe, farbe)         -> einzelnes Band als MeshInstance3D
## Track.trees(self, punkte, abstand, "stadt/grass-trees-tall", 3.5, seed)  Baeume neben der Strecke

const Models = preload("res://kit/models.gd")


static func _material(vertex_colors := false, color := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = vertex_colors
	m.albedo_color = color
	m.roughness = 0.9
	return m


## colors: optional Array[Color] je Abschnitt (wechselnd, fuer Randsteine); skip_every: jeder 2. Abschnitt fehlt (Striche).
static func ribbon(points: PackedVector2Array, width: float, height: float, color: Color, offset := 0.0,
		alt_color := Color(0, 0, 0, 0), dashed := false, closed := true) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points.size()
	var count := n if closed else n - 1
	for i in count:
		if dashed and i % 4 >= 2:
			continue
		var a := points[i]
		var b := points[(i + 1) % n]
		var ta := (points[(i + 1) % n] - points[i]).normalized()
		var tb := (points[(i + 2) % n] - points[(i + 1) % n]).normalized()
		var na := Vector2(-ta.y, ta.x)
		var nb := Vector2(-tb.y, tb.x)
		var half := width / 2.0
		var a1 := a + na * (offset + half)
		var a2 := a + na * (offset - half)
		var b1 := b + nb * (offset + half)
		var b2 := b + nb * (offset - half)
		var c := color if (alt_color.a == 0.0 or i % 2 == 0) else alt_color
		st.set_color(c)
		st.set_normal(Vector3.UP)
		for v: Vector2 in [a1, b1, a2, b1, b2, a2]:
			st.set_color(c)
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(v.x, height, v.y))
	var mesh := MeshInstance3D.new()
	mesh.mesh = st.commit()
	mesh.material_override = _material(true)
	return mesh


static func build(root: Node3D, points: PackedVector2Array, road_width: float) -> void:
	root.add_child(ribbon(points, road_width, 0.03, Color("#5d6370")))
	root.add_child(ribbon(points, 0.35, 0.04, Color("#f3f3f3"), 0.0, Color(0, 0, 0, 0), true))
	for side in [-1.0, 1.0]:
		root.add_child(ribbon(points, 0.9, 0.05, Color("#e5483f"), side * (road_width / 2.0 + 0.45), Color("#f4f4f4")))


static func trees(root: Node3D, points: PackedVector2Array, distance: float, model: String, height: float,
		seed_value := 1, every := 3) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var n := points.size()
	for i in range(0, n, every):
		var t := (points[(i + 1) % n] - points[i]).normalized()
		var normal := Vector2(-t.y, t.x)
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.35:
				continue
			var p: Vector2 = points[i] + normal * side * (distance + rng.randf_range(0.0, 8.0))
			var tree := Models.make(model, height * rng.randf_range(0.8, 1.3))
			tree.position = Vector3(p.x, 0.0, p.y)
			tree.rotation_degrees.y = rng.randf_range(0, 360)
			root.add_child(tree)
