extends Node
## Dev-only: the smithy and the Underforge. The locked door, the hammers, the pours,
## the quench tanks, the Foreman from first word to last, and what he leaves.
var main
var f
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func close(pick := -1):
	var g := 0
	while main.state == "dialog" and g < 80:
		main.hud.dialog_chars = 9999.0
		if main.hud.dialog_page >= main.hud.dialog_pages.size() - 1 and not main.hud.dialog_options.is_empty():
			main.hud.dialog_choice = pick if pick >= 0 else main.hud.dialog_options.size() - 1
			main.hud.dialog_input(true, 0)
			await get_tree().process_frame
			return
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
func gear(g: int):
	for k in main.might.TRACKS: main.might.grades[k] = g
	main.might.dress()
func put(lp: Vector3):
	main.player.global_position = f.to_global(lp)
	main.player.velocity = Vector3.ZERO
func safe():
	main.player.health = main.player.max_health
	main.player.invuln = 9.0
func bare():
	main.player.health = main.player.max_health
	main.player.invuln = 0.0

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.3)
	f = main.underforge
	var which := OS.get_cmdline_user_args()
	if which.is_empty() or "smith" in which: await smith()
	if which.is_empty() or "way" in which: await way()
	if which.is_empty() or "boss" in which: await boss()
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func smith():
	var s = main.smithy
	var m = main.might
	main.player.global_position = s.POS + Vector3(2.0, 3.0, 5.0)
	await hold(1.2)
	ok("you can stand on Clinker's Rock", main.player.is_on_floor() and main.player.global_position.y > 1.0, str(main.player.global_position))
	ok("and it's on the chart now", main.visited.has("Clinker's Rock"))
	m.iron = 9
	main.glass = 400
	s.talk() if s.has_method("talk") else s._talk()
	ok("Ma Clinker answers", main.state == "dialog")
	await close()
	await close()
	s._make("coat")
	await get_tree().process_frame
	ok("she makes you a coat", m.grade("coat") == 1 and m.iron == 7 and main.glass == 360, "%d iron, %d doubloons" % [m.iron, main.glass])
	ok("and you're wearing it", main.player.coat_level == 1)
	await close()
	await close()
	var c: Node = null
	for q in get_tree().get_nodes_in_group("chests") if get_tree().has_group("chests") else main.get_children():
		if "chest_id" in q and q.chest_id == "clinker": c = q
	var iron0: int = m.iron
	if c != null: main.on_chest_opened(c)
	ok("the chest by the forge has iron in it", c != null and m.iron == iron0 + 3)

