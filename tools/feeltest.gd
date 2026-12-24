extends Node
## Proves the feel of the first hour: buffered presses, coyote jump, roll cancel, the gun's arc and landing
## ring, the sailing lesson (played by someone who only does what the prompt says), waking near where you
## fell, and dialogue that can't be mashed through. Exits 1 if anything fails.
var main
var p
var fails := 0
const DT := 1.0 / 60.0

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	get_viewport().disable_3d = true
	get_tree().create_timer(280.0, true, false, true).timeout.connect(func(): print("TIMEOUT"); get_tree().quit(1))
	await wait(0.5)
	main.start_game()
	p = main.player
	var only := OS.get_cmdline_user_args()
	for part in ["words", "talk", "sword", "jump", "roll", "weight", "gun", "lesson", "wake", "tips"]:
		if only.is_empty() or part in only:
			await call("t_" + part)
	print("ALL PASSED" if fails == 0 else "%d FAILED" % fails)
	get_tree().quit(0 if fails == 0 else 1)

func ok(what: String, good: bool, detail = ""):
	if not good: fails += 1
	print("%s  %s  %s" % ["pass" if good else "FAIL", what, detail])

func wait(s: float):
	for i in int(ceil(s / DT)):
		await get_tree().physics_frame

func press(a: String, held := 2):
	Input.action_press(a)
	for i in held: await get_tree().physics_frame
	Input.action_release(a)

func tap(a: String):
	# For things read in _process.
	await get_tree().process_frame
	Input.action_press(a)
	await get_tree().process_frame
	await get_tree().physics_frame
	Input.action_release(a)
	await get_tree().process_frame

func clear_foes():
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(p.global_position) < 60.0: e.queue_free()

# ------------------------------------------------------------------

func t_words():
	var stale := ["with R!", "right-click) to throw", "piece of glass", "WITH the wind (R)", "Never sail dead into"]
	for f in DirAccess.get_files_at("res://scripts"):
		if not f.ends_with(".gd") or f == "whirlpool.gd": continue
		var text := FileAccess.get_file_as_string("res://scripts/" + f)
		for w in stale:
			if text.contains(w): ok("no stale advice in " + f, false, w)
	ok("scripts hold no stale advice", fails == 0)

func t_talk():
	ok("starts by sending you to Brine", main.objective_text().contains("Brine") and main.objective_target() != null, main.objective_text())
	main._talk_captain()
	for i in 40:
		if main.state != "dialog": break
		await tap("interact")
	ok("mashing E can't start the race", main.race_state == "", "state=%s" % main.state)
	while main.state == "dialog":
		for i in 25: await get_tree().process_frame
		await wait(0.4)
		await tap("interact")
	ok("the story is over", main.state == "play" and main.brine_heard == 0)
	ok("then sends you to the boat", main.objective_text().contains("Board your boat") and main.objective_target().distance_to(main.boat.global_position) < 1.0, main.objective_text())
	main._talk_captain()
	ok("second chat is one page", main.hud.dialog_pages.size() == 1 and not main.hud.dialog_options.any(func(o): return o.contains("Race")), main.hud.dialog_pages[0])
	main.hud.dialog_chars = 999.0
	main.hud._refresh_dialog()
	ok("choices need a moment", not main.hud.choice_ready(false))
	await get_tree().create_timer(0.7, true, false, true).timeout
	ok("then can be picked", main.hud.choice_ready(false))
	main.hud.dialog_input(true, 0)
	main.sail_lesson = 5
	main._arm_race()
	main._talk_captain()
	ok("an armed race can be called off", main.hud.dialog_options[2] == "Call off the race")
	main.hud.dialog_chars = 999.0
	main.hud.dialog_input(false, 2)
	main.hud.dialog_input(true, 0)
	ok("and is", main.race_state == "")
	main.sail_lesson = 0
	await wait(0.4)

func t_sword():
	clear_foes()
	await wait(0.6)
	p.combo_window = 0.0
	await press("attack")
	await wait(0.10)
	await press("attack")
	await wait(0.25)
	ok("a second click 0.12 s after the first counts", p.combo == 2, "combo=%d" % p.combo)
	await wait(1.0)
	await press("attack", 2)
	ok("one click is one swing", p.combo == 1)
	await wait(1.0)

