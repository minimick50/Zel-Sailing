extends Node
## Dev-only: somebody's little brother has the keyboard. Goes anywhere, starts anything, presses
## whatever, leaves half way through, and dies when it's least convenient. After each go, everything has
## to be put back: you can move, the camera's yours, nothing's still on. Args: a seed, and how long.
const KEYS := ["jump", "roll", "shield", "attack", "aim", "interact", "shove", "bomb", "rope", "harpoon", "swap_arm", "warp", "order", "spyglass", "whistle", "anchor", "move_forward", "move_back", "move_left", "move_right", "weapon_next", "map"]
var main
var p
var bad := 0
var good := 0
var g := RandomNumberGenerator.new()
var did: Array = []

func hold(s: float): await get_tree().create_timer(s).timeout
func let_go():
	for a in KEYS:
		if InputMap.has_action(a): Input.action_release(a)

func talk_out():
	for i in 60:
		if main.state != "dialog": return
		main.hud.dialog_chars = 999.0
		if main.hud.dialog_options.size() > 0: main.hud.dialog_choice = g.randi() % main.hud.dialog_options.size()
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame

func mash(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		for i in 1 + g.randi() % 3:
			var a: String = KEYS[g.randi() % KEYS.size()]
			if not InputMap.has_action(a): continue
			if Input.is_action_pressed(a): Input.action_release(a)
			else: Input.action_press(a)
		var w := g.randf_range(0.04, 0.22)
		t += w
		await hold(w)
		if g.randf() < 0.05: main.cam_rig.yaw = g.randf() * TAU
		if main.state == "dialog" and g.randf() < 0.5: await talk_out()
	let_go()

func ashore() -> void:
	if p.in_boat: main._leave_boat()

func go() -> String:
	## Something to be in the middle of.
	if main.theatre.on: main.theatre.stop()     # there's no getting off the stage half way
	var k := g.randi() % 16
	match k:
		0, 1, 2:
			ashore()
			var isl: Dictionary = main.islands[g.randi() % main.islands.size()]
			p.global_position = isl.pos + Vector3(g.randf_range(-12, 12), 14.0, g.randf_range(-12, 12))
			p.velocity = Vector3.ZERO
			return "on " + str(isl.name)
		3, 4:
			if not p.in_boat:
				p.global_position = main.boat.global_position
				main._board_boat()
			main.boat.global_position = Vector3(g.randf_range(-250, 250), 0, g.randf_range(-250, 330))
			main.boat.global_position = preload("res://scripts/land.gd").afloat(main.boat.global_position, 6.0)
			main.boat.anchored = false
			main.boat.sail_level = 2
			return "at sea"
		5:
			ashore()
			if main.in_cave: return "still underground"
			main.enter_mine()
			await hold(0.3)
			main.mine._ride_down()
			main.mine.cart.s = g.randf_range(1.0, 300.0)
			return "in the cart"
		6:
			ashore()
			if main.in_cave or main.mine_beaten: return "nothing"
			main.enter_mine()
			p.global_position = main.mine.to_global(Vector3(0, 0.5, -218))
			await hold(0.3)
			main.mine._ride_round()
			return "at the Undermanager"
		7:
			ashore()
			if main.in_cave: return "nothing"
			p.global_position = main.theatre.global_position + Vector3(24, 1.6, 0.6)
			await hold(0.2)
			main.theatre.start(main.theatre.PLAYS.keys()[g.randi() % 17])
			return "on the stage"
		8, 9:
			ashore()
			if main.in_cave: return "nothing"
			main.balloon.owned = true
			if main.balloon.going or main.balloon.adrift > 0.0: return "nothing"
			p.global_position = main.balloon.global_position + Vector3(1.9, 0.4, 0)
			main.balloon._get_in()
			main.balloon.global_position += Vector3(g.randf_range(-60, 200), g.randf_range(5, 80), g.randf_range(-150, 60))
			main.balloon.landed = false
			return "in the balloon"
		10:
			ashore()
			if main.in_cave: return "nothing"
			var ids: Array = main.falls.HILLS.map(func(h): return h.id) if main.falls.HILLS is Array else main.falls.HILLS.keys()
			main.falls.begin(ids[g.randi() % ids.size()])
			return "falling off something"
		11:
			ashore()
			if main.in_cave: return "nothing"
			main.mainland.beaten = true
			p.global_position = main.mainland.POS + Vector3(0, 2.6, 8)
			await hold(0.2)
			main.mainland.whistle() if main.mainland.has_method("whistle") else null
			return "with the goats"
		12:
			p.health = 1
			p.invuln = 0.0
			p.take_damage(40, Vector3.ZERO, true)
			await hold(g.randf_range(0.0, 3.0))
			return "dead"
		13, 14, 15:
			ashore()
			if main.in_cave or main.indoors.hush(): return "nothing"
			main.loft_beaten = true
			main.glass = maxi(main.glass, 60)
			var d: Dictionary = main.indoors.doors[g.randi() % main.indoors.doors.size()]
			main.indoors.enter(d.id)
			await hold(0.1)
			# And straight over to something.
			var asks: Array = main.indoors.asks.filter(func(a): return a.prompt != "E  Go out")
			if main.indoors.inside != "" and not asks.is_empty():
				p.global_position = asks[g.randi() % asks.size()].pos * Vector3(1, 0, 1) + Vector3(0, main.indoors.ORIGIN.y + 0.2, 0)
				match str(d.id):
					"pub": if g.randf() < 0.5: main.indoors.parlour.darts(20, main.indoors.houses._darted)
					"mill": if g.randf() < 0.5: main.indoors.parlour.buns(main.indoors.houses._baked)
					"hall": if g.randf() < 0.5: main.indoors.parlour.wrestle(g.randi() % 3, main.indoors.houses._wrestled)
			return "round at " + str(d.id)
	return "nothing"

func settled() -> String:
	## Once the dust's down, is everything as it should be?
	let_go()
	for i in 14:
		await hold(0.5)
		if main.state == "dialog": await talk_out()
		if main.hud.map_open: main.hud.map_open = false
		for go_on in 4:
			if not main.scenes.on: break
			await hold(0.35)
			await get_tree().process_frame
			Input.action_press("roll")
			await get_tree().process_frame
			await hold(0.1)
			let_go()
		if main.theatre.on and i > 1: main.theatre.stop()
		if p.cart != null and p.cart == main.balloon: main.balloon._get_out(true)
		if p.cart != null and p.cart != main.balloon: main.mine.abandon_fight()
		if main.falls.on != "" and i > 8: main.falls._clear()
		if main.indoors.parlour.game != "" and i > 3: main.indoors.parlour.stop()
		if main.indoors.seated and i > 3: main.indoors._get_up()
		if main.indoors.inside != "" and main.state == "play" and i > 3 and g.randf() < 0.5: main.indoors.leave()
		if main.state == "play" and p.controls_enabled and main.died_timer < 0.0 and p.health > 0 and i > 4: break
	if main.state != "play": return "still in '%s' %s" % [main.state, [main.scenes.on, main.scenes.t if main.scenes.on else 0.0, main.scenes.shot, main.scenes.shots.size(), main.entrance.get("on"), main.sendoff.get("on"), get_tree().paused, Engine.time_scale]]
	if p.health <= 0: return "still dead"
	if not p.controls_enabled: return "can't move"
	if p.cart != null: return "still in something with wheels"
	if get_viewport().get_camera_3d() != main.cam_rig.cam: return "the camera's not back"
	if not p.global_position.is_finite() or absf(p.global_position.x) > 5000.0: return "nowhere: %s" % p.global_position
	if not p.in_boat and p.get_parent() != main: return "not in the world"
	if not p.visible: return "invisible"
	if main.theatre.on: return "the show's still on"
	if main.indoors.inside == "" and (main.haste != 1.0 or p.sat_down): return "still sat down"
	if main.indoors.inside == "" and not main.in_cave and main.env.background_mode == Environment.BG_COLOR: return "the sky's not back"
	if not p.in_boat:
		# One way might be a wall. All six, and you're stuck.
		var first: float = g.randf() * TAU
		var went := 0.0
		for k in 6:
			var y0: Vector3 = p.global_position
			main.cam_rig.yaw = first + k * TAU / 6.0
			Input.action_press("move_forward")
			Input.action_press("jump")
			await hold(0.8)
			let_go()
			went = p.global_position.distance_to(y0)
			if went > 0.15 or main.state != "play" or p.health <= 0: break
			await hold(0.3)
		if went < 0.15 and main.state == "play" and p.health > 0: return "stuck fast at %s" % p.global_position.snappedf(0.1)
	return ""

func _ready():
	var args := OS.get_cmdline_user_args()
	g.seed = int(args[0]) if args.size() > 0 and args[0].is_valid_int() else 1
	seed(g.seed)
	var most: float = float(args[1]) if args.size() > 1 else 125.0
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	if OS.get_environment("SCENES") != "":
		main.scenes.enabled = true
		main.sendoff.enabled = true
		main.entrance.enabled = true
	await hold(0.8)
	p = main.player
	main.sail_lesson = 9
	main.has_bombs = true
	main.laird_beaten = true
	main.crumb.met = true
	main.crumb.with = true
	for q in ["Flintlock", "Crossbow", "Blunderbuss", "Gale Blaster"]: main.weapons.give(q)
	for k in ["blade", "coat", "powder"]: main.might.grades[k] = 5
	var began := Time.get_ticks_msec()
	while (Time.get_ticks_msec() - began) / 1000.0 < most:
		main.bombs = 6
		p.max_health = 30
		if p.health > 0: p.health = 30
		main.tod = g.randf()
		var what: String = await go()
		did.append(what)
		await mash(g.randf_range(1.5, 6.0))
		if g.randf() < 0.35:
			what += ", then " + str(await go())
			await mash(g.randf_range(0.5, 2.5))
		var wrong: String = await settled()
		if wrong != "":
			bad += 1
			print("[FAIL] after being %s: %s  (at %s)" % [what, wrong, p.global_position.round()])
			# Put it right by hand and carry on.
			main.died_timer = -1.0
			p.health = 30
			p.controls_enabled = true
			p.cart = null
			main.in_cave = false
			main.state = "play"
			main.cam_rig.cam.make_current()
			ashore()
			p.global_position = Vector3(2, 2.4, 6)
			p.velocity = Vector3.ZERO
		else:
			good += 1
		if g.randf() < 0.2: main.save_game()
	print("[done] ok=%d fail=%d  %d goes, %d of them in somebody's house" % [good, bad, did.size(), did.filter(func(w): return "round at" in w).size()])
	get_tree().quit(1 if bad else 0)
