extends Node3D
## The end of it: everything the Admiral has that floats, in lines, and everything you've got that
## floats, not in lines. Break the first line, and the next, and then there's only the Red Meridian.
## Every isle that's come has one thing it can do, once, when you run its signal up. (T)

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const Leases = preload("res://scripts/leases.gd")
const Fighter = preload("res://scripts/fighter.gd")
const FriendScript = preload("res://scripts/friend.gd")
const SloopScript = preload("res://scripts/sloop.gd")
const RaiderScript = preload("res://scripts/raider.gd")
const PrizeScript = preload("res://scripts/prize.gd")
const MeridianScript = preload("res://scripts/meridian.gd")
const FireworksScript = preload("res://scripts/fireworks.gd")

const START := Vector3(196, 0, 268)        # clear of Brawler's Ring, and Lenswick well behind you
const FAR := 270.0
const LINES := [
	{"name": "Collections", "ships": ["sloop", "sloop", "sloop", "fire"], "say": "\"All arrears to be settled at once,\" says somebody, through a very large trumpet."},
	{"name": "The Legal Department", "ships": ["cutter", "sloop", "mortar", "sloop"], "say": "They've all got the same hat on. They've all got a copy."},
	{"name": "Personnel", "ships": ["cutter", "sloop", "mines", "fire", "sloop"], "say": "The last of the lines. They don't look as if they want to be here. They've put themselves down for it."},
]
const SPOTS := [Vector2(-11, 3), Vector2(11, 3), Vector2(-16, 14), Vector2(16, 14), Vector2(-7, 17), Vector2(7, 17), Vector2(-23, 8), Vector2(23, 8), Vector2(-14, 28), Vector2(14, 28), Vector2(0, 26), Vector2(-26, 22), Vector2(26, 22), Vector2(-6, 38), Vector2(6, 38), Vector2(0, 50), Vector2(-32, 34), Vector2(32, 34), Vector2(-20, 46)]

var main: Node
var phase := ""                # "", line, between, flag, won
var line: int:                 # how many have gone already, even if you've had to go home since
	get:
		return main.lease.line
	set(v):
		main.lease.line = v
var fleet: Array = []
var friends: Array = []
var meridian: Node3D
var called := {}               # isle: its signal's been up
var cheer := 0.0
var fair := 0.0                # wind behind you wherever you point
var hush := 0.0                # none of them can shoot
var iron := 0.0                # none of it gets to you
var beam := {}
var going := {}                # ship: where, how fast and which way it's turning
var aim_t := 0.0
var wait := 0.0
var ashore := 0.0
var birds: Array = []
var tags := {}                 # ship: what's being done to her
var had := 0
var t := 0.0


func on() -> bool:
	return phase != "" and phase != "won"


func at_flag() -> bool:
	return phase == "flag"


# ---------------------------------------------------------------- calling everybody out

func muster(who: String) -> void:
	if on() or main.lease.beaten:
		return
	var n: int = main.lease.count()
	var pages := ["%d isles, so that's %d boats, counting the balloon. They'll follow you. Some of them will follow you by accident." % [n, n] if main.lease.ours("Windspire Islet") else "%d isles, so that's %d boats. They'll follow you. Some of them will follow you by accident." % [n, n],
		"She's off the south-east, with three lines of ships in front of her. Every isle's got one thing it can do. Run its signal up and it'll do it." if line == 0 else "She's still there. You've seen off %s already, and they've not come back." % (LINES[0].name if line == 1 else "two lines of them" if line == 2 else "all three lines")]
	if main.pages.size() >= 12 and line < 2:
		pages.append("And you've got the whole of that daybook. Read a bit out when you see somebody in a legal sort of hat.")
	if n < main.lease.sites.size():
		pages.append("There's %d more who'd come if they could. It'd be easier with them. It needn't wait for them." % (main.lease.sites.size() - n))
	if main.might.grade("cannon") < 3:
		pages.append("(Her ships are danger 5 and up, and your cannon's only good for %d. Ma Clinker would like a word.)" % (main.might.grade("cannon") + 1))
	main.open_dialog(who, pages, ["Call the fleet out", "Not just yet"], func(c: int):
		if c == 0:
			begin())


