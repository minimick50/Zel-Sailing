extends "res://scripts/dungeon.gd"
## The Underforge, beneath Emberwick: the Windsmiths' foundry, still running. The door
## is too hot to go near without a proper coat.
##
## Layout (local x/z, floor at y = 0):
##   A  clocking-on hall  (0, 0)     14 x 14
##   B  the hammers       (0, -26)   14 x 28   three rows of drop hammers, one way under each
##   C  the casting floor (0, -56)   22 x 24   a channel of melt; three wheels, three pours, one bridge
##   D  the Foreman's hall (0, -86)  26 x 26   four quench tanks and whoever's in charge

const ForemanScript = preload("res://scripts/foreman.gd")
const ApprenticeScript = preload("res://scripts/apprentice.gd")
const TraitsScript = preload("res://scripts/traits.gd")
const FX = preload("res://scripts/fx.gd")

const F_ORIGIN := Vector3(700, 300, 2900)
const COAT_NEEDED := 3
const ROWS := [-18.5, -26.0, -33.5]
const COLS := [-4.3, 0.0, 4.3]
const HANG := 1.35                # a hammer's working day: wait, shiver, drop, rest, climb
const SHIVER := 0.5
const DROP := 0.13
const REST := 0.6
const CLIMB := 0.9
const BRIDGE := [-53.0, -56.0, -59.0]
const TANKS := [Vector3(-9.4, 0, -77.5), Vector3(9.4, 0, -77.5), Vector3(-9.4, 0, -94.5), Vector3(9.4, 0, -94.5)]
const REFILL := 22.0

var boss: Node3D
var hammers: Array = []
var sluices := [false, true, false]
var pours: Array = []
var stones: Array = []
var tanks: Array = []
var last_safe := Vector3(0, 0.3, -12.5)
var clock_t := 0.0
var beat_t := 0.0


func _ready() -> void:
	position = F_ORIGIN
	den_at = Vector3(0, 0, -86)
	den_half = 14.0
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	kit = Kit.make(self, "forge")
	kit.build()
	_room(Vector2(0, 0), Vector2(14, 14), {"n": 4.0})
	_corridor(Vector2(0, -7), Vector2(0, -12), 4.0)
	_room(Vector2(0, -26), Vector2(14, 28), {"s": 4.0, "n": 4.0})
	_corridor(Vector2(0, -40), Vector2(0, -44), 4.0)
	_casting_floor()
	_corridor(Vector2(0, -68), Vector2(0, -73), 4.0)
	_room(Vector2(0, -86), Vector2(26, 26), {"s": 4.0})
	for p in [Vector3(-6.4, 3, 4), Vector3(6.4, 3, 4), Vector3(-6.4, 3, -14.5), Vector3(6.4, 3, -14.5), Vector3(-6.4, 3, -37.5), Vector3(6.4, 3, -37.5),
			Vector3(-10.4, 3, -47), Vector3(10.4, 3, -47), Vector3(-10.4, 3, -65), Vector3(10.4, 3, -65), Vector3(-12.4, 3, -86), Vector3(12.4, 3, -86), Vector3(-5, 3, -98.4), Vector3(5, 3, -98.4)]:
		_torch(p)
	_glyph(Vector3(0, 0.05, 4.5))
	main.add_interactable(to_global(Vector3(0, 0.5, 4.5)), 2.0, "E  Back up to the air", main.exit_forge)
	main._sign(body, Vector3(3.5, 0, 5.5), "\"THE UNDERFORGE\"\nAll hands clock on at dawn.\nAll hands clock off when the Foreman says so.")
	main._sign(body, Vector3(-3.4, 0, -4.8), "NOTICE. The hammers do not stop for anybody.\nWatch for the shiver, then go when it lifts.")
	main._sign(body, Vector3(3.2, 0, -46.2), "CASTING. Three pours together make one bridge.\nEach wheel turns more than one sluice.\nYes, we have asked for this to be fixed.")
	main._sign(body, Vector3(3.6, 0, -75.6), "QUENCH TANKS. In case of anything on fire: turn wheel, stand back.\nDo NOT use on the Foreman. It upsets him.")
	_build_hammers()
	_build_wheels()
	_build_tanks()
	_crew()
	main._chest(to_global(Vector3(-8.6, 0, -65.0)), "forge_iron", "iron", 6)
	if main.forge_beaten:
		_spawn_prize_f()
	fight = "idle"


