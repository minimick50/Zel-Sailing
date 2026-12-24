extends Node
## Dev-only: the Up. Parts: buy, lift, trip (a bot gets from Driftmarket to Home by choosing heights),
## kites (every one can be reached), out (over the side, and the boat turns up), edge, bump, save.
const Land = preload("res://scripts/land.gd")
var main
var p
var b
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
		main.hud.dialog_choice = pick
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
func let_go():
	for a in ["jump", "roll", "move_forward", "move_back", "move_left", "move_right"]: Input.action_release(a)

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
	p.max_health = 60
	p.health = 60
	b = main.balloon
	var only := OS.get_cmdline_user_args()
	for part in ["buy", "lift", "trip", "kites", "out", "edge", "bump", "save"]:
		if only.is_empty() or part in only: await call("t_" + part)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func aboard(at := Vector3.INF):
	b.owned = true
	p.global_position = b.global_position + Vector3(1.9, 0.4, 0)
	b._get_in()
	if at != Vector3.INF:
		b.global_position = at
		b.landed = false
		b.v = Vector3.ZERO
	await hold(0.1)

func t_buy():
	ok("not for sale till you've an isle or two", not b.for_sale())
	main.lease.mine = {"Home Isle": "fought", "Breezy Isle": "fought"}
	main.sky_cleared = true
	main.glass = 500
	ok("then it is", b.for_sale())
	var o: Vector3 = main.driftmarket.POS
	p.global_position = o + Vector3(-15.4, 1.9, 1.5)
	p.velocity = Vector3.ZERO
	await hold(0.4)
	main.cam_rig.yaw = PI * 0.5
	Input.action_press("move_forward")
	await hold(1.7)
	let_go()
	ok("over the rail and on to its raft", (p.global_position - o).x < -21.9 and p.is_on_floor() and p.global_position.y > 1.0, str((p.global_position - o).round()))
	b._get_in()
	ok("it isn't yours to get in", main.state == "dialog" and not b.going)
	await talk_out()
	b.pitch()
	await talk_out(0)
	await hold(0.3)
	await talk_out(0)
	ok("now it is", b.owned and main.glass == 500 - b.PRICE, str(main.glass))

func t_lift():
	b._go_home()
	await aboard()
	ok("in you get", p.cart == b and b.landed and p.global_position.distance_to(b.global_position) < 0.6)
	var y0: float = b.global_position.y
	Input.action_press("jump")
	await hold(4.0)
	var y1: float = b.global_position.y
	ok("Space, and up you go", y1 > y0 + 8.0 and not b.landed, "%.1f m in 4 s" % (y1 - y0))
	let_go()
	await hold(2.5)
	var y2: float = b.global_position.y
	await hold(1.0)
	ok("let go, and it stays there", absf(b.global_position.y - y2) < 0.4)
	var lo: Vector3 = b.wind_at(6.0).normalized()
	var hi: Vector3 = b.wind_at(54.0).normalized()
	ok("the wind's the other way higher up", lo.dot(hi) < -0.9, "%.2f" % lo.dot(hi))
	Input.action_press("roll")
	for i in 80:
		await hold(0.1)
		if b.landed: break
	let_go()
	ok("Shift, and down", b.landed)
	b._get_out()
	await hold(0.6)
	ok("and out", p.cart == null and not b.going)
	# With the key, however often the machine looks at it.
	b._go_home()
	p.global_position = b.global_position + Vector3(1.9, 0.4, 0)
	p.velocity = Vector3.ZERO
	await hold(0.6)
	for want in [true, false, true, false]:
		await get_tree().process_frame
		Input.action_press("interact")
		await hold(0.06)
		Input.action_release("interact")
		await hold(0.1)
		var now: bool = p.cart == b
		await hold(0.6)
		ok("E, once: %s" % ("in" if want else "out"), now == want and (p.cart == b) == want, "%s then %s" % [now, p.cart == b])

func fly_to(to: Vector3, most: float, near := 6.0, kite := -1) -> float:
	## Pick the height that's going your way. That's the whole of it.
	var time := 0.0
	while time < most:
		await get_tree().physics_frame
		time += 1.0 / 60.0
		if main.state == "dialog": await talk_out()
		if b.got.has(kite): break
		p.health = 60
		var off: Vector3 = (to - b.global_position) * Vector3(1, 0, 1)
		let_go()
		if off.length() < near and (to.y <= 0.0 or absf(b.global_position.y - to.y) < 5.0): break
		var want: float = b.global_position.y
		if off.length() < 16.0 and to.y > 0.0:
			want = to.y
		else:
			var best := -2.0
			for k in 24:
				var h := 9.0 + k * 4.0
				var s: float = b.wind_at(h).normalized().dot(off.normalized()) - absf(h - b.global_position.y) * 0.002
				if s > best:
					best = s
					want = h
		if b.global_position.y < want - 1.5 or b.global_position.y - b.floor_ < 7.0: Input.action_press("jump")
		elif b.global_position.y > want + 1.5: Input.action_press("roll")
		main.cam_rig.yaw = atan2(-off.x, -off.z)
		Input.action_press("move_forward")
	let_go()
	return time

