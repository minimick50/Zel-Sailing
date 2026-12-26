extends Node
## Dev-only: everybody's front door, what's behind it, and what they want.
## Parts: doors (all fourteen: out there, in, nothing in the way, and out), light, brine, mill, darts, fitch, zuzu, granny, twins,
## goats, cellar, hall, morel, shack, own (presents, paint, bed, chair, party), sound, keep (saving, old saves).
var main
var p
var I
var H
var bad := 0
var good := 0
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(sec: float): await get_tree().create_timer(sec).timeout
func tap(key: String):
	await get_tree().process_frame
	Input.action_press(key)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(key)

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
	I = main.indoors
	H = I.houses
	ok("the pub's got something to say about every house", H.GIFTS.keys().all(func(id): return H.HINTS.has(id)), str(H.GIFTS.keys().filter(func(id): return not H.HINTS.has(id))))
	fit()
	while not main.places.done:
		await get_tree().process_frame
	await get_tree().physics_frame
	var only: Array = OS.get_cmdline_user_args() if OS.get_environment("ONLY") == "" else OS.get_environment("ONLY").split(",")
	for part in ["doors", "light", "brine", "mill", "darts", "fitch", "zuzu", "granny", "twins", "goats", "cellar", "hall", "morel", "shack", "winnie", "ragna", "flo", "joan", "own", "sound", "keep"]:
		if only.is_empty() or part in only:
			fit()
			await call("t_" + part)
			if I.inside != "":
				await shut_up()
				I.leave()
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func fit():
	p.max_health = 60
	p.health = 60
	p.invuln = 0.0
	main.tod = 0.36
	main.last_tod = 0.36

func dark():
	main.tod = 0.92
	main.last_tod = 0.92
	for i in 3: await get_tree().process_frame

func chat(pick := -1, most := 14) -> String:
	## Reads whatever's being said to the end, and gives the answer when it's asked for.
	var said := ""
	for i in most:
		if main.state != "dialog": break
		said += main.hud.dialog_text.text + " | "
		if main.hud.dialog_page >= main.hud.dialog_pages.size() - 1 and main.hud.dialog_options.size() > 0:
			main.hud.dialog_choice = pick if pick >= 0 else main.hud.dialog_options.size() - 1
			main.hud.dialog_chars = 9999.0
			main.hud.dialog_input(true, 0)
			await get_tree().process_frame
			await get_tree().process_frame
			break
		main.hud.dialog_chars = 9999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		await get_tree().process_frame
	return said

func shut_up():
	for i in 8:
		if main.state != "dialog": return
		await chat()

func into(id: String):
	if I.inside != "": I.leave()
	if not I.doors.any(func(d): return d.id == id):
		I.doors.append({"id": id, "at": Vector3(0, 3, 0), "away": Vector3.BACK})
	I.enter(id)
	for i in 4: await get_tree().physics_frame

func put(at: Vector3):
	p.velocity = Vector3.ZERO
	p.global_position = I.ORIGIN + at + Vector3(0, 0.08, 0)
	for i in 3: await get_tree().physics_frame
	await get_tree().process_frame

func press(words: String) -> bool:
	## Whichever prompt starts like that, if you could reach it, does its thing.
	for a in I.asks:
		if str(a.prompt).begins_with(words) and a.r > 0.0 and a.valid.call():
			a.action.call()
			for i in 2: await get_tree().process_frame
			return true
	return false

func offered(words: String) -> bool:
	return I.asks.any(func(a): return str(a.prompt).begins_with(words) and a.r > 0.0 and a.valid.call())

func room_for(at: Vector3, mask := 65) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.30
	c.height = 1.5
	q.shape = c
	q.transform = Transform3D(Basis(), at + Vector3(0, 0.95, 0))
	q.collision_mask = mask
	return main.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

# ---------------------------------------------------------------- every door

