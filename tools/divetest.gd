extends Node
## Dev-only: Nettie's Buckets. Parts: raft (where it is, buying one, being skint), breath (down, air runs out,
## bubbles, up), rope (you can't leave), floor (all the ground can be stood on, everything's reachable), marbles
## (find them all, better buckets), book (look at each thing), bites (Him, the lamps, the snake, the clam),
## buoys (from the boat and back into it), off (drowning takes you home), save.
var main
var p
var r
var bad := 0
var good := 0
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(sec: float): await get_tree().create_timer(sec).timeout
func talk_out(pick := 0):
	for i in 120:
		if main.state != "dialog": return
		main.hud.dialog_chars = 999.0
		main.hud.dialog_choice = pick
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.8)
	main.sloop_timer = 9999.0
	main.weather_timer = 9999.0
	p = main.player
	r = main.reef
	main.might.lessons.append("bucket")
	var only := OS.get_cmdline_user_args()
	for part in ["raft", "breath", "rope", "floor", "marbles", "book", "bites", "buoys", "off", "save"]:
		if only.is_empty() or part in only:
			p.max_health = 40
			p.health = 40
			await call("t_" + part)
			if r.inside: r.come_up()
			await get_tree().process_frame
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func put(at: Vector3):
	p.global_position = r.origin() + at
	p.velocity = Vector3.ZERO
	p.knock = Vector3.ZERO

func t_raft():
	var at: Vector3 = r.floats[0][1]
	ok("the raft's a short swim from the dock", Vector2(at.x, at.z).length() < 60.0, at)
	p.global_position = at + Vector3(0.4, 1.6, 0.8)
	await hold(0.8)
	ok("and you can stand on it", p.is_on_floor() and not p.swimming, p.global_position - at)
	ok("nobody goes down without a bucket", r.near_buoy() == -1)
	r.go_down(0)
	ok("  not even by asking", not r.inside)
	main.glass = 4
	r.talk()
	await talk_out(1)
	ok("you can say no", r.bucket == 0 and main.glass == 4)
	r.talk()
	await talk_out(0)
	ok("skint? she'll take what you've got", r.bucket == 1 and main.glass == 0, [r.bucket, main.glass])
	r.bucket = 0
	main.glass = 50
	r.talk()
	await talk_out(0)
	ok("it's fifteen otherwise", r.bucket == 1 and main.glass == 35, main.glass)
	r.talk()
	await talk_out(2)
	ok("and you can just have a chat", not r.inside)
	r.talk()
	await talk_out(0)
	await hold(0.2)
	ok("or go straight down", r.inside and r.site.id == "tub")

func t_breath():
	r.bucket = 1
	var t0 := Time.get_ticks_msec()
	r.go_down(0)
	print("      %d ms to dig it" % (Time.get_ticks_msec() - t0))
	await hold(0.5)
	ok("down you go", r.inside and p.diving and main.in_cave)
	ok("bucket's on", is_instance_valid(r.pail) and r.pail.is_inside_tree())
	put(r.on(r.site, 9, 4, 1.0))
	await hold(1.5)
	ok("you sink to the bottom", p.is_on_floor(), r.here().y - r.ground(r.site, r.here().x, r.here().z))
	var was: float = r.air
	await hold(1.0)
	ok("air runs down", r.air < was, [was, r.air])
	var v: Vector2 = r.site.vents[0]
	put(r.on(r.site, v.x, v.y, 1.0))
	r.air = 8.0
	await hold(1.2)
	ok("bubbles fill it again", r.air > 30.0, r.air)
	put(r.on(r.site, 9, 4, 0.5))
	r.air = 0.2
	var hp: int = p.health
	await hold(2.4)
	ok("no air hurts", p.health < hp, [hp, p.health])
	r.air = 40.0
	put(Vector3(3, r.site.deep - 4.0, 3))
	for i in 60:
		await get_tree().process_frame
		Input.action_release("jump")
		await get_tree().process_frame
		Input.action_press("jump")
		await hold(0.1)
		if not r.inside: break
	Input.action_release("jump")
	ok("swimming up gets you out", not r.inside and not main.in_cave)
	await hold(1.0)
	ok("back on the raft", p.global_position.distance_to(r.floats[0][1]) < 4.0 and not p.swimming, p.global_position - r.floats[0][1])
	ok("bucket's off, and so's the wet", not is_instance_valid(r.pail) and main.sun.visible and AudioServer.get_bus_effect_count(AudioServer.get_bus_index("SFX")) == 0, AudioServer.get_bus_effect_count(AudioServer.get_bus_index("SFX")))