func begin() -> void:
	main.rope.cancel()
	for n in main.company.boats.keys():
		main.company._gone(n)
	main.shore.board()
	main.harpoon.let_go()
	main.hud.flash(Color(0, 0, 0, 1), 1.4)
	called.clear()
	cheer = 0.0
	fair = 0.0
	hush = 0.0
	iron = 0.0
	had = main.renown.counts.get("signals", 0)
	var b: Node3D = main.boat
	b.global_position = START
	var to: Vector3 = MeridianScript.POS - START
	b.heading = atan2(-to.x, -to.z)
	b.speed = 0.0
	b.holes.clear()
	b.water = 0.0
	b.anchored = false
	if not main.player.in_boat:
		main._board_boat()
	main.player.health = main.player.max_health
	main.tod = 0.30
	main.last_tod = 0.30
	main.cam_rig.yaw = b.heading
	main.cam_rig.snap()
	main.set_wind(b.heading + PI + 0.7, 60.0)
	main.wind_angle = main.wind_target
	var i := 0
	for n in main.lease.mine:
		if main.lease.ours(n):
			_come(n, "", i)
			i += 1
	# The ones you let go. They said they'd remember.
	for k in mini(main.spared, 3):
		_come("turncoat", ["the Paper Tiger", "the Late Fee", "the Fine Print"][k], i)
		i += 1
	if not is_instance_valid(meridian):
		meridian = MeridianScript.new()
		meridian.main = main
		meridian.held = true
		main.add_child(meridian)
	else:
		meridian.held = true
	phase = "between"
	wait = 1.2
	main.scenes.fleet(self)


func _come(n: String, word: String, i: int) -> Node3D:
	var f := FriendScript.new()
	f.main = main
	f.battle = self
	f.isle = n
	f.called = word
	f.spot = SPOTS[i % SPOTS.size()]
	var b: Node3D = main.boat
	var fwd: Vector3 = b.forward()
	f.position = b.global_position + fwd.cross(Vector3.UP).normalized() * f.spot.x - fwd * f.spot.y
	f.heading = b.heading
	main.add_child(f)
	friends.append(f)
	return f


func _next_line() -> void:
	if line >= LINES.size():
		phase = "flag"
		meridian.held = false
		main.hud.show_card("The Red Meridian", "There's nobody in front of her now.", "Bring down her masts")
		return
	var l: Dictionary = LINES[line]
	phase = "line"
	fleet.clear()
	var mid: Vector3 = main.boat.global_position.lerp(MeridianScript.POS, 0.55)
	var way: Vector3 = ((MeridianScript.POS - main.boat.global_position) * Vector3(1, 0, 1)).normalized()
	if way == Vector3.ZERO:
		way = Vector3.RIGHT
	var side := way.cross(Vector3.UP)
	var ships: Array = l.ships.duplicate()
	# The more of you there are, the more of them she sends.
	for k in clampi((friends.size() - 8) / 3, 0, 3):
		ships.append("sloop")
	var n: int = ships.size()
	for i in n:
		fleet.append(_enemy(ships[i], mid + side * (i - (n - 1) * 0.5) * 19.0 + way * (7.0 * (i % 2)), atan2(way.x, way.z)))
	main.play_sfx("horn")
	if line == 1 and main.pages.size() >= 12:
		_read_it_out()
		return
	main.hud.show_card(l.name, l.say, "Line %d of %d" % [line + 1, LINES.size()])
	if line == 0:
		get_tree().create_timer(6.0).timeout.connect(func():
			if on():
				main.hud.toast("T: the signal book. Everybody who's come can do one thing, once.", "flag", 8.0))


func _enemy(kind: String, at: Vector3, yaw: float) -> Node3D:
	var s: Node3D
	if kind == "sloop":
		s = SloopScript.new()
	elif kind == "cutter":
		s = PrizeScript.new()
	else:
		s = RaiderScript.new()
		s.kind = kind
	s.main = main
	s.tide_ship = true
	s.stays = true
	s.sight = 90.0
	s.announced = true
	s.position = at
	s.heading = yaw
	s.set_meta("danger", 5 if line == 0 else 6)
	main.add_child(s)
	s.health = int(s.health * (1.6 if kind == "cutter" else 2.0))
	return s


func _read_it_out() -> void:
	## Twelve pages, and the last one says who the isles belong to.
	phase = "between"
	wait = 13.0
	hush = 14.0
	main.hud.show_card("The Legal Department", "You read them page twelve. You read it quite loudly.", "Line 2 of 3")
	var ships := fleet.duplicate()
	get_tree().create_timer(5.0).timeout.connect(func():
		if phase == "":
			return
		main.hud.show_message("There's some whispering. There's quite a lot of whispering.\n\"We'd advise our client to settle,\" somebody says, and they turn round and go.", 6.5)
		main.play_sfx("win")
		main.renown.count("read_out")
		for s in ships:
			if is_instance_valid(s):
				s.stays = false
				s.leaving = true
				get_tree().create_timer(16.0).timeout.connect(func():
					if is_instance_valid(s):
						s.queue_free()))
	fleet.clear()
	line = 2


# ---------------------------------------------------------------- while it's going on

func foes() -> Array:
	## Whatever there is left to hit.
	if phase == "line":
		return fleet.filter(func(s): return is_instance_valid(s) and not s.dead and not ("phase" in s and s.phase in ["fight", "struck", "done"]))
	if phase == "flag" and is_instance_valid(meridian):
		if meridian.phase == "masts":
			return meridian.masts.filter(func(m): return not m.dead)
		if meridian.phase == "guns":
			return meridian.guns.filter(func(g): return not g.dead)
	if not on() and main.company.out_now():
		# An ordinary day. Anybody who's started on you.
		return get_tree().get_nodes_in_group("sloops").filter(func(s): return not s.dead and s.engaged and s.global_position.distance_to(main.boat.global_position) < 90.0)
	return []


