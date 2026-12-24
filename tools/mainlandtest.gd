extends Node
## Dev-only: the Mainland. Parts: goats, laird, ride, save, walk.
const M = preload("res://scripts/mainland.gd")
var main
var p
var m
var bad := 0
var good := 0
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func frames(n: int):
	for i in n: await get_tree().physics_frame
func tap(a: String):
	await get_tree().process_frame
	Input.action_press(a)
	await get_tree().process_frame
	await get_tree().physics_frame
	Input.action_release(a)
	await get_tree().process_frame
func talk_out():
	for i in 60:
		if main.state != "dialog": return
		main.hud.dialog_chars = 999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
func clear():
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != m.laird and e.global_position.distance_to(p.global_position) < 40.0: e.queue_free()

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
	var only := OS.get_cmdline_user_args()
	for part in ["goats", "laird", "ride", "save"]:
		if only.is_empty() or part in only: await call("t_" + part)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func t_goats():
	ok("there's a Mainland", not m.land.is_empty(), "%d m across" % int(m.land.grid[2]))
	ok("six goats out on it", m.goats.size() == 6 and m.goats.values().all(func(g): return g.state == "out"))
	p.global_position = m.on(Vector2(2, 6), 1.0)
	await hold(0.6)
	for h in M.HERD:
		p.global_position = m.goats[h.id].home + Vector3(1.2, 0.8, 0)
		await hold(1.2)
		clear()
		var g = m.goats[h.id]
		ok("%s is standing where she was put" % h.name, g.global_position.distance_to(g.home) < 1.6, "%.1f m off, at %s (from %s)" % [g.global_position.distance_to(g.home), (g.global_position - M.POS).snapped(Vector3.ONE * 0.1), (g.home - M.POS).snapped(Vector3.ONE * 0.1)])
	m._word(M.HERD[1], m.goats.duchess)
	ok("a goat won't follow a stranger", m.goats.duchess.state == "out")
	p.global_position = m.on(Vector2(-1, 8), 1.0)
	await hold(0.4)
	m.talk()
	await talk_out()
	ok("Ishbel asks", m.met and main.state == "play")
	# Each one, led in on foot from a little way off, some of it uphill.
	var i := 0
	for h in M.HERD:
		var g = m.goats[h.id]
		p.global_position = g.global_position + Vector3(1.4, 0.6, 0)
		await hold(0.3)
		m._word(h, g)
		ok("%s comes along" % h.name, g.state == "follow")
		if h.id in ["biscuit", "clarence"]:
			p.global_position = m.on(Vector2(-55, 38), 0.6)
			await hold(1.3)
		p.global_position = m.on(Vector2(-14 - i, 8 + i), 0.6)
		await hold(1.3)
		clear()
		ok("%s has kept up" % h.name, g.global_position.distance_to(p.global_position) < 9.0, "%.1f m" % g.global_position.distance_to(p.global_position))
		p.global_position = m.pen_middle() + Vector3(0, 0.6, -5.2)
		var t := 0.0
		while g.state != "pen" and t < 6.0:
			await get_tree().physics_frame
			t += 1.0 / 60.0
		ok("%s goes in" % h.name, g.state == "pen", "%.1f s" % t)
		i += 1
	ok("and he's heard about it", m.called and m.home.size() == 6)
	await hold(2.0)
	ok("they stay in", m.goats.values().all(func(g): return Vector2(g.global_position.x - m.pen_middle().x, g.global_position.z - m.pen_middle().z).length() < 3.9), str(m.goats.values().map(func(g): return snappedf(g.global_position.distance_to(m.pen_middle()), 0.1))))
	await talk_out()

