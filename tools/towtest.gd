extends Node
## Dev-only: moving things. ONLY= any of piano berg house head rockets whale pub isle rent save (all if it isn't set).
const Land = preload("res://scripts/land.gd")
var main: Node
var w: Node3D
var ok_n := 0
var bad := 0


func ok(what: String, yes: bool, more := "") -> void:
	print("[tow] %s  %s  %s" % ["ok   " if yes else "FAIL ", what, more])
	if yes: ok_n += 1
	else: bad += 1


func wait(n: int) -> void:
	for i in n: await get_tree().physics_frame


func shut_up(pick := 0) -> void:
	for i in 300:
		if main.state != "dialog": return
		main.hud.dialog_chars = 9999.0
		if main.hud._choosing(): main.hud.dialog_choice = pick
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not main.lease.built: await get_tree().process_frame
	await wait(20)
	w = main.towage
	main.lease.letter_due = -1
	main.brine_heard = 3
	for n in main.lease.sites:
		if n != "Redsail Fort" and n != "Rimehold": main.lease.mine[n] = "fought"
		if not main.visited.has(n): main.visited.append(n)
	main.lease.timer = 9999.0
	main.lease.supper_t = 9999.0
	w.rent_t = 9999.0
	main._board_boat()
	await wait(5)
	var only := OS.get_environment("ONLY")
	for part in ["piano", "berg", "house", "head", "rockets", "whale", "pub", "isle", "rent", "save"]:
		if only == "" or part in only.split(","):
			if part in ["rent", "save"]: await call("_" + part)
			else: await _job(part)
	print("[tow] done ok=%d fail=%d" % [ok_n, bad])
	if bad: print("%d FAILED" % bad)
	get_tree().quit(1 if bad else 0)


func put(at: Vector3, yaw := 0.0) -> void:
	var b: Node3D = main.boat
	b.global_position = Vector3(at.x, b.global_position.y, at.z)
	b.heading = yaw
	b.speed = 0.0
	b.anchored = false
	b.velocity = Vector3.ZERO


func tie(n: Node3D) -> void:
	var r = main.rope
	r._landed({"kind": "thing", "node": n})


func steer(to: Vector3, most := 9.0) -> void:
	## Somebody sensible at the wheel.
	var b: Node3D = main.boat
	var d: Vector3 = (to - b.global_position) * Vector3(1, 0, 1)
	var way: Vector3 = d.normalized()
	for k in [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6, 2.2, -2.2]:
		var q: Vector3 = way.rotated(Vector3.UP, k)
		var free := true
		for m in [8.0, 16.0, 26.0, 36.0]:
			if m > d.length() + 4.0: break
			var at: Vector3 = b.global_position + q * m
			if Land.afloat(at, 4.5).distance_to(at) > 0.6:
				free = false
				break
			for c in main.managers.spots.values():
				if c.distance_to(at) < 22.0 and c.distance_to(at) < c.distance_to(b.global_position): free = false
			if not free: break
			var hit = main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(b.global_position + Vector3.UP * 0.6 + q * 4.0, at + Vector3.UP * 0.6, 3, [b.get_rid(), main.player.get_rid()]))
			if not hit.is_empty() and not (hit.collider is CharacterBody3D):
				free = false
				break
		if free:
			way = q
			break
	b.heading = lerp_angle(b.heading, atan2(-way.x, -way.z), 0.03)
	main.wind_angle = b.heading + PI
	main.wind_target = main.wind_angle
	b.holes.clear()
	b.water = 0.0
	b.sail_level = 2 if b.speed < most else 1 if most > 4.0 else 0


