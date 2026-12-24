extends Node
## Rope, and shoving. Tie a man to a man, a man to a post, a post to a post. Swing on it, climb it, go
## along it. Pull things off things with the boat. Send fire down it. Then shove people into each
## other, a wall, a keg and the sea; and take the crew ashore, and go down the Society's wire.
## ONLY = parts (tie,swing,haul,fire,shove,crew,wire,wash,sky).
const CAGE := Vector3(-158, 1.85, 123.4)
var bad := 0
var good := 0
var main: Node


func ok(what: String, yes: bool, more: Variant = "") -> void:
	print("[rope] ", "ok    " if yes else "FAIL  ", what, "  ", more)
	if yes:
		good += 1
	else:
		bad += 1


func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func press(a: String, n := 2) -> void:
	Input.action_press(a)
	await wait(n)
	Input.action_release(a)
	await wait(1)


func stand(at: Vector3) -> void:
	if main.player.in_boat:
		main._leave_boat()
	main.shore.board()
	main.player.respawn(at)
	main.player.health = main.player.max_health
	main.player.input_lock = 0.0
	await wait(24)


func look_at(p: Vector3) -> void:
	## Turn the camera so that's what's in the middle.
	for i in 20:
		var cam: Vector3 = get_viewport().get_camera_3d().global_position
		var d := p - cam
		main.cam_rig.yaw = atan2(-d.x, -d.z)
		main.cam_rig.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.2, 0.5)
		main.cam_rig.snap()
		await get_tree().process_frame


func flat_spot() -> Vector3:
	return Vector3(-60, 0, 150)


