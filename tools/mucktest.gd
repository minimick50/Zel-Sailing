extends Node
## Dev-only: Muckle's Mine. Parts: lines (the rails go where they should and miss what they should),
## down (a bot rides it), work (the turntable), boss (a bot goes round), out (a bot gets out), door, save.
const Muckle = preload("res://scripts/muckle.gd")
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
func talk_out():
	for i in 90:
		if main.state != "dialog": return
		main.hud.dialog_chars = 999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
func let_go():
	for a in ["jump", "roll", "aim", "attack", "move_forward", "move_back"]: Input.action_release(a)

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
	m = main.mine
	p.max_health = 24
	p.health = 24
	main.laird_beaten = true
	for k in ["blade", "coat", "powder"]: main.might.grades[k] = 5
	for g in ["Flintlock", "Crossbow", "Blunderbuss", "Gale Blaster"]: main.weapons.give(g)
	main.weapons.select("Crossbow")
	var only := OS.get_cmdline_user_args()
	for part in ["lines", "door", "down", "work", "boss", "out", "save", "die", "keys"]:
		if only.is_empty() or part in only: await call("t_" + part)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func t_lines():
	for q in [["down", m.down], ["out", m.out], ["round", m.round_]]:
		var tr = q[1]
		var steep := 0.0
		var tight := 99.0
		for i in int(tr.length / 2.0):
			var a: Vector3 = tr.way(i * 2.0)
			var b: Vector3 = tr.way(i * 2.0 + 2.0)
			steep = maxf(steep, absf(a.y))
			var turn := a.angle_to(b)
			if turn > 0.001: tight = minf(tight, 2.0 / turn)
		print("      %s: %.0f m, steepest %.0f degrees, tightest bend %.1f m, breaks %s, beams %s" % [q[0], tr.length, rad_to_deg(asin(steep)), tight, tr.gaps, tr.beams])
		ok("%s: nothing silly" % q[0], steep < 0.75 and tight > 4.0)
		for g in tr.gaps:
			ok("%s: the break at %.0f is on the line, and nothing hangs over it" % [q[0], g.x], g.y < tr.length - 6.0 and tr.beams.all(func(b): return b < g.x - 7.0 or b > g.y + 6.0), "%.1f m wide" % (g.y - g.x))
	var near := 99.0
	for i in int(m.out.length):
		var a: Vector3 = m.out.at(i)
		if i > 8: near = minf(near, m.down.curve.get_closest_point(a).distance_to(a))
	ok("the way out keeps clear of the way in", near > 6.0, "%.1f m" % near)

func t_door():
	main.laird_beaten = false
	main.try_mine()
	ok("shut till the hill's yours", main.state == "dialog" and not main.in_cave)
	await talk_out()
	main.laird_beaten = true
	main.might.grades.powder = 2
	main.try_mine()
	ok("and till you've the powder for it", main.state == "dialog" and not main.in_cave)
	await talk_out()
	main.might.grades.powder = 5
	main.try_mine()
	await hold(1.0)
	ok("down you go", main.in_cave and p.is_on_floor() and main.might.danger_here() == 6, "danger %d" % main.might.danger_here())
	main.exit_mine()
	await hold(1.2)
	ok("and back up, on your feet in the tunnel", not main.in_cave and p.is_on_floor() and absf(p.global_position.y - main.mainland.adit().y) < 1.5, "%s, the door's at %s" % [p.global_position.round(), main.mainland.adit().round()])

func drive(until: Callable, most: float) -> Dictionary:
	## Hands on, eyes ahead: hop, duck, and shoot what's red.
	var c = m.cart
	var out := {"t": 0.0, "lost": 0, "hurt": 0, "fast": 0.0, "slow": 99.0}
	var was: int = p.health
	var in_hole := false
	while not until.call() and out.t < most:
		await get_tree().physics_frame
		out.t += 1.0 / 60.0
		if p.health < was: out.hurt += was - p.health
		p.health = 24
		was = 24
		if main.state == "dialog": main.hud.dialog_input(true, 0)
		if c.lost > 0.0 and not in_hole: out.lost += 1; print("      over the edge at %.0f m, doing %.1f" % [c.s, c.v])
		in_hole = c.lost > 0.0
		if c.going and c.s > 20.0:
			out.fast = maxf(out.fast, c.v)
			out.slow = minf(out.slow, c.v)
		let_go()
		if c.track == null: continue
		for g in c.track.gaps:
			var d: float = g.x - c.s
			if d > 0.0 and d < c.v * 0.10 + 0.25 and c.up <= 0.0: Input.action_press("jump")
		for b in c.track.beams:
			if b - c.s < c.v * 0.5 and b - c.s > -1.5: Input.action_press("roll")
		if not c.track.loop: Input.action_press("move_forward")
	let_go()
	return out