func _casting_floor() -> void:
	var c := Vector2(0, -56)
	var x0 := -11.0
	var x1 := 11.0
	_box(Vector3(23, 1, 8.0), Vector3(0, -0.5, -47.7))
	_box(Vector3(23, 1, 8.0), Vector3(0, -0.5, -64.3))
	_box(Vector3(23, 1, 25), Vector3(0, H + 0.5, c.y))
	_wall_x(-68.0, x0, x1, 4.0)
	_wall_x(-44.0, x0, x1, 4.0)
	_wall_z(x0, -68.0, -44.0, 0.0)
	_wall_z(x1, -68.0, -44.0, 0.0)
	_box(Vector3(23, 1, 10), Vector3(0, -4.0, c.y))
	for z in [-51.5, -60.5]:
		_box(Vector3(22, 3.4, 0.4), Vector3(0, -2.2, z))
	for i in BRIDGE.size():
		var s := StaticBody3D.new()
		s.collision_layer = 1
		s.position = Vector3(0, -2.6, BRIDGE[i])
		add_child(s)
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(3.2, 1.0, 3.1)
		cs.shape = sh
		s.add_child(cs)
		Toon.add(s, Toon.box(Vector3(3.2, 1.0, 2.7)), Color(0.40, 0.38, 0.40)).material_override = Toon.mat_surface(Color(0.40, 0.37, 0.38), 3)
		var hot := Toon.add(s, Toon.box(Vector3(2.7, 0.06, 2.2)), Color(1.0, 0.5, 0.2), Vector3(0, 0.51, 0))
		hot.material_override = Toon.unshaded(Color(1.0, 0.48, 0.16)).duplicate()
		stones.append({"node": s, "hot": hot})
	if main.forge_bridge:
		for i in sluices.size():
			sluices[i] = true
		_raise_bridge(0.0)


func _build_hammers() -> void:
	for r in ROWS.size():
		for x in [-6.2, -2.15, 2.15, 6.2]:
			_box(Vector3(1.7, H, 1.6), Vector3(x, H * 0.5, ROWS[r]))
		for c in COLS.size():
			var n := Node3D.new()
			n.position = Vector3(COLS[c], 4.2, ROWS[r])
			add_child(n)
			kit.piece_on(n, "fg_crusher")
			var solid := StaticBody3D.new()
			solid.collision_layer = 1
			n.add_child(solid)
			var cs := CollisionShape3D.new()
			var sh := BoxShape3D.new()
			sh.size = Vector3(2.1, 1.2, 2.1)
			cs.shape = sh
			cs.position.y = 0.6
			solid.add_child(cs)
			hammers.append({"node": n, "solid": solid, "off": c * 1.12 + r * 0.7, "down": false})


func _build_wheels() -> void:
	# Each wheel works a different handful of sluices; two turns will do it if you pick the right two.
	for q in [[Vector3(-8.2, 0, -46.0), [0, 1]], [Vector3(8.2, 0, -46.0), [1, 2]], [Vector3(-8.2, 0, -50.2), [0, 1, 2]]]:
		var stand := StaticBody3D.new()
		stand.collision_layer = 1
		stand.position = q[0]
		add_child(stand)
		var cs := CollisionShape3D.new()
		cs.shape = main._cyl_shape(0.4, 1.3)
		cs.position.y = 0.65
		stand.add_child(cs)
		Toon.add(stand, Toon.cyl(0.22, 0.34, 1.0, 10), Color(0.24, 0.23, 0.27), Vector3(0, 0.5, 0))
		var hub := Node3D.new()
		hub.position = Vector3(0, 1.12, 0)
		hub.rotation.x = -0.9
		stand.add_child(hub)
		Toon.add(hub, Toon.torus(0.34, 0.45), Color(0.78, 0.22, 0.16))
		for k in 3:
			Toon.add(hub, Toon.cyl(0.035, 0.035, 0.78, 6), Color(0.78, 0.22, 0.16), Vector3.ZERO, Vector3(0, k * 60.0, 90))
		var works: Array = q[1]
		main.add_interactable(to_global(q[0] + Vector3(0, 0.6, 0)), 2.1, "E  Turn the wheel", func(): _turn(hub, works), func(): return not main.forge_bridge)
	for i in 3:
		var x: float = [-6.0, 0.0, 6.0][i]
		var f := MeshInstance3D.new()
		f.mesh = Toon.cyl(0.26, 0.34, 7.2, 12)
		f.material_override = Toon.unshaded(Color(1.0, 0.56, 0.18))
		f.position = Vector3(x, 2.2, -56.0 if i != 1 else -56.0)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
		pours.append(f)
	_show_pours(true)