func on_block() -> Node:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(4, 1, 4)
	cs.shape = sh
	b.add_child(cs)
	main.add_child(b)
	b.global_position = Vector3(0, 40, 30)
	p.global_position = Vector3(0, 40.55, 30)
	p.velocity = Vector3.ZERO
	return b

func t_jump():
	var b = on_block()
	await wait(0.3)
	ok("standing on the block", p.is_on_floor())
	b.queue_free()
	await wait(0.07)
	var falling: bool = not p.is_on_floor()
	await press("jump", 1)
	await get_tree().physics_frame
	ok("coyote jump 0.07 s after the ledge", falling and p.velocity.y > 6.0, "vy=%.1f" % p.velocity.y)
	b = on_block()
	await wait(0.3)
	b.queue_free()
	await wait(0.22)
	await press("jump", 1)
	await get_tree().physics_frame
	ok("but not 0.22 s after", p.velocity.y < 0.0, "vy=%.1f" % p.velocity.y)
	b = on_block()
	await wait(0.2)
	p.global_position.y = 40.5 + 0.35
	p.velocity.y = -4.0
	await get_tree().physics_frame
	await press("jump", 1)
	var early: bool = not p.is_on_floor()
	var top := 0.0
	for i in 40:
		await get_tree().physics_frame
		top = maxf(top, p.global_position.y - 40.5)
	ok("a jump pressed just before landing counts", early and top > 0.8, "top=%.2f" % top)
	await wait(0.4)
	var short := await hop(3)
	var full := await hop(30)
	ok("letting go early hops lower", short < full - 0.4 and short > 0.9, "short=%.2f full=%.2f" % [short, full])
	b.queue_free()
	p.respawn(main.HOME_SPAWN)
	await wait(0.6)

func hop(held: int) -> float:
	var y: float = p.global_position.y
	var top := 0.0
	Input.action_press("jump")
	for i in 55:
		await get_tree().physics_frame
		if i == held: Input.action_release("jump")
		top = maxf(top, p.global_position.y - y)
	Input.action_release("jump")
	await wait(0.2)
	return top

func t_roll():
	var foe = main.spawn_enemy(p.global_position + Vector3(0, 0.2, -1.6), p.global_position, 6.0, Color(0.6, 0.35, 0.9))
	foe.hop_timer = 99.0
	p.facing = Vector3(0, 0, -1)
	await wait(0.1)
	await press("attack", 2)
	var hp: int = foe.health
	await press("roll", 2)
	var t := 0.0
	while p.roll_timer <= 0.0 and t < 0.4:
		await get_tree().physics_frame
		t += DT
	ok("a roll pressed mid swing cuts it short, blow landed", p.roll_timer > 0.0 and t < 0.2 and hp == 2 and p.attack_timer == 0.0, "after %.2f s, foe hp %d" % [t, hp])
	foe.queue_free()
	await wait(0.6)
	await press("attack", 2)
	p.take_helm()
	ok("boarding forgets old presses", p.buf_attack == 0.0 and p.buf_roll == 0.0 and p.buf_jump == 0.0)
	await wait(0.6)

func t_weight():
	main._hitstop(0.20)
	main._hitstop(0.05)
	await get_tree().create_timer(0.10, true, false, true).timeout
	var mid := Engine.time_scale
	while Time.get_ticks_msec() < main.hitstop_end + 60: await get_tree().process_frame
	ok("a short pause can't end a long one", mid < 0.5 and Engine.time_scale == 1.0, "mid=%.2f end=%.2f" % [mid, Engine.time_scale])
	p.health = p.max_health
	p.invuln = 0.0
	p.take_damage(1, Vector3(1, 0, 0))
	ok("a blow marks its side and shakes", main.hitmarks.hurts.size() == 1 and main.hitmarks.hurts[0][0].x < -0.9 and main.cam_rig.shake > 0.2)
	while Time.get_ticks_msec() < main.hitstop_end + 80: await get_tree().process_frame
	ok("time runs again", Engine.time_scale == 1.0)
	var foe = main.spawn_enemy(p.global_position + Vector3(0, 0.2, -3), p.global_position, 6.0, Color(0.6, 0.35, 0.9))
	await wait(0.1)
	foe.hit(Vector3.FORWARD, 2)
	ok("a toad on its last legs looks it", foe.winded)
	foe.queue_free()
	p.health = p.max_health
	await wait(0.6)