func t_down():
	main.enter_mine()
	await hold(0.5)
	m._ride_down()
	await hold(0.1)
	ok("in you get", p.cart == m.cart and m.riding == "down")
	var r = await drive(func(): return m.riding == "", 90.0)
	print("      %.0f s, over the edge %d times, hurt %d, %.1f to %.1f m/s" % [r.t, r.lost, r.hurt, r.slow, r.fast])
	ok("it can be ridden without falling off", m.riding == "" and r.lost == 0)
	ok("it's a proper ride", r.t > 18.0 and r.fast > 12.0)
	await hold(0.6)
	ok("and you're stood at the other end", p.cart == null and p.is_on_floor() and m.to_local(p.global_position).z < -150.0, str(m.to_local(p.global_position).round()))

func t_work():
	main.enter_mine()
	p.global_position = m.to_global(Vector3(0, 0.5, -158))
	await hold(0.8)
	ok("the gate's shut", m.gate_n.position.y < 0.5)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(p.global_position) < 40.0: e.queue_free()
	m._send()
	await hold(2.6)
	var n := get_tree().get_nodes_in_group("enemies").filter(func(e): return e.global_position.distance_to(p.global_position) < 40.0).size()
	ok("the wrong way brings company", n == 2, str(n))
	for k in 2:
		for i in (1 if k == 0 else 2):
			m._turn_table()
			await hold(0.9)
		m._send()
		await hold(2.6)
	var outs = main.interactables.filter(func(i): return i.prompt == "E  Climb out" and i.pos.distance_to(m.global_position) < 300.0)
	ok("and you can always climb out", outs.size() == 1 and outs[0].valid.call() and m.to_local(outs[0].pos).distance_to(Vector3(-9.7, 0.6, -161.4)) < 1.0)
	ok("both fed, and it's running", main.mine_engine and m.fed == [true, true])
	await hold(1.6)
	ok("the gate goes up", m.gate_n.position.y > 4.0)

func t_boss():
	main.enter_mine()
	p.global_position = m.to_global(Vector3(0, 0.5, -218))
	await hold(0.6)
	ok("there's floor round the pit", p.is_on_floor())
	m._ride_round()
	await hold(0.1)
	var b = m.boss
	ok("he comes up", is_instance_valid(b) and main.hud.boss_name != "")
	var c = m.cart
	var t := 0.0
	var hurts := 0
	var shots := 0
	var backs := 0
	var was: int = p.health
	var kinds := {}
	while is_instance_valid(b) and not b.dead and t < 150.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if p.health < was: hurts += 1
		p.health = 24
		was = 24
		let_go()
		kinds[b.mode] = kinds.get(b.mode, 0) + 1
		# Shoot at him.
		var at: Vector3 = b.global_position + Vector3.UP * 4.4
		var eye: Vector3 = main.cam_rig.cam.global_position
		var d := at - eye
		if not b.stick.is_empty() and b.stick.where == "cart" and b.stick.t > 0.5:
			Input.action_press("interact")
			backs += 1
		else:
			Input.action_press("aim")
			main.cam_rig.yaw = atan2(-d.x, -d.z)
			main.cam_rig.pitch = atan2(d.y, Vector2(d.x, d.z).length())
			if main.weapons.cooldown <= 0.0 and int(t * 60.0) % 4 == 0:
				Input.action_press("attack")
				shots += 1
		var me: float = b.angle_of(c.s)
		if b.mode == "sweep" and absf(wrapf(b.sweep_a - me, -PI, PI)) < 0.85 and c.up <= 0.0: Input.action_press("jump")
		if b.mode in ["aim", "stuck"]: Input.action_press("move_back")
	let_go()
	print("      %.0f s, %d shots, hurt %d times, threw back %d, spent %s" % [t, shots, hurts, backs, kinds])
	ok("he can be beaten with a match for him", not is_instance_valid(b) or b.dead)
	ok("and it takes some doing", t > 25.0)
	for i in 100:
		if m.riding == "out": break
		await hold(0.1)
	ok("then the roof goes", m.riding == "out", m.riding)

