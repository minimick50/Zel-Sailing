extends Node
## Plays Rimehold through: seals, wolves, the Jarl, the freezing gun, sea ice,
## the ram, castaways, and a reload of the save.
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var main
var ok := 0
var bad := 0
func check(name_: String, good: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if good else "FAIL", name_, note])
	if good: ok += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func pic(n: String):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "rt_" + n + ".png")
func stand(at: Vector3):
	main.player.global_position = at
	main.player.velocity = Vector3.ZERO
func close():
	var g := 0
	while main.state == "dialog" and g < 60:
		main.hud.dialog_chars = 9999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.favours.process_mode = Node.PROCESS_MODE_DISABLED    # nobody asks for soup
	if not OS.get_cmdline_user_args().has("pics"):
		get_viewport().scaling_3d_scale = 0.3
	await hold(1.0)
	var p = main.player
	var r = main.rimehold
	p.max_health = 40
	p.health = 40
	main.tod = 0.45
	stand(r.POS + Vector3(5.4, 2.2, 6.6))
	await hold(1.0)
	check("on solid snow", p.is_on_floor(), str(p.global_position - r.POS))
	r.talk()
	check("Halla talks", main.state == "dialog")
	await hold(0.3)
	await pic("halla")
	await close()
	# Wolves bite, and a hit freezes them solid.
	var wolves: Array = get_tree().get_nodes_in_group("enemies").filter(func(e): return e.get_script() == r.WolfScript)
	check("three wolves", wolves.size() == 3)
	stand(r.SKERRY + Vector3(0, 2.2, 3.0))
	main.cam_rig.yaw = 0.0
	var hp0: int = p.health
	var sprung := false
	for i in 260:
		await get_tree().physics_frame
		for w in wolves:
			if is_instance_valid(w) and w.mode == "leap": sprung = true
		if i == 120: await pic("wolves")
	check("wolves spring", sprung)
	check("wolves bite", p.health < hp0, "%d -> %d" % [hp0, p.health])
	p.health = 40
	var Chill = load("res://scripts/chill.gd")
	var w0 = wolves[0]
	Chill.put(main, w0, 2.0)
	await get_tree().process_frame
	var at: Vector3 = w0.global_position
	await hold(0.6)
	check("frozen wolf stays put", w0.global_position.distance_to(at) < 0.05 and w0.get_node_or_null("Chill") != null)
	await pic("frozen")
	var wh: int = w0.health
	w0.hurt = 0.0
	w0.hit(Vector3.FORWARD, 1)
	await get_tree().process_frame
	await get_tree().process_frame
	check("shattering hurts more", not is_instance_valid(w0) or w0.dead or w0.health <= wh - 2)
	for w in wolves:
		if is_instance_valid(w) and not w.dead: w._die(false)
	# The three stones.
	for s in r.get_children():
		if s.get_script() != r.SealScript: continue
		for k in 12:
			if s.broken: break
			s.hurt = 0.0
			s.hit(Vector3.FORWARD, 1)
	check("three stones freed", main.rime_seals.size() == 3, str(main.rime_seals))
	# Climb check: every step of the Calving can be jumped.
	stand(r.CALVING + Vector3(0.4, 11.2, -4.2))
	await hold(0.6)
	check("top of the Calving is solid", p.is_on_floor() and p.global_position.y > 10.0, "%.1f" % p.global_position.y)
	# The Jarl.
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get("frozen_crew") == true: e._die(false)
	p.invuln = 0.0
	stand(r.arena + Vector3(0, 0.4, 3.5))
	p.facing = Vector3(0, 0, -1)
	main.cam_rig.yaw = 0.3
	await hold(0.5)
	check("the Jarl rises", r.jarl != null and is_instance_valid(r.jarl))
	await hold(1.2)
	await pic("jarl_rise")
	await hold(1.6)
	var j = r.jarl
	var seen := {}
	var j0: int = j.health
	var pics := {}
	for i in 620:
		await get_tree().physics_frame
		if not is_instance_valid(j) or j.dead: break
		seen[j.mode] = true
		if j.mode == "windup" and not pics.has(1):
			pics[1] = true
			await pic("jarl_windup")
		if j.mode == "stuck" and j.timer < 1.3 and not pics.has(2):
			pics[2] = true
			await pic("jarl_slam")
		if p.health < 12: p.health = 40
		if i == 420: stand(r.arena + Vector3(4.0, 0.4, 6.5))
	check("Jarl sweeps and slams", seen.has("windup") and seen.has("stuck"), str(seen.keys()))
	j.mode = "approach"
	j.hurt = 0.0
	j.health = j0
	j.hit(-j.face, 6)
	var armoured: int = j0 - j.health
	j.mode = "stuck"; j.timer = 2.0; j.hurt = 0.0
	var before: int = j.health
	j.hit(-j.face, 6)
	check("open to blows when stuck", before - j.health > armoured, "%d vs %d" % [before - j.health, armoured])
	j.health = 20; j.hurt = 0.0; j.mode = "sweep"; j.timer = 0.0
	await hold(0.5)
	check("calls wolves when hurt", j.howled and r.called.size() == 2)
	j.hurt = 0.0; j.mode = "stuck"; j.timer = 3.0; j.health = 1
	j.hit(-j.face, 3)
	await hold(0.5)
	await pic("jarl_end")
	await hold(1.2)
	check("beaten and rewarded", main.jarl_beaten and main.weapons.owned.has("Rimelock") and main.state == "dialog")
	await close()
	# The gun, for real.
	main.weapons.select("Rimelock")
	stand(r.POS + Vector3(1.0, 2.2, 2.0))
	var foe = main.spawn_enemy(r.POS + Vector3(1.0, 2.2, -5.0), r.POS, 9.0, Color(0.5, 0.7, 0.4))
	# Noticing you starts it hopping, and it may go clean over the shot, so keep putting that off.
	get_tree().physics_frame.connect(func():
		if is_instance_valid(foe): foe.hop_timer = 99.0)
	main.cam_rig.yaw = 0.0
	main.cam_rig.pitch = -0.17
	Input.action_press("aim")
	await hold(0.7)
	await pic("rimelock")
	Input.action_press("attack")
	await get_tree().physics_frame
	await get_tree().physics_frame
	# The gun listens once a drawn frame, and on a busy machine both of those can fall inside one.
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("attack")
	await hold(0.4)
	check("Rimelock freezes a toad", is_instance_valid(foe) and foe.get_node_or_null("Chill") != null)
	Input.action_release("aim")
	await pic("rimelock_hit")
	if is_instance_valid(foe): foe.queue_free()
	# Ice you can stand on.
	var sh = main.weapons._spawn(main.weapons.spec("Rimelock"), r.POS + Vector3(0, 3, 36), Vector3(0, -1, 0.05))
	await hold(0.4)
	var fl := get_tree().get_nodes_in_group("floes")
	check("sea freezes", fl.size() == 1)
	if fl.size() > 0:
		stand(fl[0].global_position + Vector3(0, 0.8, 0))
		await hold(1.2)
		check("ice holds you up", p.is_on_floor() and not p.swimming, "%.2f" % (p.global_position.y - fl[0].global_position.y))
		await pic("floe")
	# Ram: drift ice and a sloop.
	main.glass = 999
	main.has_ram = true
	main.boat.set_ram(true)
	main.boat.global_position = r.POS + Vector3(0, 0, 60)
	stand(main.boat.global_position + Vector3(0, 1, 0))
	main._board_boat()
	main.boat.anchored = false
	await hold(0.2)
	var f0: Dictionary = r.floes[0]
	f0.node.position = main.boat.global_position + main.boat.forward() * 6.0
	main.boat.speed = 11.0
	var holes: int = main.boat.holes.size()
	await hold(0.8)
	check("ram breaks drift ice", f0.gone > 0.0 and main.boat.holes.size() == holes)
	main.boat.speed = 0.0
	var s = main.SloopScript.new()
	s.main = main
	s.position = main.boat.global_position + main.boat.forward() * 9.0
	main.add_child(s)
	await get_tree().process_frame
	var sh0: int = s.health
	for i in 40:
		main.boat.speed = 10.0
		s.global_position = main.boat.global_position + main.boat.forward() * maxf(9.0 - i * 0.2, 3.0)
		await get_tree().physics_frame
		if main.ram_cool > 0.0: break
	check("ram hurts ships", not is_instance_valid(s) or s.dead or s.health < sh0)
	await pic("ram")
	s.queue_free()
	# Castaway.
	main.lease.mine = {"Home Isle": "fought", "Breezy Isle": "fought"}
	main.boat.speed = 0.0
	main.boat.global_position = Vector3(60, 0, 95)
	await hold(0.2)
	var c = main.castaways
	c.spawn(main.boat.global_position + Vector3(9, 0, -9))
	await hold(0.8)
	main.cam_rig.yaw = main.boat.heading
	await pic("raft")
	main.boat.global_position = c.raft.global_position + Vector3(4, 0, 0)
	main.boat.speed = 0.0
	await hold(0.4)
	check("castaway aboard", c.active(), c.port)
	await pic("passenger")
	main.boat.global_position = c._isle(c.port).pos + Vector3(c._isle(c.port).r * 1.3 + 4.0, 0, 0)
	main.boat.speed = 0.0
	await hold(0.5)
	check("castaway put ashore", not c.active() and main.castaways_saved == 1)
	main.hud.map_open = true
	await hold(0.2)
	await pic("map")
	main.hud.map_open = false
	main.save_game()
	main.queue_free()
	await hold(0.3)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await hold(0.5)
	check("save keeps it all", main.jarl_beaten and main.has_ram and main.rime_seals.size() == 3 and main.castaways_saved == 1 and main.weapons.owned.has("Rimelock"))
	check("gate stays open, no Jarl", main.rimehold.door == null or not is_instance_valid(main.rimehold.door))
	print("[done] ok=%d fail=%d" % [ok, bad])
	get_tree().quit(1 if bad > 0 else 0)
