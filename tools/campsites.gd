extends Node
## Dev-only: where there's room for a Redsail camp. For each isle named: flat, clear, on land, and as far as may be from the
## landing post, the flag and the berth. Args: Isle_Name.
var main: Node

func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	for i in 30: await get_tree().physics_frame
	var Land = load("res://scripts/land.gd")
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for a in OS.get_cmdline_user_args():
		var n := a.replace("_", " ")
		var isl: Dictionary = main.islands.filter(func(q): return q.name == n)[0]
		var s: Dictionary = main.lease.sites[n]
		var out: Array = []
		for x in range(-60, 61, 2):
			for z in range(-60, 61, 2):
				var y: float = Land.y_at(isl.land, x, z)
				if y < 1.2 or y > 14.0: continue
				var at: Vector3 = isl.pos + Vector3(x, y, z)
				var off := 99.0
				for q in [s.stop, s.pole, main.lease.berth(n)]: off = minf(off, Vector2(q.x - at.x, q.z - at.z).length())
				if off < 16.0: continue
				var bad := 0.0
				var hits := 0
				for k in 40:
					var r := 1.5 + (k % 5) * 1.25
					var d := Vector2.from_angle(k * 2.4) * r
					var g: float = Land.y_at(isl.land, x + d.x, z + d.y)
					bad = maxf(bad, absf(g - y))
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(isl.pos + Vector3(x + d.x, g + 9.0, z + d.y), isl.pos + Vector3(x + d.x, g - 1.0, z + d.y), 1))
					if hit.is_empty() or absf(hit.position.y - g) > 0.6: hits += 1
				if bad < 1.6: out.append([hits, -off, x, z, y, bad])
		out.sort_custom(func(p, q): return p[0] * 3.0 + p[1] < q[0] * 3.0 + q[1])
		print("[camp] %s: %d places" % [n, out.size()])
		for o in out.slice(0, 12): print("[camp]    (%d, %d) y %.1f, %.0f m off, %d of 40 blocked, slope %.1f" % [o[2], o[3], o[4], -o[1], o[0], o[5]])
	get_tree().quit()