func t_out():
	main.enter_mine()
	await hold(0.4)
	if m.riding != "out":
		m.cart.put_on(m.round_, 0.4)
		m.cart.board()
		m._ride_out()
	var r = await drive(func(): return m.riding != "out", 80.0)
	print("      %.0f s, over the edge %d times, hurt %d, %.1f to %.1f m/s" % [r.t, r.lost, r.hurt, r.slow, r.fast])
	ok("it can be got out of in one go", m.riding == "" and r.lost == 0 and r.hurt < 6)
	ok("out of the side of the hill", not main.in_cave and p.global_position.distance_to(main.mainland.POS) < 130.0, str((p.global_position - main.mainland.POS).round()))
	ok("and it's done", main.mine_beaten and main.has_rifling)
	await hold(2.5)
	ok("in the water, in one piece", p.swimming and p.health > 0, str((p.global_position - main.mainland.POS).round()))
	await hold(4.0)
	await talk_out()

func t_die():
	# Every way it can end early leaves you on your feet and the mine ready to go again.
	for how in ["down", "round", "out"]:
		main.enter_mine()
		await hold(0.4)
		match how:
			"down": m._ride_down()
			"round":
				p.global_position = m.to_global(Vector3(0, 0.5, -218))
				await hold(0.3)
				m._ride_round()
			"out":
				m.cart.put_on(m.round_, 0.4)
				m.cart.board()
				m._ride_out()
		await hold(1.5)
		main.tonics = 0
		p.invuln = 0.0
		p.health = 1
		p.take_damage(30, Vector3.ZERO, true)
		ok("%s: that's you out" % how, p.health <= 0)
		await hold(4.5)
		await talk_out()
		ok("%s: you come round up top" % how, not main.in_cave and p.cart == null and p.health > 0 and p.controls_enabled and main.state == "play", "%s %s" % [main.state, p.global_position.round()])
		ok("%s: and it's all put back" % how, m.riding == "" and m.boss == null and main.hud.boss_name == "" and m.cart.track == m.down and get_tree().get_nodes_in_group("enemies").filter(func(e): return e.global_position.distance_to(m.global_position) < 330.0 and e.get_script() == m.BatScript).is_empty())

func t_keys():
	# Nothing you'd press on foot does anything daft in the cart.
	main.has_boomerang = true
	main.has_bombs = true
	main.bombs = 5
	main.mainland.beaten = true
	main.enter_mine()
	await hold(0.4)
	m._ride_down()
	await hold(0.5)
	for a in ["boomerang", "bomb", "lock", "whistle", "grapple", "interact", "swap_arm", "warp", "shield", "roll", "attack", "map", "map", "papers"]:
		await get_tree().process_frame
		Input.action_press(a)
		await hold(0.1)
		Input.action_release(a)
		await hold(0.12)
		if main.state != "play":
			Input.action_press("pause")
			await hold(0.1)
			Input.action_release("pause")
			await hold(0.2)
			if main.state == "dialog": await talk_out()
	ok("still in it, still going", p.cart == m.cart and m.riding == "down" and main.state == "play" and m.cart.s > 10.0, "%s, %.0f m" % [main.state, m.cart.s])
	ok("nothing thrown over the side", main.bombs == 5 and main.boomerang_node == null and not p.riding)
	var said := {}
	for i in 500:
		await get_tree().physics_frame
		p.health = 24
		if i > 250 and m.cart.s < 76.0 and m.cart.lost <= 0.0: m.cart.s = 78.0
		if main.hud.prompt_label.text != "": said[main.hud.prompt_label.text] = true
	m.cart.s = 80.0
	m.cart.up = 0.0
	m.cart.lost = 0.0
	p.input_lock = 0.3   # as after a pause, or a word with somebody
	await hold(0.6)
	Input.action_press("jump")
	await hold(0.12)
	Input.action_release("jump")
	ok("and you can still hop after stopping to talk", m.cart.up > 0.0, "%.2f" % m.cart.up)
	ok("and it tells you what's coming", said.has("Space  Hop!") and said.has("Shift  Duck!"), str(said.keys()))

func t_save():
	main.mine_beaten = true
	main.mine_engine = true
	main.mine_kegs = 7
	main.has_rifling = true
	main.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://seaward_trials_save.json"))
	ok("it's in the save", bool(d.get("mine_beaten")) and bool(d.get("mine_engine")) and int(d.get("mine_kegs")) == 7 and bool(d.get("has_rifling")))