func _job(id: String) -> void:
	var q: Dictionary = w.info(id)
	main.lease.mine[q.from] = "fought"
	w.active = ""
	w._away()
	w.look_t = 99.0
	w.done.erase(id)
	put(w._spot_of(q, false) + Vector3(9, 0, 9))
	# Straight to this one, whoever else is nearer.
	var j: Dictionary = q.duplicate()
	j["at"] = w._spot_of(q, false)
	w.is_done_one = false
	w.here = w._make(j, false)
	await wait(10)
	# As anybody would before setting off again.
	print("      setting off: in the boat %s, health %d, holes %d, water %.2f, ropes %d" % [main.player.in_boat, main.player.health, main.boat.holes.size(), main.boat.water, main.rope.lines.size()])
	main.planks = 20
	for i in main.boat.holes.size(): main.boat.patch_hole()
	main.boat.water = 0.0
	main.player.health = main.player.max_health
	if not main.player.in_boat: main._board_boat()
	var at: Vector3 = w.here.global_position
	ok("%s: afloat, off %s" % [id, q.from], Land.afloat(at, 4.0).distance_to(at) < 0.6, str((at - w._isle(q.from).pos).snapped(Vector3.ONE)))
	put(at + (at - w._isle(q.from).pos).normalized() * 9.0)
	await wait(6)
	ok("%s: somebody to ask" % id, w.near_by())
	ok("%s: no rope till you have" % id, not w.here.can_rope())
	w.hail()
	await shut_up(0)
	await wait(4)
	ok("%s: you've said yes" % id, w.active == id and w.here.can_rope(), w.active)
	if w.active != id: return
	tie(w.here)
	ok("%s: rope's on" % id, w.roped(w.here), "in the boat %s, lines %d, holding one %s, holes %d" % [main.player.in_boat, main.rope.lines.size(), main.rope.held != null, main.boat.holes.size()])
	var thing: Node3D = w.here
	var secs := 0
	var to: Vector3 = w.target
	if id == "isle": to = w.somewhere_deep(w.here.global_position, 175.0)
	if to != Vector3.INF:
		ok("%s: somewhere to take it" % id, Land.afloat(to, 5.0).distance_to(to) < 0.6, "%d m" % int(to.distance_to(at)))
	var hung := 0
	var dodge := 1.0
	# Round the isles, not through them: a player's got a chart.
	for o in main.managers.LIST: main.managers.spot(o)
	var road: PackedVector3Array = PackedVector3Array()
	if to != Vector3.INF:
		# Straight off the beach first.
		var beach: Dictionary = main.islands[0]
		for isl in main.islands:
			if isl.pos.distance_to(thing.global_position) < beach.pos.distance_to(thing.global_position): beach = isl
		var off: Vector3 = Land.afloat(thing.global_position + ((thing.global_position - beach.pos) * Vector3(1, 0, 1)).normalized() * 26.0, 9.0)
		road = PackedVector3Array([thing.global_position * Vector3(1, 0, 1)]) + main.ferry.way(off, to, main.managers.shoals())
		# And wide round the corners, with something that size on a string.
		for turn in 6:
			for i in range(2, road.size() - 2):
				for isl in main.managers.shoals():
					var o: Vector3 = (road[i] - isl.pos) * Vector3(1, 0, 1)
					var room: float = Land.reach(isl, road[i]) + 17.0
					if o.length() < room: road[i] += o.normalized() * minf(room - o.length(), 4.0)
	if id == "rockets":
		# The west side's too narrow for a barge. You can see that on the chart. The ferry can't.
		road = PackedVector3Array([thing.global_position * Vector3(1, 0, 1), Vector3(-66, 0, 4), Vector3(-58, 0, 22), Vector3(-66, 0, 44), Vector3(-72, 0, 56), Vector3(-79, 0, 67), Vector3(-76, 0, 88), Vector3(-83, 0, 110), Vector3(-90, 0, 131), Vector3(-110, 0, 137), to])
	var upto := 1
	var stood := Vector3.INF
	print("      road ", Array(road).map(func(v): return Vector2i(int(v.x), int(v.z))), " to ", to)
	for i in 60 * 170:
		if w.active == "": break
		secs += 1
		if id == "whale":
			if not thing.loose:
				var out: Vector3 = (main.boat.global_position - thing.global_position).normalized()
				main.boat.heading = atan2(-out.x, -out.z)
				main.wind_angle = main.boat.heading + PI
				main.wind_target = main.wind_angle
				main.boat.sail_level = 2
			else:
				main.boat.sail_level = 0
		else:
			var left := Vector2(thing.global_position.x - to.x, thing.global_position.z - to.z).length()
			# Past the mark, so it comes to rest on it, and slow for the last bit.
			var by: Vector3 = to + ((to - thing.global_position) * Vector3(1, 0, 1)).normalized() * 12.0
			var me: Vector3 = main.boat.global_position * Vector3(1, 0, 1)
			while upto < road.size() - 1 and (road[upto].distance_to(me) < 12.0 or road[upto].distance_to(me) < 24.0 and road[upto + 1].distance_to(me) < road[upto + 1].distance_to(road[upto])): upto += 1
			if upto < road.size() - 1 and left > 30.0: by = road[upto]
			# Hung up on something: go round the other side of it for a bit.
			if i % 60 == 0:
				if hung >= 0: hung = hung + 1 if thing.global_position.distance_to(stood) < 0.7 and i > 600 else 0
				stood = thing.global_position
				if hung == 6:
					hung = -8
					dodge = -dodge
			if left < 30.0 and thing.vel.length() < 0.6 and hung >= 0:
				# Stopped short. Past the mark, till the rope's tight again.
				by = to + ((to - thing.global_position) * Vector3(1, 0, 1)).normalized() * 40.0
			if hung < 0:
				var d: Vector3 = ((to - thing.global_position) * Vector3(1, 0, 1)).normalized()
				by = thing.global_position + d.rotated(Vector3.UP, 1.9 * dodge) * 30.0
				if i % 60 == 0: hung += 1
			steer(by, 6.6 if id in ["piano", "house", "rockets"] else (9.0 if left > 34.0 + thing.mass * 6.0 else 3.0))
			if left < 10.0 + thing.mass * 3.0 and (thing.vel.length() > 1.2 or left < 11.0): main.boat.sail_level = 0
		if not w.roped(thing) and is_instance_valid(thing) and w.active == id and not (id == "whale" and thing.loose):
			# It's come off. Go back for it, like anybody would.
			if main.boat.global_position.distance_to(thing.global_position) < 17.0 or id == "whale": tie(thing)
			else: steer(thing.global_position, 6.0)
		await wait(1)
		main.player.health = main.player.max_health
		if main.state == "dialog": await shut_up(0)
		if is_instance_valid(thing) and i % 600 == 0:
			print("      %d s  %s  %s  thing %.1f boat %.1f" % [i / 60, thing.how(), str(int(thing.global_position.distance_to(to))) if to != Vector3.INF else "", thing.vel.length(), main.boat.speed], "  at ", main.boat.global_position.round(), " it's at ", thing.global_position.round(), " leg %d of %d" % [upto, road.size()], " aground" if main.boat.get_slide_collision_count() > 0 else "")
	ok("%s: got there" % id, w.active == "" and w.done.has(id), "%d s, %s" % [secs / 60, "medal %s" % str(w.done.get(id, 0))])
	ok("%s: the rope's off it" % id, not w.roped(thing) if is_instance_valid(thing) else true)
	ok("%s: and the boat's your own" % id, main.boat.tow == Vector3.ZERO)
	for s in get_tree().get_nodes_in_group("sloops"): s.queue_free()
	main.rope.cancel()
	w.look_t = 0.0
	await wait(10)


