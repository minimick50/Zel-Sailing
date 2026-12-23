extends Node
## Dev-only: the Regatta. Every course is clear water, every rival gets round, a decent
## sailor in the right boat can win and one who dawdles can't, and the prizes add up.
## Parts: rules, and one per course.
var main
var bad := 0
var good := 0
var tack := 1.0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func close(pick := 99) -> void:
	var g := 0
	while main.state == "dialog" and g < 60:
		main.hud.dialog_chars = 9999.0
		if main.hud.dialog_page >= main.hud.dialog_pages.size() - 1 and not main.hud.dialog_options.is_empty():
			main.hud.dialog_choice = mini(pick, main.hud.dialog_options.size() - 1)
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.4)
	main.sloop_timer = 9999.0
	main.weather_timer = 9999.0
	var which := OS.get_cmdline_user_args()
	if which.is_empty() or "rules" in which: await rules()
	for c in main.regatta.COURSES:
		if c.id in which: await sail(c)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func rules():
	var R = main.regatta
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for c in R.COURSES:
		var n: int = c.gates.size()
		var near := 999.0
		var by := ""
		var long := 0.0
		for i in n:
			var a := Vector3(c.gates[i].x, 0, c.gates[i].y)
			var b := Vector3(c.gates[(i + 1) % n].x, 0, c.gates[(i + 1) % n].y)
			long += a.distance_to(b)
			var stuff: Array = main.islands.map(func(q): return [q.name if q.name != "" else "an islet", q.pos, q.r * 1.12])
			for s in main.STACK_SPOTS: stuff.append(["a stack", s, 4.0])
			stuff.append(["the committee boat", R.POS, 4.5])
			for w in get_tree().get_nodes_in_group("whirlpools"): stuff.append(["a whirlpool", w.global_position * Vector3(1, 0, 1), w.radius - 2.0])
			for q in stuff:
				var ab := b - a
				var k := clampf((q[1] - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
				var d: float = (a + ab * k).distance_to(q[1]) - q[2]
				if d < near:
					near = d
					by = q[0]
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 0.4, b + Vector3.UP * 0.4, 1 | 2))
			if not hit.is_empty(): near = -1.0; by = "%s at %s" % [str(hit.collider.get_parent().get_script().resource_path if hit.collider.get_parent().get_script() else hit.collider.name), str(hit.position.round())]
		ok("%s: clear water all the way" % c.name, near > 9.0, "%.0f m a lap, nearest %.0f m, %s" % [long, near, by])
	main._board_boat()
	ok("too far off to shout", not R.can_hail())
	main.boat.global_position = R.POS + Vector3(8, 0, 6)
	main.boat.speed = 0.0
	await hold(0.3)
	# Not with a prize half taken. She'd be gone when you got back.
	var cutter: Node3D = main.PrizeScript.new()
	cutter.main = main
	cutter.position = main.boat.global_position + Vector3(60, 0, 0)
	main.add_child(cutter)
	cutter.set_physics_process(false)     # or she'd sail off by herself
	var thug: Node3D = main.SloopScript.new()
	thug.main = main
	thug.position = main.boat.global_position + Vector3(0, 0, 90)
	main.add_child(thug)
	ok("no racing with a prize alongside", R.company())
	cutter.global_position += Vector3(120, 0, 0)
	ok("once she's well off it's all right", not R.company())
	R.start(R.COURSES[0])
	await get_tree().process_frame
	ok("raiders are cleared off and prizes aren't", is_instance_valid(cutter) and not is_instance_valid(thug))
	R.stop()
	cutter.queue_free()
	main.boat.anchored = false
	main.boat.global_position = R.POS + Vector3(6, 0, 0)
	await get_tree().process_frame
	await get_tree().process_frame
	ok("alongside you can", R.can_hail() and main.hud.prompt_label.text.contains("committee"), main.hud.prompt_label.text)
	R.hail()
	ok("six courses on the list", main.state == "dialog")
	await close(1)
	ok("the second's shut until you've placed in the first", not R.on())
	R.hail()
	await close(0)
	ok("the first one starts", R.on() and R.state == "line" and R.racers.size() == 3 and main.race_state == "regatta")
	Input.action_press("move_forward")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("move_forward")
	var was: Vector3 = main.boat.global_position
	await hold(1.5)
	ok("you can't jump the gun", main.boat.sail_level > 0 and Vector2(main.boat.global_position.x - was.x, main.boat.global_position.z - was.z).length() < 0.5 and R.passed == 0)
	await hold(3.2)
	ok("and then you're off", R.state == "race" and not main.boat.anchored and main.boat.speed > 0.4, "%.1f" % main.boat.speed)
	ok("the wind's on your shoulder", absf(main.wind_dir.dot(R.ways[0]) - cos(1.15)) < 0.12, "%.2f" % main.wind_dir.dot(R.ways[0]))
	main.player_died()
	await hold(4.0)
	ok("sinking puts an end to it", not R.on() and main.race_state == "" and R.racers.is_empty())
	await close()
	if not main.player.in_boat: main._board_boat()
	# Prizes.
	var coin0: int = main.glass
	R.start(R.COURSES[0])
	R.state = "race"
	R.clock = 50.0
	R.home_in = 1
	R._finish()
	ok("second pays half and opens the next", main.glass == coin0 + 40 and R.open_to_you(1) and R.best.harbour == 2, "+%d" % (main.glass - coin0))
	R.start(R.COURSES[0])
	R.state = "race"
	R.clock = 45.0
	coin0 = main.glass
	var iron0: int = main.might.iron
	R._finish()
	ok("then first pays in full, with iron", main.glass == coin0 + 80 and main.might.iron == iron0 + 1 and R.best.harbour == 1 and is_equal_approx(R.times.harbour, 45.0))
	R.start(R.COURSES[0])
	R.state = "race"
	R.clock = 60.0
	coin0 = main.glass
	R._finish()
	ok("winning it again pays a quarter", main.glass == coin0 + 20 and is_equal_approx(R.times.harbour, 45.0))
	for id in ["eight", "needle", "stones", "coil", "long"]:
		var c: Dictionary = R.COURSES.filter(func(q): return q.id == id)[0]
		R.start(c)
		R.state = "race"
		R.clock = 70.0
		R._finish()
	ok("the keel and the wax are yours", R.keel and R.wax and R.push() > 1.04)
	ok("and the lot's a dye", R.won_all() and R.wins() == 6)
	R.stop()
	main.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://gale_isles_save.json"))
	R.best = {}
	R.keel = false
	R.unpack(d.regatta)
	ok("it's in the save", R.won_all() and R.keel and is_equal_approx(R.times.harbour, 45.0))

