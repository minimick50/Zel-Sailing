extends Node
## Dev-only: who lives here, what it sounds like, who's new and nasty, the cutscenes and the benches.
## Parts: homes (everybody has somewhere to stand), manners (shy, still, pat, names, eggs, queue, coming back), sound,
## daw, wasps, late, snow, drum, scenes, skip (turned off, old saves), bench, keep (saving).
var main
var p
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
	fit()
	var only := OS.get_cmdline_user_args()
	for part in ["homes", "manners", "sound", "daw", "wasps", "late", "snow", "drum", "scenes", "skip", "bye", "bench", "keep"]:
		if only.is_empty() or part in only:
			fit()
			await call("t_" + part)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func fit():
	p.max_health = 60
	p.health = 60
	p.invuln = 0.0
	main.tod = 0.36

func isle(n: String) -> Dictionary:
	for i in main.islands:
		if i.name == n: return i
	return {}

func go(n: String, off := Vector3(0, 6, 0)):
	p.velocity = Vector3.ZERO
	p.global_position = isle(n).pos + off
	await get_tree().physics_frame

func of(kind: String) -> Node3D:
	for a in main.fauna.here:
		if a.kind == kind: return a
	return null

func foe(kind: String, near: Vector3) -> Node3D:
	var best: Node3D = null
	var far := 200.0
	for e in main.get_children():
		if main.might._kind(e) == kind and e.global_position.distance_to(near) < far:
			far = e.global_position.distance_to(near)
			best = e
	return best

func t_homes():
	var f = main.fauna
	ok("names for everybody", f.total == f.names.size() and f.total > 100, f.total)
	var seen := {}
	for n in f.WHO:
		await go(n, Vector3(0, 12, 0))
		f.look_t = 0.0
		for i in 60:
			await get_tree().physics_frame
			await get_tree().process_frame
			if f.of == n: break
		var want := 0
		for q in f.WHO[n]: want += q[1]
		ok("%s: all in" % n, f.of == n and f.here.size() == want, "%s %d of %d %s" % [f.of, f.here.size(), want, f.here.map(func(a): return a.kind)])
		var wrong: Array = []
		for a in f.here:
			if a.k.get("where", "") != "water" and (f._stand(a.isl, a.k, Vector2(a.home.x, a.home.z)) == Vector3.INF): wrong.append([a.kind, a.home - isle(n).pos])
			seen[a.id] = true
		ok("  and somewhere to stand", wrong.is_empty(), wrong)
	ok("everybody turns up somewhere", seen.size() == f.total, "%d of %d" % [seen.size(), f.total])