func _turn(hub: Node3D, works: Array) -> void:
	main.play_sfx("whirr")
	var tw := hub.create_tween()
	tw.tween_property(hub, "rotation:y", hub.rotation.y + PI * 0.66, 0.5).set_trans(Tween.TRANS_BACK)
	for i in works:
		sluices[i] = not sluices[i]
	_show_pours()
	var open: int = sluices.count(true)
	if open < 3:
		main.hud.show_message("%d of 3 sluices pouring." % open, 2.0)
		return
	main.forge_bridge = true
	main.play_sfx("win")
	main.shake_camera(0.5)
	main.hud.show_message("All three pour together. Something solid is coming up out of the melt!", 3.5)
	_raise_bridge(1.6)
	main.save_game()


func _show_pours(at_once := false) -> void:
	for i in pours.size():
		var on: bool = sluices[i] and not main.forge_bridge
		var f: MeshInstance3D = pours[i]
		if at_once:
			f.visible = on
			f.scale = Vector3.ONE
			continue
		f.visible = true
		var tw := f.create_tween()
		tw.tween_property(f, "scale", Vector3(1, 1, 1) if on else Vector3(0.02, 1, 0.02), 0.35)
		if not on:
			tw.tween_callback(func(): f.visible = false)


func _raise_bridge(secs: float) -> void:
	for i in stones.size():
		var s: Dictionary = stones[i]
		if secs <= 0.0:
			s.node.position.y = -0.5
			s.hot.visible = false
			continue
		var tw: Tween = s.node.create_tween()
		tw.tween_interval(0.5 * i)
		tw.tween_property(s.node, "position:y", -0.5, secs).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func(): main.play_sfx("boom"); main.shake_camera(0.25))
		tw.tween_property(s.hot.material_override, "albedo_color", Color(0.30, 0.16, 0.14), 2.2)
		tw.tween_callback(s.hot.hide)


func _build_tanks() -> void:
	for p in TANKS:
		var n := StaticBody3D.new()
		n.collision_layer = 1
		n.position = p
		n.rotation.y = atan2(p.x, p.z + 86.0)
		add_child(n)
		kit.piece_on(n, "fg_tank")
		var cs := CollisionShape3D.new()
		cs.shape = main._cyl_shape(1.1, 4.0)
		cs.position.y = 2.0
		n.add_child(cs)
		var out: Vector3 = -n.basis.z
		var spot: Vector3 = p + out * 3.3
		var pool := MeshInstance3D.new()
		pool.mesh = Toon.cyl(2.7, 2.8, 0.02, 28)
		pool.material_override = Toon.unshaded(Color(0.46, 0.80, 0.95, 0.20), true).duplicate()
		pool.position = spot + Vector3(0, 0.03, 0)
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pool)
		var tk := {"spot": spot, "full": 0.0, "pool": pool, "from": p + out * 1.62 + Vector3(0, 2.0, 0)}
		tanks.append(tk)
		main.add_interactable(to_global(p + out * 1.7 + Vector3(0, 0.6, 0)), 1.9, "E  Turn the quench wheel", func(): _douse(tk), func(): return tk.full <= 0.0)
		main.add_interactable(to_global(p + out * 1.7 + Vector3(0, 0.6, 0)), 1.9, "The tank's filling up again", func(): main.play_sfx("tick"), func(): return tk.full > 0.0)


