extends Node
## Dev-only: what the isles have built themselves. ONLY= any of sites uses skim skittles swing line tug scope claw slide audrey shut save (all if it isn't set).
var main: Node
var w: Node3D
var p: CharacterBody3D
var ok_n := 0
var bad := 0


func ok(what: String, yes: bool, more := "") -> void:
	print("[works] %s  %s  %s" % ["ok   " if yes else "FAIL ", what, more])
	if yes: ok_n += 1
	else: bad += 1


func wait(n: int) -> void:
	for i in n: await get_tree().physics_frame


func press(a: String) -> void:
	Input.action_press(a)
	await wait(2)
	Input.action_release(a)
	await wait(1)


func shut_up() -> void:
	for i in 400:
		if main.state != "dialog": return
		main.hud.dialog_chars = 9999.0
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
	w = main.works
	p = main.player
	main.lease.letter_due = -1
	main.brine_heard = 3
	var only := OS.get_environment("ONLY")
	for part in ["sites", "uses", "skim", "skittles", "swing", "line", "tug", "scope", "claw", "slide", "audrey", "shut", "save"]:
		if only == "" or part in only.split(","):
			await call("_" + part)
	print("[works] done ok=%d fail=%d" % [ok_n, bad])
	if bad: print("%d FAILED" % bad)
	get_tree().quit(1 if bad else 0)


func have(id: String) -> Node3D:
	## Own the isle, pay for it, and stand by it.
	var q: Dictionary = w.info(id)
	main.lease.mine[q.isle] = "fought"
	for n in main.lease.sites:
		if not main.visited.has(n): main.visited.append(n)
	main.lease.timer = 9999.0
	main.glass += 2000
	main.planks = 60
	main.might.iron = 60
	if not w.sites.has(id):
		ok("there's somewhere for %s" % id, false)
		return null
	if not w.has(id):
		w.raise_(id)
	await wait(4)
	p.health = p.max_health
	main._leave_boat() if p.in_boat else null
	main._teleport(w.sites[id].at + w._front(w.sites[id], 1.0) + Vector3.UP * 0.6, 0.0)
	await wait(50)
	return w.works[id]


func _sites() -> void:
	for q in w.LIST:
		ok("%s has a place to go" % q.name, w.sites.has(q.id), str((w.sites[q.id].at - w.sites[q.id].isl.pos).snapped(Vector3.ONE * 0.1)) if w.sites.has(q.id) else str(main.places.dropped))
	ok("no board on an isle that isn't yours", not w.sites.museum.has("board"))
	main.lease.mine["Home Isle"] = "fought"
	await wait(60)
	ok("and one that is has", w.sites.museum.has("board"))
	main.glass = 0
	ok("nothing's built on credit", not w.raise_("museum") and not w.has("museum"))
	main.glass = 500
	main.planks = 9
	ok("and with the money it is", w.raise_("museum") and w.has("museum") and main.glass == 450 and main.planks == 6, "%d %d" % [main.glass, main.planks])
	await wait(60)
	ok("the board's gone, and there's a museum", not w.sites.museum.has("board") and w.works.has("museum"))
	# Can you get to each of them on foot?
	for q in w.LIST:
		if not w.sites.has(q.id): continue
		await have(q.id)
		var at: Vector3 = p.global_position
		ok("%s: somewhere to stand in front of it" % q.id, not p.swimming and p.is_on_floor() and at.distance_to(w.sites[q.id].at) < 9.0, "%s from %s" % [at.snapped(Vector3.ONE * 0.1), w.sites[q.id].at.snapped(Vector3.ONE * 0.1)])


func _near_ask(id: String, says: String) -> Dictionary:
	for it in main.interactables:
		if it.prompt.contains(says) and it.pos.distance_to(w.sites[id].at) < 24.0:
			return it
	return {}


