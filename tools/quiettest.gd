extends Node
## Plays the Quiet: Toby, the ride down, air, swimming, wet powder, jellyfish, eels,
## clams, the handbells and gate, the Sexton, flippers and a reload.
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var main
var ok := 0
var bad := 0
var pics := false
func check(name_: String, good: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if good else "FAIL", name_, note])
	if good: ok += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func pic(n: String):
	if not pics: return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(SHOTS + "qt_" + n + ".png")
func pick(c: int):
	## Reads through a dialog and chooses an option at the end.
	var g := 0
	await get_tree().process_frame
	while main.state == "dialog" and g < 80:
		main.hud.dialog_chars = 9999.0
		if main.hud.dialog_page >= main.hud.dialog_pages.size() - 1 and not main.hud.dialog_options.is_empty():
			main.hud.dialog_choice = c
			main.hud.dialog_input(true, 0)
			return
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
func close():
	var g := 0
	while main.state == "dialog" and g < 80:
		main.hud.dialog_chars = 9999.0
		if not main.hud.dialog_options.is_empty(): main.hud.dialog_choice = main.hud.dialog_options.size() - 1
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
func sail(at: Vector3, yaw: float):
	if not main.player.in_boat: main._board_boat()
	main.boat.global_position = at
	main.boat.heading = yaw
	main.boat.speed = 0.0
	main.boat.tow = Vector3.ZERO
	main.cam_rig.yaw = yaw
	main.cam_rig.idle_look = 0.0
	main.cam_rig.snap()
func wait_for(f: Callable, limit: float) -> bool:
	var g := 0.0
	while not f.call() and g < limit:
		await get_tree().process_frame
		g += get_process_delta_time()
	return f.call()
func act(prompt: String) -> bool:
	for it in main.interactables:
		if str(it.prompt).begins_with(prompt) and it.pos.distance_to(main.player.global_position) < it.r and (not it.has("valid") or it.valid.call()):
			it.action.call()
			return true
	return false
func put(p: Vector3):
	main.player.global_position = main.quiet.at(p)
	main.player.velocity = Vector3.ZERO