func t_manners():
	var f = main.fauna
	await go("Ruin Isle", Vector3(0, 12, 0))
	await hold(0.8)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(p.global_position) < 60.0: e.queue_free()
	var d := of("deer")
	d.global_position = d.home
	p.global_position = d.home + Vector3(5.0, 1.0, 0)
	p.velocity = Vector3(-5, 0, 0)
	f.still = 0.0
	for i in 6:
		p.velocity = Vector3(-5, 0, 0)
		await get_tree().process_frame
	ok("deer don't care for company", d.state == "flee", d.state)
	# It doubles back when it feels like it, so go by the furthest it got.
	var far := 0.0
	for i in 120:
		await get_tree().physics_frame
		far = maxf(far, d.global_position.distance_to(d.home))
	var by: Array = main.places.built.get("Ruin Isle", []).filter(func(b): return b.at.distance_to(d.home) < 7.0).map(func(b): return "%s %.1f" % [b.model, b.at.distance_to(d.home)])
	ok("and get a good way off", far > 2.5, "%.1f m, home %s, now %s %s, near %s, places done %s" % [far, d.home.round(), d.global_position.round(), d.state, by, main.places.done])
	# Now stand about.
	d.state = "loaf"
	d.timer = 60.0
	d.global_position = d.home
	# Somewhere in the open near by, and on top of it.
	for k in 12:
		var q: Vector3 = d.home + Vector3(cos(k * TAU / 12.0), 0, sin(k * TAU / 12.0)) * 4.2
		var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3.UP * 8.0, q + Vector3.DOWN * 3.0, 1))
		if not hit.is_empty() and hit.normal.y > 0.9 and absf(hit.position.y - d.home.y) < 0.5:
			p.global_position = hit.position + Vector3.UP * 0.1
			break
	for i in 450:         # it bolts first, and it might have a cove to walk back round
		await hold(0.1)
		p.velocity.x = 0.0
		if d.global_position.distance_to(p.global_position) < 2.2: break
	ok("stand still and it comes to see", d.global_position.distance_to(p.global_position) < 2.4, "%s %.1f still %.1f, it at %s, you at %s, going to %s by %s, go %d" % [d.state, d.global_position.distance_to(p.global_position), f.still, d.global_position.snappedf(0.1), p.global_position.snappedf(0.1), d.goal.snappedf(0.1), d.route.size(), d.goes])
	await get_tree().process_frame
	ok("near enough to pat", f.near != null)
	var who: Node3D = f.near
	var glass: int = main.glass
	if who != null:
		f._pat()
		ok("and now you know its name", f.met == [who.id] and main.glass == glass + 3 and who.title != "", who.title)
		f._pat()
		ok("only the once", f.met.size() == 1 and main.glass == glass + 3)
	var r := of("rabbit")
	r.global_position = r.home
	p.global_position = r.home + Vector3(2.5, 0.5, 0)
	f.still = 0.0
	f.alarm(r)
	await hold(2.4)
	ok("rabbits go down a hole", r.state == "away" and not r.visible, r.state)
	p.global_position = r.home + Vector3(30, 8, 0)
	r.timer = 0.0
	await hold(0.4)
	ok("and come back up it", r.visible and r.state != "away", r.state)
	await go("Home Isle", Vector3(9.5, 6, -4))
	await hold(0.9)
	var h := of("hen")
	f.near = h
	var eggs: int = int(main.galley.larder.get("egg", 0))
	f._pat()
	f.near = h
	f._pat()
	ok("a hen's good for an egg a day", int(main.galley.larder.get("egg", 0)) == eggs + 1)
	await go("Rimehold", Vector3(0, 12, 0))
	await hold(0.9)
	var n := 0
	for a in f.here:
		if a.kind == "penguin":
			a.pat()
			n += 1
	ok("penguins fall in", f.queue.size() == n and n >= 5, n)
	await go("Gull Rock", Vector3(0, 12, 0))
	await hold(0.9)
	var u := of("puffin")
	p.global_position = u.home + Vector3(2, 0.5, 0)
	f.alarm(u)
	await hold(1.0)
	ok("puffins just go", u.state == "up" and u.global_position.y > u.home.y + 1.0, u.global_position.y - u.home.y)