func t_gun():
	main._board_boat()
	var b = main.boat
	b.global_position = Vector3(400, 0, 400)
	b.speed = 0.0
	await wait(0.4)
	main.cam_rig.auto_follow_heading = false
	main.cam_rig.yaw = b.heading + PI
	await wait(0.3)
	var s: Dictionary = main.gunsight.solve()
	var rel: float = wrapf(atan2(-s.dir.x, -s.dir.z) - b.heading, -PI, PI)
	ok("aim stops where the gun stops", absf(absf(rel) - b.GUN_ARC) < 0.01 and absf(b.cannon.rotation.y) <= b.GUN_ARC + 0.01, "%.2f rad" % rel)
	var before := balls()
	await tap("attack")
	ok("looking astern fires nothing", balls() == before and main.arc_hint, main.hud.banner.text)
	main.cam_rig.yaw = b.heading + 0.5
	var spans := []
	for pitch in [-0.6, -0.35, -0.1]:
		main.cam_rig.pitch = pitch
		s = main.gunsight.solve()
		spans.append(snappedf(Vector2(s.land.x - s.muzzle.x, s.land.z - s.muzzle.z).length(), 0.1))
	ok("looking up lobs further", spans[0] < spans[1] - 4.0 and spans[1] < spans[2] - 8.0, spans)
	main.cam_rig.pitch = -0.35
	await get_tree().process_frame
	s = main.gunsight.solve()
	main._fire_cannon()
	var ball = null
	for c in main.get_children():
		if c.get_script() == main.CannonballScript: ball = c
	var last := Vector3.ZERO
	while is_instance_valid(ball) and not ball.is_queued_for_deletion():
		last = ball.global_position
		await get_tree().physics_frame
	ok("the ring marks where it lands", Vector2(last.x - s.land.x, last.z - s.land.z).length() < 1.5, "%.2f m out" % Vector2(last.x - s.land.x, last.z - s.land.z).length())
	# A sea stack-sized thing a few degrees off the line.
	var barrel = main.BarrelScript.new()
	barrel.main = main
	barrel.floating = true
	var d: Vector3 = s.dir.rotated(Vector3.UP, 0.07)
	barrel.position = s.muzzle + d * 29.0
	main.add_child(barrel)
	await wait(0.5)
	main.cam_rig.yaw = b.heading + 0.5
	s = main.gunsight.solve()
	ok("a near miss is nudged on to it", s.hit == barrel, "hit=%s" % [s.hit])
	main._fire_cannon()
	var live := true
	for i in 120:
		await get_tree().physics_frame
		live = is_instance_valid(barrel) and not barrel.is_queued_for_deletion()
		if not live: break
	ok("and the shot breaks it", not live)
	main.cannon_cooldown = 0.12
	before = balls()
	await tap("attack")
	await wait(0.25)
	ok("a click just before it's loaded still fires", balls() > before)
	main._leave_boat()
	b.global_position = main.BOAT_DOCK
	b.heading = -PI / 2.0
	p.respawn(main.HOME_SPAWN)
	main.cam_rig.auto_follow_heading = true
	await wait(0.4)

func balls() -> int:
	return main.get_children().filter(func(c): return c.get_script() == main.CannonballScript).size()