func t_rope():
	r.bucket = 3
	for i in 3:
		r.go_down(i)
		await get_tree().process_frame
		var worst := 0.0
		for k in 6:
			var a := k * TAU / 6.0
			put(Vector3(cos(a) * 36.0, r.site.deep - 3.0, sin(a) * 36.0))
			for f in 12:
				p.velocity = Vector3(cos(a) * 9.0, 1.0, sin(a) * 9.0)
				r.air = 60.0
				await get_tree().physics_frame
			await hold(0.25)
			if not r.inside: break
			worst = maxf(worst, Vector2(r.here().x, r.here().z).length())
		ok("%s: only so much rope" % r.site.name, worst < 41.0, worst)
		if r.inside: r.come_up()
		await get_tree().process_frame

func t_floor():
	r.bucket = 3
	for i in 3:
		r.go_down(i)
		await get_tree().process_frame
		await get_tree().physics_frame
		var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
		var holes := 0
		for x in range(-34, 35, 4):
			for z in range(-34, 35, 4):
				var o: Vector3 = r.origin() + Vector3(x, r.site.deep + 1.0, z)
				if space.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - Vector3(0, 60, 0), 1)).is_empty():
					holes += 1
		ok("%s: no holes in it" % r.site.name, holes == 0, holes)
		var stuck: Array = []
		for k in r.site.marbles.size():
			var b: Node3D = r.balls["%s%d" % [r.site.id, k]]
			var ball := SphereShape3D.new()
			ball.radius = 0.35
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = ball
			q.transform.origin = b.global_position + Vector3(0, 0.25, 0)
			q.collision_mask = 1
			if not space.intersect_shape(q, 1).is_empty() or b.position.y > r.site.deep - 2.4: stuck.append([k, b.position])
		ok("  nor marbles inside rocks", stuck.is_empty(), stuck)
		var shut: Array = []
		for v in r.site.vents:
			var at: Vector3 = r.origin() + r.on(r.site, v.x, v.y, 1.6)
			var ball := SphereShape3D.new()
			ball.radius = 0.4
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = ball
			q.transform.origin = at
			q.collision_mask = 1
			if not space.intersect_shape(q, 1).is_empty() or r.ground(r.site, v.x, v.y) > r.site.deep - 4.0: shut.append(v)
		ok("  nor bubbles under them", shut.is_empty(), shut)
		var c: Vector2 = r.site.chest
		put(r.on(r.site, c.x, c.y + 1.4, 1.5))
		await hold(1.0)
		var near := ""
		for it in main.interactables:
			if it.prompt.contains("chest") and (not it.has("valid") or it.valid.call()) and p.global_position.distance_to(it.pos) < it.r: near = it.prompt
		ok("  the chest can be got at", near != "", r.here() - r.on(r.site, c.x, c.y))
		r.come_up()
		await get_tree().process_frame

func t_marbles():
	r.bucket = 1
	r.marbles = []
	r.paid = 0
	for i in 3:
		r.go_down(i)
		await get_tree().process_frame
		for k in 5:
			put(r.balls["%s%d" % [r.site.id, k]].position)
			await get_tree().process_frame
			await get_tree().process_frame
		ok("%s: five marbles" % r.site.name, r.marbles.size() == (i + 1) * 5, r.marbles.size())
		r.come_up()
		await get_tree().process_frame
		var iron: int = main.might.iron
		var glass: int = main.glass
		r.talk()
		await talk_out(2)
		ok("  she has them back", r.paid == (i + 1) * 5 and main.glass > glass, [r.paid, main.glass - glass])
		ok("  and she's as good as her word", r.bucket == mini(i + 2, 3) and (i < 2 or main.might.iron == iron + 5), r.bucket)