func way():
	gear(0)
	main._try_forge()
	ok("the iron door is too hot in a sailor's coat", not main.in_cave)
	gear(f.COAT_NEEDED)
	main._try_forge()
	await hold(0.4)
	ok("a mail-lined one will do", main.in_cave and main.player.global_position.distance_to(f.to_global(Vector3(0, 0, 2.5))) < 2.0)
	ok("it's danger 5 down here", main.might.danger_here() == 5)
	# Every hammer comes down, and flattens what's under it.
	safe()
	put(Vector3(0, 0.3, -14.0))
	for e in get_tree().get_nodes_in_group("enemies"): if e.global_position.distance_to(f.global_position) < 120.0: e.set_physics_process(false)
	var down := {}
	var t := 0.0
	while t < 5.2:
		await get_tree().process_frame
		t += get_process_delta_time()
		for i in f.hammers.size():
			if f.hammers[i].down: down[i] = true
	ok("all nine hammers fall", down.size() == 9, str(down.size()))
	bare()
	put(Vector3(0, 0.3, f.ROWS[0]))
	t = 0.0
	while main.player.health == main.player.max_health and t < 5.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	var lp: Vector3 = f.to_local(main.player.global_position)
	ok("stand under one and it hurts, then lets you go", main.player.health < main.player.max_health and main.player.health > 0 and absf(lp.z - f.ROWS[0]) > 1.3, "%.1f s, left at z %.1f" % [t, lp.z])
	# There is a gap to walk each row in.
	var gaps := 0
	for c in 3:
		var h: Dictionary = f.hammers[c]
		var best := 0.0
		var run := 0.0
		for k in 200:
			var kk := fmod(k * 0.05 + h.off, f.HANG + f.SHIVER + f.DROP + f.REST + f.CLIMB)
			run = run + 0.05 if kk < f.HANG + f.SHIVER * 0.8 or kk > f.HANG + f.SHIVER + f.DROP + f.REST + f.CLIMB * 0.6 else 0.0
			best = maxf(best, run)
		if best >= 1.6: gaps += 1
	ok("and each leaves time to run through", gaps == 3)
	# The melt.
	safe()
	put(Vector3(0, 0.3, -48.0))
	await hold(0.5)
	bare()
	put(Vector3(4.0, 0.3, -56.0))
	await hold(1.2)
	lp = f.to_local(main.player.global_position)
	ok("the melt burns and puts you back on the edge", main.player.health < main.player.max_health and lp.z > -51.5 and lp.y > -0.3, str(lp.round()))
	# The wheels: only some pairs do it, and it can't be stuck.
	safe()
	ok("one sluice is already running", f.sluices == [false, true, false])
	var sets := [[0, 1], [1, 2], [0, 1, 2]]
	var solved := {}
	for start in 8:
		for way_ in 8:
			var s: Array = [bool(start & 1), bool(start & 2), bool(start & 4)]
			for w in 3:
				if way_ & (1 << w):
					for i in sets[w]: s[i] = not s[i]
			if s == [true, true, true]: solved[start] = true
	ok("there's a way from wherever you leave it", solved.size() == 8)
	var hub := Node3D.new()
	f.add_child(hub)
	f._turn(hub, sets[0])
	ok("the wrong wheel doesn't do it", not main.forge_bridge, str(f.sluices))
	f._turn(hub, sets[0])
	f._turn(hub, sets[0])
	f._turn(hub, sets[1])
	if not main.forge_bridge: f._turn(hub, sets[2])
	if not main.forge_bridge: f._turn(hub, sets[1])
	if not main.forge_bridge: f._turn(hub, sets[0])
	print("      sluices ", f.sluices, " bridge ", main.forge_bridge)
	ok("three pours raise the bridge", main.forge_bridge)
	await hold(3.4)
	put(Vector3(0, 0.6, -56.0))
	await hold(0.6)
	lp = f.to_local(main.player.global_position)
	ok("which holds you", lp.y > -0.2 and main.player.is_on_floor(), str(lp))
	main.exit_forge()
	await hold(1.0)
	ok("and the way out puts you on Emberwick", not main.in_cave and main.player.is_on_floor() and main.player.global_position.distance_to(main.EMBER_POS) < 16.0, str(main.player.global_position.round()))

