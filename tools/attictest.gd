extends Node
## Dev-only: the Attic. Parts: fly (the Up can land on it), left (jumpers, hat, up), right (books, clock, up),
## quilt (fall off and you come back), things (find all eight, and take them home), moth (each move, the lamps),
## duel (a bot beats her with matching gear), off, save.
const Land = preload("res://scripts/land.gd")
var main
var p
var b
var a
var bad := 0
var good := 0
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(sec: float): await get_tree().create_timer(sec).timeout
func talk_out(pick := 0):
	for i in 90:
		if main.state != "dialog": return
		main.hud.dialog_chars = 999.0
		main.hud.dialog_choice = pick
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
func let_go():
	for k in ["jump", "roll", "attack", "shield", "aim", "interact", "move_forward", "move_back", "move_left", "move_right"]: Input.action_release(k)

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.8)
	main.sloop_timer = 9999.0
	main.weather_timer = 9999.0
	main.wind_timer = 9999.0
	p = main.player
	b = main.balloon
	a = main.attic
	main.has_glider = true
	main.might.lessons.append("mothilda")
	fit()
	var only := OS.get_cmdline_user_args()
	for part in ["fly", "left", "right", "quilt", "things", "moth", "duel", "off", "save"]:
		if only.is_empty() or part in only: await call("t_" + part)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func fit(health := 60):
	p.max_health = health
	p.health = health
	main.might.grades = {"blade": 4, "coat": 4, "powder": 4, "cannon": 4}
	main.might.dress()

func put(at: Vector3, yaw := 0.0):
	p.velocity = Vector3.ZERO
	p.knock = Vector3.ZERO
	p.invuln = 0.0
	p.global_position = a.to_global(at)
	main.cam_rig.yaw = yaw
	await hold(0.35)

func me() -> Vector3: return a.to_local(p.global_position)

func walk_to(at: Vector3, near := 0.8, most := 8.0, hop := false) -> bool:
	## Straight there, jumping the gaps if asked, gliding while there's air under you.
	var t := 0.0
	while t < most:
		var d: Vector3 = at - me()
		if Vector2(d.x, d.z).length() < near and absf(d.y) < 1.4 and p.is_on_floor():
			let_go()
			return true
		main.cam_rig.yaw = atan2(-d.x, -d.z)
		Input.action_press("move_forward")
		var ahead: Vector3 = p.global_position + Vector3(d.x, 0, d.z).normalized() * 0.75
		var floor_ahead: bool = not main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(ahead + Vector3.UP * 0.5, ahead + Vector3.DOWN * 0.7, 1)).is_empty()
		var step: bool = not main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP * 0.3, ahead + Vector3.UP * 0.3, 1)).is_empty()
		if hop and p.is_on_floor() and (not floor_ahead or step):
			Input.action_press("jump")
		elif p.is_on_floor() or p.velocity.y > 0.5:
			Input.action_release("jump")
		elif not p.is_on_floor() and p.velocity.y < 0.0 and me().y > at.y + 0.3:
			Input.action_press("jump")
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	let_go()
	return false

func t_fly():
	ok("it's up there from the start, for looking at", a.built and a.visible)
	b.owned = true
	b.spoke = true
	p.global_position = b.global_position + Vector3(1.9, 0.4, 0)
	b._get_in()
	b.global_position = a.to_global(a.LAND + Vector3(0.5, 9, -1.0))
	b.landed = false
	b.v = Vector3.ZERO
	Input.action_press("roll")
	for i in 500:
		if b.landed: break
		await get_tree().physics_frame
	let_go()
	ok("the Up comes down on the rug", b.landed and absf(a.to_local(b.global_position).y) < 2.4, "%s" % a.to_local(b.global_position))
	b._get_out()
	await hold(0.6)
	ok("and out you get", p.is_on_floor() and a.seen, "%s" % me())
	ok("danger five", main.might.danger_here() == 5 + main.might.raised, "%d" % main.might.danger_here())
	await hold(0.4)

func t_left():
	a.beaten = true
	await put(a.LAND + Vector3(-7.5, 0.2, -4.0))
	ok("over to the trunk", await walk_to(a.TRUNK + Vector3(2.2, 0.1, -3.2), 0.9, 5.0, true), "%s" % me())
	await put(a.TRUNK + Vector3(0, 4.0, 0))
	var top := -99.0
	for i in 200:
		await get_tree().physics_frame
		if i > 30: top = maxf(top, me().y)
	ok("the jumpers throw you up", top > a.HAT.y + 1.5, "to %.1f, and the hat's at %.1f" % [top, a.HAT.y])
	# Off the jumpers, and glide for the brim.
	await put(a.TRUNK + Vector3(0, 2.6, -0.6), 0.0)
	var got := false
	for go in 4:
		got = await walk_to(a.HAT + Vector3(1.2, 0.1, 2.9), 1.5, 5.0)
		if got: break
		await put(a.TRUNK + Vector3(0, 2.6, -0.6), 0.0)
	ok("on to the hat", got, "%s" % me())
	await put(a.HAT + Vector3(2.8, 0.2, -1.4))
	ok("and up to the top", await walk_to(a.TOP + Vector3(-10.5, 0.1, 9.0), 1.6, 6.0, true), "%s" % me())