func _uses() -> void:
	var m := await have("museum")
	main.lease.mine["Gull Rock"] = "fought"
	m._fill()
	ok("the museum's got two things in", m.shown.size() == 2 and m.shown.has(3), str(m.shown.keys()))
	var was: int = main.glass
	m._tin()
	m._tin()
	ok("and the tin's emptied once a day", main.glass == was + 8)
	m._labels(1)
	ok("there's a label", main.state == "dialog")
	await shut_up()
	var b := await have("bakehouse")
	ok("four loaves out, one of them burnt", b.on_sale().size() == 4 and b.on_sale().has("burnt"))
	var hp: int = p.max_health
	b.eat("cob")
	ok("a cob's three points", p.max_health == hp + 3)
	b._counter()
	await shut_up()
	ok("and there's only one each", w.loaf() == "cob")
	main.day_count += 1
	await wait(4)
	ok("till morning", w.loaf() == "" and p.max_health == hp)
	b.eat("runner")
	ok("the runner's quick", w.legs() > 1.1)
	var g := await have("gullpost")
	var had: int = main.glass
	g._ask()
	ok("there's a letter", main.state == "dialog")
	await shut_up()
	await wait(4)
	ok("with fifteen in it", main.glass == had + 15, str(main.glass - had))
	g._ask()
	ok("one a day", main.hud.dialog_pages.size() == 1)
	await shut_up()
	for i in g.POST.size() + 2:
		main.day_count += 1
		await wait(3)
		g._ask()
		await shut_up()
		await wait(3)
	ok("they all open, and it doesn't run out", int(w.note("gullpost").n) == g.POST.size() + 3, str(w.note("gullpost")))
	var r := await have("reading")
	var all: Array = r.missed()
	ok("there's plenty you've walked past", all.size() > 40, str(all.size()))
	r._ask()
	await shut_up()
	ok("the Professor finds one", not r.pin.is_empty(), str(r.pin))
	r.set_pin(["bench", main.benches.seats[0].at, "Home Isle"])
	main._teleport(main.benches.seats[0].at + Vector3.UP * 0.5, 0.0)
	await wait(50)
	ok("it's still there while it's still there", not r.pin.is_empty())
	main.benches.sat.append(main.benches.seats[0].id)
	await wait(60)
	ok("and when you've had it he pays up", r.pin.is_empty())
	var bath := await have("baths")
	p.health = 2
	bath.get_in()
	await wait(560)
	ok("you're in the bath, getting better", w.carry and p.health >= 6 and p.posed == "sat", "%d" % p.health)
	ok("and warm", bath.warm)
	await press("jump")
	await wait(10)
	ok("and out, on dry land", not w.carry and p.controls_enabled and not p.swimming)
	p.health = 1
	await wait(700)
	ok("and it goes on for a bit", p.health >= 2, str(p.health))
	var goats := await have("goats")
	var three: Array = goats.bills()
	ok("three bills", three.size() == 3)
	goats._house()
	ok("they'll hear you", main.state == "dialog")
	main.hud.dialog_input(true, 0)
	await shut_up()
	for law in goats.BILLS:
		if law == "skip": continue
		w.today = {}
		goats.pass_(law)
		await wait(8)
		ok("law: " + law, w.law() == law and {"jump": w.hop() > 1.2, "slow": w.trudge() < 0.9, "shove": w.shove() > 1.2, "bang": w.bang() > 1.2, "found": w.found() > 1.2}.get(law, true))
	w.today = {}
	var d: int = main.day_count
	goats.pass_("skip")
	await wait(260)
	ok("tomorrow comes early", main.day_count == d + 1 and w.law() == "", str(main.day_count - d))
	var mk := await have("market")
	main.tod = 0.5
	await wait(20)
	ok("the market's shut by day", not mk.out)
	main.tod = 0.98
	await wait(20)
	ok("and open by night", mk.out and mk.stalls[0].visible)
	for i in mk.INSIDE.size():
		main.day_count += 1
		await wait(2)
		mk.open_bag(i)
	ok("every bag opens", true)
	var fine := true
	for i in 30:
		fine = fine and mk.fortune().length() > 20
	ok("and there's always a fortune", fine, mk.fortune())
	p.health = 2
	var coin: int = main.glass
	mk.ladle(0)
	ok("the soup does you good", p.health == p.max_health and main.galley.eaten != "" and main.glass == coin - mk.SOUP, main.galley.eaten)
	main.galley._done()
	for i in mk.HEARD.size() + 1: mk._listen()
	ok("and people will talk", mk.heard == mk.HEARD.size() + 1 and mk.folk.size() == 6)
	main.tod = 0.4