func nearest(at: Vector3, within := 999.0) -> Node3D:
	var best: Node3D = null
	for f in foes():
		var d: float = Vector2(f.global_position.x - at.x, f.global_position.z - at.z).length()
		if d < within:
			within = d
			best = f
	return best


func mark_for(ship: Node3D) -> Node3D:
	## Who she's shooting at: you, or whoever of yours is nearest.
	if friends.is_empty() or randf() < 0.5:
		return main.boat
	var best: Node3D = main.boat
	var near: float = ship.global_position.distance_to(main.boat.global_position)
	for f in friends:
		if is_instance_valid(f) and f.out <= 0.0 and f.lift == 0.0:
			var d: float = f.global_position.distance_to(ship.global_position)
			if d < near:
				near = d
				best = f
	return best


func volley(f: Node3D, foe: Node3D) -> void:
	## They can all shoot. Every few seconds one of them can aim.
	var good := aim_t <= 0.0
	if good:
		aim_t = 9.0 / (1.0 + 0.10 * friends.size()) if on() else 5.0
	var c = main.CannonballScript.new()
	c.main = main
	main.add_child(c)
	var from: Vector3 = f.deck_at()
	c.global_position = from
	var to: Vector3 = foe.global_position + Vector3.UP
	if not on() and good:
		# Where she'll be, not where she is.
		var there := to
		for i in 3:
			to = there + ahead(foe, clampf(from.distance_to(to) / 26.0, 0.7, 2.2))
	if not good:
		to += Vector3(randf_range(3.5, 6.0) * (1.0 if randf() < 0.5 else -1.0), 0, randf_range(3.5, 6.0) * (1.0 if randf() < 0.5 else -1.0))
	c.velocity = arc(from, to, clampf(from.distance_to(to) / 26.0, 0.7, 2.2))
	main.play_sfx("boom")
	FX.muzzle(main, from, (c.velocity.normalized() + Vector3.UP * 0.1).normalized(), Color(1.0, 0.70, 0.30), 1.1, 5)


func watch(delta: float) -> void:
	## Which way everybody's going, and which way they're turning.
	for k in going.keys():
		if not is_instance_valid(k):
			going.erase(k)
	for s in foes():
		var at: Vector3 = s.global_position * Vector3(1, 0, 1)
		var q: Dictionary = going.get(s, {})
		if q.is_empty():
			going[s] = {"at": at, "v": Vector3.ZERO, "turn": 0.0}
			continue
		var v: Vector3 = (at - q.at) / maxf(delta, 0.001)
		if v.length() > 0.5 and q.v.length() > 0.5:
			q.turn = lerpf(q.turn, clampf(q.v.signed_angle_to(v, Vector3.UP) / maxf(delta, 0.001), -1.6, 1.6), clampf(delta * 4.0, 0.0, 1.0))
		q.v = v if v.length() < 30.0 else Vector3.ZERO
		q.at = at


func ahead(foe: Node3D, secs: float) -> Vector3:
	var q: Dictionary = going.get(foe, {})
	if q.is_empty():
		return Vector3.ZERO
	var out := Vector3.ZERO
	for i in 6:
		out += q.v.rotated(Vector3.UP, q.turn * secs * (i + 0.5) / 6.0) * secs / 6.0
	return out


static func arc(from: Vector3, to: Vector3, secs: float) -> Vector3:
	var d := to - from
	return Vector3(d.x, 0, d.z) / secs + Vector3.UP * ((d.y + 0.5 * 11.0 * secs * secs) / secs)


func guarded() -> bool:
	return iron > 0.0


func cheered() -> float:
	return 2.0 if cheer > 0.0 else 1.0


func _process(delta: float) -> void:
	t += delta
	if phase == "" or phase == "won":
		if main.company.out_now() and main.state == "play":
			_wheel_about()
			_tick(delta)
		return
	if main.scenes.on:
		return
	_wheel_about()
	if main.state != "play":
		return
	_tick(delta)
	if main.player.health <= 0 or main.died_timer >= 0.0:
		break_off("They've gone back to where they were, and so have you.")
		return
	var aboard := _boarding()
	if not main.player.in_boat and not aboard:
		ashore += delta
		if ashore > 6.0 and Vector2(main.player.global_position.x - main.boat.global_position.x, main.player.global_position.z - main.boat.global_position.z).length() > 14.0:
			break_off("Everybody's noticed you've got out. They've gone home for their tea.")
			return
	else:
		ashore = 0.0
	if Vector2(main.boat.global_position.x - MeridianScript.POS.x, main.boat.global_position.z - MeridianScript.POS.z).length() > FAR:
		break_off("You've gone. So they've gone. She's still there.")
		return
	match phase:
		"between":
			wait -= delta
			if wait <= 0.0:
				_next_line()
		"line":
			fleet = fleet.filter(func(s): return is_instance_valid(s) and not s.dead and not ("phase" in s and s.phase in ["struck", "done"]))
			if fleet.is_empty() and not aboard:
				_line_gone()
		"flag":
			if is_instance_valid(meridian) and meridian.phase in ["masts", "guns"] and Input.is_action_just_pressed("warp"):
				_book()
	if phase in ["line", "between"] and main.player.in_boat and Input.is_action_just_pressed("warp"):
		_book()