func t_trip():
	b._go_home()
	await aboard()
	var time: float = await fly_to(Vector3(0, 0, 0), 120.0, 10.0)
	ok("Driftmarket to Home, by the wind", b.global_position.distance_to(Vector3(0, b.global_position.y, 0)) < 12.0, "%.0f s" % time)
	Input.action_press("roll")
	for i in 260:
		await hold(0.1)
		if b.landed: break
	let_go()
	ok("and down", b.landed, "%s, floor %.1f, going %s" % [b.global_position.round(), b.floor_, b.v.round()])
	main.boat.global_position = Vector3(-226, 0, 200)
	b._get_out()
	await hold(0.5)
	ok("you're stood on something", p.is_on_floor() or p.swimming, str(p.global_position.round()))
	ok("and your boat's come round", main.boat.global_position.distance_to(p.global_position) < 90.0 and main.boat.anchored, "%.0f m off" % main.boat.global_position.distance_to(p.global_position))
	var hull_ok: bool = Land.afloat(main.boat.global_position, 3.0).distance_to(main.boat.global_position) < 3.0
	ok("in water", hull_ok)

func t_kites():
	b.got = []
	await aboard(Vector3(0, 40, 60))
	ok("they're all up", b.kites.size() == b.KITES.size(), str(b.kites.size()))
	var slow := 0.0
	for i in b.kites:
		var at: Vector3 = b.kites[i].get_meta("rest")
		# From a fair way off, up its own wind.
		var w: Vector3 = b.wind_at(at.y).normalized()
		b.global_position = at - w * 34.0 - Vector3(0, 6, 0)
		b.v = Vector3.ZERO
		var time: float = 0.0
		if not b.got.has(i): time = await fly_to(at, 30.0, 1.5, i)
		await hold(0.1)
		await talk_out()
		slow = maxf(slow, time)
		ok("%s: kite %d" % [b.KITES[i][0], i + 1], b.got.has(i), "%.0f s" % time)
	ok("and one for the boat", is_instance_valid(b.tied) and b.got.size() == 12)
	var hearts: int = main.heart_upgrades
	main._talk_wren()
	await talk_out()
	await hold(0.3)
	await talk_out()
	ok("Wren hears about it", b.told and main.heart_upgrades == hearts + 1)
	main._talk_wren()
	ok("once", main.heart_upgrades == hearts + 1)
	await talk_out()
	b._get_out(true)
	b._go_home()
	b.overboard = false

func t_out():
	await aboard(Vector3(110, 60, 70))
	main.boat.global_position = Vector3(-226, 0, 200)
	await hold(0.3)
	b._get_out(true)
	await hold(0.4)
	ok("over the side", p.cart == null and not p.is_on_floor())
	for i in 200:
		await hold(0.05)
		if p.is_on_floor() or p.swimming: break
	await hold(0.2)
	ok("your boat's there when you come down", main.boat.global_position.distance_to(p.global_position) < 90.0, "%.0f m" % main.boat.global_position.distance_to(p.global_position))
	await hold(9.0)
	ok("the Up's gone home by itself", b.global_position.distance_to(b.berth) < 1.0)

func t_edge():
	await aboard(Vector3(392, 50, 0))
	var far := 0.0
	for i in 60:
		await hold(0.1)
		far = maxf(far, absf(b.global_position.x))
	ok("you can't leave the chart", far < 420.0, "%.0f" % far)
	b.global_position = main.STORM_CENTER + Vector3(60, 60, 0)
	await hold(6.0)
	ok("the storm won't have you", ((b.global_position - main.STORM_CENTER) * Vector3(1, 0, 1)).length() > 75.0, "%.0f m" % ((b.global_position - main.STORM_CENTER) * Vector3(1, 0, 1)).length())
	b._get_out(true)
	b._go_home()
	b.overboard = false
	await hold(0.2)

func t_bump():
	# Straight at the tor.
	var tor: Vector3 = main.mainland.POS + Vector3(-55, 0, -38)
	await aboard(tor + Vector3(34, 26, 0))
	var into := 0.0
	var space = main.get_world_3d().direct_space_state
	for i in 200:
		await get_tree().physics_frame
		b.v = Vector3(-7, 0, 0)
		var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(b.global_position + Vector3(30, 1.1, 0), b.global_position + Vector3(0, 1.1, 0), 1))
		if not hit.is_empty(): into = maxf(into, hit.position.x - b.global_position.x)
	ok("it doesn't go through hills", into < 1.2, "%.1f m in" % into)
	main.has_bombs = true
	main.bombs = 3
	b.global_position = tor + Vector3(0, 70, 0)
	b.landed = false
	await hold(0.2)
	await get_tree().process_frame
	Input.action_press("bomb")
	await hold(0.1)
	Input.action_release("bomb")
	await hold(0.2)
	ok("a bomb goes down, not up", main.bombs == 2 and get_tree().get_nodes_in_group("bombs").size() == 1, "%d left, %d falling, %s, landed %s, aboard %s" % [main.bombs, get_tree().get_nodes_in_group("bombs").size(), main.state, b.landed, p.cart == b])
	b._get_out(true)
	b._go_home()
	b.overboard = false

func t_save():
	b.owned = true
	b.got = [0, 3, 11]
	var d: Dictionary = JSON.parse_string(JSON.stringify(b.pack()))
	b.unpack({})
	ok("an old save's no trouble", not b.owned and b.got.is_empty())
	b.unpack(d)
	ok("the kites are kept", b.owned and b.got == [0, 3, 11], str(b.got))