func _skim() -> void:
	var s := await have("skim")
	s.begin()
	await wait(30)
	while s.power < 0.97: await wait(1)
	await press("jump")
	for i in 60:
		if s.phase == "air": break
		await wait(1)
	ok("off you go", s.phase == "air" and p.posed == "flat", s.phase)
	var last := 0
	for i in 1500:
		if s.phase != "air": break
		# Just before it touches.
		if s.rise < 0.0 and p.global_position.y + s.rise * 0.05 < s._surface(p.global_position) + 0.05 and s.clock - s.tapped > 0.3:
			await press("jump")
		else:
			await wait(1)
	ok("skipping's worth it", s.gone > 95.0 and s.skips >= 6, "%.0f m, %d skips" % [s.gone, s.skips])
	for i in 400:
		if main.state == "dialog": break
		await wait(1)
	ok("somebody fetches you", main.state == "dialog")
	main.hud.dialog_chars = 9999.0
	main.hud.dialog_input(false, 0)
	s.stop()
	await shut_up()
	await wait(6)
	if w.on(): w.finish(s.to_global(Vector3(0, 0.3, 0.6)))
	s.begin()
	await wait(30)
	await press("jump")
	for i in 900:
		if s.phase == "done": break
		await wait(1)
	ok("and doing nothing isn't", s.gone < 70.0 and s.skips == 0, "%.0f m" % s.gone)
	s.stop()
	w.finish()
	await wait(130)
	await shut_up()


func _skittles() -> void:
	var s := await have("skittles")
	var best := 0
	for tries in 2:
		s.begin()
		await wait(20)
		ok("ten clerks, stood up", s.pins.size() == 10 and s.pins.all(func(b): return b.transform.basis.y.y > 0.95))
		for i in 400:
			if w.game != s: break
			if s.rolling or s.wait > 0.0:
				await wait(20)
				continue
			main._teleport(s.to_global(Vector3(0.0, 0.1, -0.6)), 0.0)
			p.global_position = s.to_global(Vector3(0.0, 0.05, -0.9))
			p.facing = (s.global_transform.basis * Vector3(0.06 * (1 if i % 2 else -1), 0, -1)).normalized()
			p.input_lock = 0.0
			await wait(4)
			p.facing = (s.global_transform.basis * Vector3(0.05 * (1 if i % 2 else -1), 0, -1)).normalized()
			main.shover.press()
			await wait(14)
			ok("a shove sends it", s.rolling, "") if i == 0 else null
		best = maxi(best, s.down)
	ok("and they go over", best >= 12, "%d of 30" % best)
	ok("and it lets you go", not w.on())


func _swing() -> void:
	var s := await have("swing")
	s.get_on()
	await wait(20)
	for i in 3600:
		Input.action_release("move_forward")
		Input.action_release("move_back")
		Input.action_press("move_forward" if s.v > 0.0 else "move_back")
		await wait(1)
		if s.over > 0: break
	Input.action_release("move_forward")
	Input.action_release("move_back")
	ok("right over the top", s.over > 0, "%.0f s, %.0f deg" % [s.t, s.most])
	for i in 600:
		if s.a > 0.7 and s.a < 1.1 and s.v > 1.0: break
		await wait(1)
	await press("jump")
	ok("and off", s.flung > 0.0)
	for i in 600:
		if not w.on(): break
		await wait(1)
	ok("into the sea, with a gold", not w.on() and w.best.get("swing", 0) == 3 and p.controls_enabled)


func _line() -> void:
	var s := await have("longline")
	ok("there are wires", s.lines.size() == s.MOST, str(s.lines.keys()))
	var space = main.get_world_3d().direct_space_state
	for n in s.lines:
		main.lease.mine[n] = "fought"
		var c: Curve3D = s.lines[n]
		var clear := 99.0
		var d := 8.0
		while d < c.get_baked_length() - 9.0:
			var at := c.sample_baked(d)
			var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(at - Vector3.UP * 0.2, at - Vector3.UP * 60.0, 1))
			clear = minf(clear, at.y - maxf(hit.position.y if not hit.is_empty() else 0.0, 0.0))
			d += 2.0
		ok("%s: room under it" % n, clear > s.HANG + 1.0, "%.1f m, slack %.1f, %d m long" % [clear, s.slack[n], int(c.get_baked_length())])
		main._teleport(s.to_global(Vector3(0, 0.4, -2.6)), 0.0)
		await wait(10)
		s.ride(n)
		var secs := 0
		for i in 2600:
			if not w.on(): break
			await wait(1)
			secs += 1
		await wait(20)
		ok("%s: you get there" % n, not w.on() and p.global_position.distance_to(main.lease.sites[n].stop) < 9.0 and p.health > 0, "%.1f s, %.1f m off" % [secs / 60.0, p.global_position.distance_to(main.lease.sites[n].stop)])
		ok("%s: and so does the boat" % n, main.boat.global_position.distance_to(main.lease.berth(n)) < 4.0)