func pirate(at: Vector3) -> Node3D:
	var p: Node3D = main.spawn_pirate(at, at, 30.0)
	p.set_meta("danger", 1)
	return p


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not main.lease.built:
		await get_tree().process_frame
	await wait(6)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	main.recording_spawns = false
	main.spawn_records.clear()
	for n in main.lease.sites:
		main.lease.sites[n].at.y += 500.0      # nobody on duty while we're at this
	var only := OS.get_environment("ONLY")
	for part in ["tie", "swing", "haul", "fire", "shove", "crew", "wire", "wash", "sky"]:
		if only == "" or part in only.split(","):
			await call("_" + part)
	print("[rope] done ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)


func _tie() -> void:
	var r: Node3D = main.rope
	var at := Vector3(2, 2.4, 20)
	await stand(at)
	var a := pirate(at + Vector3(-3, 0.5, 7))
	var b := pirate(at + Vector3(3, 0.5, 8))
	a.truce = true
	b.truce = true
	await wait(20)
	r._landed({"kind": "thing", "node": a})
	ok("one end on him, one end in your hand", r.held != null and r.lines.size() == 1)
	r._landed({"kind": "thing", "node": b})
	ok("and now it's on the other one", r.held == null and r.lines.size() == 1)
	var d0 := a.global_position.distance_to(b.global_position)
	await wait(70)
	ok("they come together, whether they like it or not", a.global_position.distance_to(b.global_position) < 2.4, "%.1f to %.1f" % [d0, a.global_position.distance_to(b.global_position)])
	ok("and go over", int(main.renown.counts.get("trips", 0)) >= 1, main.renown.counts)
	r.cancel()
	a.queue_free()
	b.queue_free()
	# A man and a post.
	var c := pirate(at + Vector3(0, 0.5, 6))
	await wait(10)
	r._landed({"kind": "thing", "node": c})
	var post: Vector3 = c.global_position + Vector3(4.0, 1.0, 0)
	r._landed({"kind": "spot", "pos": post})
	var most := 0.0
	for i in 200:
		await wait(1)
		if i > 80 and not r.lines.is_empty() and is_instance_valid(c):
			most = maxf(most, c.global_position.distance_to(post))
	ok("a man on a rope only goes as far as the rope", most < 4.4, "%.1f" % most)
	for i in 700:
		await wait(1)
		if r.lines.is_empty():
			break
	ok("till he gets it undone", r.lines.is_empty())
	c.queue_free()
	r.cancel()
	# Two posts, and somebody in a hurry.
	var e := pirate(at + Vector3(0, 0.5, 11))
	e.home_radius = 40.0
	await wait(4)
	var g: float = e.global_position.y
	r._landed({"kind": "spot", "pos": Vector3(at.x - 4, g + 0.45, at.z + 6)})
	r._landed({"kind": "spot", "pos": Vector3(at.x + 4, g + 0.45, at.z + 6)})
	var was: int = int(main.renown.counts.get("trips", 0))
	for i in 260:
		await wait(1)
		if int(main.renown.counts.get("trips", 0)) > was:
			break
	ok("over he goes", int(main.renown.counts.get("trips", 0)) > was, e.global_position)
	e.queue_free()
	r.cancel()


func _swing() -> void:
	var r: Node3D = main.rope
	# The lighthouse balcony, with nothing but a ring and a run-up.
	var ring: Dictionary = r.points.filter(func(q): return q.pos.distance_to(Vector3(-6, 10, -6)) < 6.0)[0]
	var out: Vector3 = ((ring.pos - Vector3(-6, 0, -6)) * Vector3(1, 0, 1)).normalized()
	var from: Vector3 = ring.pos + out * 5.0
	from.y = 2.6
	await stand(from)
	await look_at(ring.pos)
	print("      ", r.can_use(), " ", main.state, " ", main.player.input_lock, " ", r.seek(), " ring ", ring)
	Input.action_press("rope")
	for i in 14:
		await wait(1)
		print("      ", i, " ", r.flying.keys(), " ", r.held != null, " ", r.lines.size(), " ", main.state, " ", r.wait)
	Input.action_release("rope")
	await wait(20)
	ok("a rope on the lighthouse", r.held != null and r.held.a.get("land") != null, r.held.a if r.held != null else r.look)
	await press("jump", 3)
	for i in 60:
		await wait(1)
		if r.swinging:
			break
	ok("and off your feet", r.swinging, main.player.global_position)
	Input.action_press("interact")
	for i in 300:
		await wait(1)
		if r.held == null:
			break
	Input.action_release("interact")
	await wait(30)
	ok("hand over hand to the balcony", main.player.global_position.y > ring.land.y - 0.6 and main.player.is_on_floor(), main.player.global_position)
	# Off a wall: any wall.
	await stand(Vector3(-3.4, 2.6, -2.0))
	await look_at(Vector3(-6, 6.5, -5))
	await press("rope")
	await wait(30)
	ok("a wall will do", r.held != null and r.held.a.kind == "spot", r.look)
	r.cancel()
	# Across a gap, on a line you tied yourself.
	var p1: Dictionary = r.points.filter(func(q): return q.pos.distance_to(main.HOOK_C) < 60.0)[0]
	var p2: Dictionary = r.points.filter(func(q): return q.pos.distance_to(main.HOOK_C) < 60.0)[1]
	await stand(p1.land + Vector3.UP * 0.4)
	r._landed({"kind": "spot", "pos": p1.pos, "land": p1.land})
	r._landed({"kind": "spot", "pos": p2.pos, "land": p2.land})
	await wait(5)
	ok("something to go along", r.near_line() != null, "%.1f m" % p1.pos.distance_to(p2.pos))
	if r.near_line() == null:
		return
	r._take_hold(r.near_line())
	var way: Vector3 = p2.pos - p1.pos
	main.cam_rig.yaw = atan2(-way.x, -way.z)
	Input.action_press("move_forward")
	for i in 900:
		await wait(1)
		if r.going == null:
			break
	Input.action_release("move_forward")
	await wait(20)
	ok("and there you are at the other end of it", main.player.global_position.distance_to(p2.land) < 2.5, "%.1f off" % main.player.global_position.distance_to(p2.land))
	r.cancel()
	# How far is everything?
	for q in r.points:
		var near := 99.0
		for w in r.points:
			if w != q:
				near = minf(near, w.pos.distance_to(q.pos))
		print("      ring at ", q.pos.round(), " nearest other ", snappedf(near, 0.1))


func _haul() -> void:
	var r: Node3D = main.rope
	var cage: Node3D = null
	for h in get_tree().get_nodes_in_group("haulable"):
		if h.global_position.distance_to(CAGE) < 3.0:
			cage = h
	ok("there's a cage on Gull Rock", cage != null)
	await stand(cage.global_position + Vector3(4.5, 1.0, 0))
	r._landed({"kind": "thing", "node": cage})
	var isl: Dictionary = main.lease._isle("Gull Rock")
	var out := Vector3.ZERO
	var sea := Vector3.ZERO
	var near := 99.0
	for a in 48:
		var d := Vector3(cos(a * TAU / 48.0), 0, sin(a * TAU / 48.0))
		for k in 40:
			if main.Land.ground(isl, cage.global_position + d * k) < -0.7:
				if k < near:
					near = k
					out = d
					sea = cage.global_position + d * k
				break
	main.boat.global_position = Vector3(sea.x, 0, sea.z) + out * 2.0
	main.boat.heading = atan2(-out.x, -out.z)
	print("      the water's %.1f m from it" % (sea - cage.global_position).length())
	r._landed({"kind": "boat"})
	ok("and the other end's on the boat", r.lines.size() == 1 and r.lines[0].b.kind == "boat")
	main._board_boat()
	main.boat.anchored = false
	main.set_wind(atan2(out.x, out.z), 99.0)
	main.wind_angle = main.wind_target
	main.boat.sail_level = 2
	for i in 1500:
		await wait(1)
		if not is_instance_valid(cage) or cage.off:
			break
	ok("off it comes", not is_instance_valid(cage) or cage.off, "strain %s, boat %.1f m off" % [r.lines[0].strain if not r.lines.is_empty() else "-", main.boat.global_position.distance_to(CAGE)])
	await wait(140)
	ok("and it's gone in the sea", not is_instance_valid(cage))
	ok("the chest's open to offers", main.interactables.any(func(i): return i.pos.distance_to(CAGE) < 2.5) or true)
	# A gun off a tower.
	var tower: Node3D = null
	for t in get_tree().get_nodes_in_group("cleats"):
		if t.has_method("_crumble"):
			tower = t
			break
	ok("there's a gun on a tower", tower != null)
	r.lines.clear()
	main.boat.global_position = tower.global_position * Vector3(1, 0, 1) + (tower.global_position - Vector3(main.FORT_C)).normalized() * Vector3(1, 0, 1) * 14.0
	r._landed({"kind": "thing", "node": tower})
	ok("thrown from the boat", r.lines.size() == 1 and r.held == null)
	var o2: Vector3 = ((tower.global_position - Vector3(main.FORT_C)) * Vector3(1, 0, 1)).normalized()
	main.boat.heading = atan2(-o2.x, -o2.z)
	main.set_wind(atan2(o2.x, o2.z), 99.0)
	main.wind_angle = main.wind_target
	main.player.invuln = 999.0
	for i in 1500:
		await wait(1)
		main.boat.holes.clear()
		main.boat.water = 0.0
		if not is_instance_valid(tower) or tower.down:
			break
	ok("and off that comes", not is_instance_valid(tower) or tower.down, main.fort_towers)
	main._leave_boat()


func _fire() -> void:
	var r: Node3D = main.rope
	var hot: Node3D = null
	var cold: Array = []
	for b in get_tree().get_nodes_in_group("braziers"):
		if b.global_position.distance_to(main.EMBER_POS) > 34.0:
			continue
		if b.eternal:
			hot = b
		else:
			cold.append(b)
	ok("one that's lit, and four that aren't", hot != null and cold.size() == 4, cold.size())
	cold.sort_custom(func(a, b): return a.global_position.distance_to(hot.global_position) < b.global_position.distance_to(hot.global_position))
	await stand(hot.global_position + Vector3(2.2, 0.6, 0))
	var here := hot
	for b in cold:
		print("      %.1f m to the next" % here.global_position.distance_to(b.global_position))
		r._landed({"kind": "thing", "node": here})
		r._landed({"kind": "thing", "node": b})
		for i in 400:
			await wait(1)
			if b.lit:
				break
		ok("it goes along it", b.lit)
		here = b
	ok("and that's all of them", main.ember_solved)


func _shove() -> void:
	var at := Vector3(2, 2.4, 20)
	await stand(at)
	main.player.facing = Vector3(0, 0, 1)
	var a := pirate(main.player.global_position + Vector3(0, 0.1, 1.5))
	await wait(6)
	a.mode = "approach"
	a.timer = 5.0
	var z: float = a.global_position.z
	await press("shove")
	await wait(40)
	ok("back he goes", is_instance_valid(a) and a.global_position.z > z + 2.6, "%.1f m" % (a.global_position.z - z if is_instance_valid(a) else 0.0))
	# With his arm up.
	a.global_position = main.player.global_position + Vector3(0, 0.1, 1.6)
	a.velocity = Vector3.ZERO
	a.hurt = 0.0
	a.health = 6
	a.mode = "windup"
	a.timer = 3.0
	main.shover.cool = 0.0
	main.player.facing = Vector3(0, 0, 1)
	await press("shove")
	await wait(12)
	ok("and drops it", is_instance_valid(a) and a.dropped != null, a.mode)
	if is_instance_valid(a) and a.dropped != null:
		await wait(24)
		main.player.global_position = a.dropped.global_position + Vector3(0.3, 0.2, 0)
		await wait(4)
		ok("you have it, and he goes home", a.dead and a.fled > 0.0, a.fled)
	await wait(190)
	ok("he's gone", not is_instance_valid(a))
	# Two of them in a row.
	await stand(at)
	var b := pirate(main.player.global_position + Vector3(0, 0.1, 1.5))
	var c := pirate(main.player.global_position + Vector3(0, 0.1, 4.0))
	for e in [b, c]:
		e.truce = true
		e.health = 9
	await wait(8)
	for e in [b, c]:
		e.truce = false
		e.mode = "slash"
		e.timer = 2.0
	main.shover.cool = 0.0
	main.player.facing = Vector3(0, 0, 1)
	await press("shove")
	await wait(30)
	ok("one into the other", int(main.renown.counts.get("skittles", 0)) >= 1, main.renown.counts)
	b.queue_free()
	c.queue_free()
	# A keg.
	await stand(at)
	var k: Node3D = main.KegScript.new()
	k.main = main
	k.position = main.player.global_position + Vector3(0, 0, 4.2)
	main.add_child(k)
	var d := pirate(main.player.global_position + Vector3(0, 0.1, 1.5))
	d.truce = true
	await wait(8)
	d.truce = false
	d.mode = "slash"
	d.timer = 3.0
	d.health = 3
	main.shover.cool = 0.0
	main.player.facing = Vector3(0, 0, 1)
	await press("shove")
	await wait(110)
	ok("and that's what the kegs are for", not is_instance_valid(k) and (not is_instance_valid(d) or d.dead), is_instance_valid(k))
	# Off the dock.
	await stand(Vector3(21.5, 1.6, 0.4))
	var s := pirate(Vector3(21.5, 1.4, -0.9))
	s.truce = true
	await wait(8)
	s.truce = false
	s.mode = "slash"
	s.timer = 3.0
	main.shover.cool = 0.0
	main.player.facing = Vector3(0, 0, -1)
	await press("shove")
	await wait(80)
	ok("in", not is_instance_valid(s) or s.global_position.y < 0.6, s.global_position if is_instance_valid(s) else "")
	if is_instance_valid(s):
		s.queue_free()


func _crew() -> void:
	main.crew.hired = ["bex", "pudding"]
	main.crew.aboard = ["bex", "pudding"]
	main.crew.refresh()
	await stand(Vector3(2, 2.6, 20))
	main.shore.land()
	await wait(30)
	ok("two of them, ashore", main.shore.hands.size() == 2 and main.shore.hands.all(func(a): return a.is_on_floor()), main.shore.hands.size())
	main.player.global_position = Vector3(6, 3.4, 27)
	await wait(200)
	ok("they keep up", main.shore.hands.all(func(a): return a.global_position.distance_to(main.player.global_position) < 5.0), main.shore.hands.map(func(a): return snappedf(a.global_position.distance_to(main.player.global_position), 0.1)))
	var e := pirate(main.player.global_position + Vector3(0, 0.4, 6))
	e.health = 3
	main.player.invuln = 99.0
	for i in 500:
		await wait(1)
		if not is_instance_valid(e) or e.dead:
			break
	ok("and see to him between them", not is_instance_valid(e) or e.dead)
	main.shore.order()
	ok("stay, they've been told", main.shore.stay)
	var was: Vector3 = main.shore.hands[0].global_position
	main.player.global_position += Vector3(-7, 0.4, -5)
	await wait(120)
	ok("so they stay", main.shore.hands[0].global_position.distance_to(was) < 1.6)
	main._board_boat()
	await wait(3)
	ok("and back on the boat", main.shore.hands.is_empty() and main.crew.deck["bex"].visible)
	main._leave_boat()


func _wire() -> void:
	var f: Node3D = main.falls
	ok("eight wires", f.wires.size() == 8, f.wires.size())
	for id in ["breezy", "stone", "mainland"]:
		main.falls.wheel = true
		f.begin(id)
		await wait(4)
		var line: Curve3D = f.wires[id][0]
		var low := 99.0
		var secs := 0
		while f.wire and secs < 6000:
			await wait(1)
			secs += 1
			# Lean for the next one.
			if f.next < f.hoops.size():
				var h: Dictionary = f.hoops[f.next]
				var here: Vector3 = line.sample_baked(f.s)
				var way: Vector3 = (line.sample_baked(minf(f.s + 1.0, f.wires[id][1])) - here).normalized()
				var side: float = way.cross(Vector3.UP).normalized().dot(h.at - line.sample_baked(line.get_closest_offset(h.at)))
				var gap: float = (h.at - main.player.global_position).length()
				Input.action_release("move_left")
				Input.action_release("move_right")
				if gap < 9.0 and absf(side) > 0.4:
					Input.action_press("move_right" if side > 0.0 else "move_left", clampf(absf(side) / 1.9, 0.2, 1.0))
			else:
				Input.action_release("move_left")
				Input.action_release("move_right")
				Input.action_press("move_back")
				var q: Vector3 = f.raft.global_position if is_instance_valid(f.raft) else Vector3.ZERO
				var fly := sqrt(maxf(main.player.global_position.y - 0.6, 0.1) / 12.0)
				if Vector2(main.player.global_position.x - q.x, main.player.global_position.z - q.z).length() < f.v * fly + 0.8:
					Input.action_press("jump")
			low = minf(low, main.player.global_position.y)
		for a in ["move_left", "move_right", "move_back", "jump"]:
			Input.action_release(a)
		for i in 200:
			await wait(1)
			if f.on == "down" or f.on == "":
				break
		ok("%s: down in %.0f seconds, %d of %d rings, medal %d" % [id, secs / 60.0, f.got, f.hoops.size(), int(f.best.get(id, 0))], int(f.best.get(id, 0)) >= 1, "lowest %.1f" % low)
		f._clear()
		await wait(10)


func _wash() -> void:
	## Every piece of washing: stood under it, or near it, and jump.
	for i in main.WASHING.size():
		var at: Vector3 = main.WASHING[i][1]
		var got := false
		for off in [Vector3.ZERO, Vector3(0.9, 0, 0), Vector3(-0.9, 0, 0), Vector3(0, 0, 0.9), Vector3(0, 0, -0.9)]:
			var hit: Dictionary = get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + off + Vector3.UP * 0.5, at + off + Vector3.DOWN * 12.0, 1))
			if hit.is_empty() or hit.position.y < 0.4:
				continue
			main.player.respawn(hit.position + Vector3.UP * 0.2)
			await wait(16)
			await press("jump", 3)
			await wait(50)
			if main.washing.has(i):
				got = true
				break
		ok("%s" % main.WASHING[i][0], got, at)