func _douse(tk: Dictionary) -> void:
	tk.full = REFILL
	main.play_sfx("splash")
	main.play_sfx("wind")
	tk.pool.material_override.albedo_color.a = 0.55
	var at: Vector3 = to_global(tk.spot)
	for i in 4:
		get_tree().create_timer(0.16 * i).timeout.connect(func():
			main.spawn_burst(to_global(tk.from) + Vector3.DOWN * 0.4, Color(0.82, 0.94, 1.0), 14, 0.2)
			main.spawn_burst(at + Vector3.UP * 0.3, Color(0.88, 0.95, 1.0), 16, 0.3))
	get_tree().create_timer(0.35).timeout.connect(func():
		if is_instance_valid(boss) and not boss.dead and Vector2(boss.global_position.x - at.x, boss.global_position.z - at.z).length() < 3.9:
			boss.quench()
		for e in get_tree().get_nodes_in_group("enemies"):
			if e != boss and is_instance_valid(e) and e.global_position.distance_to(at) < 3.2:
				main.might.strike(e, (e.global_position - at).normalized() * Vector3(1, 0, 1), 4.0, "bomb"))


func _crew() -> void:
	var b := to_global(Vector3(0, 0, -36.5))
	_toad(b + Vector3(-3.5, 1, 0), b, 3.4)
	_toad(b + Vector3(3.5, 1, 0.5), b, 3.4)
	var c := to_global(Vector3(0, 0, -47.6))
	_hand(c + Vector3(-4, 1, 0), c, 7.0)
	_hand(c + Vector3(5, 1, -1), c, 7.0)
	var d := to_global(Vector3(0, 0, -64.4))
	_hand(d + Vector3(-5, 1, 0), d, 8.0)
	_hand(d + Vector3(4, 1, 0.8), d, 8.0)
	_toad(d + Vector3(0, 1, 0), d, 7.0)


func _toad(at: Vector3, home: Vector3, r: float) -> void:
	var e: Node3D = main.spawn_enemy(at, home, r, Color(0.30, 0.20, 0.22), 1.2)
	e.set_meta("looked", true)
	TraitsScript.put(main, e, ["burning"])


func _hand(at: Vector3, home: Vector3, r: float) -> Node3D:
	var a := ApprenticeScript.new()
	a.main = main
	a.home = home
	a.home_radius = r
	a.position = at
	a.set_meta("looked", true)
	main.add_child(a)
	return a


func call_apprentices(n: int) -> void:
	for i in n:
		var p := Vector3(-7.0 if i % 2 == 0 else 7.0, 1.0, -96.0 + 3.0 * (i / 2))
		var a := _hand(to_global(p), to_global(den_at), 11.0)
		a.add_to_group("always_awake")
		main.spawn_burst(a.global_position, Color(1.0, 0.7, 0.4), 16, 0.18)


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	if not main.in_cave:
		abandon_fight()
		return
	if main.state != "play":
		return
	var p: CharacterBody3D = main.player
	var lp := to_local(p.global_position)
	if absf(lp.x) > 30.0 or lp.z > 12.0 or lp.z < -110.0:
		return
	clock_t += delta
	_run_hammers(delta, p, lp)
	for tk in tanks:
		if tk.full > 0.0:
			tk.full -= delta
			tk.pool.material_override.albedo_color.a = 0.20 if tk.full <= 0.0 else maxf(tk.pool.material_override.albedo_color.a - delta * 0.16, 0.04)
			if tk.full <= 0.0:
				main.play_sfx("tick")
	if p.is_on_floor() and lp.y > -0.3 and lp.y < 1.0:
		if lp.z > -51.0 and lp.z < -44.5:
			last_safe = Vector3(clampf(lp.x, -9, 9), 0.3, maxf(lp.z, -49.6))
		elif lp.z < -61.0:
			last_safe = Vector3(clampf(lp.x, -9, 9), 0.3, minf(lp.z, -62.4))
	if lp.y < -1.1 and lp.z < -51.0 and lp.z > -61.0:
		p.take_damage(3, Vector3.ZERO, true)
		main.spawn_burst(p.global_position + Vector3.UP * 0.4, Color(1.0, 0.6, 0.2), 22, 0.22)
		main._teleport(to_global(last_safe), main.cam_rig.yaw)
		main.hud.show_message("HOT. Hot hot hot.", 1.5)
		return
	if fight == "idle" and not main.forge_beaten and lp.z < -76.5 and lp.y > -2.0:
		_start_boss_f()
	elif fight == "on" and (not is_instance_valid(boss) or boss.dead):
		_win_f()


