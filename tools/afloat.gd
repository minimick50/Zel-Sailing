extends Node
## Dev-only: where you'd be stood on nothing. Drops a line every STEP metres all over each isle, on what's solid and then on
## what's drawn, and says where the first is well above the second. Needs a screen (xvfb), or there's nothing drawn.
## Args: isles (spaces as _), or all of them. GAP= how far off counts (0.35).
const SEEN := 1 << 19
var main: Node
var shapes := {}


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	while not (main.lease.built and main.places.done):
		await get_tree().process_frame
	main.player.set_physics_process(false)
	var want := OS.get_cmdline_user_args()
	var gap := float(OS.get_environment("GAP")) if OS.get_environment("GAP") != "" else 0.35
	var step := float(OS.get_environment("STEP")) if OS.get_environment("STEP") != "" else 0.7
	for isl in main.islands:
		if isl.name == "" or (not want.is_empty() and not isl.name.replace(" ", "_") in want):
			continue
		var wide: float = isl.r * 1.4 + (75.0 if isl.r > 40.0 else 30.0)
		# Stood there, or half of it's been put away.
		main.player.global_position = isl.pos + Vector3(0, 6, 0)
		main.cam_rig.global_position = main.player.global_position
		await get_tree().create_timer(2.5).timeout
		var made := _draw_near(isl.pos, wide)
		await get_tree().physics_frame
		await get_tree().physics_frame
		_check(isl, wide, step, gap)
		made.queue_free()
		await get_tree().physics_frame
	get_tree().quit()


func _draw_near(at: Vector3, wide: float) -> StaticBody3D:
	## Everything you can see round here, made solid for the moment.
	var body := StaticBody3D.new()
	body.collision_layer = SEEN
	body.collision_mask = 0
	main.add_child(body)
	var todo: Array = [main]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		if n is Node3D and not n.visible or n is CanvasLayer or n is CharacterBody3D or n == main.boat:
			continue
		todo.append_array(n.get_children())
		if n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh != null and not n.get_parent() == main.undergrowth and not n.get_parent() == main.meadow:
			var all: AABB = n.global_transform * n.multimesh.get_aabb()
			if Vector2(all.get_center().x - at.x, all.get_center().z - at.z).length() < wide + all.size.length() * 0.5 and n.multimesh.instance_count < 900:
				if not shapes.has(n.multimesh.mesh):
					shapes[n.multimesh.mesh] = n.multimesh.mesh.create_trimesh_shape()
				if shapes[n.multimesh.mesh] != null:
					shapes[n.multimesh.mesh].backface_collision = true
					for k in n.multimesh.instance_count:
						var one := CollisionShape3D.new()
						one.shape = shapes[n.multimesh.mesh]
						body.add_child(one)
						one.global_transform = n.global_transform * n.multimesh.get_instance_transform(k)
			continue
		if not n is MeshInstance3D or n.mesh == null or not n.mesh is ArrayMesh and not n.mesh is PrimitiveMesh:
			continue
		var box: AABB = n.global_transform * n.mesh.get_aabb()
		if box.size.length() > 700.0 or Vector2(box.get_center().x - at.x, box.get_center().z - at.z).length() > wide + box.size.length() * 0.5:
			continue
		if not shapes.has(n.mesh):
			shapes[n.mesh] = n.mesh.create_trimesh_shape() if n.mesh.get_surface_count() > 0 else null
			if shapes[n.mesh] != null: shapes[n.mesh].backface_collision = true
		if shapes[n.mesh] == null:
			continue
		var cs := CollisionShape3D.new()
		cs.shape = shapes[n.mesh]
		body.add_child(cs)
		cs.global_transform = n.global_transform
	return body


func _check(isl: Dictionary, wide: float, step: float, gap: float) -> void:
	var sp: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var bad: Array = []
	var looked := 0
	var n := int(wide / step)
	for i in range(-n, n + 1):
		for k in range(-n, n + 1):
			var from: Vector3 = isl.pos + Vector3(i * step, 46.0, k * step)
			var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - Vector3.UP * 48.0, 1))
			if hit.is_empty() or hit.normal.y < 0.72 or hit.position.y < 0.1:
				continue
			looked += 1
			# What you'd see there, from the sky. If that's higher than you'd be, you're under a tree, or inside an iceberg.
			var seen := sp.intersect_ray(PhysicsRayQueryParameters3D.create(from, hit.position - Vector3.UP * 12.0, SEEN))
			var drop: float = 12.0 if seen.is_empty() else hit.position.y - seen.position.y
			if drop > gap:
				bad.append([hit.position, drop, hit.collider, hit.shape])
	# Next to each other's the same thing.
	var heaps: Array = []
	for b in bad:
		var mine: Array = []
		for h in heaps:
			if h[-1][2] == b[2] and h.any(func(q): return q[0].distance_to(b[0]) < step * 1.6 + 0.5):
				mine = h
				break
		if mine.is_empty():
			heaps.append([b])
		else:
			mine.append(b)
	var out: String = ("[afloat] %s: %d spots, %d on nothing, in %d places" % [isl.name, looked, bad.size(), heaps.size()])
	heaps.sort_custom(func(a, b): return a.size() > b.size())
	for h in heaps.filter(func(q): return q.size() > 1).slice(0, 16):
		var mid := Vector3.ZERO
		var worst := 0.0
		for q in h:
			mid += q[0] / h.size()
			worst = maxf(worst, q[1])
		var o: Object = h[0][2].shape_owner_get_owner(h[0][2].shape_find_owner(h[0][3])) if h[0][2] is CollisionObject3D else null
		var what: String = o.shape.get_class() if o != null and o.shape != null else "?"
		var size: String = str(o.shape.size.snappedf(0.1)) if o != null and o.shape is BoxShape3D else ("r %.1f h %.1f" % [o.shape.radius, o.shape.height] if o != null and o.shape is CylinderShape3D else "")
		var near_: Array = main.places.built.get(isl.name, []).filter(func(b): return Vector2(b.at.x - mid.x, b.at.z - mid.z).length() < 3.0).map(func(b): return b.model)
		out += "\n" + ("[afloat]    %d spots, up to %.1f off, about %s (y %.1f)  %s %s %s %s" % [h.size(), worst, Vector2(mid.x - isl.pos.x, mid.z - isl.pos.z).snappedf(0.1), mid.y, what.trim_suffix("Shape3D"), size, near_, o.position.snappedf(0.1) if o != null else ""])
	print(out)