func _ready():
	pics = OS.get_cmdline_user_args().has("pics")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	if not pics: get_viewport().scaling_3d_scale = 0.3
	await hold(0.5)
	var p = main.player
	var q = main.quiet
	p.max_health = 40
	p.health = 40
	main.hat = "Straw Hat"
	main.hats_owned = ["Straw Hat"]
	sail(q.KETTLE + Vector3(6.0, 0, 0), 0.0)
	await hold(0.4)
	main._leave_boat()
	await hold(0.8)
	check("step aboard the Kettle", p.is_on_floor() and p.global_position.y > 1.1, str(p.global_position - q.KETTLE))
	p.global_position = q.KETTLE + Vector3(-0.6, 1.8, 1.2)
	await hold(0.7)
	check("Toby has something to say", act("E  Talk to Toby"))
	await close()
	check("the bell goes down", act("E  Go down"))
	await hold(0.8)
	check("on the sea bed, helmet on", q.inside and main.in_cave and p.diving and p.is_on_floor() and not main.sun.visible and main.env.fog_density > 0.03, "%.2f" % (p.global_position.y - q.ORIGIN.y))
	check("says what to do", main.objective_text().begins_with("Ring the three handbells"), main.objective_text())
	# Air.
	put(Vector3(0, 0.3, -9))
	q.air = 40.0
	await hold(1.2)
	check("air runs down away from the bell", q.air < 39.6, str(q.air))
	put(q.VENTS[0] + Vector3(0.4, 0.4, 0))
	await hold(1.0)
	check("a vent fills it up", q.air > 50.0, str(q.air))
	put(Vector3(0, 0.3, -9))
	q.air = 0.0
	var hp: int = p.health
	await hold(2.2)
	check("no air hurts", p.health < hp, "%d to %d" % [hp, p.health])
	q.air = q.AIR_MAX
	# Up, twice, from the bed and from the water.
	var y0: float = p.global_position.y
	p.buf_jump = 0.1
	await hold(0.5)
	var y1: float = p.global_position.y
	p.buf_jump = 0.1
	await hold(0.5)
	check("kicks upward in open water", y1 > y0 + 0.5 and p.global_position.y > y1 + 0.3, "%.2f %.2f %.2f" % [y0, y1, p.global_position.y])
	p.global_position.y = q.ORIGIN.y + 10.9
	for k in 6:
		p.buf_jump = 0.1
		await hold(0.12)
	check("but not out of the top", p.global_position.y < q.ORIGIN.y + 12.4, str(p.global_position.y - q.ORIGIN.y))
	# Powder.
	main.weapons.owned = ["Flintlock", "Crossbow"]
	main.weapons.current = "Flintlock"
	main.weapons.cooldown = 0.0
	check("wet powder won't fire", not main.weapons.fire())
	main.weapons.current = "Crossbow"
	main.weapons.cooldown = 0.0
	check("a crossbow will", main.weapons.fire())
	# Jellies.
	var j = get_tree().get_nodes_in_group("jellies")[0]
	j.t = PI * 0.5 / 0.9
	p.global_position = j.global_position + Vector3(0, -0.9, 2.2)
	p.invuln = 0.0
	hp = p.health
	for k in main.might.TRACKS: main.might.grades[k] = 4    # dressed for danger 5
	main.might.carry = 0.0
	j.hit(Vector3(0, 0, -1), 1)
	check("hitting a lit jelly stings", p.health == hp - 1 and j.health == 2, "%d %d" % [p.health, j.health])
	j.t = PI * 1.5 / 0.9
	j.hurt = 0.0
	j.hit(Vector3(0, 0, -1), 2)
	check("a dim one pops", j.dead)
	# Eels.
	var e = get_tree().get_nodes_in_group("morays")[4]
	put(Vector3.ZERO)
	p.global_position = e.global_transform * Vector3(0, -1.9, -1.7)
	p.knock = Vector3.ZERO
	p.velocity = Vector3.ZERO
	p.invuln = 0.0
	hp = p.health
	e.timer = 0.0
	await wait_for(func(): return e.mode in ["lunge", "hang"], 4.0)
	await hold(0.25)
	check("an eel comes out of the window", e.mode in ["lunge", "hang"] and p.health < hp, "%s %d %d" % [e.mode, hp, p.health])
	e.hurt = 0.0
	e.hit(Vector3.ZERO, 9)
	check("and can be seen off", e.dead)
	# A clam.
	var c = null
	for n in q.bed.get_children():
		if n.get_script() == q.ClamScript and n.id == 0: c = n
	var g: int = main.glass
	c.t = 0.0
	c.gape = 0.0
	p.global_position = c.global_position + Vector3(0.3, 0.6, 0.6)
	await hold(1.2)
	check("a pearl, if you're quick", main.glass >= g + 70 and main.quiet_pearls == [0], str(main.quiet_pearls))
	# Houses can be entered.
	put(Vector3(9.6, 0.6, -40.5))
	await hold(0.8)
	check("inside a house, on its floor", p.global_position.y < q.ORIGIN.y + 0.8 and p.global_position.y > q.ORIGIN.y - 0.2, str(p.global_position - q.ORIGIN))
	q.air = 20.0
	await hold(0.4)
	check("with air in it", q.air > 24.0, str(q.air))
	# Bells.
	for i in 3:
		q.bells[i].hit(Vector3.ZERO, 1)
		await hold(0.2)
	check("three bells open the gate", q.rung.size() == 3 and not is_instance_valid(q.gate_wall), str(q.rung))
	await hold(2.3)
	await pic("gate")
	put(Vector3(0, 0.4, -57))
	main.cam_rig.yaw = 0.0
	q.air = q.AIR_MAX
	Input.action_press("move_forward")
	await wait_for(func(): return p.global_position.z < q.ORIGIN.z - 66.0, 5.0)
	Input.action_release("move_forward")
	check("walk through it", p.global_position.z < q.ORIGIN.z - 64.0, str(p.global_position.z - q.ORIGIN.z))
	# The Sexton.
	var s = q.sexton
	check("the church is asleep", s.mode == "asleep" and not s.is_in_group("hittable"))
	put(q.YARD + Vector3(0, 0.4, 8.5))
	await wait_for(func(): return s.mode == "rise", 3.0)
	check("no it isn't", s.mode == "rise")
	await wait_for(func(): return s.mode == "stalk", 5.0)
	check("up and about", main.hud.boss_name == "The Sexton" and s.is_in_group("hittable"))
	p.max_health = 200
	p.health = 200
	hp = s.health
	s.hit(Vector3(0, 0, 1), 5)
	check("shell turns a blade", s.health == hp)
	s.mode = "slam_wind"
	s.timer = 0.5
	p.invuln = 0.0
	hp = p.health
	await wait_for(func(): return s.mode == "stalk", 4.0)
	check("the claw lands", p.health <= hp - 1, "%d %d" % [hp, p.health])
	# Too far, then near.
	s.global_position = q.at(q.YARD + Vector3(-8, 0, -8))
	s.mode = "stalk"
	s.timer = 9.0
	var far = q.yard_bells[0]
	far.rest = 0.0
	far.hit(Vector3.ZERO, 1)
	check("a far bell only makes it flinch", s.mode == "stalk", s.mode)
	var near_ = q.yard_bells[2]
	near_.rest = 0.0
	near_.hit(Vector3.ZERO, 1)
	check("a near one is more than it can stand", s.mode == "stunned", s.mode)
	await pic("stunned")
	s.hurt = 0.0
	hp = s.health
	s.hit(Vector3(0, 0, 1), 3)
	check("now it can be hurt", s.health == hp - 3)
	near_.hit(Vector3.ZERO, 1)
	check("a bell needs a rest", not near_.ready_to_ring())
	s.hurt = 0.0
	s.hit(Vector3(0, 0, 1), int(s.health) - s.MAX_HP / 2)
	check("half way", s.second)
	s.mode = "toll"
	s.tolls = 2
	s.timer = 0.0
	p.invuln = 0.0
	put(q.YARD + Vector3(-2, 0.1, -2))
	await wait_for(func(): return not s.rings.is_empty(), 3.0)
	check("its own bell sends out rings", s.rings.size() >= 1)
	await wait_for(func(): return s.mode != "toll", 8.0)
	s.mode = "stunned"
	s.timer = 5.0
	s.hurt = 0.0
	s.hit(Vector3(0, 0, 1), 60)
	check("evicted", s.dead and main.quiet_beaten and main.hats_owned.has("Diver's Helm"))
	await hold(2.6)
	await pic("won")
	check("a chest where it stood", main.get_tree().get_nodes_in_group("chests").any(func(x): return x.global_position.distance_to(q.at(q.YARD)) < 2.0))
	# Home again.
	put(Vector3(0, 0.4, 5.0))
	await hold(0.5)
	check("ride the bell up", act("E  Ride the bell up"))
	await hold(0.8)
	check("back on the Kettle, own hat, own sky", not q.inside and not main.in_cave and main.sun.visible and p.is_on_floor() and p.global_position.distance_to(q.KETTLE) < 6.0 and main.env.fog_density < 0.02, str(p.global_position - q.KETTLE))
	p.global_position = q.KETTLE + Vector3(-0.6, 1.8, 1.0)
	await hold(0.4)
	act("E  Talk to Toby")
	await close()
	check("flippers", main.has_fins)
	main.save_game()
	main.queue_free()
	await hold(0.3)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await hold(0.5)
	check("a reload remembers", main.quiet_beaten and main.has_fins and main.quiet_pearls == [0] and main.quiet.sexton == null and main.renown.medals.has("deep"))
	print("QUIET TEST DONE  %d ok, %d failed" % [ok, bad])
	get_tree().quit()
