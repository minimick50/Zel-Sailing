extends Node
## Plays the Stair: the well, floors, twists, every find, milestones, climbing out,
## falling, checkpoints and a reload.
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
	get_viewport().get_texture().get_image().save_png(SHOTS + "st_" + n + ".png")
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
func clear():
	for f in main.stair.foes:
		if is_instance_valid(f) and not f.dead:
			f.queue_free()
			f.dead = true
	await wait_for(func(): return main.stair.phase == "clear", 3.0)
func _ready():
	pics = OS.get_cmdline_user_args().has("pics")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	if not pics: get_viewport().scaling_3d_scale = 0.3
	await hold(0.4)
	var p = main.player
	var s = main.stair
	p.max_health = 60
	p.health = 60
	p.global_position = s.well_at + Vector3(0, 0.5, 0)
	await hold(0.8)
	check("beside the well, on the ground", p.is_on_floor() and p.global_position.y > 1.5, str(p.global_position))
	check("shut while the fort is held", not act("E  Look down the well"))
	main.fort_freed = true
	check("open once it's free", act("E  Look down the well"))
	await pick(0)
	await hold(0.4)
	check("floor one", s.inside and s.floor_n == 1 and main.in_cave and p.global_position.distance_to(s.ORIGIN) < 12.0, str(s.floor_n))
	await wait_for(func(): return s.phase == "fight", 4.0)
	await hold(0.5)
	check("somebody's in", s.foes.size() >= 2 and s.foes.all(func(f): return f.global_position.y > s.ORIGIN.y - 0.5), "%d" % s.foes.size())
	check("the grille is down", main.objective_text().begins_with("Floor 1") and not act("E  Climb out"), main.objective_text())
	await pic("one")
	await clear()
	check("floor cleared, pot filled", s.phase == "clear" and s.pot == 15 and s.best == 1, "%s %d" % [s.phase, s.pot])
	p.global_position = s.to_global(Vector3(0, 0.4, -9.0))
	main.cam_rig.yaw = 0.0
	await hold(1.1)
	Input.action_press("move_forward")
	await wait_for(func(): return s.to_local(p.global_position).z < -11.5, 4.0)
	Input.action_release("move_forward")
	await hold(0.3)
	await pic("ledge")
	check("through the grille to the ledge", s.to_local(p.global_position).z < -11.0, str(s.to_local(p.global_position)))
	check("a ledge with three things", act("E  Look at the ledge") and main.hud.dialog_options.size() == 4, str(main.hud.dialog_options.size()))
	await pick(0)
	await hold(0.3)
	check("and down again", s.floor_n == 2 and s.phase == "enter" and s.to_local(p.global_position).z > 6.0 and s.boons.size() == 1, str(s.boons))
	# What the finds do.
	s.boons = {}
	for k in ["whet", "whet", "powder", "boots", "feather"]: s.take(k)
	check("whetstone, powder, boots", s.edge() == 2 and s.powder() == 1 and s.pace() > 1.05)
	p.health = 1
	p.invuln = 0.0
	p.roll_timer = 0.0
	p.take_damage(3, Vector3.BACK, true)
	check("the feather gets you up", p.health >= 2 and not s.boons.has("feather") and main.died_timer < 0.0, str(p.health))
	# Every kind of foe, every twist.
	for n in [3, 7]:
		s.floor_n = n - 1
		s._next()
		s._queue = ["gloop", "crab", "spore", "wolf", "bird"] if n == 3 else ["shell", "pirate", "moss", "gun", "biggloop", "rime"]
		s.twist = "vents" if n == 3 else "powder"
		if n == 7: s._dress()
		p.health = 60
		await wait_for(func(): return s.phase == "fight", 4.0)
		await hold(2.2)
		var here = s.foes.filter(func(f): return is_instance_valid(f) and s.to_local(f.global_position).length() < 15.0)
		check("floor %d: they all turn up and stay in" % n, here.size() >= 4, "%d of %d" % [here.size(), s._queue.size()])
		await pic("f%d" % n)
		await clear()
	s.floor_n = 11
	s._next()
	s.twist = "dark"
	s._dress()
	check("lights out", not s.torches[0][0].visible and s.kit.dim < 0.5)
	await hold(0.4)
	await pic("dark")
	# Milestones.
	s.best = 4
	s.floor_n = 4
	s._next()
	var g: int = main.glass
	await wait_for(func(): return s.phase == "fight", 4.0)
	check("floor five has something big", is_instance_valid(s.keeper) and s.keeper.scale.x > 1.3 and s.keeper.has_node("Guard"))
	await hold(0.5)
	await pic("five")
	await clear()
	check("and pays", main.glass == g + 150 and s.best == 5, "%d" % (main.glass - g))
	var hu: int = main.heart_upgrades
	s.best = 9
	s.floor_n = 10
	s.best = 10
	s._mark(10)
	check("ten gives a Vigor Charm", main.heart_upgrades == hu + 1)
	check("you can start again lower", s.starts() == [1, 6, 11], str(s.starts()))
	p.max_health = 60
	p.health = 60
	# Out with the pot.
	s.pot = 80
	g = main.glass
	s._out(1.0)
	await hold(0.6)
	check("climb out with it", main.glass == g + 80 and not s.inside and not main.in_cave and p.global_position.distance_to(s.well_at) < 4.0, str(p.global_position))
	# Falling keeps half.
	s.go_down(6)
	s.pot = 100
	g = main.glass
	await hold(0.2)
	main._respawn()
	await hold(0.4)
	check("falling keeps half", main.glass == g + 50 and not s.inside and s.foes.is_empty() and p.global_position.length() < 200.0, "%d" % (main.glass - g))
	main.save_game()
	main.queue_free()
	await hold(0.3)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await hold(0.5)
	check("a reload remembers how far", main.stair.best == 10 and main.renown.medals.has("further"), str(main.stair.best))
	print("STAIR TEST DONE  %d ok, %d failed" % [ok, bad])
	get_tree().quit()