func t_doors():
	main.loft_beaten = true
	main.reach_cleared = true
	main.homestead.owned = true
	main.homestead.built = ["cottage"]
	main.homestead._dress()
	await get_tree().physics_frame
	var ids: Array = I.doors.map(func(d): return d.id)
	ok("eighteen front doors", ids.size() == 18, ids)
	ok("seventeen things to be given", H.GIFTS.size() == H.PLACES and H.GIFTS.keys().all(func(k): return k in ids))
	var before: int = main.interactables.size()
	var kids: int = I.get_child_count()
	var slow := {}
	for d in I.doors.duplicate():
		var id: String = d.id
		# Outside: can you stand there, does it ask, and is there ground?
		p.velocity = Vector3.ZERO
		p.global_position = d.at + Vector3(0, 0.6, 0)
		for i in 24: await get_tree().physics_frame
		await shut_up()
		await get_tree().process_frame
		var stood: Vector3 = p.global_position
		var line: Dictionary = {}
		for it in main.interactables:
			if it.pos == d.at: line = it
		var off := Vector2(stood.x - d.at.x, stood.z - d.at.z).length()
		ok("%s: somewhere to stand and knock" % id, not line.is_empty() and line.valid.call() and stood.distance_to(d.at) < line.r and off < 0.7 and stood.y > 0.6 and p.is_on_floor(), "%s off %.2f down %.2f prompt '%s'" % [stood.snapped(Vector3.ONE * 0.1), off, d.at.y - stood.y, [main.state, line.is_empty() or line.valid.call(), I.hush(), main.battle.on(), main.race_state, main.hud.boss_name, main.mainland.rent.on, main.regatta.on(), main.theatre.on, main.falls.on, p.riding, p.is_on_floor(), stood.distance_to(d.at)]])
		main.night = 0.0
		I.crossed = -9999
		var began := Time.get_ticks_usec()
		line.action.call()
		slow[id] = (Time.get_ticks_usec() - began) / 1000
		ok("%s: in" % id, I.inside == id and main.in_cave and is_instance_valid(I.room))
		for i in 12: await get_tree().physics_frame
		var lp: Vector3 = p.global_position - I.ORIGIN
		ok("%s: on the floor, not in the furniture" % id, p.is_on_floor() and absf(lp.y) < 0.12 and room_for(p.global_position), lp.snapped(Vector3.ONE * 0.01))
		var stuck: Array = []
		for a in I.asks:
			if a.r <= 0.0: continue
			var at: Vector3 = a.pos
			var can := false
			for ring in [0.0, 0.35, 0.7, 1.0, 1.5]:
				if ring > a.r * 0.92: break
				for k in 12:
					var q := Vector3(at.x + cos(k * TAU / 12) * ring, 0, at.z + sin(k * TAU / 12) * ring)
					q.y = I.ORIGIN.y
					if at.y - I.ORIGIN.y > 2.5: q.y = I.ORIGIN.y + H.LOFT
					if Vector3(q.x, q.y, q.z).distance_to(at) <= a.r and room_for(q) and _within(q - I.ORIGIN):
						can = true
						break
				if can: break
			if not can: stuck.append("%s %s" % [a.prompt, (at - I.ORIGIN).snapped(Vector3.ONE * 0.1)])
		ok("%s: you can get at everything (%d)" % [id, I.asks.size()], stuck.is_empty(), stuck)
		ok("%s: a way out" % id, I.asks.any(func(a): return a.action == Callable(I, "go_out")))
		var far: float = main.cam_rig.distance
		# Nobody gets out over the top.
		p.velocity = Vector3(0, 14.0, 0)
		p.global_position.y += 0.2
		var top := 0.0
		for i in 40:
			await get_tree().physics_frame
			top = maxf(top, p.global_position.y - I.ORIGIN.y)
			p.velocity.y = maxf(p.velocity.y, 9.0) if i < 20 else p.velocity.y
		ok("%s: a ceiling" % id, top < I.high, top)
		I.leave()
		ok("%s: and out again" % id, I.inside == "" and not main.in_cave and main.interactables.size() == before and I.get_child_count() <= kids + 1 and p.global_position.distance_to(d.at) < 0.6 and main.env.background_mode != Environment.BG_COLOR and far < 9.0)
		line.action.call()
		ok("%s: not back in on the same press" % id, I.inside == "")
		for i in 6: await get_tree().physics_frame
	ok("no rooms left lying about", I.get_child_count() == kids, "%d %d" % [I.get_child_count(), kids])
	print("[door] ms to open: ", slow)
	ok("none of them stick", slow.values().max() < 1500, slow.values().max())
	# And not when there's a war on.
	main.battle.phase = "line"
	ok("nobody opens up in the middle of a battle", I.hush())
	main.battle.phase = ""