func t_right():
	a.beaten = true
	await put(a.LAND + Vector3(7.8, 0.2, -4.6))
	ok("over to the books", await walk_to(a.BOOKS + Vector3(-3.9, 0.1, -3.4), 0.9, 5.0, true), "%s" % me())
	var up := true
	for q in [Vector3(-3.4, 1.0, 1.4), Vector3(-2.2, 2.0, 1.0), Vector3(-0.6, 2.9, -0.4), Vector3(0.8, 3.8, 0.2)]:
		up = up and await walk_to(a.BOOKS + q, 0.7, 4.0, true)
		if not up: break
	ok("up the books", up, "%s" % me())
	ok("on to the clock", await walk_to(Vector3(12.3, 5.6, -0.2), 1.0, 5.0, true), "%s" % me())
	ok("up it, across its face, and off the top", await walk_to(a.TOP + Vector3(11.4, 0.1, 10.8), 1.4, 8.0, true), "%s" % me())

func t_quilt():
	a.beaten = true
	for q in [Vector3(16.5, 0, 0), Vector3(-17, 0, 4), Vector3(2, 0, 16.2), Vector3(-3, 0, -17)]:
		await put(a.TOP + q + Vector3(0, 1.5, 0))
		var top := -99.0
		var low := 99.0
		for i in 170:
			await get_tree().physics_frame
			low = minf(low, me().y)
			if i > 60: top = maxf(top, me().y)
		ok("the quilt throws you back from %s" % q, top > a.TOP.y + 1.2 and low > a.TOP.y - 11.0, "%.1f then %.1f" % [low - a.TOP.y, top - a.TOP.y])
	# And with a bit of steering you're home.
	await put(a.TOP + Vector3(17, 0.5, 2))
	ok("steer, and you're back on the boards", await walk_to(a.TOP + Vector3(10.5, 0.1, 2), 2.0, 9.0), "%s" % (me() - a.TOP))
	# Under the floor, it sends you out sideways.
	await put(a.TOP + Vector3(9, -3.0, 0))
	var out := false
	for i in 400:
		await get_tree().physics_frame
		if me().y > a.TOP.y + 0.5: out = true
	ok("under the boards, you get spat out, and then up", out)

func t_things():
	a.beaten = true
	a.found = []
	a.given = []
	for k in a.things.keys():
		a.things[k].queue_free()
	a.things.clear()
	a._lost()
	main.might.lessons.append("iron")
	for i in a.LOST.size():
		var spot: Vector3 = a.LOST[i][2]
		await put(spot + Vector3(1.0, 0.7, 0))
		await hold(0.4)
		if not a.found.has(i):
			await put(spot + Vector3(-0.9, 0.8, 0.6))
			await hold(0.4)
		ok("found: %s" % a.LOST[i][1], a.found.has(i), "stood at %s" % (me() - spot))
	var hearts: int = main.heart_upgrades
	var coins: int = main.glass
	for i in a.LOST.size():
		main.favours.talk(a.LOST[i][0], func(): pass)
		ok("%s has it back" % a.LOST[i][0], a.given.has(i) and main.state == "dialog")
		await talk_out()
		await hold(0.05)
	ok("paid, and a charm for the lot", main.heart_upgrades == hearts + 1 and main.glass >= coins + 480)
	ok("nobody's owed anything now", a.LOST.all(func(q): return a.due(q[0]) < 0))
	var known := 0
	for q in a.LOST:
		if main.interactables.any(func(x): return str(x.get("text", x.get("prompt", ""))).contains(q[0])): known += 1
	ok("and every one of them's somebody you can go and see", known == a.LOST.size(), "%d" % known)

func meet():
	a.beaten = false
	if a.fight: a._give_up()
	await put(a.TOP + Vector3(0, 0.3, 4))
	for i in 60:
		if a.fight: break
		await get_tree().physics_frame
	if main.state == "dialog": await talk_out()

