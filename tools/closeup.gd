extends Node
## Dev-only: walks up to things. For each model named (args), the biggest of it that's standing anywhere, seen from as near
## as you'd get. No args: a list of every model that's out there, by how few triangles it has for the size it's drawn.
## SHOTS = folder.
const Msh = preload("res://scripts/msh.gd")
var main: Node


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	main.hud.visible = false
	main.tod = 0.40
	main.weather_timer = 999.0
	main.player.set_physics_process(false)
	main.player.global_position = Vector3(0, 300, 0)
	for i in 10: await get_tree().physics_frame
	var by := {}                   # mesh: [how thin, scale, transform, how many]
	var names := {}
	for n in Msh._open: names[Msh._open[n].mesh] = n
	for g in main.find_children("*", "GeometryInstance3D", true, false):
		if g is MeshInstance3D and g.mesh is ArrayMesh and g.is_visible_in_tree(): _note(by, g.mesh, g.global_transform)
		elif g is MultiMeshInstance3D and g.multimesh != null and g.multimesh.mesh is ArrayMesh:
			for i in g.multimesh.instance_count: _note(by, g.multimesh.mesh, g.global_transform * g.multimesh.get_instance_transform(i))
	var want := OS.get_cmdline_user_args()
	if want.is_empty():
		var rows: Array = []
		for m in by: if names.has(m): rows.append([by[m][0], names.get(m, "(made in code)"), by[m][1], by[m][3], m.get_aabb().size, by[m][2].origin])
		rows.sort_custom(func(a, b): return a[0] < b[0])
		for r in rows.slice(0, 110): print("[thin] %6.1f a square metre  %-18s x%.1f  %4d of them  %s  %s" % [r[0], r[1], r[2], r[3], r[4].snapped(Vector3.ONE * 0.1), r[5].round()])
		get_tree().quit()
		return
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.far = 1500.0
	main.add_child(cam)
	cam.make_current()
	main.cam_rig.set_process(false)
	for w in want:
		for m in by:
			if names.get(m, "") != w: continue
			var t: Transform3D = by[m][2]
			var box: AABB = t * m.get_aabb()
			var mid := box.get_center()
			var r: float = maxf(box.size.x, box.size.z) * 0.5
			var best := Vector3.INF
			for k in 12:
				var way := Vector3(cos(k * TAU / 12.0 + 0.4), 0, sin(k * TAU / 12.0 + 0.4))
				var at := mid + way * (r + 2.6)
				var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, box.end.y + 3.0, at.z), Vector3(at.x, box.position.y - 6.0, at.z), 1))
				if hit.is_empty(): continue
				at.y = hit.position.y + 1.7
				var see: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, mid.lerp(at, 0.4), 1))
				if see.is_empty() and (best == Vector3.INF or way.dot(Vector3(0.5, 0, 0.8)) > (best - mid).normalized().dot(Vector3(0.5, 0, 0.8))): best = at
			if best == Vector3.INF: best = mid + Vector3(0.5, 0.35, 0.8).normalized() * (r + 3.4)
			RenderingServer.global_shader_parameter_set("player_pos", Vector3(0, -900, 0))
			cam.global_position = best
			cam.look_at(Vector3(mid.x, clampf(mid.y, best.y - 1.2, best.y + 1.4), mid.z))
			for i in 12: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/close_%s.png" % [OS.get_environment("SHOTS"), w])
			break
	get_tree().quit()


func _note(by: Dictionary, m: Mesh, t: Transform3D) -> void:
	var s: float = t.basis.get_scale().length() / sqrt(3.0)
	var b: Vector3 = m.get_aabb().size * t.basis.get_scale()
	if maxf(b.x, maxf(b.y, b.z)) < 1.2 or t.origin.y < -20.0 or t.origin.y > 120.0: return
	var n := 0
	for i in m.get_surface_count(): n += (m.surface_get_array_index_len(i) if m.surface_get_array_index_len(i) > 0 else m.surface_get_array_len(i)) / 3
	var thin := n / maxf(2.0 * (b.x * b.y + b.y * b.z + b.x * b.z), 0.01)
	if not by.has(m): by[m] = [thin, s, t, 0]
	by[m][3] += 1
	if thin < by[m][0]: by[m] = [thin, s, t, by[m][3]]
