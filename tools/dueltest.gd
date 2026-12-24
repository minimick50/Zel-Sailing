extends Node
## Dev-only: the Thunderhawk and Captain Redmane. Each trick turns up, does what it should
## and has its answer, and neither gets stuck.
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func frames(n: int):
	for i in n: await get_tree().physics_frame
func safe():
	main.player.health = main.player.max_health
	main.player.invuln = 9.0
func bare():
	main.player.health = main.player.max_health
	main.player.invuln = 0.0
	main.player.knock = Vector3.ZERO
func put(at: Vector3):
	main.player.global_position = at
	main.player.velocity = Vector3.ZERO
	main.player.knock = Vector3.ZERO
func brace(dir: Vector3, on := true):
	main.player.set_physics_process(not on)
	main.player.blocking = on
	if on: main.player.facing = dir

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.3)
	for k in main.might.TRACKS: main.might.grades[k] = 3
	main.might.dress()
	main.player.max_health = 14
	var which := OS.get_cmdline_user_args()
	if which.is_empty() or "hawk" in which: await hawk()
	if which.is_empty() or "red" in which: await red()
	if which.is_empty() or "barn" in which: await barn()
	if which.is_empty() or "gulp" in which: await gulp()
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func hawk():
	var h = main.sky.hawk
	var top: Vector3 = main.sky.ISLES[2].c
	var p = main.player
	safe()
	put(top + Vector3(0, 0.6, 6))
	await hold(0.5)
	ok("it's awake", h.active)
	var seen := {}
	var order: Array = []
	var was := ""
	var t := 0.0
	while t < 40.0 and not (seen.has("call") and seen.has("rake") and seen.has("dive")):
		await frames(1)
		t += 1.0 / 60.0
		safe()
		if p.global_position.distance_to(top) > 10.0: put(top + Vector3(0, 0.6, 5))
		if h.mode != was:
			was = h.mode
			seen[was] = true
			order.append(was)
	ok("it dives, rakes and calls lightning", seen.has("call") and seen.has("rake") and seen.has("dive"), "%.0f s: %s" % [t, str(order)])
	ok("a dive comes first", order.find("dive") >= 0 and (order.find("rake") < 0 or order.find("dive") < order.find("rake")) and (order.find("call") < 0 or order.find("dive") < order.find("call")))
	# The rake.
	h._clear_path()
	h.again = 0
	put(top + Vector3(2, 0.5, 5))
	h.global_position = top + Vector3(-9, 6, 0)
	h.begin("line")
	var n: int = h.strikes.filter(func(s): return s.kind == "path").size()
	var a: Vector3 = h.dive_from
	var b: Vector3 = h.dive_to
	ok("the line is marked, from off one edge to off the other", n >= 5 and Vector2(a.x - top.x, a.z - top.z).length() > 14.0 and Vector2(b.x - top.x, b.z - top.z).length() > 14.0, "%d marks" % n)
	bare()
	var hp: int = p.health
	await hold(2.4)
	ok("stand on it and it hits you", p.health < hp, "%d to %d" % [hp, p.health])
	ok("the marks are gone", h.strikes.is_empty(), h.mode)
	h.again = 0
	put(top + Vector3(2, 0.5, 5))
	h.global_position = top + Vector3(-9, 6, 0)
	h.begin("line")
	bare()
	hp = p.health
	var side: Vector3 = (h.dive_to - h.dive_from).normalized().cross(Vector3.UP)
	put(p.global_position + side * (3.4 if (p.global_position + side * 3.4).distance_to(top) < 10.0 else -3.4))
	await hold(2.4)
	ok("three steps aside and it misses", p.health == hp)
	h.again = 1
	put(top + Vector3(0, 0.3, 4))
	h.global_position = top + Vector3(-9, 6, 4)
	h.begin("line")
	brace(((h.dive_from - h.dive_to) * Vector3(1, 0, 1)).normalized())
	bare()
	hp = p.health
	await hold(1.9)
	ok("a shield brings it down", h.mode == "stunned" and p.health == hp and h.again == 0, h.mode)
	brace(Vector3.ZERO, false)
	h.timer = 0.0
	await frames(3)
	# Lightning.
	safe()
	h.mode = "circle"
	h.timer = 9.0
	h.begin("call")
	put(top + Vector3(5, 0.5, 5))
	bare()
	hp = p.health
	var most := 0
	for i in 200:
		await frames(1)
		most = maxi(most, h.strikes.size())
	ok("lightning comes down where you stand", p.health < hp and most >= 1, "%d to %d" % [hp, p.health])
	h.mode = "circle"
	h.timer = 9.0
	h.begin("call")
	bare()
	hp = p.health
	for i in 240:
		await frames(1)
		var w: float = i / 60.0 * 0.95
		p.global_position = top + Vector3(cos(w) * 7.0, 0.35, sin(w) * 7.0)
		p.velocity = Vector3(-sin(w), 0, cos(w)) * 6.6
	ok("keep walking and it's always behind you", p.health == hp, "%d to %d" % [hp, p.health])
	# The second half.
	h.health = h.MAX_HP / 2
	h.mode = "circle"
	h.timer = 9.0
	safe()
	await frames(3)
	ok("past half way it's furious", h.furious and h.mode == "call" and h.to_call >= 5)
	for s in h.strikes: s.mark.queue_free()
	h.strikes.clear()
	h.to_call = 0
	put(top + Vector3(0, 0.5, 0))
	h.global_position = top + Vector3(0, 6, -9)
	h.begin("gale")
	safe()
	await hold(3.4)
	var blown: float = (p.global_position - top).z
	ok("the gale shoves you, but not off the edge from the middle", blown > 3.0 and blown < 11.0, "%.1f m" % blown)
	put(top + Vector3(0, 0.5, 0))
	h.global_position = top + Vector3(0, 6, -9)
	h.begin("gale")
	main.cam_rig.yaw = 0.0
	Input.action_press("move_forward")
	var far := 0.0
	for i in 200:
		await frames(1)
		safe()
		far = maxf(far, (p.global_position - top).z)
	Input.action_release("move_forward")
	ok("lean into it and you hold your ground", far < 1.5, "%.1f m" % far)
	h.last = "gale"
	seen = {}
	t = 0.0
	was = ""
	var dives := 0
	put(top + Vector3(0, 0.5, 3))
	while t < 45.0:
		await frames(1)
		t += 1.0 / 60.0
		safe()
		if p.global_position.distance_to(top) > 9.0 or p.global_position.y < top.y - 1.0: put(top + Vector3(0, 0.6, 3))
		if h.mode != was:
			was = h.mode
			seen[was] = int(seen.get(was, 0)) + 1
	ok("and has all four tricks", ["dive", "rake", "call", "gale"].all(func(k): return seen.has(k)), str(seen))
	put(top + Vector3(0, -30, 60))
	await hold(0.4)
	ok("leave and it settles", not h.active and h.strikes.filter(func(s): return s.kind == "path").is_empty(), h.mode)
	safe()
	put(top + Vector3(0, 0.6, 5))
	await hold(0.4)
	h._crash(3.0)
	h.hurt = 0.0
	h.hit(Vector3.FORWARD, 99)
	await hold(0.6)
	ok("it goes down", main.sky_cleared)
	safe()
	put(Vector3(0, 2.4, 6))
	while main.state == "dialog":
		main.hud.dialog_chars = 9999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame

