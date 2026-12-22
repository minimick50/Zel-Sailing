extends Node
## Dev-only: prints the ground height at spots. Args: isle name, then x,z pairs.
func _ready():
	var a := OS.get_cmdline_user_args()
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(0.6).timeout
	var c: Vector3 = Vector3.ZERO
	for q in a:
		if not q.contains(","):
			for isl in main.islands:
				if isl.name.begins_with(q): c = isl.pos
			print("== ", q, " ", c)
			continue
		var xz := q.split(",")
		var at := c + Vector3(float(xz[0]), 0, float(xz[1]))
		var r = main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 9.0, at + Vector3.DOWN * 3.0, 1))
		print(q, " -> ", "nothing" if r.is_empty() else "%.2f" % r.position.y)
	get_tree().quit()