func t_laird():
	m.met = true
	m.home = M.HERD.map(func(h): return h.id)
	m.called = true
	p.max_health = 12
	p.health = 12
	for k in ["blade", "coat"]: main.might.grades[k] = 4
	p.global_position = m.ring_middle() + Vector3(0, 1.0, 5.0)
	await hold(0.5)
	clear()
	for i in 90:
		if m.laird != null: break
		await get_tree().physics_frame
	ok("he's there when you step in the ring", m.laird != null)
	var l = m.laird
	await frames(4)
	ok("and it says so", main.hud.boss_name == "The Laird", main.hud.boss_name)
	await hold(2.4)
	# Stand in front of a stone, and then don't.
	var s: Dictionary = m.stones[0]
	var out: Vector3 = ((s.body.global_position - m.ring_middle()) * Vector3(1, 0, 1)).normalized()
	l.global_position = m.ring_middle() + Vector3(0, 0.3, 0)
	p.global_position = m.ring_middle() + out * 7.0 + Vector3.UP
	p.invuln = 99.0
	await frames(6)
	l._begin("paw", 0.95)
	var hit := false
	for i in 200:
		await get_tree().physics_frame
		if l.mode == "charge": p.global_position = m.ring_middle() + out.rotated(Vector3.UP, 1.6) * 6.0 + Vector3.UP * 0.8
		if l.mode == "daze":
			hit = true
			break
	ok("a charge into a stone leaves him seeing stars", hit and l.guard.open > 0.0, "mode %s, stone left %d" % [l.mode, s.left])
	await hold(0.4)
	s.left = 1
	m.crack(s)
	await hold(1.0)
	ok("twice and the stone's down", s.left == 0 and absf(s.body.rotation.x) + absf(s.body.rotation.z) > 0.9)
	# Rocks where you're standing.
	l._begin("rear", 0.25)
	for i in 150:
		if l.marks.size() >= 3: break
		await get_tree().physics_frame
	ok("he stamps, and bits of the hill come down", l.marks.size() >= 3, "%d" % l.marks.size())
	for i in 240:
		if l.marks.is_empty(): break
		l._begin("walk", 9.0)
		await get_tree().physics_frame
	ok("and get cleared up", l.marks.is_empty())
	l.health = 30
	for i in 240:
		await get_tree().physics_frame
		if l.herd.size() > 0: break
	ok("half gone, he sends for the flock", l.second and l.herd.size() == 4, "%d of them" % l.herd.size())
	await hold(4.2)
	ok("and they go through and out", l.herd.all(func(h): return h.t < 4.0))
	# Walk off, and he has the place to himself.
	p.global_position = m.on(Vector2(-20, 4), 1.0)
	await hold(0.5)
	ok("walk away and he goes back to it", m.laird == null and main.hud.boss_name == "", "%s at %s, he's %s, state %s, clock x%.2f" % [m.laird, (p.global_position - m.ring_middle()).round(), "off" if not is_instance_valid(l) else l.mode, main.state, Engine.time_scale])
	p.global_position = m.ring_middle() + Vector3(0, 1.0, 4.0)
	await hold(1.2)
	ok("come back, and so does he, fresh", m.laird != null and m.laird.health == m.laird.MAX_HP and m.stones.all(func(q): return q.left == 2))
	# A real fight: chase him, hit him, and count.
	p.invuln = 0.0
	l = m.laird
	var t := 0.0
	var blows := 0
	var hurts := 0
	var was: int = p.health
	while is_instance_valid(l) and not l.dead and t < 75.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if p.health < was: hurts += 1
		p.health = 12
		was = 12
		var to: Vector3 = (l.global_position - p.global_position) * Vector3(1, 0, 1)
		if l.mode in ["walk", "daze", "sweep", "rear"] and p.global_position.distance_to(m.ring_middle()) < 12.0:
			if to.length() > 2.2: p.velocity = to.normalized() * 7.5 + Vector3.UP * p.velocity.y
			elif p.attack_timer <= 0.0:
				p.facing = to.normalized()
				p._attack()
				blows += 1
		else:
			p.velocity = to.normalized().rotated(Vector3.UP, 1.7) * 7.5 + Vector3.UP * p.velocity.y
	print("      fight: %.0f s, %d swings, hurt %d times" % [t, blows, hurts])
	ok("he can be beaten with a match for him, and not in a hurry", not is_instance_valid(l) or l.dead, "%.0f s, %d swings" % [t, blows])
	ok("it takes a proper fight", t > 14.0 and blows > 14)
	await hold(4.0)
	ok("then he leans on you", main.laird_beaten and m.beaten and m.sitting != null)
	await talk_out()

func t_ride():
	m.beaten = true
	main.laird_beaten = true
	if m.sitting == null: m._sit_him_down()
	p.global_position = m.on(Vector2(8, 0), 1.0)
	p.health = p.max_health
	await hold(0.8)
	clear()
	await tap("whistle")
	await frames(3)
	ok("whistle, and you're up", p.riding and is_instance_valid(p.steed))
	ok("he isn't in two places", not m.sitting.visible)
	main.cam_rig.yaw = PI * 0.5
	var from: Vector3 = p.global_position
	Input.action_press("move_forward")
	await hold(1.0)
	var fast: float = Vector2(p.velocity.x, p.velocity.z).length()
	Input.action_release("move_forward")
	ok("he's quick", fast > 11.0, "%.1f m/s" % fast)
	await hold(0.5)
	var y0: float = p.global_position.y
	var top := y0
	Input.action_press("jump")
	for i in 40:
		await get_tree().physics_frame
		top = maxf(top, p.global_position.y)
	Input.action_release("jump")
	ok("he jumps higher than you", top - y0 > 2.3, "%.2f m" % (top - y0))
	await hold(0.8)
	var foe = main.spawn_enemy(p.global_position + p.facing * 4.0 + Vector3.UP * 0.5, p.global_position, 8.0, Color(0.6, 0.35, 0.9))
	await hold(0.3)
	var hp: int = foe.health
	await tap("attack")
	await hold(0.6)
	ok("and he butts", not is_instance_valid(foe) or foe.dead or foe.health < hp)
	await tap("roll")
	await frames(3)
	ok("roll, and you're off", not p.riding and p.steed == null)
	await hold(2.6)
	await tap("whistle")
	await frames(3)
	ok("he'll come again", p.riding)
	p.global_position = M.POS + Vector3(60, 0.0, 0)
	await hold(1.2)
	ok("he doesn't do water", not p.riding and p.swimming, "swimming %s" % p.swimming)

func t_save():
	m.met = true
	m.home = ["button", "wilf"]
	m.beaten = false
	var d: Dictionary = JSON.parse_string(JSON.stringify(m.pack()))
	m.home = []
	m.met = false
	m.unpack(d)
	ok("goats stay found", m.met and m.home == ["button", "wilf"] and not m.called)
	m.unpack({})
	ok("an old save's no trouble", m.home.is_empty() and not m.beaten)
	m.unpack({"met": true, "home": ["nobody", "wilf"], "beaten": true})
	ok("nor a silly one", m.home == ["wilf"] and main.laird_beaten)
	ok("it's in the save", main.has_method("save_game"))