func steer(R) -> void:
	## Somebody who can sail, but no better than you'd expect.
	var b = main.boat
	var to: Vector3 = R.next_gate() - b.global_position
	to.y = 0.0
	var want := to.normalized()
	var w: Vector3 = main.wind_dir
	if want.dot(w) < -0.6:
		var across := w.cross(Vector3.UP).normalized()
		if to.dot(across) * tack < -minf(12.0, to.length() * 0.5): tack = -tack
		want = (-w * 0.55 + across * tack * 0.84).normalized()
	for isl in main.islands:
		var o: Vector3 = (b.global_position - isl.pos) * Vector3(1, 0, 1)
		var keep: float = isl.r * 1.2 + 7.0
		if o.length() < keep: want = (want + o.normalized() * 1.4).normalized()
	var off := wrapf(atan2(-want.x, -want.z) - b.heading, -PI, PI)
	Input.action_release("move_left")
	Input.action_release("move_right")
	if off > 0.09: Input.action_press("move_left")
	elif off < -0.09: Input.action_press("move_right")
	var tight := absf(off) > 0.9 and to.length() < 34.0
	if tight and b.sail_level == 2: b.set_sail_level(1)
	elif not tight and b.sail_level < 2: b.set_sail_level(2)

func sail(c: Dictionary):
	var R = main.regatta
	Engine.physics_ticks_per_second = 240
	Engine.max_physics_steps_per_frame = 40
	Engine.time_scale = 4.0
	main.player.max_health = 40
	# What you'd have by the time you got to it.
	var i: int = R.COURSES.find(c)
	main.boat.speed_mult = [1.0, 1.0, 1.0, 1.35, 1.35, 1.35][i]
	R.keel = i > 2
	main._board_boat()
	R.start(c)
	var t := 0.0
	var stuck := {}
	var spot := {}
	while R.on() and R.state != "after" and t < 230.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		main.player.health = main.player.max_health
		main.boat.clear_damage()
		steer(R)
		if "trace" in OS.get_cmdline_user_args() and fmod(t, 1.0) < 0.017: print("[trace] t%.0f at %s r%.0f speed %.1f head %.2f gate %d d%.0f sail %d drift %.1f pos %d" % [t, main.boat.global_position.round(), Vector2(main.boat.global_position.x + 150, main.boat.global_position.z + 165).length(), main.boat.speed, main.boat.heading, R.passed, main.boat.global_position.distance_to(R.next_gate()), main.boat.sail_level, (main.boat.velocity - main.boat.forward() * main.boat.speed).length(), R.place()])
		for r in R.racers:
			if not spot.has(r) or R.state == "line" or r.global_position.distance_to(spot[r][0]) > 6.0: spot[r] = [r.global_position, t]
			elif R.state == "race" and r.finished <= 0.0 and t - spot[r][1] > 6.0: stuck[r.card.name] = [r.global_position.round(), main.state, main.boat.global_position.round(), main.hud.dialog_speaker if "dialog_speaker" in main.hud else ""]
	if not R.on(): print("      it stopped at %.0f s: state %s, race_state %s, boat %s, in boat %s, message %s" % [t, main.state, main.race_state, main.boat.global_position.round(), main.player.in_boat, main.hud.message_label.text if "message_label" in main.hud else ""])
	var p: int = int(R.best.get(c.id, 0))
	var mine: float = float(R.times.get(c.id, 0.0))
	ok("%s: you get round" % c.name, p > 0, "%s in %.1f s" % [R.PLACES[p - 1] if p > 0 else "never", mine])
	var left: Array = R.racers.filter(func(r): return r.finished <= 0.0)
	var t2 := 0.0
	R.count = 90.0
	main.boat.anchored = true
	main.boat.set_sail_level(0)
	main.boat.speed = 0.0
	main.boat.anchored = true
	while not left.is_empty() and t2 < 80.0:
		await get_tree().physics_frame
		t2 += 1.0 / 60.0
		R.clock += 1.0 / 60.0
		left = left.filter(func(r): return r.finished <= 0.0)
	var ends: Array = R.racers.map(func(r): return "%s %.1f" % [r.card.name, r.finished])
	ok("%s: so does everybody else" % c.name, left.is_empty() and stuck.is_empty(), "%s %s" % [str(ends), str(stuck)])
	Input.action_release("move_left")
	Input.action_release("move_right")
	Engine.time_scale = 1.0