func t_book():
	r.bucket = 3
	r.book = []
	var charms: int = main.heart_upgrades
	for i in 3:
		r.go_down(i)
		await hold(0.4)
		for id in r.BOOK:
			if r.BOOK[id][2] != r.site.id: continue
			for tries in 260:
				if r.book.has(id): break
				for q in r.look_at:
					if q[0] != id or q[1] != r.bed: continue
					var at: Vector3 = q[2].call()
					if at.y < -50.0:
						# He's in. Lean in at the window.
						for m in get_tree().get_nodes_in_group("morays"):
							if m.level == r and tries % 40 == 0:
								put(m.to_global(Vector3(0, -0.6, -2.6)) - r.origin())
								break
						continue
					# Stand where you can see it, and look at it.
					var from := at + Vector3(0, 0.4, 3.4)
					from.y = clampf(from.y, r.ground(r.site, from.x, from.z) + 0.2, r.site.deep - 2.6)
					put(from)
					main.cam_rig.yaw = 0.0
					main.cam_rig.pitch = -0.2
					main.cam_rig.snap()
					r.air = 80.0
					p.health = 40
					break
				await get_tree().process_frame
				await get_tree().process_frame
			ok("%s goes in the book" % r.BOOK[id][0], r.book.has(id))
		r.come_up()
		await get_tree().process_frame
	ok("a full book's worth a charm", main.heart_upgrades == charms + 1 and r.book.size() == r.BOOK.size(), r.book.size())
	r.talk()
	main.hud.dialog_chars = 999.0
	await talk_out(1)
	ok("she'll read it to you", main.state != "dialog")

func t_bites():
	r.bucket = 3
	r.go_down(1)
	await hold(0.3)
	var him: Node3D
	var arms: Node3D
	var mouth: Node3D
	for n in r.bed.get_children():
		if "id" in n and n.id == "him": him = n
		if "id" in n and n.id == "arms": arms = n
		if "id" in n and n.id == "mouth": mouth = n
	put(him.position + Vector3(0, -0.8, 5.0))
	var hp: int = p.health
	for i in 240:
		r.air = 80.0
		if him.mode == "about": put(him.position + Vector3(0, -0.8, 4.0))
		await hold(0.05)
		if p.health < hp: break
	ok("DON'T", p.health < hp, [him.mode, hp - p.health])
	for i in 12:
		him.hurt = 0.0
		if him.dead: break
		him.hit(Vector3.FORWARD, 1)
	ok("he can be seen off", him.dead and not him.visible)
	var spot: Vector3 = arms.position
	put(arms.position + Vector3(0, 0.2, 1.2))
	await hold(0.5)
	ok("Mister Arms leaves, and leaves a mess", arms.mode == "off" and r.ink > 0.0, r.ink)
	put(Vector3(0, 3, 0))
	await hold(2.0)
	ok("and he's somewhere else", arms.mode == "about" and arms.position.distance_to(spot) > 6.0, arms.position.distance_to(spot))
	p.invuln = 0.0
	hp = p.health
	put(mouth.position + Vector3(0, 0.3, 0.9))
	r.book = r.BOOK.keys()
	var glass: int = main.glass
	for i in 120:
		await hold(0.05)
		if main.glass > glass: break
	ok("the clam's pearl", main.glass == glass + 45, main.glass - glass)
	glass = main.glass
	await hold(6.0)
	ok("  one a day", main.glass == glass)
	ok("  and mind your fingers", p.health < hp, [hp, p.health])
	ok("wet powder", not main.weapons.fire() if main.weapons.has_method("fire") else true)
	r.come_up()
	await get_tree().process_frame
	r.go_down(2)
	p.health = 40
	await hold(0.3)
	ok("the wreck's got a deck you can stand on", await deck())

func deck() -> bool:
	put(Vector3(-0.4, 8.0, 2.0))
	r.air = 80.0
	await hold(4.0)
	return p.is_on_floor() and r.here().y > r.ground(r.site, r.here().x, r.here().z) + 1.2