func t_sound():
	var s = main.sounds
	for n in ["baa", "owl", "grass0", "snow2", "syl7", "bed_leaves", "buzz", "rattat"]: ok("there's a sound called %s" % n, s.has(n) and s._all[n].data.size() > 400)
	var calls: Array = []
	for k in main.fauna.KINDS: calls.append_array([main.fauna.KINDS[k].voice, main.fauna.KINDS[k].get("purr", main.fauna.KINDS[k].voice)])
	for q in s.CALLS.values() + [s.WOODS, s.AFLOAT, s.UNDER]: calls.append_array(q.day + q.night)
	ok("everything that calls has a voice", calls.all(func(c): return s.has(c)), calls.filter(func(c): return not s.has(c)))
	await go("Home Isle", Vector3(3, 4, 6))
	await hold(1.2)
	ok("grass at home", s.ground_under() == "grass", s.ground_under())
	var dock := Vector3.ZERO
	for x in range(14, 34):
		for z in range(-8, 12):
			var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 4, z), Vector3(x, 0.4, z), 1))
			if not hit.is_empty() and main.Land.ground(isle("Home Isle"), Vector3(x, 0, z)) < -0.4: dock = hit.position
	p.global_position = dock + Vector3.UP * 0.6
	await hold(1.0)
	ok("planks on the dock", s.ground_under() == "wood", [s.ground_under(), p.global_position])
	await go("Rimehold", Vector3(-3, 6, 12))
	await hold(1.6)
	ok("snow at Rimehold", s.ground_under() == "snow", s.ground_under())
	ok("  and it blows", s.want.bed_snow > 0.6 and s.want.bed_leaves < 0.01, s.want.bed_snow)
	var before := AudioServer.get_bus_effect_count(AudioServer.get_bus_index("SFX"))
	ok("no echo out of doors", before == 0, before)
	await go("Emberwick Isle", Vector3(8, 8, 14))
	await hold(1.6)
	ok("ash at Emberwick", s.ground_under() == "ash" and s.want.bed_ember > 0.6, [s.ground_under(), s.want.bed_ember])
	ok("  and its own tune", main.tunes.ember.playing)
	await go("Breezy Isle", Vector3(3, 8, 8))
	await hold(1.4)
	ok("leaves on Breezy", s.want.bed_leaves > 0.4, s.want.bed_leaves)
	main.enter_cave()
	await hold(1.2)
	ok("stone and an echo underground", s.ground_under() == "stone" and AudioServer.get_bus_effect_count(AudioServer.get_bus_index("SFX")) == 1 and s.want.bed_cave == 1.0)
	main.exit_cave()
	await hold(0.6)
	ok("and none when you're out", AudioServer.get_bus_effect_count(AudioServer.get_bus_index("SFX")) == 0)
	main.open_dialog("Captain Brine", ["Morning. That's a good long thing to say, and I've nearly finished saying it."])
	await get_tree().process_frame
	ok("people make a noise when they talk", s.words > 2, s.words)
	main.hud.dialog_chars = 9999.0
	main.hud.dialog_input(true, 0)
	s.speak("Bounty Board", "WANTED: somebody.")
	ok("notice boards don't", s.words == 0)

func t_daw():
	await go("Stone Isle", Vector3(14, 12, 14))
	await hold(0.8)
	var b := foe("jackdaw", p.global_position)
	ok("there's a jackdaw on Stone Isle", b != null)
	main.glass = 200
	p.global_position = b.home + Vector3(7, 0.8, 0)
	b.mode = "perch"
	b.cool = 0.0
	b.global_position = b.perch
	fit()
	# (Its nest's by the landing post, where it's on its best behaviour till you've hit something.)
	main.war_t = 30.0
	for i in 90:
		p.velocity = Vector3.ZERO
		await hold(0.1)
		if b.hoard > 0: break
	ok("it has your money off you", b.hoard == 20 and main.glass == 180, [b.hoard, main.glass, b.mode])
	ok("  and nothing else", p.health == 60)
	var were := get_tree().get_nodes_in_group("pickups").size()
	b.hurt = 0.0
	b.hit(Vector3.FORWARD, 1)
	ok("hit it and out it comes", b.hoard == 0, get_tree().get_nodes_in_group("pickups").size() - were)
	await hold(0.5)
	b.hit(Vector3.FORWARD, 1)
	ok("hit it again and that's that", b.dead)

func t_wasps():
	await go("Breezy Isle", Vector3(22, 12, 8))
	await hold(0.8)
	var w := foe("committee", p.global_position)
	ok("wasps on Breezy", w != null)
	p.global_position = w.global_position + Vector3(3.0, 0.6, 0)
	for i in 30:
		await hold(0.1)
		if w.mode == "out": break
	ok("walk past and they vote on it", w.mode == "out", w.mode)
	for i in 60:
		await hold(0.1)
		if p.health < 60: break
	ok("carried", p.health < 60, p.health)
	w.lost = 0.0
	p.roll_timer = 0.3
	w.cloud = p.global_position + Vector3.UP
	await get_tree().physics_frame
	await get_tree().physics_frame
	ok("a roll shakes them off", w.lost > 1.0, w.lost)
	p.roll_timer = 0.0
	var n: int = w.alive
	w.bees.hit(Vector3.FORWARD, 1)
	ok("a sword gets a few", w.alive == n - 3, [n, w.alive])
	for i in 6: w.swat(2)
	ok("and in the end there's nobody left to vote", w.alive == 0 and w.mode == "in")
	for i in 6:
		w.hurt = 0.0
		if not w.dead: w.hit(Vector3.FORWARD, 1)
	ok("the nest comes down, and there's honey in it", w.dead and int(main.galley.larder.get("honey", 0)) == 1)