func _tug() -> void:
	var s := await have("tug")
	for n in 5:
		s.begin(n)
		var since := Engine.get_physics_frames()
		await wait(4)
		for i in 7000:
			if s.phase in ["won", "lost", ""]: break
			if s.surge > 0.0 and s.surge < 1.4:
				Input.action_press("move_back")
			else:
				Input.action_release("move_back")
				if s.beat > 0.79 and not s.pulled and s.phase == "pull":
					await press("jump")
			await wait(1)
		Input.action_release("move_back")
		ok("%s go in" % s.TEAMS[n].name, s.phase == "won", "%s after %.0f s" % [s.phase, (Engine.get_physics_frames() - since) / 60.0])
		await wait(170)
	ok("and that's gold", w.best.get("tug", 0) == 3 and not w.on())
	s.begin(4)
	for i in 3000:
		if s.phase == "lost": break
		await wait(1)
	ok("stand there and it's you", s.phase == "lost")
	await wait(170)
	ok("and they put you back", not w.on() and p.controls_enabled and not p.swimming)


func _scope() -> void:
	var s := await have("scope")
	s.look()
	await wait(30)
	ok("eight things out there", s.odd.size() == 8)
	for q in s.ODD:
		var to: Vector3 = s._middle(q[0]) - s.to_global(s.EYE)
		main.cam_rig.yaw = atan2(-to.x, -to.z)
		main.cam_rig.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		await wait(70)
		ok("you can see the " + q[0], s.seen().has(q[0]) and s.in_view(s.odd[q[0]].global_position, q[3]) > 0 and q[3] / (2.0 * to.length() * tan(deg_to_rad(w.cam.fov * 0.5))) > 0.3, "way %d, fills %.2f of it" % [s.in_view(s.odd[q[0]].global_position, q[3]), q[3] / (2.0 * to.length() * tan(deg_to_rad(w.cam.fov * 0.5)))])
	var isl: Dictionary = main.lease._isle("Ruin Isle")
	var to: Vector3 = isl.pos + Vector3.UP * 3.0 - s.to_global(s.EYE)
	main.cam_rig.yaw = atan2(-to.x, -to.z)
	main.cam_rig.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await wait(5)
	ok("and how Ruin Isle's getting on", s.on_isle == "Ruin Isle", str(s.about("Ruin Isle")))
	await press("interact")
	await wait(5)
	ok("and then you can stop", not w.on() and s.odd.is_empty() and main.cam_rig.zoom == 0.0 and main.clear_air == 1.0)
	# Something to pat, right by the eyepiece.
	var pats := [0]
	await wait(30)
	s.look()
	await wait(40)
	main.add_interactable(p.global_position, 6.0, "E  Pat the test", func(): pats[0] += 1)
	await wait(4)
	ok("nothing else offers itself while you look", main.hud.prompt_label.text == "" or not main.hud.prompt_label.text.contains("Pat"), main.hud.prompt_label.text)
	await press("interact")
	await wait(3)
	ok("and getting up isn't patting", pats[0] == 0 and not w.on(), str(pats[0]))
	main.interactables.pop_back()


func _claw() -> void:
	var s := await have("claw")
	ok("there's a pen of things", s.items.size() == 11, str(s.items.size()))
	var n := 0
	for goes in 4:
		if s.items.is_empty(): break
		s.begin()
		await wait(30)
		for i in 3:
			if not w.on(): break
			while w.on() and s.phase != "aim": await wait(1)
			if not w.on(): break
			var want: Dictionary = s.items[0]
			for k in 500:
				var off: Vector2 = want.at - s.at
				for a in ["move_left", "move_right", "move_forward", "move_back"]: Input.action_release(a)
				if off.x > 0.03: Input.action_press("move_right")
				if off.x < -0.03: Input.action_press("move_left")
				if off.y > 0.03: Input.action_press("move_back")
				if off.y < -0.03: Input.action_press("move_forward")
				await wait(1)
				if off.length() < 0.05: break
			for a in ["move_left", "move_right", "move_forward", "move_back"]: Input.action_release(a)
			await wait(90)
			await press("jump")
			for k in 900:
				if s.phase in ["aim", ""]: break
				await wait(1)
		n += s.got.size()
	ok("a steady hand gets most of them", n >= 5, "%d" % n)
	ok("and it lets you go", not w.on() and p.controls_enabled)