func _within(q: Vector3) -> bool:
	if I.spec.has("round"): return Vector2(q.x, q.z).length() < float(I.spec.round) - 0.3
	return absf(q.x) < float(I.spec.w) * 0.5 - 0.3 and absf(q.z) < float(I.spec.d) * 0.5 - 0.3

func has(id: String) -> bool:
	return H.gifts.has(id)

# ---------------------------------------------------------------- one at a time

func t_light():
	await into("light")
	await press("E  Talk to the Assistant")
	await chat()
	ok("it wants its oil", not H.st.has("light") and offered("E  Pick up the oil"))
	await press("E  Pick up the oil")
	ok("got the can", H.st.get("oil", "") == "got" and not H.bits.can.visible)
	# Up the stairs, on foot, more or less.
	var low := 0.0
	var fell := false
	for k in 30:
		var u := k / 29.0
		var a := lerpf(H.TURN_A + 0.05, H.TURN_B + 0.5, u)
		var y := minf(lerpf(0.0, H.LOFT, minf(u * (H.TURN_B + 0.45 - H.TURN_A) / (H.TURN_B - H.TURN_A), 1.0)), H.LOFT)
		p.velocity = Vector3.ZERO
		p.global_position = I.ORIGIN + Vector3(sin(a) * 3.2, y + 0.35, cos(a) * 3.2)
		for i in 14: await get_tree().physics_frame
		var h: float = p.global_position.y - I.ORIGIN.y
		if absf(h - y) > 0.25: fell = true
		low = h
	ok("the stairs hold", not fell and absf(low - H.LOFT) < 0.2, low)
	ok("offered the lamp", offered("E  Fill the lamp"))
	await press("E  Fill the lamp")
	await shut_up()
	ok("and there's a spare", has("light"))
	await press("E  Read the keeper")
	await shut_up()
	ok("read the log", H.poked.has("light:log"))
	await press("E  Out onto the gallery")
	for i in 20: await get_tree().physics_frame
	ok("out on the gallery", I.inside == "" and p.global_position.y > 8.0 and p.is_on_floor(), p.global_position)

func t_brine():
	await into("brine")
	ok("no rummaging till you're asked", not offered("E  Look in the teapot"))
	await press("E  Talk to Old Mrs Brine")
	await shut_up()
	ok("asked", H.st.get("key", "") in ["pot", "boots", "plant", "pillow"], H.st.get("key", ""))
	var n := 0
	for w in ["E  Look in the teapot", "E  Look in the boots", "E  Look in the plant", "E  Look under the pillow"]:
		if H.st.key == "found": break
		n += 1
		await press(w)
	ok("found it, by looking", H.st.key == "found", n)
	ok("clock's stopped", I.ticks.any(func(q): return int(q[1]) == 3))
	await press("E  Wind the clock")
	await shut_up()
	ok("wound", I.ticks.any(func(q): return int(q[1]) == 2) and has("brine"))
	I.leave()
	await into("brine")
	ok("still going when you come back", I.ticks.any(func(q): return int(q[1]) == 2) and not offered("E  Wind the clock"))
	p.attack_timer = 0.3
	I.told_off = 0.0
	I._process(0.016)
	ok("told off for waving a sword about", I.told_off > 5.0)

func t_mill():
	await into("mill")
	await press("E  Talk to Hobb")
	await chat(0)
	var g = I.parlour
	ok("watching the oven", g.game == "buns" and I.busy and not p.controls_enabled)
	ok("colours: raw, gold, black", g.bake(0.0).get_luminance() > 0.7 and g.bake(3.4).r > g.bake(3.4).b * 2.5 and g.bake(5.2).get_luminance() < 0.2)
	for k in 3:
		for i in 900:
			if g.heat > g.READY + 0.35 and g.out_t < 0.0: break
			await get_tree().process_frame
		await tap("interact")
		var b: int = g.batch
		for i in 900:
			if g.batch != b or g.game == "": break
			await get_tree().process_frame
	await get_tree().process_frame
	ok("three trays, all gold", int(main.galley.larder.get("bread", 0)) == 3, main.galley.larder)
	await shut_up()
	ok("Kevin", has("mill") and p.controls_enabled and not I.busy)
	await press("E  Talk to Hobb")
	await chat(0)
	for i in 1500:
		if g.game == "": break
		await get_tree().process_frame
	for i in 3000:
		if g.game == "": break
		await get_tree().process_frame
	ok("left in too long, they burn", g.burnt == 3 and int(main.galley.larder.bread) == 3, g.burnt)
	await shut_up()
	ok("bread's good for something", main.galley.MENU.any(func(d): return d.need.has("bread")))