func t_late():
	await go("Ruin Isle", Vector3(0, 12, 0))
	await hold(0.4)
	var z := foe("lateshift", p.global_position)
	ok("somebody's on lates at the Ruins", z != null)
	ok("nobody's in by day", not z.visible and not z.is_in_group("enemies"))
	main.tod = 0.95
	p.global_position = z.home + Vector3(6, 1.0, 0)
	await hold(0.6)
	for i in 60:
		await hold(0.1)
		if z.mode in ["plod", "reach", "slap"]: break
	ok("up he comes when it's dark", z.visible and z.mode in ["plod", "reach", "slap"], [z.mode, main.night])
	for i in 120:
		p.velocity = Vector3.ZERO
		await hold(0.1)
		if p.health < 60: break
	ok("and he'd like a word", p.health < 60, [z.mode, z.global_position.distance_to(p.global_position)])
	for i in 9:
		z.hurt = 0.0
		if z.mode == "heap": break
		z.hit(Vector3.FORWARD, 1)
	ok("knock him down and he's only in bits", z.mode == "heap" and not z.dead)
	z.timer = 0.0
	await hold(1.4)
	ok("he gets back up", z.mode != "heap" and not z.dead and z.up > 0.8, [z.mode, z.up])
	for i in 9:
		z.hurt = 0.0
		if z.dead: break
		z.hit(Vector3.FORWARD, 1)
	ok("but not twice", z.dead)
	var y := foe("lateshift", p.global_position)
	if y == z:
		for e in main.get_children():
			if main.might._kind(e) == "lateshift" and e != z: y = e
	p.global_position = y.home + Vector3(7, 1.0, 0)
	for i in 50:
		await hold(0.1)
		if y.visible: break
	await hold(1.8)
	main.tod = 0.30
	await hold(3.4)
	ok("everybody else clocks off at dawn", not y.visible and y.mode == "under", y.mode)
	main.tod = 0.36

func t_snow():
	await go("Rimehold", Vector3(14, 12, -14))
	await hold(0.8)
	var s := foe("snowman", p.global_position)
	ok("somebody's made a snowman", s != null)
	p.global_position = s.home + Vector3(8, 1.0, 0)
	await hold(0.8)
	var to: Vector3 = (s.global_position - p.global_position) * Vector3(1, 0, 1)
	main.cam_rig.yaw = atan2(-to.x, -to.z)
	main.cam_rig.pitch = -0.2
	main.cam_rig.snap()
	await hold(0.3)
	var was: Vector3 = s.global_position
	await hold(1.5)
	ok("it doesn't move", s.global_position.distance_to(was) < 0.1 and s.watched(), [s.global_position.distance_to(was), s.watched()])
	main.cam_rig.yaw += PI * 0.62
	main.cam_rig.snap()
	for i in 50:
		await hold(0.1)
		if s.global_position.distance_to(was) > 0.6: break
	ok("look away", s.global_position.distance_to(was) > 0.5, s.global_position.distance_to(was))
	for i in 60:
		p.velocity = Vector3.ZERO
		await hold(0.1)
		if p.health < 60: break
	ok("ow", p.health < 60, s.global_position.distance_to(p.global_position))
	for i in 9:
		s.hurt = 0.0
		if not s.dead: s.hit(Vector3.FORWARD, 1)
	ok("it's only snow", s.dead)