func t_moth():
	await meet()
	var m = a.moth
	ok("she's noticed you", a.fight and is_instance_valid(m))
	p.invuln = 99.0
	for i in 200:
		if m.mode == "round": break
		await get_tree().physics_frame
	ok("round she goes", m.mode == "round", m.mode)
	p.invuln = 0.0
	# A swoop, stood still for.
	p.health = 60
	m.timer = 99.0
	m.mode = "aim"
	m.timer = 0.5
	m.again = 1
	var from: Vector3 = p.global_position
	for i in 130: await get_tree().physics_frame
	ok("a swoop hurts, and shifts you", p.health < 60 and p.global_position.distance_to(from) > 1.5, "%d, %.1f m" % [60 - p.health, p.global_position.distance_to(from)])
	# And one stood up to.
	await put(a.TOP + Vector3(0, 0.3, 4))
	p.health = 60
	m.mode = "aim"
	m.timer = 0.5
	m.again = 1
	var flopped := false
	for i in 130:
		var d: Vector3 = m.global_position - p.global_position
		main.cam_rig.yaw = atan2(-d.x, -d.z)
		p.facing = Vector3(d.x, 0, d.z).normalized()
		Input.action_press("shield")
		await get_tree().physics_frame
		if m.mode == "flop": flopped = true
	let_go()
	ok("a shield stops her, and down she comes", flopped and p.health == 60, "%d lost" % (60 - p.health))
	# Dust.
	await put(a.TOP + Vector3(0, 0.3, 2))
	m.at = Vector3(0, 4, -8)
	m.mode = "dust"
	m.timer = 2.9
	from = me()
	for i in 170: await get_tree().physics_frame
	ok("the dust blows you back", me().z > from.z + 3.0, "%.1f m" % (me().z - from.z))
	# A lamp.
	await put(a.TOP + Vector3(0, 0.3, 0))
	m.mode = "round"
	m.timer = 99.0
	var l: Dictionary = a.lamps[1]
	a.light_up(l)
	ok("lit", l.lit and l.light.visible)
	for i in 110: await get_tree().physics_frame
	ok("and there she is, bumping her head on it", m.mode == "bump" and m.global_position.distance_to(a.to_global(l.at)) < 3.8, "%s %.1f m" % [m.mode, m.global_position.distance_to(a.to_global(l.at))])
	ok("guard down", m.guard.open > 0.0)
	var off: Vector3 = l.at - a.TOP
	await put(l.at + Vector3(-off.normalized().x, 0, -off.normalized().z) * 1.9 + Vector3(0, 0.2, 0))
	var had: int = m.health
	main.cam_rig.yaw = atan2(-off.x, -off.z)
	for i in 70:
		if i % 20 == 0: Input.action_press("attack")
		if i % 20 == 4: Input.action_release("attack")
		await get_tree().physics_frame
	let_go()
	ok("you can reach her with a sword", m.health < had, "%d" % (had - m.health))
	p.health = 60
	for i in 260:
		if m.mode == "round": break
		await get_tree().physics_frame
	ok("then she blows it out, and you with it", not l.lit and l.cold > 0.0 and p.health < 60, "%d" % (60 - p.health))
	a.light_up(l)
	ok("it won't light again straight away", not l.lit)
	# The hook, and the small ones.
	m.mode = "round"
	m.timer = 99.0
	m.grapple_stun()
	ok("a hook in the jumper brings her down", m.mode == "flop")
	a.spawn_moths(9)
	await hold(0.2)
	ok("never more than four small ones", get_tree().get_nodes_in_group("mothlets").size() <= 4, "%d" % get_tree().get_nodes_in_group("mothlets").size())
	p.health = 60
	m.timer = 99.0
	for i in 420: await get_tree().physics_frame
	ok("which nibble", p.health < 60, "%d" % (60 - p.health))
	await put(a.LAND + Vector3(0, 0.3, 0))
	a._give_up()
	await hold(0.1)
	ok("and it all goes quiet when you do", not a.fight and a.moth == null and get_tree().get_nodes_in_group("mothlets").is_empty() and a.lamps.all(func(q): return not q.lit) and main.hud.boss_name == "")

