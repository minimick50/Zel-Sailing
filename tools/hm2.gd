extends "res://tools/afloat.gd"
func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	while not (main.places.done and main.lease.built): await get_tree().process_frame
	main.player.set_physics_process(false)
	var c := Vector3(25, 0, 140)
	main.player.global_position = c + Vector3.UP * 6
	await get_tree().create_timer(2.0).timeout
	var made := _draw_near(c, 55.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var sp: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for r in [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 5.5, 6.0, 6.5, 7.0, 8.0, 9.0]:
		var line := "HM r %.1f  " % r
		for k in 6:
			var at := c + Vector3(sin(k * TAU / 6 + 0.3), 0, cos(k * TAU / 6 + 0.3)) * r
			var a := sp.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 30, at - Vector3.UP * 3, 1))
			var b := sp.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 30, at - Vector3.UP * 3, SEEN))
			line += " %.2f/%.2f" % [a.position.y if a else -9.0, b.position.y if b else -9.0]
		print(line)
	get_tree().quit()