func t_darts():
	var g = I.parlour
	var q := [g.worth(Vector2.ZERO)[0], g.worth(Vector2(0.05, 0))[0], g.worth(Vector2(0, 0.11))[0], g.worth(Vector2(0, 0.16))[0], g.worth(Vector2(0, 0.28))[0], g.worth(Vector2(0, 0.4))[0]]
	ok("bull, outer, plain, treble, double, wall", q[0] == 50 and q[1] == 25 and q[3] == q[2] * 3 and q[4] == q[2] * 2 and q[5] == 0, q)
	await into("pub")
	main.glass = 100
	await press("E  Talk to One-Eyed")
	await chat(1)
	ok("twenty down", g.game == "darts" and main.glass == 80)
	for i in 2400:
		if g.game == "": break
		if g.turn == "you" and g.flying == null and g.rest <= 0.0 and g.t > 0.6:
			g.aim = -g.wander(g.t)
			g.off = g.aim + g.wander(g.t)
			await tap("interact")
		await get_tree().process_frame
	ok("finished", g.game == "" and not I.busy and main.hud.visible and main.cam_rig.cam.current)
	for i in 3: await get_tree().process_frame
	await shut_up()
	H._darted(150, 40, 20)
	for i in 3: await get_tree().process_frame
	await shut_up()
	ok("tankard", has("pub") and int(H.st.darts) >= 1)
	var had: int = main.glass
	await press("E  Talk to Nan")
	await chat(1)
	for i in 3: await get_tree().process_frame
	ok("a round loosens tongues", main.glass == had - 20 and main.state == "dialog")
	await shut_up()
	await press("E  Talk to One-Eyed")
	await chat(1)
	await hold(0.5)
	var g2: int = main.glass
	await tap("roll")
	ok("money back if you walk away", g.game == "" and main.glass == g2 + 20)

func t_fitch():
	await into("fitch")
	ok("don't touch the heads yet", not offered("E  \"That one"))
	await press("E  Talk to Splint")
	await shut_up()
	ok("pick one", offered("E  \"That one"))
	await press("E  \"That one")
	await shut_up()
	ok("you, in oak", has("fitch") and H.st.has("bust"))

func t_zuzu():
	await into("zuzu")
	for k in 3:
		await press("E  Press it")
	ok("fzzz", I.busy)
	await hold(3.2)
	ok("bang", p.sooty > 0.0 and not I.busy)
	await shut_up()
	ok("nearly safe", has("zuzu"))
	await hold(0.3)
	var cols: Array = p.rig.mat.get_shader_parameter("pal")
	ok("sooty", cols[0].get_luminance() < 0.3, cols[0])
	p.sooty = 0.02
	await hold(0.2)
	ok("and it wears off", (p.rig.mat.get_shader_parameter("pal") as Array)[0].get_luminance() > 0.5)

func t_granny():
	await into("granny")
	ok("out, in the day", not offered("E  Talk to Granny") and offered("E  Read the note"))
	I.leave()
	await dark()
	await into("granny")
	ok("in, after dark", offered("E  Talk to Granny"))
	await press("E  Talk to Granny")
	await chat(0)
	await chat()
	ok("said yes too soon", not has("granny"))
	await press("E  Talk to Granny")
	for c in [2, 1, 0]:
		await chat(c)
		for i in 2: await get_tree().process_frame
	await shut_up()
	ok("no, no, yes", has("granny"))

func t_twins():
	await into("twins")
	ok("not looking yet", not offered("E  Look in the wardrobe"))
	await press("E  Talk to Wee Hamish")
	await chat(0)
	ok("hiding", int(H.bits.seek) == 1 and not H.bits.kid.f.visible and H.bits.where != "")
	var where := {}
	for k in 3:
		where[H.bits.where] = true
		for h in H.HIDES:
			if h[0] != H.bits.where:
				H._seek(h[0])
				break
		ok("not there", int(H.bits.seek) == k + 1)
		H._seek(H.bits.where)
		await get_tree().process_frame
	ok("never the same place twice running", where.size() >= 2, where.keys())
	await shut_up()
	ok("a portrait", has("twins") and H.bits.kid.f.visible)