func t_drum():
	await go("Redsail Fort", Vector3(9, 12, -8))
	await hold(0.8)
	var d := foe("drummer", p.global_position)
	ok("the fort's got a drummer", d != null)
	p.global_position = d.global_position + Vector3(3.0, 0.8, 0)
	await hold(0.5)
	ok("he starts up", d.mode == "drum", d.mode)
	var was: float = d.global_position.distance_to(p.global_position)
	await hold(1.2)
	ok("and backs off", d.global_position.distance_to(p.global_position) > was + 0.8, [was, d.global_position.distance_to(p.global_position)])
	var one: Node3D = main.spawn_pirate(d.global_position + Vector3(1, 0.5, 1), d.home, 9.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	one.set_physics_process(false)
	one.timer = 5.0
	await hold(1.0)
	ok("everybody hurries", one.timer < 4.6, one.timer)
	for i in 9:
		d.hurt = 0.0
		if not d.dead: d.hit(Vector3.FORWARD, 1)
	var down: bool = d.dead
	one.timer = 5.0
	await hold(0.6)
	ok("and then they don't", down and one.timer == 5.0, one.timer)
	one.queue_free()

func t_scenes():
	var s = main.scenes
	s.enabled = true
	await go("Home Isle", Vector3(6, 5, 6))
	await hold(1.2)
	ok("a quiet moment", s.quiet_moment(), [main.state, p.is_on_floor()])
	for id in ["isle_home", "isle1", "isle4", "storm", "meanwhile1", "meanwhile2", "meanwhile3", "meanwhile4", "meanwhile5"]:
		s.waiting.clear()
		s.call("_scene_" + id)
		await get_tree().process_frame
		var many: int = s.shots.size()
		var whole := 0.0
		for q in s.shots: whole += q.t
		var fine: bool = s.on and main.state == "opening" and not main.hud.visible
		for i in 60:
			if not s.on: break
			s.t = 99.0
			await get_tree().process_frame
		await get_tree().process_frame
		ok("%s: %d shots, %.0f s, and out the other side" % [id, many, whole], fine and not s.on and main.state == "play" and main.hud.visible and p.controls_enabled and s.cabin == null and get_viewport().get_camera_3d() == main.cam_rig.cam, [s.on, main.state])
		s.waiting.clear()
	await hold(0.3)
	var done := [false]
	main.might.lessons.erase("scene_ending")
	ok("there's an ending", s.ending(func(): done[0] = true))
	await hold(0.5)
	await tap("roll")
	await get_tree().process_frame
	ok("a roll gets you out of it, and on to the next thing", not s.on and done[0])
	ok("it's only ever told once", not s.ending(func(): pass))
	s.rest = 0.0
	main.might.lessons.erase("scene_isle1")
	main.lease.mine = {"Home Isle": "fought", "Breezy Isle": "fought"}
	s.isle_won("Breezy Isle", "fought", false)
	for i in 40:
		await hold(0.1)
		if s.on: break
	ok("win an isle and it starts by itself", s.on)
	await hold(0.4)
	var at: int = s.shot
	await tap("jump")
	ok("any button, next shot", s.shot == at + 1, [at, s.shot])
	s._end()
	main._board_boat()
	main.boat.global_position = isle("Rimehold").pos + Vector3(0, 0, isle("Rimehold").r + 40.0)
	main.boat.speed = 7.0
	await get_tree().physics_frame
	s.rest = 0.0
	ok("arriving somewhere's a scene", s.arrive(isle("Rimehold"), "Danger 5"))
	ok("  and the boat waits", main.boat.speed == 0.0)
	s._end()
	ok("  and then doesn't", main.boat.speed == 7.0)
	main.boat.speed = 0.0
	main._leave_boat()
	s.enabled = false

func t_skip():
	var s = main.scenes
	s.enabled = true
	await go("Home Isle", Vector3(6, 5, 6))
	await hold(1.0)
	main.settings["scenes"] = 0.0
	s.rest = 0.0
	s.later("storm")
	await hold(2.0)
	ok("turned off is off", not s.on and s.waiting.is_empty() and not s.arrive(isle("Breezy Isle"), ""))
	main.settings["scenes"] = 1.0
	# Somebody a long way on, who's never seen one.
	for id in main.might.lessons.duplicate():
		if str(id).begins_with("scene"): main.might.lessons.erase(id)
	main.fort_freed = true
	main.flagship_beaten = true
	main.lease.mine = {"Home Isle": "fought", "Breezy Isle": "fought", "Stone Isle": "fought", "Gull Rock": "fought"}
	main.managers.met = ["stoutly"]     # or his card turns up in the middle of it
	s.look_t = 0.0
	await hold(2.6)
	ok("an old hand isn't sat down and told it all", not s.on and s.waiting.is_empty() and main.might.lessons.has("scene_meanwhile3"), s.waiting)
	for i in 60:
		if main.state != "dialog": break
		main.hud.dialog_chars = 9999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
	main.loft_beaten = true
	s.look_t = 0.0
	await get_tree().process_frame
	await get_tree().process_frame
	ok("but does hear what's new", s.waiting == ["descent", "meanwhile4"], [s.waiting, s.on, main.state, s.look_t, main.might.lessons.filter(func(l): return str(l).begins_with("scene"))])
	s.waiting.clear()
	main.fort_freed = false
	main.flagship_beaten = false
	main.loft_beaten = false
	main.lease.mine = {}
	s.enabled = false

func t_bye():
	var y = main.sendoff
	y.enabled = true
	ok("a last word for everybody who gets a first one", main.EntranceScript.FOES.keys().all(func(k): return y.LAST.has(k)), main.EntranceScript.FOES.keys().filter(func(k): return not y.LAST.has(k)))
	await go("Ruin Isle", Vector3(0, 5, 4))
	await hold(1.0)
	var one: Node3D = main.spawn_enemy(p.global_position + Vector3(0, 1, -5), p.global_position, 9.0, Color.RED, 2.0)
	await hold(0.3)
	y.title = "The Bogtoad Mother"
	y.foe = one
	y.at = one.global_position
	one.dead = true
	main.hud.boss_name = ""
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	ok("down it goes, and slowly", y.on and Engine.time_scale < 0.5 and not main.hud.visible, [y.on, y.title, main.state, main.died_timer, y.at.distance_to(p.global_position), main.hud.boss_name, Engine.time_scale])
	var t0 := Time.get_ticks_msec()
	while y.on and Time.get_ticks_msec() - t0 < 6000: await get_tree().process_frame
	ok("and that's that", not y.on and Engine.time_scale == 1.0 and main.hud.visible and p.controls_enabled and get_viewport().get_camera_3d() == main.cam_rig.cam)
	y.enabled = false
	if is_instance_valid(one): one.queue_free()

func t_bench():
	var b = main.benches
	await hold(0.5)
	ok("every bench found somewhere", b.seats.size() == b.LIST.size(), b.LIST.map(func(q): return q[0]).filter(func(n): return not b.seats.any(func(s): return s.id == n)))
	for s in b.seats:
		var i := isle(s.id)
		ok("  %s's is on dry land" % s.id, s.at.y > 0.9, s.at - i.pos)
	var one: Dictionary = b.seats[0]
	p.global_position = one.at + Vector3(0, 1.0, 1.2)
	await hold(0.4)
	p.health = 40
	var tod: float = main.tod
	b.sit(one)
	await hold(0.3)
	ok("sat", p.sat_down and not main.hud.visible and b.sat == [one.id])
	await hold(3.4)
	ok("the day goes by", main.tod - tod > 0.08, main.tod - tod)
	ok("and you mend", p.health > 40, p.health)
	await tap("move_forward")
	await hold(0.2)
	ok("and up", not p.sat_down and main.hud.visible and p.controls_enabled and main.haste == 1.0 and get_viewport().get_camera_3d() == main.cam_rig.cam)
	await hold(0.6)
	ok("not through it", p.is_on_floor() and p.global_position.distance_to(one.at) < 2.2, p.global_position - one.at)
	b.sit(one)
	await hold(0.2)
	p.health -= 3
	await get_tree().process_frame
	await get_tree().process_frame
	ok("trouble gets you up", not p.sat_down)

func t_keep():
	var f = main.fauna
	f.unpack({"met": ["Home Isle:hen:0", "Home Isle:hen:0", "Nowhere:hen:0", 4, "Rimehold:penguin:2"], "eggs": {"Home Isle:hen:0": 1}})
	ok("who you know comes back, and nobody else", f.met == ["Home Isle:hen:0", "Rimehold:penguin:2"], f.met)
	main.benches.unpack({"sat": ["Home Isle", "The Moon", "Home Isle"]})
	ok("so do the benches", main.benches.sat == ["Home Isle"], main.benches.sat)
	await go("Home Isle", Vector3(6, 5, 6))
	await hold(1.0)
	main.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://seaward_trials_save.json"))
	ok("and it's all in the file", d.fauna.met.size() == 2 and d.benches.sat.size() == 1)
	f.unpack({})
	main.benches.unpack({})
	ok("an old save's fine without", f.met.is_empty() and main.benches.sat.is_empty())
