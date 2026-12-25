extends Node
## Dev-only: can you get a boat to where the trade boards send you? Every pair of isles there's a contract between: how much
## of the ring is water, and how near a boat could get. Says BAD where it can't be delivered.
const Land = preload("res://scripts/land.gd")
var main: Node

func deep(p: Vector3) -> bool:
	for isl in main.islands:
		if isl.has("land") and not isl.land.is_empty() and Vector2(p.x - isl.pos.x, p.z - isl.pos.z).length() < 130.0:
			if Land.y_at(isl.land, p.x - isl.pos.x, p.z - isl.pos.z) > -0.7: return false
	return true

func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	for i in 10: await get_tree().physics_frame
	for k in ["fort_freed", "reach_cleared", "jarl_beaten", "gulper_beaten"]: main.set(k, true)
	var c: Node3D = main.cargo
	var bad := 0
	var all := 0
	var from: Array = ["Home Isle"]
	for q in c.destinations("Home Isle"): from.append(q.name)
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for to in from:
		var line := []
		for f in from:
			if f == to: continue
			c.job = {"from": f, "to": to}
			var at: Vector3 = c.target_pos()
			c.job = {}
			var wet := 0
			for i in 24:
				var o := Vector3(cos(i * TAU / 24.0), 0, sin(i * TAU / 24.0)) * float(c.RING_R) * (1.0 if i % 2 == 1 else 0.5)
				if deep(at + o): wet += 1
			# The nearest a boat's middle can get.
			var near := 999.0
			for r in range(0, 40):
				for i in 24:
					var q: Vector3 = at + Vector3(cos(i * TAU / 24.0), 0, sin(i * TAU / 24.0)) * r
					if deep(q) and deep(q + Vector3(1.6, 0, 0)) and deep(q - Vector3(1.6, 0, 0)) and deep(q + Vector3(0, 0, 1.6)) and deep(q - Vector3(0, 0, 1.6)):
						near = minf(near, r)
				if near < 900.0: break
			var shape := PhysicsShapeQueryParameters3D.new()
			var sh := SphereShape3D.new()
			sh.radius = 3.0
			shape.shape = sh
			shape.collision_mask = 3
			shape.transform = Transform3D(Basis(), at + Vector3(0, 0.6, 0))
			var hit: Array = space.intersect_shape(shape, 4).map(func(h): return str(h.collider.name))
			all += 1
			var no: bool = near > float(c.RING_R) + 1.0
			if no: bad += 1
			if no or wet < 24 or not hit.is_empty(): line.append("%s: %d of 24 wet, a boat can get within %.0f%s%s" % [f, wet, near, "  BAD" if no else "", "  in the way: %s" % [hit] if not hit.is_empty() else ""])
		print("[ports] %-16s %s" % [to, "fine from everywhere" if line.is_empty() else "%d of %d not right, e.g. %s" % [line.size(), from.size() - 1, line[0]]])
	print("[ports] %d of %d can't be delivered" % [bad, all])
	get_tree().quit(1 if bad else 0)