func t_duel():
	## Light the nearest cold lamp, stand off till she's on it, hit her, get clear, shield when she looks.
	for go in 2:
		await meet()
		fit(20)
		var m = a.moth
		var t := 0.0
		var lamps := 0
		while t < 260.0 and p.health > 0 and is_instance_valid(m) and not m.dead:
			if main.state == "dialog": await talk_out()
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			let_go()
			var mine: Vector3 = me()
			var goal := a.TOP as Vector3
			var near := 1.0
			var hit := false
			if m.mode in ["bump", "flop"] and m.timer > 0.75:
				goal = a.TOP + m.at
				near = 1.9
				hit = true
			elif m.mode == "bump":
				goal = a.TOP
				near = 0.5
			elif m.mode == "round" or m.mode == "dust":
				var best := 99.0
				for l in a.lamps:
					if l.lit or l.cold > 0.0: continue
					var d: float = Vector2(l.at.x - mine.x, l.at.z - mine.z).length()
					if d < best:
						best = d
						goal = l.at
						near = 1.7
				if best < 2.1:
					for l in a.lamps:
						if not l.lit and l.cold <= 0.0 and Vector2(l.at.x - mine.x, l.at.z - mine.z).length() < 2.2 and m.lamp.is_empty():
							a.light_up(l)
							lamps += 1
							break
			var to: Vector3 = goal - mine
			to.y = 0.0
			if m.mode in ["aim", "swoop"]:
				var d: Vector3 = m.global_position - p.global_position
				main.cam_rig.yaw = atan2(-d.x, -d.z)
				p.facing = Vector3(d.x, 0, d.z).normalized()
				Input.action_press("shield")
			elif to.length() > near:
				main.cam_rig.yaw = atan2(-to.x, -to.z)
				Input.action_press("move_forward")
			elif hit:
				main.cam_rig.yaw = atan2(-to.x, -to.z)
				p.facing = to.normalized()
				if Engine.get_physics_frames() % 14 < 3: Input.action_press("attack")
			for q in get_tree().get_nodes_in_group("mothlets"):
				if q.mode == "dive" and q.global_position.distance_to(p.global_position) < 2.6 and Engine.get_physics_frames() % 14 < 3: Input.action_press("attack")
		let_go()
		ok("a plain sort of player beats her (go %d)" % (go + 1), a.beaten or (is_instance_valid(m) and m.dead), "%.0f s, %d of 20 left, %d lamps, she had %d" % [t, p.health, lamps, m.health if is_instance_valid(m) else -1])
		await hold(1.6)
		if go == 0:
			ok("down she goes", a.beaten and not a.fight and main.moth_beaten and main.has_silk)
			ok("and there she'll stay", is_instance_valid(a.rest) and a.moth == null)
			ok("every lamp's lit", a.lamps.all(func(q): return q.lit))
			await hold(1.4)
			ok("and she's got something for you", main.state == "dialog")
		else:
			await hold(2.0)
		await talk_out()
		ok("one of the great foes", main.might.has_beaten("mothilda"))
		for l in a.lamps: a.snuff(l, 0.0)

func t_off():
	await meet()
	ok("it's on", a.fight)
	b.owned = true
	b.overboard = false
	p.global_position = a.to_global(Vector3(30, 4, 10))
	p.velocity = Vector3(0, -2, 0)
	await hold(0.3)
	Input.action_press("jump")
	var t := 0.0
	while t < 70.0 and not (p.swimming or p.is_on_floor()):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	let_go()
	ok("it's a long way down, and you get there", p.health > 0 and t > 10.0, "%.0f s, at %s, %s, fight %s" % [t, p.global_position, "swimming" if p.swimming else "stood", a.fight])
	await hold(0.6)
	ok("your boat's there", main.boat.global_position.distance_to(p.global_position) < 90.0, "%.0f m" % main.boat.global_position.distance_to(p.global_position))
	ok("she's gone back to the window", not a.fight and a.moth == null)
	await meet()
	p.health = 1
	p.take_damage(9, Vector3.FORWARD, true)
	for i in 420:
		if main.died_timer < 0.0 and p.health > 0 and i > 60: break
		await get_tree().physics_frame
	ok("knocked out, you wake up somewhere sensible", p.health > 0 and p.global_position.y < 20.0, "%s" % p.global_position)
	ok("and it's over", not a.fight)
	# The cape.
	main.has_silk = false
	var far := []
	for silk in [false, true]:
		main.has_silk = silk
		p.dress_wing()
		p.global_position = Vector3(60, 60, 60)
		p.velocity = Vector3(0, -1, 0)
		main.cam_rig.yaw = 0.0
		Input.action_press("jump")
		Input.action_press("move_forward")
		await hold(3.0)
		far.append(absf(p.global_position.z - 60.0))
		let_go()
	ok("mothsilk takes you further", far[1] > far[0] * 1.2, "%.0f m, %.0f m" % far)
	p.global_position = Vector3(0, 3, 0)

func t_save():
	a.beaten = true
	a.seen = true
	a.found = [0, 3, 5]
	a.given = [3]
	var d: Dictionary = JSON.parse_string(JSON.stringify(a.pack()))
	a.beaten = false
	a.found = []
	a.given = []
	a.unpack(d)
	ok("it all keeps", a.beaten and a.found == [0, 3, 5] and a.given == [3] and main.has_silk)
	a.unpack({"found": [99, "x", 2, 2], "given": 7})
	ok("and it isn't bothered by nonsense", a.found == [0, 2] or a.found == [2], str(a.found))
	a.unpack({})
	ok("nor an old save", not a.beaten and a.found.is_empty())