func _wheel_about() -> void:
	for i in birds.size():
		if is_instance_valid(birds[i][0]) and is_instance_valid(birds[i][1]):
			wheel(birds[i][0], birds[i][1].global_position + Vector3.UP * 3.4, t * 1.6, i, 3.4)


func _tick(delta: float) -> void:
	## Whatever anybody's signal has started.
	aim_t -= delta
	if not on():
		watch(delta)
	cheer = maxf(cheer - delta, 0.0)
	iron = maxf(iron - delta, 0.0)
	fair = maxf(fair - delta, 0.0)
	if hush > 0.0:
		hush -= delta
		if hush <= 0.0:
			_shoo()
	if fair > 0.0:
		main.wind_angle = lerp_angle(main.wind_angle, main.boat.heading + PI, clampf(delta * 3.0, 0.0, 1.0))
		main.wind_target = main.wind_angle
	if not beam.is_empty():
		_shine(delta)
	for s in tags.keys():
		if not is_instance_valid(s) or s.dead or s.stuck <= 0.0:
			for n in tags[s]:
				if is_instance_valid(n):
					n.queue_free()
			tags.erase(s)


func _boarding() -> bool:
	for s in fleet:
		if is_instance_valid(s) and "phase" in s and s.phase in ["fight", "struck"]:
			return true
	return is_instance_valid(meridian) and meridian.phase in ["deck", "duel"]


func _line_gone() -> void:
	line += 1
	phase = "between"
	wait = 9.0
	main.play_sfx("win")
	main.glass += 120
	main.planks = mini(main.planks + 4, main.plank_cap())
	main.player.health = main.player.max_health
	for f in friends:
		if is_instance_valid(f):
			f.patch_up()
	main.hud.show_message("%s, please leave by the nearest exit.\nEverybody's bailed out and nailed up.  (+120 doubloons, 4 planks)" % LINES[line - 1].name, 5.5)
	main.save_game()


func break_off(words: String) -> void:
	phase = ""
	for s in fleet:
		if is_instance_valid(s):
			s.queue_free()
	fleet.clear()
	for f in friends:
		if is_instance_valid(f):
			f.queue_free()
	friends.clear()
	_shoo()
	beam = {}
	if is_instance_valid(meridian):
		meridian._clear()
		meridian.queue_free()
	meridian = null
	main.hud.set_boss("", 0.0)
	main.hud.show_message(words + ("\nWhat you've sunk is still sunk. Call the fleet out again when you like." if line > 0 else "\nCall the fleet out again when you like."), 6.0)
	main.save_game()


# ---------------------------------------------------------------- the signal book

func left() -> Array:
	return friends.filter(func(f): return is_instance_valid(f) and Leases.ISLES.has(f.isle) and not called.has(f.isle))


func _book() -> void:
	var up := left()
	if up.is_empty():
		main.hud.show_message("That's the whole book. You're down to waving.", 2.5)
		return
	var rows: Array = []
	for f in up:
		var q: Dictionary = Leases.ISLES[f.isle]
		rows.append({"text": q.ship[0], "extra": f.isle, "note": q.signal[1]})
	rows.append("Shut the book")
	main.open_dialog("The signal book", ["Whose is it to be?"], rows, func(c: int):
		if c >= 0 and c < up.size() and is_instance_valid(up[c]):
			call_up(up[c]))


func call_up(f: Node3D) -> void:
	var n: String = f.isle
	called[n] = true
	main.renown.count("signals")
	main.play_sfx("horn")
	var q: Dictionary = Leases.ISLES[n]
	main.hud.show_message("%s!\n%s" % [q.ship[0].to_upper(), q.signal[1]], 4.5)
	f.patch_up()
	call("_do_" + str(q.signal[0]), f)


func big() -> Node3D:
	var best: Node3D = null
	var most := -1.0
	for s in foes():
		var k: float = float(s.health) + (100.0 if s.is_in_group("prizes") else 0.0)
		if k > most:
			most = k
			best = s
	return best


func smite(foe: Node3D, k := 1.0) -> void:
	## Something of ours has landed on her.
	if not is_instance_valid(foe) or foe.dead:
		return
	foe.hurt = 0.0
	main.might.strike(foe, Vector3.FORWARD, 3.0 * k, "cannon")