func t_goats():
	await into("goats")
	ok("goat on the table", H.bits.has("goat"))
	for k in 8:
		if not H.bits.has("goat"): break
		await put(Vector3(H.bits.goat.n.position.x, 0, H.bits.goat.n.position.z) * Vector3(0.92, 0, 0.92) + Vector3(0.2, 0, 0.6))
		var q: Vector3 = H.bits.goat.n.position
		p.global_position = I.ORIGIN + Vector3(q.x + 0.5, 0.1, q.z + 0.9)
		await hold(0.9)
	ok("gone, by the door", not H.bits.has("goat"))
	await shut_up()
	ok("most of a cushion", has("goats"))
	I.leave()
	await into("goats")
	ok("and it stays gone", not H.bits.has("goat"))

func t_cellar():
	main.loft_beaten = true
	await into("cellar")
	ok("he's out, in the day", not offered("E  Talk to Mr Loft"))
	I.leave()
	await dark()
	await into("cellar")
	await press("E  Talk to Mr Loft")
	await shut_up()
	await put(Vector3(0.2, 0, 0.6))
	for k in 6:
		if has("cellar") or main.state == "dialog": break
		await tap("jump")
		for i in 90:
			await get_tree().physics_frame
			if i > 12 and p.is_on_floor(): break
		await hold(0.15)
	ok("three jumps", int(H.bits.jumps) == 3, H.bits.jumps)
	await shut_up()
	ok("nought", has("cellar"))

func t_hall():
	await into("hall")
	await press("E  Talk to Ulf")
	await chat()
	await shut_up()
	ok("heard the saga", H.poked.has("hall:saga"))
	var g = I.parlour
	for k in 9:
		if int(H.st.get("inga", 0)) >= 3: break
		await press("E  Talk to Big Inga")
		await chat(0)
		ok("arms on the table", g.game == "wrestle")
		# Six a second, which is about what a thumb's good for.
		var beat := 0.0
		for i in 3000:
			if g.game == "": break
			beat -= get_process_delta_time()
			if beat <= 0.0:
				beat = 0.16
				await tap("interact")
			await get_tree().process_frame
		for i in 3: await get_tree().process_frame
		await shut_up()
	H.st["inga_lost"] = 2
	ok("beat her three times", int(H.st.get("inga", 0)) == 3, H.st.get("inga", 0))
	ok("the horn", has("hall") and not p.sat_down)
	await press("E  Talk to Big Inga")
	await chat(0)
	ok("she eases off if you keep losing", g.pull < g.PULL[g.level] * 0.8, g.pull)
	for i in 2400:
		if g.game == "": break
		await get_tree().process_frame
	ok("do nothing and you lose", int(H.st.inga) == 3 and g.game == "")
	await shut_up()
	await press("E  Talk to Big Inga")
	await chat(0)
	await hold(0.6)
	await tap("roll")
	for i in 20: await get_tree().physics_frame
	ok("or give up, and you're on your feet", g.game == "" and not p.sat_down and p.controls_enabled and room_for(p.global_position), p.global_position - I.ORIGIN)

func t_morel():
	await into("morel")
	await press("E  Talk to Auntie")
	await chat(0)
	ok("a tune of three", H.bits.song.size() == 3)
	for n in 3:
		for i in 1200:
			if H.bits.queue.is_empty() and float(H.bits.wait) < 0.63: break
			await get_tree().process_frame
		if n == 0:
			var wrong := (int(H.bits.song[0]) + 1) % 5
			H._tap(wrong)
			ok("wrong one: start again", int(H.bits.heard) == 0 and H.bits.queue.size() == 3)
			for i in 1200:
				if H.bits.queue.is_empty(): break
				await get_tree().process_frame
		for k in H.bits.song.duplicate():
			H._tap(int(k))
			await get_tree().process_frame
	await shut_up()
	ok("sang it all back", has("morel") and int(H.st.song) == 5)