func red():
	var p = main.player
	var A = main.arena
	var c: Vector3 = A.CENTER
	safe()
	put(c + Vector3(0, 3.0, 4))
	await hold(0.6)
	var ground := Vector3(c.x, p.global_position.y, c.z)
	var r = A.CaptainScript.new()
	r.main = main
	r.ship = A
	r.area_center = ground
	r.area_half = Vector2(6.8, 6.8)
	r.position = ground + Vector3(0, 0.3, -5)
	main.add_child(r)
	await frames(4)
	# At a distance.
	var seen := {}
	var t := 0.0
	while t < 25.0 and not (seen.has("draw") and seen.has("lunge")):
		await frames(1)
		t += 1.0 / 60.0
		safe()
		var off: Vector3 = p.global_position - r.global_position
		if off.length() < 5.0 or off.length() > 9.5: put(ground + Vector3(0, 0.2, 5.5 if r.global_position.z < ground.z else -5.5))
		seen[r.mode] = true
	ok("from across the ring he draws a pistol, and lunges", seen.has("draw") and seen.has("lunge"), "%.0f s" % t)
	ok("nothing thrown yet", not seen.has("lob") and not seen.has("whirl"))
	r.global_position = ground + Vector3(0, 0.1, -5)
	put(ground + Vector3(0, 0.1, 3))
	await hold(0.3)
	r.begin("draw", 0.95)
	bare()
	var hp: int = p.health
	await hold(0.5)
	ok("you can see him aim", r.gun.visible and (r.sight.visible or r.timer < 0.45))
	await hold(0.9)
	ok("and it hurts", p.health < hp, "%d to %d" % [hp, p.health])
	r.global_position = ground + Vector3(0, 0.1, -5)
	put(ground + Vector3(0, 0.1, 3))
	r.begin("draw", 0.95)
	bare()
	hp = p.health
	await hold(0.77)
	for i in 14:
		p.global_position += Vector3(0.13, 0, 0)
		await frames(1)
	await hold(0.35)
	ok("step aside at the last and it misses", p.health == hp)
	r.global_position = ground + Vector3(0, 0.1, -5)
	put(ground + Vector3(0, 0.1, 3))
	brace(Vector3(0, 0, -1))
	r.begin("draw", 0.95)
	bare()
	hp = p.health
	await hold(1.35)
	ok("or put your shield up", p.health == hp)
	brace(Vector3.ZERO, false)
	# Half way.
	r.health = r.MAX_HP / 2
	r.hurt = 0.0
	await frames(3)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != r and e.global_position.distance_to(ground) < 20.0: e.queue_free()
	ok("he whistles for help", r.summoned)
	r.global_position = ground + Vector3(0, 0.1, -2)
	put(ground + Vector3(0, 0.1, 0))
	r.begin("whirl_wind", 0.62)
	bare()
	hp = p.health
	await frames(4)
	ok("the whirl shows how far it goes", is_instance_valid(r.ring))
	await hold(0.8)
	ok("and hits you if you're inside", p.health < hp)
	await hold(0.6)
	ok("the ring goes away", r.ring == null, r.mode)
	r.global_position = ground + Vector3(0, 0.1, -2)
	put(ground + Vector3(0, 0.1, 0))
	r.begin("whirl_wind", 0.62)
	ok("you can counter it", r.counter_window())
	bare()
	hp = p.health
	put(ground + Vector3(0, 0.1, 1.6))
	r.velocity = Vector3.ZERO
	await hold(0.75)
	ok("two steps back and it misses", p.health == hp)
	r.global_position = ground + Vector3(0, 0.1, -4)
	put(ground + Vector3(0, 0.1, 3))
	safe()
	r._lob()
	await frames(2)
	var bombs: Array = get_tree().get_nodes_in_group("projectiles").filter(func(q): return "fuse" in q)
	ok("two bombs", bombs.size() == 2)
	for i in 80:
		await frames(1)
		if bombs.all(func(q): return is_instance_valid(q) and q.landed): break
	bombs = bombs.filter(func(q): return is_instance_valid(q))
	ok("one lands on you, one behind you", bombs.size() == 2 and bombs.all(func(q): return q.landed) and bombs.any(func(q): return q.global_position.distance_to(ground + Vector3(0, 0, 3)) < 1.6), str(bombs.map(func(q): return (q.global_position - ground).round())))
	await hold(1.2)
	r._lob()
	await frames(12)
	bombs = get_tree().get_nodes_in_group("projectiles").filter(func(q): return "fuse" in q)
	r.hurt = 0.0
	var h0: int = r.health
	for q in bombs: q.reflect(Vector3(0, 0, -1))
	await hold(0.9)
	ok("bat them back and he wears them", r.health < h0, "%d to %d" % [h0, r.health])
	seen = {}
	t = 0.0
	r.health = 14
	while t < 45.0 and not (seen.has("whirl") and seen.has("lob") and seen.has("draw") and seen.has("slash")):
		await frames(1)
		t += 1.0 / 60.0
		safe()
		r.health = maxi(r.health, 12)
		var close := fmod(t, 12.0) < 6.0
		var off2: Vector3 = p.global_position - r.global_position
		if close and off2.length() > 2.2: put(r.global_position + r.face * 1.8 + Vector3.UP * 0.1)
		elif not close and (off2.length() < 5.0 or off2.length() > 9.5): put(ground + Vector3(0, 0.2, 5.5 if r.global_position.z < ground.z else -5.5))
		seen[r.mode] = true
	ok("the lot turns up on its own", seen.has("whirl") and seen.has("lob") and seen.has("draw") and seen.has("slash"), "%.0f s" % t)
	var sight = r.sight
	r.queue_free()
	await frames(3)
	ok("nothing left behind", not is_instance_valid(sight) or sight.is_queued_for_deletion())