func hold(foe: Node3D, secs: float) -> void:
	if foe.is_in_group("sloops"):
		foe.stuck = secs
	else:
		hush = maxf(hush, secs)


func _toss(model: Node3D, from: Vector3, to: Vector3, secs: float, high: float, land: Callable) -> void:
	main.add_child(model)
	model.global_position = from
	var tw := model.create_tween()
	tw.tween_method(func(k: float):
		model.global_position = from.lerp(to, k) + Vector3.UP * high * 4.0 * k * (1.0 - k)
		model.rotation.x += 0.12, 0.0, 1.0, secs)
	tw.tween_callback(func():
		land.call()
		model.queue_free())


func _do_cheer(f: Node3D) -> void:
	cheer = 20.0
	main.player.health = main.player.max_health
	main.play_sfx("roar")
	for o in friends:
		if is_instance_valid(o):
			o.patch_up()
			main.hitmarks.shout(["GO ON", "HAVE AT THEM", "HOORAY", "MIND YOUR HEADS", "WHERE ARE WE"][randi() % 5], o.deck_at() + Vector3.UP * 1.5)
	main.hitmarks.shout("GET ON WITH IT", f.deck_at() + Vector3.UP * 2.0)


func _do_wind(_f: Node3D) -> void:
	fair = 45.0
	main.play_sfx("gust")


func _do_stones(f: Node3D) -> void:
	if f.sling:
		var tw := f.create_tween()
		tw.tween_property(f.sling, "rotation:x", -2.0, 0.30).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	for i in 6:
		var foe := nearest(main.boat.global_position)
		if foe == null:
			return
		var rock := Node3D.new()
		Toon.add(rock, Toon.model("rock_" + ["a", "b", "c"][i % 3]), Color(0.54, 0.52, 0.52), Vector3.ZERO, Vector3(0, i * 70.0, 0), Vector3.ONE * 1.5)
		var mark: Node3D = foe
		var to := foe.global_position + Vector3(randf_range(-2.5, 2.5), 0.6, randf_range(-3, 3))
		_toss(rock, f.deck_at(), to, 1.5 + i * 0.16, 16.0, func():
			main.spawn_burst(to, Color(0.72, 0.70, 0.68), 24, 0.34)
			main.play_sfx("boom")
			main.shake_camera(0.25)
			smite(mark, 1.0))


func _do_gulls(_f: Node3D) -> void:
	hush = maxf(hush, 20.0)
	main.play_sfx("squawk")
	for s in foes():
		for i in 9:
			birds.append([gull(main), s])


func _do_iron(f: Node3D) -> void:
	iron = 22.0
	main.play_sfx("clang")
	f.goal = Vector3.INF
	f.spot = Vector2(0, -8.0)


func _do_writ(f: Node3D) -> void:
	var foe := big()
	if foe == null:
		return
	var paper := Node3D.new()
	Toon.add(paper, Toon.box(Vector3(1.6, 2.2, 0.03)), Color(0.96, 0.92, 0.80), Vector3.ZERO)
	for k in 6:
		Toon.add(paper, Toon.box(Vector3(1.1 - 0.12 * (k % 3), 0.07, 0.05)), Color(0.24, 0.20, 0.20), Vector3(0, 0.75 - k * 0.26, 0))
	_toss(paper, f.deck_at(), foe.global_position + Vector3.UP * 3.0, 1.3, 7.0, func():
		if is_instance_valid(foe) and not foe.dead:
			hold(foe, 28.0)
			_pin(foe, "READING IT", Color(0.96, 0.92, 0.80))
			main.play_sfx("tick"))


