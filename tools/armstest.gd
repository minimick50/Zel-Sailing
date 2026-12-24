extends Node
## Dev-only: the cutlass, the axe and the lance. What each reaches, how long it takes to
## win with each, what the axe goes through, and where you get them.
const Arms = preload("res://scripts/arms.gd")
const GuardScript = preload("res://scripts/guard.gd")
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func stand(at := Vector3(0, 2.2, 4)):
	var p = main.player
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.knock = Vector3.ZERO
	p.facing = Vector3(0, 0, -1)
	p.attack_timer = 0.0
	p.combo = 0
	p.combo_window = 0.0
	p.invuln = 99.0
func dummy(off: Vector3, hp := 400) -> Node3D:
	var e: Node3D = main.spawn_enemy(main.player.global_position + off, Vector3(0, 2, 0), 9.0, Color.WHITE, 1.0)
	e.set_meta("looked", true)
	e.set_meta("hale", true)
	e.set_meta("danger", 1)
	await get_tree().physics_frame
	await get_tree().physics_frame
	e.set_physics_process(false)
	e.health = hp
	return e
func swings(e: Node3D, secs: float) -> int:
	## Keep swinging for so many seconds; how much came off.
	var p = main.player
	var had: int = e.health
	var home: Vector3 = p.global_position
	var t := 0.0
	while t < secs:
		if p.attack_timer <= 0.0 and p.blow_in < 0.0:
			p.facing = Vector3(0, 0, -1)
			p._attack()
		e.hurt_timer = maxf(e.hurt_timer - 1.0 / 60.0, 0.0)
		await get_tree().physics_frame
		# Kept up with, as you would.
		p.global_position.x = e.global_position.x
		p.global_position.z = e.global_position.z + 1.9
		t += 1.0 / 60.0
	return had - int(e.health)

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.4)
	var m = main.might
	var p = main.player
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.length() < 40.0: e.queue_free()
	await get_tree().process_frame
	ok("you start with a cutlass and nothing to swap to", m.arms == ["Cutlass"] and p.arm == "Cutlass")
	m.next_arm()
	ok("so swapping does nothing", m.arm == "Cutlass")
	m.arms = Arms.ORDER.duplicate()
	var took := {}
	for id in Arms.ORDER:
		m.take_up(id)
		stand()
		await hold(0.3)
		stand()
		var e: Node3D = await dummy(Vector3(0, 0, -1.9))
		took[id] = await swings(e, 6.0)
		e.queue_free()
		# How far.
		var far := 0.0
		for d in [2.6, 3.2, 3.8, 4.4, 5.0, 5.6, 6.2]:
			stand()
			var q: Node3D = await dummy(Vector3(0, 0, -d))
			stand()
			p.set_physics_process(false)
			p.combo = 1
			p._land_blow(false)
			p.set_physics_process(true)
			if q.health < 400: far = d
			q.queue_free()
		took[id + " reach"] = far
	print("      off a toad in six seconds: ", took)
	ok("none of the three is simply better", took.values().filter(func(v): return typeof(v) == TYPE_INT).max() < took.values().filter(func(v): return typeof(v) == TYPE_INT).min() * 1.7)
	ok("the lance reaches much further", took["Whale Lance reach"] >= took["Cutlass reach"] + 1.2)
	# Behind you.
	for id in Arms.ORDER:
		m.take_up(id)
		stand()
		var b: Node3D = await dummy(Vector3(0, 0, 2.0))
		stand()
		p.combo = 3
		p._land_blow(false)
		took[id + " back"] = b.health < 400
		b.queue_free()
		await get_tree().physics_frame
	ok("only the gavel cares what's behind you", took["The Gavel back"] and not took["Cutlass back"] and not took["Boarding Axe back"] and not took["Whale Lance back"])
	# The cutlass moves people, and goes through them.
	m.take_up("Cutlass")
	stand()
	var c: Node3D = await dummy(Vector3(0, 0, -1.8))
	stand()
	p.combo = 3
	var was: Vector3 = c.global_position
	p._land_blow(false)
	for i in 40: await get_tree().physics_frame
	ok("the cutlass's third sends them backwards", c.global_position.distance_to(was) > 1.0, "%.1f m" % c.global_position.distance_to(was))
	c.queue_free()
	stand()
	p._attack(true)
	var bare: Vector3 = p.global_position
	for i in 40: await get_tree().physics_frame
	print("      with nobody in the way: %.1f m" % p.global_position.distance_to(bare))
	stand()
	await get_tree().physics_frame
	var pair: Array = []
	for z in [-2.0, -3.6]: pair.append(await dummy(Vector3(0.2, 0, z)))
	stand()
	p.facing = Vector3(0, 0, -1)
	var from: Vector3 = p.global_position
	p._attack(true)
	# The clock stops for a moment on a good hit, so wait till it's over and not so many ticks.
	for i in 600:
		await get_tree().physics_frame
		if p.rush_t <= 0.0 and p.knock.length() < 0.1: break
	ok("held and let go, it goes through both of them", pair.all(func(e): return not is_instance_valid(e) or e.health < 400) and p.global_position.distance_to(from) > 3.5, "%.1f m, %s" % [p.global_position.distance_to(from), pair.map(func(e): return e.health if is_instance_valid(e) else 0)])
	for e in pair:
		if is_instance_valid(e): e.queue_free()
	# A beat late, and a roll calls it off.
	m.take_up("Boarding Axe")
	stand()
	var a: Node3D = await dummy(Vector3(0, 0, -1.9))
	stand()
	p._attack()
	var at_once: bool = a.health < 400
	await hold(0.3)
	ok("the axe lands a beat after you swing", not at_once and a.health < 400)
	a.health = 400
	a.hurt_timer = 0.0
	stand()
	p._attack()
	p.roll_timer = 0.2
	await hold(0.4)
	ok("and a roll calls it off", a.health == 400)
	a.queue_free()
	# Shields, shells and guards.
	var moss: Node3D = main.spawn_mossguard(Vector3(0, 2.4, 0), Vector3(0, 2, 0), 9.0)
	moss.set_meta("danger", 1)
	await hold(0.2)
	moss.set_physics_process(false)
	moss.face = Vector3(0, 0, 1)
	m.take_up("Cutlass")
	stand(Vector3(0, 2.2, 1.9))
	p.combo = 1
	p._land_blow(false)
	var kept: bool = moss.has_shield
	m.take_up("Boarding Axe")
	moss.hurt = 0.0
	stand(Vector3(0, 2.2, 1.9))
	p.combo = 1
	p._land_blow(false)
	ok("a mossguard's shield stops the sword and not the axe", kept and not moss.has_shield)
	moss.queue_free()
	var worn := {}
	for id in ["Cutlass", "Boarding Axe"]:
		m.take_up(id)
		stand()
		var g: Node3D = await dummy(Vector3(0, 0, -1.9))
		var guard: Node = GuardScript.put(main, g, "Test", 50.0, 3.0)
		stand()
		p.combo = 1
		p._land_blow(false)
		worn[id] = 50.0 - guard.left
		g.queue_free()
		await get_tree().physics_frame
	ok("the axe wears a guard twice as fast", worn["Boarding Axe"] > worn["Cutlass"] * 2.0, str(worn))
	ok("and puts its weight away after", m.weight == 1.0)
	# The lance charge.
	m.take_up("Whale Lance")
	stand(Vector3(0, 2.2, 8))
	await hold(0.3)
	stand(Vector3(0, 2.2, 8))
	p.invuln = 0.0
	var line := []
	for d in [3.0, 5.0]: line.append(await dummy(Vector3(0, 0, -d)))
	stand(Vector3(0, 2.2, 8))
	var z0: float = p.global_position.z
	p._attack(true)
	await hold(0.5)
	ok("a charge goes through the lot", line.all(func(e): return e.health < 400) and z0 - p.global_position.z > 2.0, "%.1f m" % (z0 - p.global_position.z))
	for e in line: e.queue_free()
	# Getting them.
	m.arms = ["Cutlass"]
	m.take_up("Cutlass")
	main.hunts.active = "blunt"
	main.hunts._won(main.hunts.info("blunt"))
	ok("Bosun Blunt leaves his axe", m.arms.has("Boarding Axe") and m.arm == "Boarding Axe" and p.arm == "Boarding Axe")
	main.has_harpoon = true
	main.game_best = {"gildfin": 40}
	main.glass = 300
	main.driftmarket.talk_grett()
	var n := 0
	while main.hud.dialog_page < main.hud.dialog_pages.size() - 1 and n < 20:
		main.hud.dialog_chars = 9999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		n += 1
	main.hud.dialog_chars = 9999.0
	main.hud.dialog_choice = 0
	main.hud.dialog_input(true, 0)
	await hold(0.2)
	ok("Grett sells you the lance once you've landed something", m.arms.has("Whale Lance") and absi(main.glass - 80) <= 6, "%s %d" % [str(m.arms), main.glass])
	var saved: Dictionary = JSON.parse_string(JSON.stringify(m.pack()))
	m.unpack({})
	ok("an old save has just the cutlass", m.arms == ["Cutlass"] and m.arm == "Cutlass")
	m.unpack(saved)
	ok("a new one keeps all three", m.arms.size() == 3 and m.arm == "Whale Lance")
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