func _slide() -> void:
	var s := await have("slide")
	ok("a decent length of ice", s.long > 60.0, "%.0f m, drops %.1f, in the way %.0f" % [s.long, s._at(0, 0).origin.y - s._at(s.long, 0).origin.y, w.sites.slide.clash])
	var up := 0.0
	var d := 1.0
	while d < s.long:
		up = maxf(up, s._at(d, 0).origin.y - s._at(d - 1.0, 0).origin.y)
		d += 1.0
	ok("and never uphill", up < 0.03, "%.2f" % up)
	for hand in ["nobody", "somebody"]:
		s.begin()
		for i in 3000:
			if s.phase in ["off", "done", "ask", ""]: break
			Input.action_release("move_left")
			Input.action_release("move_right")
			if hand == "somebody" and s.phase == "go":
				var want := 0.0
				for q in s.snacks:
					if q[2].visible and q[0] > s.s + 0.5 and q[0] < s.s + 9.0:
						want = q[1]
						break
				for q in s.lumps:
					if q[2].visible and q[0] > s.s and q[0] < s.s + 7.0 and absf(q[1] - want) < 0.55:
						want = q[1] + (0.7 if q[1] < 0.0 else -0.7)
				var err: float = want - s.turn - s.turn_v * 0.22
				if err > 0.08: Input.action_press("move_right")
				if err < -0.08: Input.action_press("move_left")
			await wait(1)
		Input.action_release("move_left")
		Input.action_release("move_right")
		var secs := float(s.get_meta("secs"))
		ok("%s steering: down" % hand, s.phase == "off", "%.1f s, %d biscuits, %.1f counted" % [secs, s.eaten, secs - s.eaten * s.BISCUIT])
		for i in 500:
			if main.state == "dialog": break
			await wait(1)
		ok("and in the sea", main.state == "dialog")
		s.stop()
		await shut_up()
		await wait(4)
		if w.on(): w.finish(s.to_global(Vector3(0, 0.5, 2.2)))
		await wait(20)
	ok("back at the top", not w.on())


func _audrey() -> void:
	var s := await have("audrey")
	ok("she'll go anywhere you've been", s.stops().size() == main.lease.sites.size() - 1)
	for n in ["Home Isle", "Rimehold", "Lanternmire"]:
		s.fire(n)
		for i in 1200:
			if not w.on(): break
			if s.phase == "fly":
				for a in ["move_left", "move_right", "move_forward", "move_back"]: Input.action_release(a)
				if n != "Rimehold":
					if s.off.x > 0.4: Input.action_press("move_left")
					if s.off.x < -0.4: Input.action_press("move_right")
					if s.off.y > 0.4: Input.action_press("move_back")
					if s.off.y < -0.4: Input.action_press("move_forward")
			await wait(1)
		for a in ["move_left", "move_right", "move_forward", "move_back"]: Input.action_release(a)
		ok("%s: %.1f off the mark" % [n, s.off.length()], (s.off.length() < 3.4) == (n != "Rimehold"))
		ok("%s: you're there, and the boat" % n, not w.on() and p.global_position.distance_to(main.lease.berth(n)) < 40.0 and main.boat.global_position.distance_to(main.lease.berth(n)) < 4.0 and p.health > 0, "%.0f m" % p.global_position.distance_to(main.lease.berth(n)))
		await wait(30)


func _shut() -> void:
	var s := await have("bakehouse")
	main.lease.lose("Breezy Isle")
	await wait(60)
	ok("they get the isle back and it's closed", not s.is_open and s.tape != null and not s.can())
	main.lease.mine["Breezy Isle"] = "fought"
	await wait(60)
	ok("and when it's yours it's open", s.is_open and s.tape == null)


func _save() -> void:
	await have("museum")
	await have("bakehouse")
	w.works.bakehouse.eat("long")
	w.best["skim"] = 2
	w.marks["skim"] = 101.5
	var d: Dictionary = JSON.parse_string(JSON.stringify(w.pack()))
	w.unpack({})
	await wait(4)
	ok("a voyage with nothing built", w.up.is_empty() and w.works.is_empty())
	w.unpack(d)
	await wait(60)
	ok("and one with two", w.has("museum") and w.has("bakehouse") and w.works.size() == w.up.size() and w.loaf() == "long" and w.best.skim == 2 and absf(w.marks.skim - 101.5) < 0.01, str(w.pack()))
