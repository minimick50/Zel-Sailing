extends Node3D
## The Red Meridian, flagship of the Redsail home fleet: a three-decker as long as
## an island. Bring down her masts, silence her guns, board her with everyone
## you've got, and find the Admiral.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const WakeTrail = preload("res://scripts/wake_trail.gd")
const TidebombScript = preload("res://scripts/tidebomb.gd")
const FlagGunScript = preload("res://scripts/flaggun.gd")
const CrakeScript = preload("res://scripts/crake.gd")
const AllyScript = preload("res://scripts/ally.gd")

const POS := Vector3(236, 0, 206)
const DECK := 4.4
const HALF := Vector2(4.3, 15.4)
const MASTS := [[-10.5, 15.5, 10.5], [0.5, 17.5, 11.5], [10.0, 13.0, 9.0]]
const GUN_SPOTS := [[1.0, -7.0], [-1.0, -7.0], [1.0, 1.0], [-1.0, 1.0], [1.0, 7.0], [-1.0, 7.0]]

var main: Node
var phase := "masts"       # masts, guns, board, deck, duel, won
var masts: Array = []
var guns: Array = []
var foes: Array = []
var allies: Array = []
var crake: Node3D
var broad_t := 5.0
var broad: Array = []
var ports: Array = []
var announced := false
var board_side := 1.0
var t := 0.0
var help_t := 6.0


class Mast extends Node3D:
	var main: Node
	var ship: Node3D
	var size := 2.6
	var health := 9
	var dead := false
	var hurt := 0.0
	var top: Node3D
	var mats: Array = []

	func hit(_dir: Vector3, dmg: int) -> void:
		if dead or hurt > 0.2 or ship.phase != "masts":
			return
		if dmg < 3:
			main.play_sfx("clang")
			return
		health -= dmg
		hurt = 0.35
		main.play_sfx("hit")
		main.shake_camera(0.15)
		main.spawn_burst(global_position + Vector3.UP * 3.0, Color(0.85, 0.65, 0.42), 24, 0.3)
		if health <= 0:
			fall()

	func chain() -> void:
		## What chain shot is for.
		hurt = 0.0
		if not dead:
			health -= 3
			main.spawn_burst(global_position + Vector3.UP * 5.0, Color(0.9, 0.3, 0.25), 20, 0.3)
			if health <= 0:
				fall()

	func ignite() -> void:
		chain()

	func fall() -> void:
		if dead:
			return
		dead = true
		remove_from_group("hittable")
		main.play_sfx("boom")
		main.play_sfx("thunder")
		main.shake_camera(0.7)
		var side := 1.0 if main.boat.global_position.x < global_position.x else -1.0
		var tw := top.create_tween()
		tw.tween_property(top, "rotation:z", -1.45 * side, 2.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func():
			for k in 5:
				main.spawn_burst(global_position + Vector3(side * (6.0 + k * 2.4), 0.3, 0), Color(0.9, 0.97, 1.0), 20, 0.5)
			main.play_sfx("splash"))
		tw.tween_property(top, "position:y", -9.0, 2.6).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): top.visible = false)
		ship.mast_down()

	func _process(delta: float) -> void:
		if hurt > 0.0:
			hurt = maxf(hurt - delta, 0.0)
			for m in mats:
				m.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)))


