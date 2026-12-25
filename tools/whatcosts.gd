extends Node
## Dev-only: what the triangles go on. Args: home sea mainland ... (or x,y,z). Works it out the way the engine does.
const Msh = preload("res://scripts/msh.gd")
const SPOTS := {"home": [Vector3(0, 2, 4), false], "sea": [Vector3(60, 0, 60), true], "mainland": [Vector3(-201, 3, 306), false], "rimehold": [Vector3(-95, 3, -290), false], "breezy": [Vector3(105, 4, -40), false]}
var main: Node
var lods := {}                 # mesh: [[error, triangles]...]


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	var names := {}
	for n in Msh._open: names[Msh._open[n].mesh] = n
	get_viewport().mesh_lod_threshold = 2.5
	for a in OS.get_cmdline_user_args():
		if SPOTS[a][1]:
			main._board_boat()
			main.boat.global_position = SPOTS[a][0]
		else:
			if main.player.in_boat: main._leave_boat()
			main.player.global_position = SPOTS[a][0]
		for i in 90: await get_tree().physics_frame
		var cam := get_viewport().get_camera_3d()
		var eye := cam.global_position
		var back := cam.global_basis.z
		var by := {}
		var whole := 0
		for g in main.find_children("*", "GeometryInstance3D", true, false):
			if not g.is_visible_in_tree(): continue
			var m: Mesh = g.mesh if g is MeshInstance3D else g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh != null else null
			if m == null: continue
			var box: AABB = g.global_transform * g.get_aabb()
			var near := eye.distance_to(eye.clamp(box.position, box.end))
			if g.visibility_range_end > 0.0 and eye.distance_to(box.get_center()) > g.visibility_range_end: continue
			var seen := near < 1.0
			for q in 9:
				if not seen and cam.is_position_in_frustum(box.get_center() if q == 8 else box.get_endpoint(q)): seen = true
			if not seen: continue
			var d := 0.0
			if not box.has_point(eye):
				d = eye.distance_to(box.position + Vector3(box.size.x if back.x > 0.0 else 0.0, box.size.y if back.y > 0.0 else 0.0, box.size.z if back.z > 0.0 else 0.0))
			var s: float = g.global_basis.get_scale().x
			var t := _full(m)
			for l in _lods(m):
				if l[0] * s * g.lod_bias / maxf(d, 0.001) * 1080.0 / (2.0 * tan(deg_to_rad(cam.fov * 0.5))) > 2.5: break
				t = l[1]
			var n: int = t * (g.multimesh.instance_count if g is MultiMeshInstance3D else 1)
			whole += n
			var k: String = names.get(m, "(made in code)")
			if not by.has(k): by[k] = [0, 0, 0]
			by[k][0] += n
			by[k][1] += g.multimesh.instance_count if g is MultiMeshInstance3D else 1
			by[k][2] += 1
		var keys: Array = by.keys()
		keys.sort_custom(func(x, y): return by[x][0] > by[y][0])
		print("[cost] %s: %dk in all" % [a, whole / 1000])
		for k in keys.slice(0, 22): print("[cost]    %6dk  %-18s %4d of them, %3d draws, %d each" % [by[k][0] / 1000, k, by[k][1], by[k][2], by[k][0] / by[k][1]])
	get_tree().quit()


func _full(m: Mesh) -> int:
	var n := 0
	if m is ArrayMesh:
		for i in m.get_surface_count(): n += (m.surface_get_array_index_len(i) if m.surface_get_array_index_len(i) > 0 else m.surface_get_array_len(i)) / 3
	else: n = 200
	return n


func _lods(m: Mesh) -> Array:
	if not m.has_meta("lods"): return []
	if not lods.has(m):
		var out: Array = []
		var s: Dictionary = m.get("_surfaces")[0]
		var wide := 4 if int(s.vertex_count) > 65535 else 2
		var l: Array = s.get("lods", [])
		for i in range(0, l.size(), 2): out.append([l[i], l[i + 1].size() / wide / 3])
		lods[m] = out
	return lods[m]
