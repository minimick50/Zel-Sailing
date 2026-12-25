extends Node
## Dev-only: the lie of each isle, as characters, two metres to a square.
func _ready() -> void:
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	while not main.lease.built:
		await get_tree().process_frame
	await get_tree().physics_frame
	var space = main.get_world_3d().direct_space_state
	for isl in main.islands:
		if not main.Leases.ISLES.has(isl.name) if main.get("Leases") else not main.lease.sites.has(isl.name):
			continue
		var s: Dictionary = main.lease.sites[isl.name]
		print("== %s at %s r %.0f key %s look %s table %s yaw %.2f stop %s bell %s" % [isl.name, isl.pos.snapped(Vector3.ONE), isl.r, isl.land.get("key", ""), isl.land.get("look", []), (s.at - isl.pos).snapped(Vector3.ONE * 0.1), s.yaw, (s.get("stop", isl.pos) - isl.pos).snapped(Vector3.ONE * 0.1), (s.get("bell", isl.pos) - isl.pos).snapped(Vector3.ONE * 0.1)])
	get_tree().quit()
