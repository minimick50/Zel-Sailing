extends Object
## Dev-only: what there is under a point of the picture. PICK=x,y, 0 to 1 across and down.


static func what(main: Node, a: String) -> void:
	var cam := main.get_viewport().get_camera_3d()
	var q := OS.get_environment("PICK").split(",")
	var on := Vector2(float(q[0]), float(q[1])) * Vector2(main.get_viewport().get_visible_rect().size)
	var from := cam.project_ray_origin(on)
	var way := cam.project_ray_normal(on)
	var found: Array = []
	for g in main.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree(): continue
		var m: Mesh = g.mesh if g is MeshInstance3D else g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh != null else null
		if m == null: continue
		var each: Array = [g.global_transform] if g is MeshInstance3D else range(g.multimesh.instance_count).map(func(i): return g.global_transform * g.multimesh.get_instance_transform(i))
		for t in each:
			var b: AABB = t * m.get_aabb()
			var hit: Variant = b.intersects_ray(from, way)
			if hit != null: found.append([from.distance_to(hit), load("res://scripts/msh.gd")._open.keys().filter(func(k): return load("res://scripts/msh.gd")._open[k].mesh == m), g.get_class(), t.basis.get_scale().snapped(Vector3.ONE * 0.1), b.size.snapped(Vector3.ONE * 0.1), g.lod_bias, m.has_meta("lods"), t.origin.round()])
	found.sort_custom(func(x, y): return x[0] < y[0])
	for f in found.slice(0, 9): print("[pick] ", a, " ", f)