func _pin(foe: Node3D, words: String, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = words
	l.font_size = 90
	l.pixel_size = 0.014
	l.outline_size = 24
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = c
	l.outline_modulate = Color(0.12, 0.10, 0.12)
	l.position.y = 7.5
	foe.add_child(l)
	if foe.is_in_group("sloops"):
		tags[foe] = tags.get(foe, []) + [l]
	else:
		l.create_tween().tween_interval(6.0).finished.connect(l.queue_free)
	return l


func _do_bombs(f: Node3D) -> void:
	var list := foes()
	list.sort_custom(func(a, b): return a.global_position.x < b.global_position.x)
	f.busy = 12.0
	var i := 0
	for s in list:
		var mark: Node3D = s
		for k in 2:
			get_tree().create_timer(1.0 + i * 0.55).timeout.connect(func():
				if not is_instance_valid(mark) or mark.dead or not on():
					return
				if is_instance_valid(f):
					f.goal = mark.global_position
				var keg := Node3D.new()
				Beasts._scenery(keg, "isle", DressScript.BASE, "dg_keg", Vector3.ZERO, 0.0, 1.0, {})
				var to: Vector3 = mark.global_position + Vector3(randf_range(-1.5, 1.5), 0.8, randf_range(-2, 2))
				_toss(keg, to + Vector3(randf_range(-4, 4), 15.0, randf_range(-4, 4)), to, 0.9, 0.0, func():
					FX.fireball(main, to, 2.6)
					main.play_sfx("boom")
					main.shake_camera(0.2)
					smite(mark, 0.9)))
			i += 1
	get_tree().create_timer(3.0 + i * 0.55).timeout.connect(func():
		if is_instance_valid(f):
			f.goal = Vector3.INF)


func _do_ropes(f: Node3D) -> void:
	var foe := big()
	if foe == null:
		return
	var line_ := Toon.add(main, Toon.cyl(0.07, 0.07, 1.0, 6), Color(0.82, 0.70, 0.46))
	main.play_sfx("whip")
	var tw := line_.create_tween()
	tw.tween_method(func(k: float):
		if not is_instance_valid(foe) or not is_instance_valid(f):
			line_.visible = false
			return
		var a: Vector3 = f.deck_at()
		var b: Vector3 = a.lerp(foe.global_position + Vector3.UP * 4.0, minf(k * 4.0, 1.0))
		line_.global_position = (a + b) * 0.5
		if a.distance_to(b) > 0.3:
			line_.look_at(b, Vector3.UP)
			line_.rotate_object_local(Vector3.RIGHT, PI * 0.5)
			line_.scale = Vector3(1, a.distance_to(b), 1), 0.0, 1.0, 5.0)
	tw.tween_callback(func():
		line_.queue_free()
		if not is_instance_valid(foe) or foe.dead:
			return
		if foe.has_method("fall"):
			smite(foe, 2.0)
			smite(foe, 2.0)
		elif foe.is_in_group("prizes") and foe.phase == "sail":
			foe.hurt = 0.0
			foe.set_meta("hale", true)
			foe.health = mini(foe.health, int(foe.HULL_HP * 0.5) + 1)
			foe.hit(Vector3.FORWARD, 3)
		else:
			hold(foe, 24.0)
			_pin(foe, "TIED UP", Color(0.95, 0.80, 0.50))
			smite(foe)
		main.play_sfx("boom"))


func _do_fire(f: Node3D) -> void:
	var foe := nearest(f.global_position)
	if foe == null:
		return
	f.goal = foe.global_position
	f.busy = 6.0
	var go := func():
		if not is_instance_valid(f):
			return
		var at: Vector3 = foe.global_position if is_instance_valid(foe) else f.global_position
		f.goal = Vector3.INF
		FX.fireball(main, at + Vector3.UP, 6.0)
		main.play_sfx("boom")
		main.play_sfx("thunder")
		main.shake_camera(0.6)
		for s in foes():
			if s.global_position.distance_to(at) < 34.0:
				smite(s, 1.0)
				var st = s.get_node_or_null("Status") if is_instance_valid(s) else null
				if st != null and not s.dead:
					st.ignite(9.0) if s.is_in_group("sloops") else st.ignite()
	# She goes there as fast as a boat on fire goes.
	var tw := f.create_tween()
	tw.tween_property(f, "global_position", foe.global_position + Vector3(2.5, 0, 0), clampf(f.global_position.distance_to(foe.global_position) / 22.0, 0.8, 3.5))
	tw.tween_callback(go)


func _do_brawl(f: Node3D) -> void:
	var foe := big()
	if foe == null:
		return
	main.play_sfx("roar")
	for i in 5:
		var man := Node3D.new()
		Fighter.make(man, ["marlo", "pudding", "wrecker"][i % 3])
		_toss(man, f.deck_at(), foe.global_position + Vector3(randf_range(-1, 1), 1.6, randf_range(-2, 2)), 1.1 + i * 0.14, 6.0, func(): main.play_sfx("hit"))
	get_tree().create_timer(4.0).timeout.connect(func():
		if not is_instance_valid(foe) or foe.dead or not on():
			return
		if not foe.is_in_group("sloops"):
			# Nobody's taking the Meridian by herself. They can throw a few people off it, though.
			meridian.thinned += 3
			for g in 2:
				smite(foe, 1.4)
			main.hitmarks.shout("MIND OUT BELOW", foe.global_position + Vector3.UP * 4.0)
			return
		var at: Vector3 = foe.global_position
		main.hitmarks.shout("OURS", at + Vector3.UP * 5.0)
		main.play_sfx("win")
		fleet.erase(foe)
		foe.dead = true
		foe.queue_free()
		var g := _come("turncoat", "Technically Ours", friends.size())
		g.global_position = at)


func _do_fog(_f: Node3D) -> void:
	hush = maxf(hush, 24.0)
	for s in foes():
		var p := CPUParticles3D.new()
		p.amount = 26
		p.lifetime = 4.0
		p.preprocess = 2.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(6, 0.6, 6)
		p.gravity = Vector3(0, 0.1, 0)
		p.initial_velocity_max = 0.8
		p.scale_amount_min = 3.0
		p.scale_amount_max = 6.0
		var q := QuadMesh.new()
		q.size = Vector2(1.6, 1.6)
		q.material = Toon.soft(Color(0.86, 0.90, 0.88, 0.34))
		p.mesh = q
		s.add_child(p)
		p.position.y = 1.2
		birds.append([p, null])


func _do_lens(f: Node3D) -> void:
	var ray := Toon.add(main, Toon.cyl(0.16, 0.34, 1.0, 10), Color(1.0, 0.92, 0.55))
	ray.material_override = Toon.unshaded(Color(1.0, 0.92, 0.55, 0.75), true)
	ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam = {"from": f, "node": ray, "left": 11.0, "tick": 0.6}


func _shine(delta: float) -> void:
	beam.left -= delta
	beam.tick -= delta
	var foe := nearest(beam.from.global_position) if is_instance_valid(beam.from) else null
	if beam.left <= 0.0 or not is_instance_valid(beam.from):
		beam.node.queue_free()
		beam = {}
		return
	beam.node.visible = foe != null
	if foe == null:
		return
	var a: Vector3 = beam.from.deck_at()
	var b: Vector3 = foe.global_position + Vector3.UP * 1.6
	beam.node.global_position = (a + b) * 0.5
	if a.distance_to(b) > 0.3:
		beam.node.look_at(b, Vector3.UP)
		beam.node.rotate_object_local(Vector3.RIGHT, PI * 0.5)
		beam.node.scale = Vector3(1, a.distance_to(b), 1)
	if beam.tick <= 0.0:
		beam.tick = 1.6
		main.spawn_burst(b, Color(1.0, 0.7, 0.25), 14, 0.2)
		smite(foe, 0.8)


func _do_mend(f: Node3D) -> void:
	f.goal = main.boat.global_position + main.boat.forward().cross(Vector3.UP) * 6.0
	main.boat.holes.clear()
	main.boat.water = 0.0
	main.player.health = main.player.max_health
	main.planks = main.plank_cap()
	main.play_sfx("hammer")
	for i in 5:
		get_tree().create_timer(0.3 * i).timeout.connect(func():
			main.spawn_burst(main.boat.global_position + Vector3(randf_range(-1, 1), 0.8, randf_range(-2, 2)), Color(0.86, 0.68, 0.42), 10, 0.16)
			main.play_sfx("hit"))
	get_tree().create_timer(5.0).timeout.connect(func():
		if is_instance_valid(f):
			f.goal = Vector3.INF)


func _do_ram(f: Node3D) -> void:
	if f.ram:
		f.ram.visible = false
	main.play_sfx("bellow")
	_leap(f.deck_at(), 4, null)


func _leap(from: Vector3, hops: int, last: Node3D) -> void:
	var list := foes()
	if hops <= 0 or list.is_empty() or not on():
		return
	if list.size() > 1:
		list.erase(last)
	list.sort_custom(func(a, b): return a.global_position.distance_to(from) < b.global_position.distance_to(from))
	var foe: Node3D = list[0]
	var beast := Node3D.new()
	var g := Beasts.make(beast, "goat", {0: Color(0.36, 0.30, 0.26), 2: Color(0.80, 0.70, 0.50)})
	g.scale = Vector3.ONE * 2.3
	var to: Vector3 = foe.global_position + Vector3.UP * 1.5
	_toss(beast, from, to, clampf(from.distance_to(to) / 26.0, 0.7, 1.8), 7.0, func():
		main.shake_camera(0.45)
		main.play_sfx("boom")
		main.spawn_burst(to, Color(0.80, 0.62, 0.40), 36, 0.36)
		main.hitmarks.shout(["BAAA", "MAAA", "EXCUSE ME"][randi() % 3], to + Vector3.UP * 2.0)
		smite(foe, 2.0)
		_leap(to, hops - 1, foe))


func _do_ice(_f: Node3D) -> void:
	var foe := big()
	if foe == null:
		return
	hold(foe, 32.0)
	main.play_sfx("chime")
	smite(foe, 1.0)
	if not is_instance_valid(foe) or foe.dead:
		return
	_pin(foe, "STUCK", Color(0.72, 0.92, 1.0))
	var ring := Node3D.new()
	foe.add_child(ring)
	for i in 9:
		var a := i * TAU / 9.0
		Beasts.frost(ring, "ice_floe" if i % 3 else "ice_spikes", Vector3(cos(a) * 4.0, 0.1, sin(a) * 6.4), a, 0.9)
	if foe.is_in_group("sloops"):
		tags[foe] = tags.get(foe, []) + [ring]
	else:
		ring.create_tween().tween_interval(30.0).finished.connect(ring.queue_free)


func _do_guns(f: Node3D) -> void:
	for i in 14:
		get_tree().create_timer(0.8 + i * 0.22).timeout.connect(func():
			var list := foes()
			if list.is_empty() or not on():
				return
			var foe: Node3D = list[i % list.size()]
			var ball := Node3D.new()
			Toon.add(ball, Toon.sphere(0.5, 12, 7), Color(0.14, 0.14, 0.17))
			var to: Vector3 = foe.global_position + Vector3(randf_range(-2, 2), 0.8, randf_range(-3, 3))
			var from: Vector3 = f.deck_at() if is_instance_valid(f) else to + Vector3(-60, 20, 0)
			main.play_sfx("boom")
			FX.muzzle(main, from, Vector3.UP, Color(1.0, 0.7, 0.3), 1.8, 7)
			_toss(ball, from, to, 1.5, 14.0, func():
				FX.fireball(main, to, 1.8)
				main.shake_camera(0.18)
				if i % 2 == 0:
					smite(foe, 1.0)))


# ---------------------------------------------------------------- gulls

func gull(parent: Node) -> Node3D:
	var g := Node3D.new()
	var white := Color(0.95, 0.95, 0.93)
	Toon.add(g, Toon.sphere(0.12, 8, 5), white, Vector3.ZERO, Vector3.ZERO, Vector3(0.8, 0.8, 1.9))
	for s in [-1.0, 1.0]:
		var w := Node3D.new()
		w.name = "l" if s < 0.0 else "r"
		g.add_child(w)
		Toon.add(w, Toon.box(Vector3(0.50, 0.025, 0.20)), white, Vector3(0.27 * s, 0.02, 0.02))
		Toon.add(w, Toon.box(Vector3(0.22, 0.022, 0.15)), Color(0.22, 0.22, 0.26), Vector3(0.60 * s, 0.02, 0.05))
	parent.add_child(g)
	g.top_level = true
	return g


func wheel(g: Node3D, mid: Vector3, now: float, i: int, r: float) -> void:
	if not g.has_node("l"):
		return
	var a := now * (0.9 + 0.13 * (i % 4)) + i * 2.4
	var at := mid + Vector3(cos(a) * r * (0.7 + 0.12 * (i % 5)), sin(now * 1.7 + i) * 0.8, sin(a) * r * (0.7 + 0.12 * (i % 3)))
	g.global_position = at
	g.rotation.y = -a + PI
	var flap := sin(now * 11.0 + i * 1.7) * 0.6
	g.get_node("l").rotation.z = -flap
	g.get_node("r").rotation.z = flap


func _shoo() -> void:
	for q in birds:
		if is_instance_valid(q[0]):
			q[0].queue_free()
	birds.clear()


# ---------------------------------------------------------------- what's next, and the end

func objective() -> String:
	var up := left().size()
	var tail := "      T  Signal book (%d left)" % up if up > 0 and main.player.in_boat else ""
	match phase:
		"line":
			return "%s: %d still afloat%s" % [LINES[line].name, foes().size(), tail]
		"between":
			return ("%s next" % (LINES[line].name if line < LINES.size() else "The Red Meridian")) + tail
	if is_instance_valid(meridian):
		match meridian.phase:
			"masts": return "Bring down her masts" + tail
			"guns": return "Silence her deck guns" + tail
			"board": return "Come alongside and board her"
			"deck": return "Clear the deck"
	return "The Admiral"


func target() -> Array:
	if phase == "line":
		var foe := nearest(main.boat.global_position)
		if foe != null:
			return [foe.global_position, LINES[line].name, false]
	return [MeridianScript.POS, "the Red Meridian", false]


func won(at: Vector3) -> void:
	phase = "won"
	line = LINES.size()
	_shoo()
	var refund: int = main.lease.paid
	main.lease.call_it_all()
	main.lease.paid = 0
	main.glass += 500 + refund
	if not main.hats_owned.has("Admiral's Bicorne"):
		main.hats_owned.append("Admiral's Bicorne")
	main.hat = "Admiral's Bicorne"
	main.apply_hat()
	main.sail_dye = "White Ensign"
	main.apply_sail()
	main.play_sfx("win")
	main.hud.flash(Color(1, 1, 1, 0.6), 1.0)
	for i in 10:
		main.spawn_pickup("glass", 10, at + Vector3(randf_range(-14, 14), 0.5, randf_range(-26, 26)), false, true)
	for i in 14:
		get_tree().create_timer(1.0 + i * 0.45).timeout.connect(func():
			FireworksScript.launch(main, main.boat.global_position + Vector3(randf_range(-24, 24), 0.5, randf_range(-24, 24))))
	get_tree().create_timer(2.0).timeout.connect(func():
		main.hud.show_message("The Redsail fleet turns for home. The isles belong to whoever's stood on them.\n+500 doubloons, the ADMIRAL'S BICORNE and the WHITE ENSIGN sail%s" % ("\nand an envelope: every fee you ever paid, with a receipt.  (+%d)" % refund if refund > 0 else "."), 8.0))
	main.save_game()
	get_tree().create_timer(11.0).timeout.connect(func():
		for f in friends:
			if is_instance_valid(f):
				f.queue_free()
		friends.clear()
		main._show_credits())