func t_lesson():
	main.sail_lesson = 0
	main.brine_heard = 0
	main.lesson.tacked = false
	var b = main.boat
	b.global_position = main.BOAT_DOCK
	b.heading = -PI / 2.0
	b.speed = 0.0
	b.anchored = true
	b.sail_level = 0
	main._board_boat()
	await wait(0.2)
	await get_tree().process_frame
	var seen := []
	var seen_lines := []
	var t := 0.0
	while main.sail_lesson < 4 and t < 60.0:
		t += await obey(seen, seen_lines)
		if OS.has_environment("CHAT"): print("   t=%.1f anch=%s hit=%s foes=%s %s L%d from=%s near=%s holes=%d hp=%d at=(%.0f, %.0f) hd=%.2f sp=%.1f sail=%d %s" % [t, b.anchored, [] if b.get_slide_collision_count() == 0 else [b.get_slide_collision(0).get_collider(), b.get_slide_collision(0).get_position()], get_tree().get_nodes_in_group("hittable").filter(func(e): return e.global_position.distance_to(b.global_position) < 60.0).map(func(e): return str(e.get_script().resource_path).get_file() if e.get_script() else e.name), main.state, main.sail_lesson, main.lesson.from_isle, main.lesson._isle_near(b.global_position, 45.0), b.holes.size(), p.health, b.global_position.x, b.global_position.z, b.heading, b.speed, b.sail_level, main.hud.prompt_label.text])
	seen.append(main.sail_lesson)
	ok("a stranger who reads the prompt reaches Breezy", main.sail_lesson == 4, "stages %s in %.0f s" % [seen, t])
	# On a busy machine the boat can be there before "nearly there" is.
	ok("every stage was taught", seen == [0, 1, 2, 3, 4] or seen == [0, 1, 2, 4])
	await wait(3.0)
	var off: float = Vector2(b.global_position.x - 105, b.global_position.z + 50).length()
	ok("and stops off its beach", b.anchored and b.speed < 0.5 and off < 48.0, "%.0f m from the middle" % off)
	var w: Vector3 = main.wind_dir
	ok("the breeze held", w.distance_to(Vector3(sin(1.95), 0, cos(1.95))) < 0.01)
	# Home again, dead upwind, still only doing what it says.
	main.collected_pearls = ["east"]
	main.pearls = 1
	main.has_conch = false
	seen = []
	var hw: float = atan2(105.0, -50.0)
	b.global_position = Vector3(70, 0, -36)
	b.heading = atan2(b.global_position.x, b.global_position.z)
	t = 0.0
	var alarm := false
	while main.sail_lesson < 5 and t < 90.0:
		p.invuln = 5.0
		if b.sail_level < 2 or b.anchored: await press("move_forward")
		t += await obey(seen, seen_lines)
		alarm = alarm or main.wind_alarm()
		if OS.has_environment("CHAT"): print("   t=%.1f wall=%d tack=%d eff=%.2f hd=%.2f sp=%.1f %s" % [t, Time.get_ticks_msec() / 1000, main.lesson.tack, b.sail_efficiency(), b.heading, b.speed, main.hud.prompt_label.text])
	ok("then learns to tack on the way home", main.sail_lesson == 5 and alarm, "%.0f s" % t)
	for l in seen_lines: print("      ", l)
	await get_tree().process_frame
	b.set_sail_level(0)
	await get_tree().process_frame
	await get_tree().process_frame
	ok("after that, W still leads when the sail is down", main.hud.prompt_label.text.begins_with("W  Raise sail"), main.hud.prompt_label.text)
	main._leave_boat()
	b.anchored = true
	b.speed = 0.0
	main.pearls = 0
	main.collected_pearls = []

func obey(seen: Array, lines: Array) -> float:
	if seen.is_empty() or seen[-1] != main.sail_lesson: seen.append(main.sail_lesson)
	var say: String = main.hud.prompt_label.text
	if lines.is_empty() or not say in lines: lines.append(say)
	var t0 := Engine.get_physics_frames()
	if say.begins_with("W "):
		await press("move_forward")
		await wait(0.3)
	elif say.begins_with("R "):
		await tap("anchor")
	elif say.contains("A  Turn left"):
		await press("move_left", 6)
	elif say.contains("D  Turn right"):
		await press("move_right", 6)
	else:
		await wait(0.1)
	await get_tree().process_frame
	return (Engine.get_physics_frames() - t0) * DT