func t_shack():
	await into("shack")
	await press("E  Talk to Bodge")
	await chat(2)
	for i in 3: await get_tree().process_frame
	await shut_up()
	ok("she's got a name", H.boat_name == H.NAMES[2] and H.plate.size() == 2 and has("shack"), H.boat_name)
	await press("E  Talk to Bodge")
	await chat(H.NAMES.size())
	ok("and you can take it off", H.boat_name == "")
	for n in H.NAMES:
		H.boat_name = n
		H.paint_name()
		for l in H.plate: if l.font.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * l.pixel_size > H.NAME_ROOM + 0.01: ok("fits on the stern", false, n)

func t_own():
	main.homestead.owned = true
	main.homestead.built = ["cottage"]
	main.homestead._dress()
	H.gifts = []
	await into("own")
	var bare: int = I.asks.size()
	main.glass = 200
	await press("E  Do the place up")
	await chat(0)
	for i in 3: await get_tree().process_frame
	ok("painted, and still indoors", int(H.st.walls) == 1 and main.glass == 200 - H.PAINTS and I.inside == "own" and is_instance_valid(I.room))
	await chat(3)
	for i in 3: await get_tree().process_frame
	await press("E  Bed")
	await chat(0)
	ok("slept", absf(main.tod - 0.27) < 0.02 and main.homestead.rested > 400.0, main.homestead.rested)
	await press("E  Sit by the fire")
	ok("sat", p.sat_down and main.haste > 5.0)
	await hold(0.6)
	await tap("move_forward")
	await get_tree().process_frame
	ok("up again", not p.sat_down and main.haste == 1.0 and p.controls_enabled and not I.busy)
	I.leave()
	H.gifts = H.GIFTS.keys()
	H.boat_name = "Mostly Dry"
	await into("own")
	ok("everything's on show", H.GIFTS.keys().all(func(id): return I.asks.any(func(a): return str(a.prompt) == "E  Look at: " + H.GIFTS[id].name)), I.asks.size() - bare)
	ok("a party", H.bits.has("party") and I.folk.size() >= 8 and I.rowdy())
	for i in 400:
		if main.state == "dialog": break
		await get_tree().process_frame
	await shut_up()
	ok("hat on", H.partied and main.hat == "Party Hat" and main.hats_owned.has("Party Hat") and p.hat_node != null)
	I.leave()
	await into("own")
	ok("and then it's just home", not H.bits.has("party") and I.folk.is_empty())
	await press("E  Bed")
	await chat(1)
	ok("a home's worth twice the sleep", main.homestead.rested > 900.0, main.homestead.rested)
	ok("log says so", main.progress_rows().any(func(q): return q[1] == "Housewarming presents" and q[2] == "17 / 17"))

func t_winnie():
	H.gifts.erase("winnie")
	await into("winnie")
	await press("E  Talk to Winnie")
	await chat(0)
	ok("it starts to rain", H.bits.has("rain"))
	var n := 0
	while H.bits.has("rain") and n < 3600:
		n += 1
		for d in H.bits.leaks:
			if d.on and d.t > 0.6:
				await put(d.n.position + Vector3(0.4, 0, 0.3))
				await press("E  Put a pan")
		await get_tree().process_frame
	await get_tree().process_frame
	await shut_up()
	ok("nine drips, and she gives you the pans", H.gifts.has("winnie"), n)
	ok("nobody left waiting for a drip", not offered("E  Put a pan"))
	I.leave()

func t_ragna():
	H.gifts.erase("ragna")
	await into("ragna")
	p.health = 3
	var n := 0
	while not H.gifts.has("ragna") and n < 60 * 60:
		n += 1
		if main.state == "dialog":
			await chat()
			continue
		if float(H.bits.heat) < 0.60:
			await press("E  Ladle some on")
		await get_tree().process_frame
	ok("done to a turn", H.gifts.has("ragna") and p.health == p.max_health, H.bits.get("soak"))
	H.gifts.erase("ragna")
	H.bits.over = false
	H.bits.soak = 10.0
	for i in 5: await press("E  Ladle some on")
	for i in 3: await get_tree().process_frame
	ok("too much is too much", float(H.bits.soak) < 5.0 and float(H.bits.heat) < 0.8, H.bits.soak)
	H.gifts.append("ragna")
	I.leave()