func _ready() -> void:
	add_to_group("always_awake")
	global_position = POS
	var hull := Color(0.90, 0.87, 0.80)
	var red := Color(0.66, 0.12, 0.13)
	var dark := Color(0.22, 0.14, 0.12)
	var gold := Color(0.95, 0.75, 0.35)
	for pair in [["galleon_hull", red.darkened(0.25)], ["galleon_rail", hull], ["galleon_band", gold]]:
		var mi := Toon.add(self, Toon.model(pair[0]), pair[1], Vector3(0, DECK - 3.4, -2.2), Vector3.ZERO, Vector3(10.0, 6.8, 38.0), false)
		mi.visibility_range_end = 0.0
	WakeTrail.attach(main, self, 16.0, 4.6, WakeTrail.ship_outline(17.5, 4.7, -2.4, 0.25), 2.4)
	for y in [DECK - 1.15, DECK - 2.35]:
		var strake := Toon.add(self, Toon.box(Vector3(9.35, 0.16, 27.0)), gold, Vector3(0, y + 0.55, 0.4), Vector3.ZERO, Vector3.ONE, false)
		strake.visibility_range_end = 0.0
	var boards := Toon.add(self, Toon.box(Vector3(9.0, 0.08, 31.0)), Color(0.66, 0.50, 0.33), Vector3(0, DECK, 0), Vector3.ZERO, Vector3.ONE, false)
	boards.material_override = Toon.mat_surface(Color(0.66, 0.50, 0.33), 4)
	# Three rows of gunports; each opens a moment before it fires.
	for s in [-1.0, 1.0]:
		for k in 7:
			for row in 2:
				var lid := Toon.add(self, Toon.box(Vector3(0.10, 0.62, 0.72)), dark, Vector3(4.72 * s, DECK - 1.15 - row * 1.2, -10.5 + k * 3.6), Vector3.ZERO, Vector3.ONE, false)
				lid.visibility_range_end = 260.0
				if row == 0:
					lid.material_override = Toon.mat_unique(dark, false)
					ports.append([lid, s, k])
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	_box(body, Vector3(9.2, 7.0, 32.0), Vector3(0, DECK - 3.5, 0))
	for s in [-1.0, 1.0]:
		_box(body, Vector3(0.3, 1.0, 31.0), Vector3(4.55 * s, DECK + 0.5, 0))
	var walls := StaticBody3D.new()
	walls.collision_layer = 64
	walls.collision_mask = 0
	add_child(walls)
	for w in [[Vector3(0.3, 8, 32), Vector3(HALF.x + 0.15, DECK + 4, 0)], [Vector3(0.3, 8, 32), Vector3(-HALF.x - 0.15, DECK + 4, 0)], [Vector3(9, 8, 0.3), Vector3(0, DECK + 4, -HALF.y)], [Vector3(9, 8, 0.3), Vector3(0, DECK + 4, HALF.y)]]:
		_box(walls, w[0], w[1])
	# The quarterdeck, two steps up, where she waits.
	Toon.add(self, Toon.box(Vector3(8.9, 0.5, 6.0)), red, Vector3(0, DECK + 0.25, 12.4), Vector3.ZERO, Vector3.ONE, false)
	var qd := Toon.add(self, Toon.box(Vector3(8.8, 0.08, 5.9)), Color(0.72, 0.56, 0.38), Vector3(0, DECK + 0.52, 12.4), Vector3.ZERO, Vector3.ONE, false)
	qd.material_override = Toon.mat_surface(Color(0.72, 0.56, 0.38), 4)
	_box(body, Vector3(8.9, 0.5, 6.0), Vector3(0, DECK + 0.25, 12.4))
	var ramp := CollisionShape3D.new()
	var rb := BoxShape3D.new()
	rb.size = Vector3(8.9, 0.12, 1.5)
	ramp.shape = rb
	ramp.position = Vector3(0, DECK + 0.22, 8.85)
	ramp.rotation.x = -0.36
	body.add_child(ramp)
	for k in 2:
		Toon.add(self, Toon.box(Vector3(8.9, 0.22, 0.45)), Color(0.60, 0.44, 0.30), Vector3(0, DECK + 0.11 + k * 0.17, 8.9 + k * 0.4), Vector3.ZERO, Vector3.ONE, false)
	for m in MASTS:
		_mast(body, m, red, dark, gold)
	for s in [-1.0, 1.0]:
		for z in [15.6, 9.6]:
			var lan := Node3D.new()
			lan.position = Vector3(4.2 * s, DECK + 2.6, z)
			lan.scale = Vector3.ONE * 2.0
			add_child(lan)
			Toon.add(self, Toon.cyl(0.07, 0.09, 2.2, 8), gold, Vector3(4.2 * s, DECK + 1.2, z), Vector3.ZERO, Vector3.ONE, false)
			Toon.add(lan, Toon.model("lantern_frame"), gold, Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
			Toon.add(lan, Toon.model("lantern_glass"), Color(1.0, 0.5, 0.35), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false).material_override = Toon.unshaded(Color(1.0, 0.52, 0.38))
	for g in GUN_SPOTS:
		var gun := FlagGunScript.new()
		gun.main = main
		gun.ship = self
		gun.side = g[0]
		gun.position = Vector3(3.3 * g[0], DECK - 1.2, g[1])
		add_child(gun)
		gun.dead = true
		gun.remove_from_group("hittable")
		guns.append(gun)


func _box(b: StaticBody3D, size_: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size_
	cs.shape = bx
	cs.position = pos
	b.add_child(cs)


func _mast(body: StaticBody3D, spec: Array, red: Color, dark: Color, gold: Color) -> void:
	var z: float = spec[0]
	var h: float = spec[1]
	var w: float = spec[2]
	var m := Mast.new()
	m.main = main
	m.ship = self
	m.position = Vector3(0, 1.4, z)
	m.set_meta("hit_offset", 0.5)
	m.name = "Mast"
	add_child(m)
	m.add_to_group("hittable")
	# Cannonballs look for a child called Status to chain or burn.
	var st := StatusRelay.new()
	st.name = "Status"
	st.mast = m
	m.add_child(st)
	m.top = Node3D.new()
	m.top.position = Vector3(0, DECK - 1.4, 0)
	m.add_child(m.top)
	Toon.add(self, Toon.cyl(0.36, 0.40, 1.2, 12), dark, Vector3(0, DECK + 0.6, z), Vector3.ZERO)
	_box(body, Vector3(0.7, 4.0, 0.7), Vector3(0, DECK + 2.0, z))
	for q in [[Toon.cyl(0.18, 0.34, h, 12), dark, Vector3(0, h * 0.5 + 0.5, 0)], [Toon.sphere(0.32, 12, 6), gold, Vector3(0, h + 0.6, 0)]]:
		var mi := Toon.add(m.top, q[0], q[1], q[2])
		mi.visibility_range_end = 0.0
	for k in 2:
		var sh := h * (0.40 - 0.08 * k)
		var y := h * (0.36 + 0.40 * k)
		var sw := w * (1.0 - 0.24 * k)
		var cloth := Toon.add(m.top, Toon.sail_mesh(), Color(0.95, 0.93, 0.87), Vector3(0, y, 0.28), Vector3.ZERO, Vector3(sw, sh, 4.2))
		var cm: ShaderMaterial = Toon.mat_cloth(Color(0.94, 0.92, 0.86), red, Color(0, 0, 0, 0), 8.0, 4 if k == 0 else 0, Color(0.1, 0.08, 0.1), true)
		cloth.material_override = cm
		cloth.visibility_range_end = 0.0
		m.mats.append(cm)
		var yard := Toon.add(m.top, Toon.cyl(0.11, 0.14, sw + 0.8, 8), dark, Vector3(0, y + sh * 0.5 + 0.1, 0.1), Vector3(0, 0, 90))
		yard.visibility_range_end = 0.0
	Toon.flag(m.top, Vector2(3.2, 1.3), red, Vector3(0, h + 0.1, 0.1), -90.0, Color(0.95, 0.93, 0.87), 1, red, 0.0, 0.3)
	masts.append(m)


class StatusRelay extends Node:
	var mast: Node3D
	func chain() -> void: mast.chain()
	func ignite() -> void: mast.ignite()


func _left() -> int:
	return masts.filter(func(m): return not m.dead).size()


func _process(delta: float) -> void:
	t += delta
	var boat: Node3D = main.boat
	var rel: Vector3 = boat.global_position - global_position
	var d := Vector2(rel.x, rel.z).length()
	var near: bool = main.player.in_boat and d < 100.0 and main.state == "play"
	_run_broadside(delta)
	match phase:
		"masts", "guns":
			if not near:
				if announced and d > 118.0 or (announced and not main.player.in_boat):
					announced = false
					main.hud.set_boss("", 0.0)
				return
			if not announced:
				announced = true
				main.hud.show_message("THE RED MERIDIAN\nHer sides are all guns. Bring down her masts!  (Chain shot bites deep.)" if phase == "masts" else "The Red Meridian: silence her deck guns!", 4.5)
			main.hud.set_boss("The Red Meridian", _hull_left())
			help_t -= delta
			if help_t <= 0.0:
				help_t = 7.0
				_friends()
			if phase == "masts":
				broad_t -= delta
				if broad_t <= 0.0 and broad.is_empty() and absf(rel.x) > 7.0 and d < 78.0:
					broad_t = 7.5 if _left() > 1 else 5.6
					_broadside(signf(rel.x))
		"deck", "duel":
			var p: Vector3 = main.player.global_position - global_position
			if main.player.countering > 0.0:
				return
			if main.player.in_boat or p.y < DECK - 1.5 or absf(p.x) > 6.0 or absf(p.z) > 18.0 or main.player.health <= 0:
				_repelled()
				return
			if phase == "deck":
				foes = foes.filter(func(f): return is_instance_valid(f) and not f.dead)
				if foes.is_empty():
					_duel()


func _hull_left() -> float:
	var hp := 0.0
	for m in masts:
		hp += maxf(m.health, 0) / 9.0
	for g in guns:
		hp += (1.0 if phase == "masts" else (0.0 if g.dead else maxf(g.health, 0) / FlagGunScript.MAX_HP)) * 0.5
	return hp / (masts.size() + guns.size() * 0.5)


func _broadside(side: float) -> void:
	## Ports open one after another along her side, then the shot walks down the water.
	main.play_sfx("squawk")
	for p in ports:
		if p[1] == side:
			broad.append({"lid": p[0], "side": side, "k": p[2], "t": 1.15 + p[2] * 0.19, "open": 0.0 - p[2] * 0.10})


func _run_broadside(delta: float) -> void:
	for b in broad:
		b.t -= delta
		b.open += delta * 3.0
		var lid: MeshInstance3D = b.lid
		var o := clampf(b.open, 0.0, 1.0)
		lid.rotation.z = -1.3 * o * b.side
		(lid.material_override as ShaderMaterial).set_shader_parameter("flash", Color(1.0, 0.45, 0.25, 0.5 * o * absf(sin(b.t * 16.0))))
		if b.t <= 0.0:
			_shot(b.side, -10.5 + b.k * 3.6, b.k)
			lid.rotation.z = 0.0
			(lid.material_override as ShaderMaterial).set_shader_parameter("flash", Color(1, 1, 1, 0))
	broad = broad.filter(func(b): return b.t > 0.0)


func _shot(side: float, z: float, k: int) -> void:
	var b := TidebombScript.new()
	b.main = main
	b.color = Color(0.2, 0.2, 0.24)
	main.add_child(b)
	var from: Vector3 = global_position + Vector3(5.2 * side, DECK - 1.0, z)
	b.global_position = from
	var tgt: Vector3 = main.boat.global_position + main.boat.velocity * 1.1
	var along: Vector3 = main.boat.forward()
	tgt += along * (k - 3) * 5.5 + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
	var d := tgt - from
	var flat := Vector3(d.x, 0, d.z)
	var flight := clampf(flat.length() / 21.0, 1.1, 3.0)
	b.velocity = flat / flight + Vector3.UP * ((d.y + 0.5 * 11.0 * flight * flight) / flight)
	main.play_sfx("boom")
	FX.muzzle(main, from, Vector3(side, 0.15, 0).normalized(), Color(1.0, 0.68, 0.28), 1.7, 9)


func _friends() -> void:
	## Everyone you ever let go comes back to help.
	var n: int = mini(main.spared + (1 if main.prizes >= 3 else 0), 3)
	for i in n:
		var at: Vector3 = global_position + Vector3(-34.0 + i * 9.0, 0, -44.0 + i * 5.0)
		var live: Array = masts.filter(func(m): return not m.dead) if phase == "masts" else guns.filter(func(g): return not g.dead)
		if live.is_empty():
			return
		var foe: Node3D = live[randi() % live.size()]
		var c = main.CannonballScript.new()
		c.main = main
		main.add_child(c)
		c.global_position = at + Vector3.UP * 2.0
		var d: Vector3 = foe.global_position + Vector3.UP * 1.0 - c.global_position
		var flight := 1.7
		c.velocity = Vector3(d.x, 0, d.z) / flight + Vector3.UP * ((d.y + 0.5 * 11.0 * flight * flight) / flight)
		main.play_sfx("boom")


func mast_down() -> void:
	broad_t = maxf(broad_t, 3.0)
	if _left() > 0:
		main.hud.show_message("TIMBER! %d to go." % _left(), 2.5)
		return
	phase = "guns"
	for b in broad:
		b.lid.rotation.z = 0.0
	broad.clear()
	for g in guns:
		g.dead = false
		g.add_to_group("hittable")
	main.play_sfx("chime")
	main.hud.show_message("She's dead in the water! Now silence her six deck guns.", 4.0)


func on_gun_lost() -> void:
	for g in guns:
		if not g.dead:
			return
	phase = "board"
	main.hud.set_boss("", 0.0)
	main.play_sfx("pearl")
	main.hud.show_message("The Red Meridian falls silent.\nCome alongside and board her (E). This is it.", 5.0)


func can_board() -> bool:
	return phase == "board"


func board() -> void:
	var boat: Node3D = main.boat
	board_side = 1.0 if boat.global_position.x >= global_position.x else -1.0
	main._leave_boat()
	_moor()
	main.player.global_position = global_position + Vector3(board_side * 2.6, DECK + 0.4, -12.0)
	main.player.velocity = Vector3.ZERO
	main.player.facing = Vector3(0, 0, 1)
	main.cam_rig.yaw = PI
	phase = "deck"
	main.play_sfx("roar")
	main.hud.show_message("BOARDERS AWAY!", 2.0)
	var i := 0
	for id in main.crew.aboard + (["ollie"] if main.has_deckhand else []):
		var a := AllyScript.new()
		a.main = main
		a.who = id
		main.add_child(a)
		a.global_position = global_position + Vector3(-1.8 + i * 1.8, DECK + 0.4, -13.2)
		a.leash = global_position + Vector3(0, DECK, 0)
		allies.append(a)
		i += 1
	for id in main.crew.deck:
		main.crew.deck[id].visible = false
	for q in [Vector2(-2.4, -4.0), Vector2(2.2, -3.0), Vector2(0.0, 2.6), Vector2(-2.6, 5.4), Vector2(2.6, 6.0)]:
		_marine(q)


func _marine(q: Vector2) -> void:
	var p: Node3D = main.spawn_pirate(global_position + Vector3(q.x, DECK + 0.4, q.y), global_position + Vector3(0, DECK, -1.0), 13.0)
	p.add_to_group("boarders")
	p.add_to_group("always_awake")
	foes.append(p)


func second_wave() -> void:
	main.hud.show_message("Marines, to the Admiral!", 2.0)
	for q in ([Vector2(-3.0, -8.0), Vector2(3.0, -8.0)] if allies.is_empty() else [Vector2(-3.0, -9.0), Vector2(3.0, -9.0), Vector2(0.0, -11.0)]):
		_marine(q)


func _duel() -> void:
	phase = "duel"
	crake = CrakeScript.new()
	crake.main = main
	crake.ship = self
	crake.area_center = global_position + Vector3(0, DECK, 1.0)
	crake.area_half = Vector2(3.6, 13.0)
	crake.add_to_group("always_awake")
	add_child(crake)
	crake.global_position = global_position + Vector3(0, DECK + 0.8, 12.6)
	var pages := ["\"There you are. I had you down for half past.\"", "\"I am Isaura Crake, Admiral of the Redsail home fleet. You have cost me nine ships, one captain and a very nice carpet.\"",
		"\"I don't dislike you. I'd like that noted. But one of us has to be tidied away, and I have always been so very tidy.\""]
	if main.crew.has("bex"):
		pages[2] = "She stops. She's looking past you.\n\"...Rebecca. You've cut your hair.\"\n\"Hello, Mum,\" says Bex. \"I'd surrender, if I were you. This one doesn't stop.\""
	main.open_dialog("Admiral Crake", pages)


func on_crake_beaten() -> void:
	phase = "won"
	for f in foes:
		if is_instance_valid(f) and not f.dead:
			f.queue_free()
	foes.clear()
	var pages := ["The Admiral looks at her empty hand for a while, as though it belongs to somebody else.",
		"\"Well. How very untidy.\"", "She unpins her hat and holds it out to you by the brim, the way you'd return a library book.\n\"The fleet will want to go home. Most of them have wanted to for years. I'd be obliged if you let them.\""]
	if main.crew.has("bex"):
		pages.append("\"There's a bakery on Breezy Isle,\" says Bex. \"They need someone to do the accounts. You'd be horrible to work for.\"\n\"I would,\" says the Admiral. After a moment she takes her daughter's arm.")
	main.open_dialog("", pages, [], func(_c): _finish())


func _finish() -> void:
	_clear()
	main.tide.on_won(global_position)
	_moor()
	main._board_boat()
	var tw := create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(self, "global_position", global_position + Vector3(60, 0, 190), 40.0).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


func _moor() -> void:
	main.boat.global_position = global_position + Vector3(board_side * 9.4, 0, -11.0)
	main.boat.heading = 0.0
	main.boat.speed = 0.0
	main.boat.tow = Vector3.ZERO


func _clear() -> void:
	for f in foes:
		if is_instance_valid(f) and not f.dead:
			f.queue_free()
	foes.clear()
	for a in allies:
		if is_instance_valid(a):
			a.queue_free()
	allies.clear()
	if is_instance_valid(crake):
		crake.queue_free()
	crake = null
	for id in main.crew.deck:
		if is_instance_valid(main.crew.deck[id]):
			main.crew.deck[id].visible = true


func _repelled() -> void:
	if main.player.health > 0:
		main.hud.show_message("You're driven off the Meridian! Board again and finish it.", 3.0)
	_clear()
	main.hud.set_boss("", 0.0)
	phase = "board"
