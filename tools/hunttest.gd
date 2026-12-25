extends Node
## Dev-only: the hunt board, traits, tougher foes, grudge matches and storm signals.
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func close():
	var g := 0
	while main.state == "dialog" and g < 80:
		main.hud.dialog_chars = 9999.0
		if not main.hud.dialog_options.is_empty(): main.hud.dialog_choice = main.hud.dialog_options.size() - 1
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
func safe():
	main.player.health = main.player.max_health
	main.player.invuln = 9.0
func gear(g: int):
	for k in main.might.TRACKS: main.might.grades[k] = g
	main.might.dress()
func fell(foe: Node3D, cap := 900) -> int:
	## Every kind of blow in turn until it goes down.
	var n := 0
	while is_instance_valid(foe) and not foe.dead and n < cap:
		n += 1
		for k in ["hurt", "hurt_timer"]:
			if k in foe: foe.set(k, 0.0)
		main.might.strike(foe, Vector3.FORWARD, 3.0, ["spin", "charged", "counter"][n % 3])
		if n % 6 == 0: await get_tree().physics_frame
		safe()
	return n

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.3)
	var h = main.hunts
	var m = main.might
	var which := OS.get_cmdline_user_args()
	if which.is_empty() or "board" in which: await board(h, m)
	if which.is_empty() or "traits" in which: await quirks(h, m)
	if which.is_empty() or "ring" in which: await ring(m)
	if which.is_empty() or "signals" in which: await signals(h, m)
	if which.is_empty() or "stair" in which: await keepers(m)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func board(h, m):
	gear(0)
	h.read_board()
	ok("the board opens", main.state == "dialog")
	ok("it hides the papers that wait for the fort and the King", main.hud.dialog_options.size() == h.LIST.filter(func(q): return not q.has("needs")).size() + 1, str(main.hud.dialog_options.size()))
	await close()
	ok("a paper two dangers over your head is refused", h.too_much(h.info("sorrow")) and not h.too_much(h.info("pinch")))
	gear(6)
	main.boss_defeated = true
	var iron0: int = m.iron
	var short: Array = []
	for hunt in h.LIST:
		h.take(hunt.id)
		var at: Vector3 = h.where(hunt)
		main.player.global_position = at + Vector3(0, 1.0, 5.0)
		main.player.velocity = Vector3.ZERO
		safe()
		var t := 0.0
		while h.beast == null and t < 2.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		if h.beast == null:
			ok("%s turns up" % hunt.name, false)
			continue
		var b: Node3D = h.beast
		await hold(0.7)
		safe()
		var there: bool = is_instance_valid(b) and b.global_position.y > 0.5 and b.global_position.distance_to(at) < 20.0
		var ring: bool = b.get_node("Traits").ring != null
		var hp := int(b.health)
		var d: int = m.danger_of(b)
		var n: int = await fell(b)
		await hold(0.15)
		ok("%s" % hunt.name, there and ring and h.done.has(hunt.id) and d == hunt.danger, "at %s, %d health, danger %d, gone in %d big blows" % [str(b.global_position.round()) if is_instance_valid(b) else "-", hp, d, n])
		main.player.invuln = 9.0
		await hold(0.1)
	ok("every paper pays", m.iron - iron0 >= h.LIST.reduce(func(a, q): return a + q.iron, 0), "%d iron" % (m.iron - iron0))
	ok("and the board is bare", h.done.size() == h.LIST.size() and h.active == "")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(h.pack()))
	h.unpack({})
	h.unpack(saved)
	ok("a save remembers the board", h.done.size() == h.LIST.size() and h.total == h.LIST.size())
	main.boss_defeated = false