func t_flo():
	H.gifts.erase("flo")
	await into("flo")
	ok("no poking about before you're asked", not offered("E  Look under the cushion"))
	await press("E  Talk to Auntie Flo")
	await chat(0)
	for words in ["E  Look under the cushion", "E  Look in the dresser", "E  Look in the teapot", "E  Look behind the clock"]:
		ok(words.substr(3), await press(words))
	await press("E  Talk to Auntie Flo")
	ok("she's keeping count", "4" in await chat())
	await press("E  Look in the bread")
	await get_tree().process_frame
	await shut_up()
	ok("an island in the shape of a cat", H.gifts.has("flo") and not H.bits.jig.cat.visible)
	I.leave()

func t_joan():
	H.gifts.erase("joan")
	await into("joan")
	var right: int = range(5).filter(func(i): return H.bits.ropes[i].does == "hamper")[0]
	var bell: int = range(5).filter(func(i): return H.bits.ropes[i].does == "bell")[0]
	var pail: int = range(5).filter(func(i): return H.bits.ropes[i].does == "bucket")[0]
	ok("what she says is true, and only of one of them", absi(right - bell) == 1 and absi(right - pail) > 1, [right, bell, pail])
	for i in 5:
		if i != right:
			ok("pulled %s" % H.bits.ropes[i].does, await press("E  Pull the %s one" % H.crofts.NAMES[i]))
			for k in 40: await get_tree().process_frame
	ok("no dinner yet", not H.gifts.has("joan"))
	await press("E  Pull the %s one" % H.crofts.NAMES[right])
	for k in 3: await get_tree().process_frame
	await shut_up()
	ok("dinner, and a rope", H.gifts.has("joan"))
	I.leave()

func t_sound():
	var s = main.sounds
	for n in ["door_open", "door_shut", "tick0", "tick1", "clockbell", "dart", "whip", "tray", "jar", "bed_fire", "bed_roof", "bed_mill", "bed_pub"]:
		ok("there's a " + n, s.has(n))
	await into("pub")
	await hold(0.5)
	ok("a pub sounds like one", s.want.bed_pub > 0.5 and s.want.bed_fire > 0.3 and s.want.bed_cave == 0.0 and s.echo_at < 0)
	ok("wooden floor", s.ground_under() == "wood")
	await hold(1.5)
	ok("its own tune", main.tunes.pub.playing and main.tunes.pub.volume_db > main.tunes.hearth.volume_db and not main.music_cave.playing)
	I.leave()
	await into("granny")
	main.rain = 1.0
	await hold(0.5)
	ok("rain on the roof", s.want.bed_roof > 0.5 and s.want.bed_rain == 0.0 and s.ground_under() == "stone")
	main.rain = 0.0
	var pal: Dictionary = main.pal_now
	ok("the sky's still going, outside", pal.energy > 0.0 or main.night > 0.5)
	ok("no monsters in the kitchen", main.might.danger_here() == 0 and main.hud.boss_name == "")

func t_keep():
	H.gifts = ["brine", "pub"]
	H.st["walls"] = 3
	H.boat_name = "Wobbles"
	H.been = ["brine"]
	var d: Dictionary = JSON.parse_string(JSON.stringify(I.pack()))
	H.unpack({})
	ok("an old save's fine", H.gifts.is_empty() and H.boat_name == "" and H.style("walls")[0] == "Logs" and H.plate.is_empty())
	I.unpack(d)
	ok("and it all comes back", H.gifts == ["brine", "pub"] and H.style("walls")[0] == H.COATS.walls[3][0] and H.boat_name == "Wobbles" and H.plate.size() == 1 and H.been == ["brine"])
	H.unpack({"gifts": ["brine", "nonsense"], "st": 4})
	ok("nonsense is ignored", H.gifts == ["brine"] and H.st.is_empty())
	main.save_game()
	var f = JSON.parse_string(FileAccess.get_file_as_string("user://seaward_trials_save.json"))
	ok("it's in the file", f.has("indoors") and f.indoors.gifts == ["brine"])
	# Carried off while you're in somebody's house.
	await into("brine")
	main._respawn()
	for i in 4: await get_tree().process_frame
	ok("knocked out indoors, wake up outdoors", I.inside == "" and not main.in_cave and not is_instance_valid(I.room))