func boss():
	gear(4)
	main.enter_forge()
	safe()
	put(Vector3(0, 0.3, -78.5))
	await hold(0.4)
	ok("the shutter drops and he's there", f.fight == "on" and is_instance_valid(f.boss))
	var b = f.boss
	var modes := {}
	var most := 0
	var t := 0.0
	var vented := false
	# He picks as he likes, so give him long enough to have liked everything.
	while is_instance_valid(b) and (t < 26.0 or t < 75.0 and not ["walk", "slam", "sweep", "toss", "charge", "vent"].all(func(k): return modes.has(k))):
		await get_tree().physics_frame
		t += 1.0 / 60.0
		safe()
		modes[b.mode] = true
		most = maxi(most, b.marks.size())
		if b.mode == "vent" and b.guard.open > 0.0: vented = true
		var c: Vector3 = f.to_global(Vector3(sin(t * 0.7) * 6.0, 0.3, -86.0 + cos(t * 0.7) * 6.0))
		main.player.global_position.x = c.x
		main.player.global_position.z = c.z
	ok("he does every job on the list", ["walk", "slam", "sweep", "toss", "charge", "vent"].all(func(k): return modes.has(k)), str(modes.keys()))
	ok("fire runs out from the hammer", most >= 10, "%d marks at once" % most)
	ok("and he has to stop for steam", vented)
	ok("he stays in his hall", b.global_position.distance_to(f.to_global(f.den_at)) < 12.5 and absf(b.global_position.y - f.global_position.y) < 0.6)
	# The quench.
	b.mode = "walk"
	b.timer = 5.0
	b.guard.open = 0.0
	b.guard.left = b.guard.most
	var tk: Dictionary = f.tanks[0]
	b.global_position = f.to_global(tk.spot)
	var hp: int = b.health
	f._douse(tk)
	for i in 36:
		await get_tree().physics_frame
		if b.dazed <= 0.0: b.global_position = f.to_global(tk.spot)     # and he stands there and takes it
	safe()
	ok("cold water breaks his guard", b.guard.open > 0.0 and b.dazed > 0.0 and b.health == hp - 3, "open %.2f dazed %.2f health %d was %d" % [b.guard.open, b.dazed, b.health, hp])
	ok("the tank needs time to fill", tk.full > 0.0)
	b.dazed = 1.5
	b.guard.open = 0.0
	b.quench()
	ok("and it works on him when he's only walked into something", b.guard.open > 0.0, "%.2f" % b.guard.open)
	b.dazed = 0.0
	# How long he lasts against somebody who's ready for him.
	b.dazed = 0.0
	b.guard.open = 0.0
	b.guard.left = b.guard.most
	b.health = b.MAX_HP
	var n := 0
	var helpers := 0
	while is_instance_valid(b) and not b.dead and n < 500:
		n += 1
		b.hurt = 0.0
		main.might.strike(b, Vector3.FORWARD, [1.0, 1.0, 2.0][n % 3], ["cut", "cut", "spin"][n % 3])
		safe()
		for i in 9: await get_tree().physics_frame
		helpers = maxi(helpers, get_tree().get_nodes_in_group("enemies").filter(func(e): return e.get_script().resource_path.ends_with("apprentice.gd") and e.global_position.distance_to(f.to_global(f.den_at)) < 14.0).size())
	ok("he's a proper fight in matching gear", n >= 35 and n <= 140, "%d plain swings" % n)
	ok("and calls for help at half", helpers >= 2, str(helpers))
	await hold(0.5)
	ok("beating him counts", main.forge_beaten and main.has_regulator and f.fight == "done")
	await hold(6.5)
	ok("and there's a word about it", main.state == "dialog")
	await close()
	# What he leaves.
	var saw := false
	main.player.global_position = f.to_global(Vector3(0, 0.3, -86))
	for q in get_tree().get_nodes_in_group("hittable"): pass
	var br: Node = null
	for q in get_tree().get_nodes_in_group("hittable"):
		if q.get_script() and q.get_script().resource_path.ends_with("brazier.gd") and not q.lit: br = q
	if br != null:
		main.hitting_shot = main.player.blaze
		br.hit(Vector3.FORWARD, 1)
		main.hitting_shot = null
		saw = br.lit
	ok("the regulator's fire lights a brazier", saw)
	# And the same through a real charged spin, from a real pair of hands.
	main.player.global_position = Vector3(0, 3, 4)
	await hold(0.6)
	var toad: Node3D = main.spawn_enemy(main.player.global_position + Vector3(0, 0.3, -3.6), Vector3(0, 2, 0), 5.0, Color.WHITE, 1.0)
	toad.set_meta("looked", true)
	await get_tree().physics_frame
	toad.set_physics_process(false)
	main.player._attack(true)
	await hold(0.5)
	ok("a charged spin with it reaches a toad 3.6 away and doesn't trip", (not is_instance_valid(toad) or toad.dead) and main.hitting_shot == null)
	main.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://seaward_trials_save.json"))
	ok("all of it's in the save", d.get("forge_beaten") == true and d.get("has_regulator") == true and d.has("might") and d.has("hunts") and d.has("grudges"))