func _rent() -> void:
	main.lease.mine.erase("Lenswick")
	main.lease.mine.erase("Hookspire")
	w._away()
	w.active = ""
	var from := "Hookspire"
	put(main.lease.berth(from) + Vector3(20, 0, 30))
	w.send_rent(from)
	await wait(240)
	ok("a tug and three barges", w.rent_on() and w.barges.size() == 3 and w.barges.all(func(b): return b.follow != null))
	var gaps: Array = w.barges.map(func(b): return snappedf(b.global_position.distance_to(b.follow.global_position), 0.1))
	ok("one behind the other", gaps.all(func(g): return g > 5.0 and g < 16.0), str(gaps))
	var was: Vector3 = w.tug.global_position
	await wait(300)
	ok("and under way", w.tug.global_position.distance_to(was) > 14.0, "%.0f m in 5 s" % w.tug.global_position.distance_to(was))
	var last: Node3D = w.barges[2]
	put(last.global_position - last.vel.normalized() * 9.0 + Vector3(0.5, 0, 0.5), 0.0)
	await wait(4)
	ok("you can get a rope on it", last.can_rope())
	tie(last)
	for i in 1500:
		if last.follow == null: break
		var out: Vector3 = (main.boat.global_position - last.global_position).normalized()
		main.boat.heading = atan2(-out.x, -out.z)
		main.wind_angle = main.boat.heading + PI
		main.wind_target = main.wind_angle
		main.boat.sail_level = 2
		main.boat.holes.clear()
		if not w.roped(last): tie(last)
		await wait(1)
	ok("and have it off them", last.follow == null and w.roped(last))
	for s in get_tree().get_nodes_in_group("sloops"):
		if s != w.tug: s.queue_free()
	var home := "Brawler's Ring"
	var to: Vector3 = main.lease.berth(home)
	var glass: int = main.glass
	for i in 60 * 120:
		if not is_instance_valid(last) or last.shut: break
		steer(to, 9.0)
		if not w.roped(last): tie(last)
		main.player.health = main.player.max_health
		await wait(1)
	ok("and home with it", is_instance_valid(last) and last.shut, "%d m off" % int(last.global_position.distance_to(to)) if is_instance_valid(last) else "")
	ok("what'll you do with it?", main.state == "dialog")
	var g: int = main.lease.goodwill
	await shut_up(1)
	await wait(10)
	ok("giving it back goes round", main.lease.goodwill == g + 6 and main.glass <= glass + 4, "%d %d" % [main.lease.goodwill, main.glass - glass])
	if w.rent_on():
		w.tug.global_position = main.lease.DEPOT + Vector3(20, 0, 0)
		await wait(120)
	ok("the rest gets there", not w.rent_on() and w.rent_t > 200.0, str(w.rent_t))


func _save() -> void:
	w.done = {"piano": 3, "pub": 1}
	w.returned = 2
	var d: Dictionary = JSON.parse_string(JSON.stringify(w.pack()))
	w.unpack({})
	ok("nothing moved", w.done.is_empty())
	w.unpack(d)
	ok("two moved", w.done == {"piano": 3, "pub": 1} and w.returned == 2, str(w.done))
	w.active = ""
	w._away()
	put(w._spot_of(w.info("piano"), true) + Vector3(12, 0, 12))
	for i in 200:
		await wait(1)
		if is_instance_valid(w.here): break
	await wait(100)
	ok("something's at the Ring that wasn't", is_instance_valid(w.here), w.here.job.id if is_instance_valid(w.here) else "")