func quirks(h, m):
	gear(2)
	var spot := Vector3(0, 3, -8)
	main.player.global_position = Vector3(0, 3, 4)
	var T = h.TraitsScript
	# iron and wards
	var e: Node3D = main.spawn_enemy(spot, spot, 5.0, Color.WHITE, 1.4)
	e.set_meta("looked", true)
	await get_tree().process_frame
	e.health = 30
	T.put(main, e, ["iron"])
	ok("iron turns a plain cut", e.get_node("Traits").take("cut") < 0.5 and e.get_node("Traits").take("spin") == 1.0)
	e.queue_free()
	e = main.spawn_enemy(spot, spot, 5.0, Color.WHITE, 1.4)
	e.set_meta("looked", true)
	await get_tree().process_frame
	e.health = 30
	var t: Node = T.put(main, e, ["warded"])
	for i in 3: m.strike(e, Vector3.FORWARD, 3.0, "cut")
	ok("a ward soaks three blows", int(e.health) == 30 and t.ward == 0)
	m.strike(e, Vector3.FORWARD, 3.0, "cut")
	ok("and then it's just a toad", int(e.health) < 30)
	e.queue_free()
	# brood
	e = main.spawn_enemy(spot, spot, 5.0, Color.WHITE, 1.4)
	e.set_meta("looked", true)
	await get_tree().process_frame
	e.health = 30
	T.put(main, e, ["brood"])
	main.player.global_position = spot + Vector3(0, 0, 4)
	safe()
	var before := get_tree().get_nodes_in_group("enemies").size()
	e.health = 14
	await hold(0.3)
	ok("a brood mother calls three", get_tree().get_nodes_in_group("enemies").size() == before + 3)
	e.queue_free()
	# frost
	e = main.spawn_enemy(spot, spot, 5.0, Color.WHITE, 1.4)
	e.set_meta("looked", true)
	await get_tree().process_frame
	T.put(main, e, ["frost"])
	main.player.global_position = e.global_position + Vector3(0, 0, 1.5)
	safe()
	await get_tree().physics_frame
	await get_tree().physics_frame
	ok("frost slows you", main.player.slowed > 0.0)
	e.queue_free()
	# volatile: goes off after it's dead, not before
	e = main.spawn_enemy(spot, spot, 5.0, Color.WHITE, 1.4)
	e.set_meta("looked", true)
	await get_tree().process_frame
	T.put(main, e, ["volatile"])
	main.player.global_position = e.global_position + Vector3(0, 0, 1.2)
	main.player.health = main.player.max_health
	main.player.invuln = 0.0
	e.set_physics_process(false)
	e.die(false)
	main.player.invuln = 0.0
	await hold(1.5)
	ok("a volatile one takes you with it if you stand there", main.player.health < main.player.max_health)
	# wild ones
	main.playtime = 200.0
	var tough := 0
	main.player.global_position = Vector3(-205, 3, 54)     # close enough that they're awake
	safe()
	var sixty: Array = []
	for i in 60:
		var w: Node3D = main.spawn_enemy(Vector3(-205, 4, 48), Vector3(-205, 2, 48), 5.0, Color.WHITE, 1.0)
		w.set_meta("danger", 4)
		sixty.append(w)
	await get_tree().process_frame
	h._season()
	for w in sixty:
		if is_instance_valid(w) and w.has_meta("wild"): tough += 1
	ok("one in seven or so of the rougher foes has something wrong with it", tough >= 1 and tough <= 22, "%d of 60" % tough)
	await hold(1.0)     # the game looks round now and then for who should be awake
	for w in get_tree().get_nodes_in_group("enemies"):
		if w.has_meta("wild"):
			var off: float = w.global_position.distance_to(main.player.global_position)
			if off > 25.0 or not w.can_process(): continue
			var had: int = m.iron
			if w.has_method("die"): w.die(false)
			else: w._die(false)
			await hold(0.2)
			ok("and iron in its gizzard", m.iron > had)
			break