func _run_hammers(delta: float, p: CharacterBody3D, lp: Vector3) -> void:
	var near: bool = lp.z < -9.0 and lp.z > -44.0
	var cycle := HANG + SHIVER + DROP + REST + CLIMB
	beat_t -= delta
	for h in hammers:
		var k := fmod(clock_t + h.off, cycle)
		var y := 4.2
		if k < HANG:
			pass
		elif k < HANG + SHIVER:
			y += sin(k * 90.0) * 0.045 + 0.12
		elif k < HANG + SHIVER + DROP:
			y = lerpf(4.3, 0.0, pow((k - HANG - SHIVER) / DROP, 2.0))
		elif k < HANG + SHIVER + DROP + REST:
			y = 0.0
		else:
			y = lerpf(0.0, 4.2, smoothstep(0.0, 1.0, (k - HANG - SHIVER - DROP - REST) / CLIMB))
		h.node.position.y = y
		var low := y < 1.9
		var at: Vector3 = h.node.position
		var under: bool = absf(lp.x - at.x) < 1.35 and absf(lp.z - at.z) < 1.35
		h.solid.process_mode = Node.PROCESS_MODE_INHERIT if low and not under else Node.PROCESS_MODE_DISABLED
		if y <= 0.05 and not h.down:
			h.down = true
			if near:
				if beat_t <= 0.0:
					beat_t = 0.22
					main.play_sfx("boom")
				main.shake_camera(0.16)
				main.spawn_burst(to_global(Vector3(at.x, 0.2, at.z)), Color(0.75, 0.68, 0.6), 7, 0.16)
			if under and lp.y < 1.8:
				p.take_damage(2, Vector3(0, 0, 1.0 if lp.z > at.z else -1.0), true)
				p.global_position.z = to_global(Vector3(0, 0, at.z + (1.75 if lp.z > at.z else -1.75))).z
			for e in get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e):
					var le: Vector3 = to_local(e.global_position)
					if absf(le.x - at.x) < 1.2 and absf(le.z - at.z) < 1.2 and le.y < 1.5:
						e.hit(Vector3(0, 0, 1.0 if le.z > at.z else -1.0), 4)
		elif y > 1.0:
			h.down = false


# ---------------------------------------------------------------- the Foreman

func _clear_den() -> void:
	super._clear_den()
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null


func _start_boss_f() -> void:
	fight = "on"
	shutter = StaticBody3D.new()
	shutter.collision_layer = 1
	shutter.position = Vector3(0, 4.5, -73.0)
	add_child(shutter)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(4.2, 4.0, 0.6)
	cs.shape = sh
	cs.position.y = 2.0
	shutter.add_child(cs)
	kit.bars(shutter)
	var tw := shutter.create_tween()
	tw.tween_property(shutter, "position:y", 0.0, 0.4)
	main.play_sfx("boom")
	main.shake_camera(0.5)
	var b := ForemanScript.new()
	b.main = main
	b.hall = self
	b.home = to_global(den_at)
	b.home_radius = 10.6
	b.position = to_global(Vector3(0, 0.3, -91))
	main.add_child(b)
	boss = b
	main.hud.show_boss_card("The Foreman", "It has not been told.", "Danger 5")


func _win_f() -> void:
	fight = "done"
	main.forge_beaten = true
	main.has_regulator = true
	main.glass += 220
	main.hud.set_boss("", 0.0)
	main.play_sfx("win")
	if is_instance_valid(shutter):
		var tw := shutter.create_tween()
		tw.tween_property(shutter, "position:y", 4.5, 0.8)
		tw.tween_callback(shutter.queue_free)
	_spawn_prize_f()
	main.save_game()
	get_tree().create_timer(5.5).timeout.connect(func():
		main.open_dialog("", ["The hammers stop. It is very quiet.", "You take the FOREMAN'S REGULATOR off the end of a pipe. It's still warm.",
			"Hold a swing and let go, and there's a ring of fire where you were and a cut one where you've been. It hits harder, lights braziers, burns brambles, and there's at least one frozen warlord who won't like it at all.", "(+220 doubloons)"]))


func _spawn_prize_f() -> void:
	main._chest(to_global(Vector3(0, 0, -95.5)), "forge_prize", "heart_container", 0)
	_glyph(Vector3(0, 0.05, -82))
	main.add_interactable(to_global(Vector3(0, 0.5, -82)), 2.0, "E  Back up to the air", main.exit_forge)
