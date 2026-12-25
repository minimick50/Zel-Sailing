extends Node
## Dev-only: Rent Day. Parts: theft (left alone, they take the lot), stop (hit one and he drops it),
## routes (every way in can be walked), whole (a bot on the ram sees the first one off), horn, save.
const R = preload("res://scripts/rent.gd")
const Bailiff = preload("res://scripts/bailiff.gd")
const Pirate = preload("res://scripts/pirate.gd")
var main
var p
var m
var r
var bad := 0
var good := 0
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func talk_out(pick := 0):
	for i in 90:
		if main.state != "dialog": return
		main.hud.dialog_chars = 999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(1.0)
	main.sloop_timer = 9999.0
	main.weather_timer = 9999.0
	p = main.player
	m = main.mainland
	r = m.rent
	m.met = true
	m.home = m.HERD.map(func(h): return h.id)
	m.called = true
	m.beaten = true
	main.laird_beaten = true
	main.fort_freed = true
	p.max_health = 20
	p.health = 20
	for k in ["blade", "coat"]: main.might.grades[k] = 4
	for id in m.goats: m.goats[id].state = "pen"
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(m.POS) < 160.0: e.queue_free()
	p.global_position = m.on(Vector2(4, 12), 1.0)
	await hold(0.5)
	var only := OS.get_cmdline_user_args()
	for part in ["theft", "stop", "routes", "whole", "horn", "save"]:
		if only.is_empty() or part in only: await call("t_" + part)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func t_theft():
	ok("there's a letter", r.ready_to())
	m.talk()
	ok("and she says so", main.state == "dialog")
	await talk_out()
	await get_tree().process_frame
	await talk_out()
	r._tidy()
	r.begin()
	ok("it begins", r.on and r.left() == 6)
	p.global_position = m.on(Vector2(12, 14), 1.0)
	var t := 0.0
	while r.foes.is_empty() and t < 6.0:
		p.invuln = 9.0
		await get_tree().physics_frame
		t += 1.0 / 60.0
	ok("they land", r.foes.size() == 2 and r.boats.size() == 1, "%d after %.1f s" % [r.foes.size(), t])
	ok("and you're pointed at them", main.objective_target() != null and main.objective_text().contains("goats safe"), main.objective_text())
	t = 0.0
	while r.gone < 2 and t < 40.0:
		p.invuln = 9.0
		await get_tree().physics_frame
		t += 1.0 / 60.0
	ok("left alone, they each take one", r.gone == 2, "%d gone in %.0f s" % [r.gone, t])
	ok("and they're not in the pen", m.goats.values().filter(func(g): return g.state == "gone").size() == 2)
	r._tidy()
	await hold(0.4)
	ok("they all come back after", m.goats.values().all(func(g): return g.state == "pen" and g.visible))

func t_stop():
	r.begin()
	r.wait = 0.1
	p.global_position = m.on(Vector2(4, 13), 1.0)
	var t := 0.0
	var thief = null
	while thief == null and t < 20.0:
		p.invuln = 9.0
		await get_tree().physics_frame
		t += 1.0 / 60.0
		for e in r.foes:
			if is_instance_valid(e) and e.goat != null: thief = e
	ok("one of them picks one up", thief != null, "%.1f s" % t)
	if thief == null: return
	var g = thief.goat
	ok("and it's under his arm", g.state == "carried")
	thief.hit(Vector3.RIGHT, 2)
	ok("hit him and he drops it", thief.goat == null and g.state == "loose")
	var x: Vector3 = thief.global_position
	p.global_position = x + Vector3(3, 0.5, 0)
	await hold(1.5)
	ok("and he wants a word with you", not is_instance_valid(thief) or thief.mode in ["approach", "windup", "slash", "staggered"], thief.mode if is_instance_valid(thief) else "")
	for e in r.foes:
		if is_instance_valid(e): e._die(false)
	t = 0.0
	while g.state != "pen" and t < 12.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
	ok("it goes home by itself", g.state == "pen", "%.1f s" % t)
	r._tidy()

func t_routes():
	# Every way in and out, walked by a man with a goat, wood and cliffs and all.
	r.begin()
	r.wait = 999.0
	p.global_position = m.on(Vector2(26, 26), 1.0)
	for k in R.BEACHES:
		r._land([k, 1, 0, 0])
	var t := 0.0
	var got := {}
	while got.size() < R.BEACHES.size() and t < 100.0:
		p.invuln = 9.0
		r.wait = 999.0
		await get_tree().physics_frame
		t += 1.0 / 60.0
		for b in r.boats:
			if not got.has(b.beach) and (not is_instance_valid(b.crew[0]) or b.crew[0].dead): got[b.beach] = snappedf(t, 0.1)
	ok("every way in can be walked, there and back", got.size() == R.BEACHES.size() and r.gone == 4, "%s  gone %d" % [got, r.gone])
	for b in r.boats:
		if is_instance_valid(b.crew[0]) and not b.crew[0].dead: print("      %s is at %s, leg %d, back %s" % [b.beach, (b.crew[0].global_position - m.POS).round(), b.crew[0].leg, b.crew[0].back])
	r._tidy()