func barn():
	var p = main.player
	var A = main.arena
	var c: Vector3 = A.CENTER
	safe()
	put(c + Vector3(0, 3.0, 5))
	await hold(0.6)
	var ground := Vector3(c.x, p.global_position.y, c.z)
	var b = load("res://scripts/barnacle.gd").new()
	b.main = main
	b.home = ground
	b.home_radius = 8.5
	b.health = 28
	b.max_health = 28
	b.position = ground + Vector3(0, 0.3, -4)
	main.add_child(b)
	await frames(4)
	# The pound.
	put(ground + Vector3(0, 0.1, 3))
	b.begin("pound_wind")
	bare()
	var hp: int = p.health
	await hold(0.5)
	ok("both claws go up, and you can counter it", b.raise > 0.6 and b.lift > 0.3 and b.counter_window(), "%.1f" % b.raise)
	await hold(1.3)
	ok("stand there and the ring gets you", p.health < hp, "%d to %d" % [hp, p.health])
	b.velocity = Vector3.ZERO
	b.global_position = ground + Vector3(0, 0.1, -4)
	put(ground + Vector3(0, 0.1, 3))
	b.begin("pound_wind")
	bare()
	hp = p.health
	while b.mode == "pound_wind": await frames(1)
	var hop := false
	var hooked := false
	for i in 70:
		await frames(1)
		var ring = main.get_children().filter(func(n): return n.get_script() == b.ShockScript)
		if not hop and not ring.is_empty() and p.global_position.distance_to(b.global_position) - ring[0].r < 3.2:
			hop = true
			Input.action_press("jump")
			await frames(3)
			Input.action_release("jump")
		if b.can_grapple() and b.plates > 0: hooked = true
	ok("jump it and it doesn't", hop and p.health == hp, "%d to %d" % [hp, p.health])
	ok("and its claws are stuck, so you can hook a plate", hooked)
	ok("the ring's gone", main.get_children().filter(func(n): return n.get_script() == b.ShockScript).is_empty())
	# Losing plates.
	var was: int = get_tree().get_nodes_in_group("enemies").size()
	b.mode = "recoil"
	b.timer = 2.0
	b.on_grappled()
	ok("one plate off, no fuss", b.plates == 2 and not b.called)
	b.on_grappled()
	await hold(0.2)
	ok("two off, and two of its subjects turn up", b.plates == 1 and get_tree().get_nodes_in_group("enemies").size() == was + 2)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != b and e.global_position.distance_to(ground) < 14.0: e.queue_free()
	b.on_grappled()
	b.timer = 0.0
	await hold(0.2)
	# Sideways.
	b.global_position = ground + Vector3(-5, 0.1, -3)
	put(ground + Vector3(1, 0.1, -3))
	b.velocity = Vector3.ZERO
	b.side_timer = 99.0
	b.pound_timer = 99.0
	b.passes = 1
	b.begin("side_wind")
	ok("the way's marked", b.path.size() >= 4, "%d" % b.path.size())
	bare()
	hp = p.health
	await hold(0.6)
	ok("it turns side on", absf(b.facing.dot(b.run_dir)) < 0.45, "%.2f" % b.facing.dot(b.run_dir))
	await hold(1.4)
	ok("and runs you down", p.health < hp and b.path.is_empty(), "%d to %d, %s" % [hp, p.health, b.mode])
	b.global_position = ground + Vector3(-5, 0.1, -3)
	put(ground + Vector3(1, 0.1, -3))
	b.velocity = Vector3.ZERO
	b.passes = 2
	b.begin("side_wind")
	brace(Vector3(-1, 0, 0))
	bare()
	hp = p.health
	await hold(1.3)
	ok("a shield stops it, and leaves it seeing stars", p.health == hp and b.mode == "dazed" and b.passes == 0, b.mode)
	brace(Vector3.ZERO, false)
	b.global_position = ground + Vector3(-5, 0.1, -3)
	b.passes = 1
	b.begin("side_wind")
	bare()
	hp = p.health
	put(ground + Vector3(1, 0.1, 1.6))
	await hold(2.0)
	ok("out of the way and it misses", p.health == hp)
	# Left to itself.
	b.side_timer = 1.0
	b.pound_timer = 3.0
	var seen := {}
	var out := false
	var t := 0.0
	while t < 40.0 and not (seen.has("scuttle") and seen.has("pound_wind") and seen.has("snap")):
		await frames(1)
		t += 1.0 / 60.0
		safe()
		b.health = 28
		seen[b.mode] = true
		if Vector2(b.global_position.x - ground.x, b.global_position.z - ground.z).length() > 11.5: out = true
		var off: Vector3 = p.global_position - b.global_position
		if fmod(t, 10.0) < 5.0 and off.length() > 4.4: put(b.global_position + b.facing * 4.0 + Vector3.UP * 0.2)
		elif fmod(t, 10.0) >= 5.0 and off.length() < 5.0: put(ground + Vector3(0, 0.2, 5.5 if b.global_position.z < ground.z else -5.5))
	ok("it does the lot on its own, and stays in the ring", seen.has("scuttle") and seen.has("pound_wind") and seen.has("snap") and not out, "%.0f s %s" % [t, str(seen.keys())])
	b.hurt = 0.0
	b.hit(Vector3.FORWARD, 99)
	await hold(0.9)
	ok("and goes down flat", not is_instance_valid(b))