func ring(m):
	var a = main.arena
	gear(6)
	main.arena_won = true
	main.sky_cleared = true
	main.gulper_beaten = true
	for f in ["cave_cleared", "hold_cleared", "flagship_beaten", "jarl_beaten", "forge_beaten", "boss_defeated"]: main.set(f, true)
	main.lease.beaten = true
	await hold(0.7)
	await close()
	ok("a letter from each of them", a.owed().size() == a.GRUDGES.size() - 1, str(a.owed().size()))
	for g in a.GRUDGES:
		var iron0: int = m.iron
		a.call_out(g)
		safe()
		await hold(1.6)
		await close()
		safe()
		var r: Node3D = a.rival
		var here: bool = is_instance_valid(r) and Vector2(r.global_position.x - a.CENTER.x, r.global_position.z - a.CENTER.z).length() < a.R + 1.0 and r.global_position.y > 1.0 and r.global_position.y < 14.0
		var d: int = m.danger_of(r) if is_instance_valid(r) else 0
		var hp := int(r.health) if is_instance_valid(r) else 0
		if g.id == "barnacle":
			r.plates = 0
		if g.id == "jarl" and "ice" in r: r.ice = 0
		var t := 0.0
		while a.active and t < 14.0:
			safe()
			for e in a._ring_foes():
				if is_instance_valid(e) and not e.dead:
					for k in ["hurt", "hurt_timer", "parry_t"]:
						if k in e: e.set(k, 0.0)
					if e.has_node("Guard"): e.get_node("Guard").open = 1.0
					if "dazed" in e: e.dazed = 0.3
					# She turns aside anything from the front unless you catch her open.
					if g.id == "crake" and e == r: e.mode = "open"
					if e.has_method("hit"): e.hit(Vector3.FORWARD, 3)
			for k in 4: await get_tree().physics_frame
			t += 4.0 / 60.0
			if main.state == "dialog": await close()
		ok("%s: comes, falls and pays" % g.name, here and not a.active and int(a.wins.get(g.id, 0)) == 1 and m.iron > iron0, "danger %d, %d health, %d iron, %.0f s" % [d, hp, m.iron - iron0, t])
		if a.active:
			main.player.global_position = Vector3(0, 3, 4)
			await hold(0.3)
	var had: Dictionary = m.grades.duplicate()
	for k in m.TRACKS: m.grades[k] = 0
	ok("the next one's a danger worse", a.level(a.GRUDGES[0]) == 3 and a.level(a.GRUDGES[-1]) == 8, "%d and %d" % [a.level(a.GRUDGES[0]), a.level(a.GRUDGES[-1])])
	for k in m.TRACKS: m.grades[k] = m.MAX_GRADE
	ok("and none of them's ever a pushover", a.level(a.GRUDGES[0]) == m.MAX_GRADE + 2, "danger %d for the best gear there is" % a.level(a.GRUDGES[0]))
	m.grades = had
	ok("none of that ended the game twice", not main.has_node("nothing") and main.boss_defeated)
	# leaving
	a.call_out(a.GRUDGES[3])
	safe()
	await hold(0.4)
	main.player.global_position = Vector3(0, 3, 4)
	await hold(0.4)
	ok("step out of the ring and it's off", not a.active and a._ring_foes().is_empty() and a.rival == null and main.might.base_danger(a.CENTER) == 2)

func signals(h, m):
	main.boss_defeated = true
	h.done = ["pinch", "scold"]
	var was: int = m.danger_at(Vector3(105, 2, -50))
	m.signal_up()
	ok("a signal puts everything up by one", m.danger_at(Vector3(105, 2, -50)) == was + 1)
	ok("and fills the board", h.done.is_empty())
	h.done = ["pinch"]
	m.signal_down()
	m.signal_up()
	ok("but only the first time", h.done == ["pinch"])
	ok("papers pay more", h.pay_iron(h.info("pinch")) == 5)
	m.signal_up()
	m.signal_up()
	m.signal_up()
	ok("three's the most", m.raised == 3)
	main._talk_captain()
	await get_tree().process_frame
	var opts: Array = main.hud.dialog_options
	ok("Brine offers to take them down", main.state == "dialog" and str(opts[-1]).contains("storm signals"), str(opts))
	await close()
	await get_tree().process_frame
	await close()

func keepers(m):
	gear(6)
	m.raised = 0
	var st = main.stair
	st.best = 24
	var seen := []
	for n in [5, 10, 15, 20, 25]:
		st.best = n - 1
		st.floor_n = n - 1
		st.inside = true
		main.in_cave = true
		st._next()
		var iron0: int = m.iron
		var t := 0.0
		while st.phase != "fight" and t < 4.0:
			safe()
			await get_tree().physics_frame
			t += 1.0 / 60.0
		await hold(0.3)
		safe()
		var k: Node3D = st.keeper
		var fine: bool = is_instance_valid(k) and k.has_node("Traits") and k.has_node("Guard") and k.health == st.keeper_top
		var d: int = m.danger_of(k) if fine else 0
		seen.append(d)
		var company: int = st.foes.size()
		t = 0.0
		while st.phase == "fight" and t < 25.0:
			safe()
			for e in st.foes:
				if is_instance_valid(e) and not e.dead:
					for q in ["hurt", "hurt_timer"]:
						if q in e: e.set(q, 0.0)
					m.strike(e, Vector3.FORWARD, 3.0, "charged")
			await get_tree().physics_frame
			await get_tree().physics_frame
			t += 2.0 / 60.0
		ok("floor %d: %s" % [n, st.keeper_of(n)[0]], fine and st.phase == "clear" and m.iron == iron0 + 2 + n / 5 and st.keeper == null, "danger %d, %d in the room, %d iron, %.0f s" % [d, company, m.iron - iron0, t])
	ok("each one's a danger or more worse than the last", seen == [3, 4, 5, 6, 8], str(seen))
	st.leave()
	main.in_cave = false