func t_whole():
	r.level = 0
	p.global_position = m.on(Vector2(2, 0), 1.0)
	await hold(0.4)
	p.get_up_on()
	r.begin()
	var t := 0.0
	var hurts := 0
	var was: int = p.health
	var coin: int = main.glass
	var stood := Vector3.INF
	var stood_t := 0.0
	var round := 0.0
	var side := 1.0
	while r.on and t < 200.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if p.health < was: hurts += 1
		p.health = 20
		was = 20
		if int(t * 60.0) % 600 == 0: print("      %3.0f s  lot %d of %d, %d foes, %d goats, at %s going for %s" % [t, r.lot, r.lots(), r.foes.size(), r.left(), (p.global_position - m.POS).round(), r.spot()[1]])
		var s: Array = r.spot()
		var to: Vector3 = (s[0] - p.global_position) * Vector3(1, 0, 1)
		# Behind a tree, and not getting anywhere: anybody'd go round it. One way, and if that's no good, the other.
		stood_t += 1.0 / 60.0
		round = maxf(round - 1.0 / 60.0, 0.0)
		if to.length() < 5.0 or p.global_position.distance_to(stood) > 1.5:
			stood = p.global_position
			stood_t = 0.0
		elif stood_t > 1.0:
			round = 1.1
			side = -side
			stood_t = -1.1
		main.cam_rig.yaw = atan2(-to.x, -to.z) + (1.7 * side if round > 0.0 else 0.0)
		if r.foes.is_empty():
			Input.action_release("move_forward")
			continue
		if to.length() > 1.6: Input.action_press("move_forward")
		else: Input.action_release("move_forward")
		if to.length() < 4.5 and p.butt_cool <= 0.0:
			p.facing = to.normalized()
			Input.action_press("attack")
		else: Input.action_release("attack")
		if p.is_on_wall() and p.is_on_floor(): Input.action_press("jump")
		else: Input.action_release("jump")
	for a in ["move_forward", "attack", "jump"]: Input.action_release(a)
	print("      %.0f s, hurt %d times, %d goats kept" % [t, hurts, r.best])
	ok("it can be seen off from the saddle", r.level == 1 and r.best > 0, "%d kept" % r.best)
	ok("it takes a while", t > 45.0)
	ok("it pays", main.glass > coin, "+%d" % (main.glass - coin))
	ok("and the rent goes up", r.danger() == 6 and r.lots() == 5)
	await hold(5.4)
	ok("the horn's yours", m.horn)
	await talk_out()
	if p.riding: p.get_down()

func look_at_(foe: Node3D):
	var way: Vector3 = foe.global_position - p.global_position
	main.cam_rig.yaw = atan2(-way.x, -way.z)
	main.cam_rig.global_rotation.y = main.cam_rig.yaw

func t_horn():
	m.horn = true
	p.global_position = m.on(Vector2(6, 2), 1.0)
	await hold(0.5)
	var foe = main.spawn_enemy(p.global_position + Vector3(6, 0.5, 0), p.global_position + Vector3(6, 0, 0), 5.0, Color(0.6, 0.35, 0.9))
	foe.health = 60
	await hold(0.3)
	look_at_(foe)
	main.last_struck = null
	m.whistle()
	ok("he goes when you point", m.horn_t > 30.0 and not p.riding)
	# (Not by its health: the first blow's when a tough one finds out how tough it is, so that can go up.)
	await hold(1.4)
	ok("straight through it", not is_instance_valid(foe) or main.last_struck == foe, "%d left" % foe.health if is_instance_valid(foe) else "gone")
	await hold(1.2)
	if is_instance_valid(foe): look_at_(foe)
	m.whistle()
	ok("and then he needs a minute", not p.riding)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(p.global_position) < 45.0: e.queue_free()
	await hold(0.2)
	m.whistle_t = 0.0
	m.whistle()
	ok("with nothing to point at, you ride", p.riding)
	p.get_down()

func t_save():
	r.level = 3
	r.best = 5
	m.horn = true
	var d: Dictionary = JSON.parse_string(JSON.stringify(m.pack()))
	m.unpack({})
	ok("an old save's no trouble", r.level == 0 and not m.horn)
	m.unpack(d)
	ok("the rent book's kept", r.level == 3 and r.best == 5 and m.horn)