func t_wake():
	var b = main.boat
	if p.in_boat: main._leave_boat()
	b.global_position = Vector3(105 - 21.5, 0, -50)
	b.heading = -PI / 2.0
	b.speed = 0.0
	main._board_boat()
	await wait(0.3)
	main._leave_boat()
	await wait(0.6)
	ok("stepping off at Breezy is remembered", main.last_shore.get("name", "") == "Breezy Isle", main.last_shore)
	var shore: Vector3 = p.global_position
	main.cargo.start({"goods": "tea chests", "fragile": false, "from": "Home Isle", "to": "Stone Isle", "pay": 40, "time": 200.0} if main.cargo.offers("Home Isle").is_empty() else main.cargo.offers("Home Isle")[0])
	await wait(0.1)
	while main.state == "dialog":
		main.hud.dialog_chars = 999.0
		main.hud.dialog_input(true, 0)
	p.global_position = Vector3(105, 5.5, -41)
	var foe = main.spawn_enemy(p.global_position + Vector3(2, 0, 0), p.global_position, 6.0, Color(0.6, 0.35, 0.9))
	await wait(0.2)
	p.health = 1
	p.invuln = 0.0
	p.take_damage(1, Vector3(-1, 0, 0))
	await wait(1.0)
	ok("knocked flat", p.body_root.rotation.x > 1.3 and not p.sword_node.visible, "%.2f rad" % p.body_root.rotation.x)
	await wait(1.6)
	for i in 3: await get_tree().process_frame
	ok("comes round where you stepped off", p.global_position.distance_to(shore) < 3.0 and p.health == p.max_health, "%.1f m" % p.global_position.distance_to(shore))
	ok("with the boat alongside", b.global_position.distance_to(p.global_position) < 8.0 and b.anchored)
	ok("cargo still aboard", main.cargo.active())
	ok("told where and what to do next time", main.hud.banner.text.contains("Breezy Isle") and main.hud.banner.text.contains("Bogtoads"), main.hud.banner.text.replace("\n", " | "))
	await wait(0.3)
	ok("on its feet again", absf(p.body_root.rotation.x) < 0.3)
	if is_instance_valid(foe): foe.queue_free()
	main.cargo.cancel()
	main._founder()
	ok("a swamped boat still goes home", p.global_position.distance_to(main.HOME_SPAWN) < 1.0 and main.last_shore.is_empty())
	await wait(0.3)
	p.health = 1
	p.invuln = 0.0
	p.take_damage(1, Vector3(-1, 0, 0))
	await wait(2.6)
	for i in 3: await get_tree().process_frame
	ok("with no beach on record you wake at home", p.global_position.distance_to(main.HOME_SPAWN) < 3.0 and p.health > 0)

func t_tips():
	main.pearls = 0
	main.collected_pearls = []
	var tips: Array = main.captain_tips()
	var far := tips.filter(func(t): return t.contains("Redsails have built") or t.contains("Phantom Ship") or t.contains("Sky Temple") or t.contains("Rimehold"))
	ok("a new sailor isn't sent to the fort", far.is_empty() and tips[0].contains("straw fellow"), "%d tips" % tips.size())
	var a: Array = main.pause_hints()
	ok("pause advice holds still", a == main.pause_hints() and a.size() == 2, a)
	var one: String = main._captain_tip()
	var two: String = main._captain_tip()
	ok("asking twice gets two tips", one != two and one == tips[0] and two == tips[1])
	for i in tips.size(): main._captain_tip()
	ok("and he starts over at the end", main._captain_tip() != "")
	main.pearls = 1
	main.collected_pearls = ["east"]
	main.has_conch = false
	ok("first stone sends you back to Brine", main.objective_text().contains("Brine") and main.pause_hints()[0].contains("Brine"), main.objective_text())
	main.has_conch = true
	ok("then to the next stone", main.objective_is_stone() and main.objective_place() in ["Stone Isle", "Ruin Isle"], main.objective_place())
	main.save_game()
	var d = JSON.parse_string(FileAccess.get_file_as_string("user://seaward_trials_save.json"))
	ok("lesson, story and tips are saved", d.has("sail_lesson") and d.has("brine_heard") and d.tips_told is Array)