func gulp():
	var p = main.player
	var A = main.arena
	var c: Vector3 = A.CENTER
	safe()
	put(c + Vector3(0, 3.0, 5))
	await hold(0.6)
	var ground := Vector3(c.x, p.global_position.y, c.z)
	var g = load("res://scripts/gulper.gd").new()
	g.main = main
	g.home = ground
	g.home_radius = 8.0
	g.position = ground
	main.add_child(g)
	await hold(2.0)
	for half in [false, true]:
		g.health = g.MAX_HP if not half else g.MAX_HP / 2
		g.mode = "idle"
		g.timer = 9.0
		g.global_position = ground
		g.cycle = 2
		g._next()
		var flops := 0
		var rings := 0
		var was := ""
		var t := 0.0
		while t < 8.0 and g.mode != "leap_back":
			await frames(1)
			t += 1.0 / 60.0
			safe()
			if was == "leap" and g.mode != "leap": flops += 1
			was = g.mode
			rings = maxi(rings, main.get_children().filter(func(n): return n.get_script() == g.ShockScript).size())
		ok("past half way: two flops and a wave of mud" if half else "fresh: one flop and it's winded", flops == (2 if half else 1) and (rings > 0) == half, "%d flops, %d rings" % [flops, rings])
	g.queue_free()
	await frames(3)
	main.hud.set_boss("", 0.0)
