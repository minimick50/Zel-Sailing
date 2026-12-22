extends Node
## Dev-only: what is in range of the camera from Home Isle, grouped by owner.
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(1.0).timeout
	var at: Vector3 = main.cam_rig.global_position
	var by := {}
	var far := {}
	var shadow := 0
	var stack: Array = [[main, "main"]]
	while not stack.is_empty():
		var e = stack.pop_back()
		var n: Node = e[0]
		var own: String = e[1]
		if n != main and n.get_parent() == main:
			own = str(n.get_script().resource_path.get_file()) if n.get_script() else n.get_class()
			if n is StaticBody3D and n.get_script() == null:
				for isl in main.islands:
					if isl.get("body") == n: own = "isle " + isl.name
		if n is GeometryInstance3D and n.is_visible_in_tree():
			var d: float = n.global_position.distance_to(at)
			if n.visibility_range_end == 0.0 or d < n.visibility_range_end:
				by[own] = by.get(own, 0) + (n.mesh.get_surface_count() if n is MeshInstance3D and n.mesh else 1)
				if d < 60 and n.cast_shadow != 0: shadow += 1
				if d > 100: far[own] = far.get(own, 0) + 1
		for c in n.get_children(): stack.append([c, own])
	var keys: Array = by.keys()
	keys.sort_custom(func(a, b): return by[a] > by[b])
	for k in keys.slice(0, 32): print("[n] %4d  far %4d  %s" % [by[k], far.get(k, 0), k])
	print("[n] near shadow casters ", shadow)
	get_tree().quit()