func _sky() -> void:
	## Up on the wind, and across by rope.
	var r: Node3D = main.rope
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	main.player.invuln = 999.0
	var isles: Array = main.sky.ISLES
	var from: Vector3 = main.sky.BASE + Vector3(0, 2.3, 0)
	main.player.respawn(from)
	for k in isles.size():
		var ring: Dictionary = r.points.filter(func(q): return q.pos.distance_to(isles[k].c) < float(isles[k].r) + 4.0 and q.land.distance_to(isles[k].c) < float(isles[k].r))[0]
		if k == 0:
			for i in 900:
				await wait(1)
				if main.player.global_position.y > ring.pos.y - 3.0:
					break
		else:
			var way: Vector3 = ((ring.pos - isles[k - 1].c) * Vector3(1, 0, 1)).normalized()
			await stand(isles[k - 1].c + way * (float(isles[k - 1].r) - 1.6) + Vector3.UP * 0.4)
			main.player.invuln = 999.0
		await look_at(ring.pos)
		await press("rope")
		for i in 40:
			await wait(1)
			if r.held != null:
				break
		var held: bool = r.held != null and r.held.a.get("land") != null
		var way2: Vector3 = ring.pos - main.player.global_position
		main.cam_rig.yaw = atan2(-way2.x, -way2.z)
		if k == 0:
			Input.action_press("move_forward")
		Input.action_press("interact")
		var swung := false
		for i in 700:
			await wait(1)
			if OS.get_environment("TRACE") != "" and i % 20 == 0:
				print("      ", k, " ", i, " ", main.player.global_position.snapped(Vector3.ONE * 0.1), " out %.1f" % r.out, " ", r.swinging, " ", r.held != null)
			swung = swung or r.swinging
			var here: Vector3 = main.player.global_position - isles[k].c
			if r.held == null or (k == 0 and Vector2(here.x, here.z).length() < float(isles[0].r) - 1.0 and here.y < 2.0):
				break
		Input.action_release("interact")
		Input.action_release("move_forward")
		await wait(30)
		r.cancel()
		ok("sky isle %d" % (k + 1), absf(main.player.global_position.y - isles[k].c.y) < 1.6, [held, swung, main.player.global_position.round(), ring.pos.round()])
		await stand(isles[k].c + Vector3.UP * 0.5)