func t_buoys():
	r.bucket = 2
	for i in [1, 2]:
		var at: Vector3 = r.floats[i][1]
		main._board_boat()
		main.boat.global_position = at + Vector3(4.5, 0, 0)
		main.boat.speed = 0.0
		await hold(0.4)
		ok("%s: the boat can get alongside" % r.SITES[i].name, r.near_buoy() == i, main.boat.global_position - at)
		main.race_state = "regatta"
		ok("  only not in the middle of a race", r.near_buoy() == -1)
		main.race_state = ""
		ok("  and it says so", main.hud.prompt.contains("Bucket") if "prompt" in main.hud else true, main.hud.prompt if "prompt" in main.hud else "")
		await get_tree().process_frame
		Input.action_press("interact")
		await get_tree().process_frame
		await get_tree().process_frame
		Input.action_release("interact")
		await hold(0.4)
		ok("  down from the boat", r.inside and r.site.id == r.SITES[i].id and not p.in_boat)
		r.come_up()
		await hold(0.4)
		ok("  and back aboard it", p.in_boat and not r.inside and main.boat.global_position.distance_to(at) < 12.0, main.boat.global_position - at)
		main._leave_boat()
		p.global_position = at + Vector3(2.0, 0.3, 0)
		await hold(0.6)
		var near := ""
		for it in main.interactables:
			if it.has("valid") and it.valid.call() and p.global_position.distance_to(it.pos) < it.r and it.prompt.contains("Bucket"): near = it.prompt
		ok("  or you can swim to it", near != "" and p.swimming, near)
	for a in 3:
		for b in range(a + 1, 3): ok("floats keep apart", r.floats[a][1].distance_to(r.floats[b][1]) > 40.0)
	for i in 3:
		var land := 999.0
		for isl in main.islands:
			if isl.pos != r.floats[0][1]: land = minf(land, Vector2(isl.pos.x - r.floats[i][1].x, isl.pos.z - r.floats[i][1].z).length() - float(isl.r))
		ok("  %s is in open water" % r.SITES[i].name, land > 3.0, land)
		var at := Vector2(r.floats[i][1].x, r.floats[i][1].z)
		var near := 999.0
		var whose := ""
		for c in main.regatta.COURSES:
			var pts: Array = [Vector2(50, -66)] + c.gates + [c.gates[0], Vector2(50, -66)]
			for k in pts.size() - 1:
				var d: float = at.distance_to(Geometry2D.get_closest_point_to_segment(at, pts[k], pts[k + 1]))
				if d < near:
					near = d
					whose = c.name
		ok("    and nobody races through it", near > 12.0, [near, whose])
		for w in main.get_children():
			if w.get_script() == main.WhirlpoolScript: near = minf(near, Vector2(w.position.x - at.x, w.position.z - at.y).length() - 20.0)
		ok("    nor goes round it", near > 12.0, near)

func t_off():
	r.bucket = 1
	p.global_position = r.floats[0][1] + Vector3(0.4, 1.4, 0.8)
	await hold(0.3)
	r.go_down(0)
	await hold(0.4)
	put(r.on(r.site, 9, 4, 0.5))
	p.health = 1
	p.invuln = 0.0
	r.air = 0.0
	for i in 140:
		await hold(0.1)
		if main.state == "dead" or p.health <= 0:
			main.hud.dialog_chars = 999.0
		if not r.inside and p.health > 0 and main.state == "play": break
		if i > 30:
			await get_tree().process_frame
			Input.action_press("interact")
			await get_tree().process_frame
			await get_tree().process_frame
			Input.action_release("interact")
	ok("drowning takes you home, dry", not r.inside and p.health > 0 and p.global_position.y < 60.0 and main.sun.visible, [main.state, p.global_position])
	ok("with your bucket off", not is_instance_valid(r.pail))

func t_save():
	r.bucket = 2
	r.marbles = ["tub0", "grass3"]
	r.paid = 1
	r.book = ["gran", "him"]
	r.been = ["tub"]
	p.global_position = r.floats[0][1] + Vector3(0.4, 1.4, 0.8)
	await hold(0.4)
	r.go_down(0)
	await hold(0.3)
	main.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://seaward_trials_save.json"))
	var pack: Dictionary = d.reef
	r.come_up()
	r.unpack({})
	ok("an old save hasn't got one", r.bucket == 0 and r.book.is_empty() and r.marbles.is_empty())
	r.unpack(pack)
	ok("it all comes back", r.bucket == 2 and r.marbles == ["tub0", "grass3"] and r.paid == 1 and r.book == ["gran", "him"], [r.bucket, r.marbles, r.paid, r.book])
	r.unpack({"bucket": 99, "marbles": ["nonsense", 4, "tub1", "tub1"], "paid": 80, "book": "no", "been": {}, "clams": 3})
	ok("and rubbish doesn't", r.bucket == 3 and r.marbles == ["tub1"] and r.paid == 1 and r.book.is_empty() and r.clams.is_empty(), [r.bucket, r.marbles, r.paid])
	var pos: Array = []
	for k in d:
		if d[k] is Array and d[k].size() == 3 and str(k).contains("pos"): pos.append([k, d[k]])
	ok("saving down there doesn't leave you down there", pos.all(func(q): return absf(float(q[1][1])) < 60.0 and absf(float(q[1][0])) < 700.0), pos)
