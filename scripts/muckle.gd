extends "res://scripts/dungeon.gd"
## Muckle's Mine, under the tor. The family shut it when something moved in and started giving out
## timesheets. You go down on the rails, and if you've any sense you come up the same way.
##
## Layout (local x/z, floor at y = 0):
##   A  the lamp room     (0, 0)     14 x 14
##      the long way down             three hundred metres of it, with holes
##   B  the workings      (0, -166)  22 x 22   a turntable, two hoppers that want feeding, one gate
##   C  the pit           (0, -232)  a round hall, a round of rails, and the Undermanager
##      the way out                   quickly

const TrackScript = preload("res://scripts/minetrack.gd")
const CartScript = preload("res://scripts/minecart.gd")
const KegScript = preload("res://scripts/minekeg.gd")
const BatScript = preload("res://scripts/minebat.gd")
const BossScript = preload("res://scripts/undermanager.gd")
const Landform = preload("res://scripts/landform.gd")
const Beasts = preload("res://scripts/beasts.gd")
const FX = preload("res://scripts/fx.gd")
const StreamShader = preload("res://shaders/stream.gdshader")

const M_ORIGIN := Vector3(700, 300, 3600)
const POWDER := 4              # what your powder has to be before Ishbel's great-uncle's door will have you
const PIT := Vector3(0, 0, -232)
const RING := 9.5
const DOWN := [Vector3(0, 0, -12.5), Vector3(0, 0, -21), Vector3(4, -3, -35), Vector3(18, -8, -45), Vector3(34, -12, -41), Vector3(47, -14, -54), Vector3(41, -15, -73), Vector3(22, -15.5, -79),
	Vector3(4, -16, -70), Vector3(-14, -18, -62), Vector3(-32, -18.5, -70), Vector3(-44, -20, -88), Vector3(-36, -21, -106), Vector3(-16, -21, -112), Vector3(6, -20, -107), Vector3(24, -12, -114), Vector3(29, -4, -129), Vector3(14, 0, -140), Vector3(2, 0, -145), Vector3(0, 0, -150)]
const OUT := [Vector3(18, 0, -226), Vector3(24, 0, -214), Vector3(38, 0, -203), Vector3(58, -3, -196), Vector3(76, -8, -181), Vector3(84, -14, -158), Vector3(77, -18, -134), Vector3(84, -20, -110), Vector3(97, -17, -90), Vector3(93, -10, -69),
	Vector3(80, -4, -52), Vector3(68, 1, -37), Vector3(61, 3, -21), Vector3(60, 3.5, -4)]
const KEGS := [[34.0, 3.6, 2.4], [58.0, -3.8, 3.0], [84.0, 4.2, 2.6], [104.0, -4.0, 3.4], [128.0, 3.8, 3.2], [152.0, -4.4, 2.8], [176.0, 4.0, 3.6], [204.0, -3.6, 3.0], [226.0, 4.2, 2.6], [262.0, -4.0, 3.2]]

var cart: Node3D
var down: Node3D
var out: Node3D
var round_: Node3D
var riding := ""               # down, round, out
var boss: Node3D
var gate_n: StaticBody3D
var table: Node3D
var ore: Node3D
var table_way := 0             # which way the turntable points: 0 north, 1 east, 2 south, 3 west
var fed := [false, false]      # east, west
var busy := false
var lamps: Array = []
var shot := 0                  # kegs this time down
var boards: Array = []
var kegs: Array = []
var next_bats: Array = []
var chase := 0.0
var crash_t := 0.0
var last_safe := Vector3(0, 0.3, 2.5)


func _ready() -> void:
	position = M_ORIGIN
	den_at = PIT
	den_half = 24.0
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	kit = Kit.make(self, "mine")
	kit.build()
	kit.bounds = AABB(Vector3(-70, -40, -262), Vector3(190, 80, 290))
	_room(Vector2(0, 0), Vector2(14, 14), {"n": 4.0})
	_corridor(Vector2(0, -7), Vector2(0, -11.2), 4.0)
	_corridor(Vector2(0, -151.4), Vector2(0, -155), 4.0)
	_room(Vector2(0, -166), Vector2(22, 22), {"s": 4.0, "n": 4.0})
	_corridor(Vector2(0, -177), Vector2(0, -210), 4.0)
	_pit_floor()
	down = TrackScript.lay(DOWN, [Vector2(66, 70.0), Vector2(117, 121.4), Vector2(166, 170.6), Vector2(214, 219.0)], [92.0, 141.0, 192.0, 236.0], [Vector2(246, 296)])
	add_child(down)
	out = TrackScript.lay(OUT, [Vector2(44, 48.4), Vector2(84, 88.8), Vector2(128, 133.0), Vector2(172, 177.0)], [64.0, 108.0, 152.0])
	add_child(out)
	var loop: Array = []
	for i in 12:
		var a := i * TAU / 12.0
		loop.append(PIT + Vector3(sin(a) * RING, 0.13, cos(a) * RING))
	round_ = TrackScript.lay(loop, [], [], [], true)
	add_child(round_)
	_cavern(down, 11)
	_cavern(out, 23)
	_lake()
	cart = CartScript.new()
	cart.main = main
	cart.on_event = _event
	add_child(cart)
	cart.put_on(down, 0.6)
	_glyph(Vector3(0, 0.05, 4.5))
	main.add_interactable(to_global(Vector3(0, 0.5, 4.5)), 2.0, "E  Back up to the air", main.exit_mine)
	main._sign(body, Vector3(3.6, 0, 3.2), "\"MUCKLE & DAUGHTERS. Est. ages ago.\"\nPUMP with forward. BRAKE with back.\nHOP the breaks. DUCK the beams (Shift).\nShoot anything red.")
	main._sign(body, Vector3(-3.8, 0, -4.6), "NOTICE. All staff now report to the UNDERMANAGER.\nThere's no overmanager. He was asked about it. He didn't like being asked.")
	main._sign(body, Vector3(4.2, 0, -157.6), "THE WORKINGS. The gate wants the ENGINE and the PUMP both running.\nThey run on ore. The turntable says where the ore goes.\nLeft lever turns it. Right lever sends it.")
	main.add_interactable(to_global(Vector3(0, 0.6, -10.6)), 2.4, "E  Get in the cart", func(): _ride_down(), func(): return riding == "")
	main.add_interactable(to_global(PIT + Vector3(0, 0.6, RING + 1.6)), 2.6, "E  Get in the cart", func(): _ride_round(), func(): return riding == "" and not main.mine_beaten)
	main.add_interactable(to_global(PIT + Vector3(0, 0.6, RING + 9.0)), 2.2, "E  Back up to the air", main.exit_mine, func(): return riding == "")
	_workings()
	_ladder(Vector3(-10.35, 0, -161.4))
	if main.mine_beaten:
		_prize()


func _pit_floor() -> void:
	for i in 18:
		var a := i * TAU / 18.0
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(6.4, 1, 16.0)
		cs.shape = sh
		cs.position = PIT + Vector3(sin(a) * 14.6, -0.5, cos(a) * 14.6)
		cs.rotation.y = a
		body.add_child(cs)
		if absf(wrapf(a, -PI, PI)) > 0.2:
			var wall := CollisionShape3D.new()
			var wb := BoxShape3D.new()
			wb.size = Vector3(8.4, 10, 1.0)
			wall.shape = wb
			wall.position = PIT + Vector3(sin(a) * 22.6, 5, cos(a) * 22.6)
			wall.rotation.y = a
			body.add_child(wall)
	for side in [-1.0, 1.0]:
		_box(Vector3(5.0, 10, 1.0), PIT + Vector3(side * 4.7, 5, 22.4))


func _lake() -> void:
	## A long way down, something's shining. Under the rooms there's just earth.
	for r in [Rect2(-8, -11.2, 16, 19), Rect2(-12, -177.6, 24, 26.2), Rect2(-2.6, -211, 5.2, 34)]:
		var e := Toon.add(self, Toon.box(Vector3(r.size.x, 0.4, r.size.y)), Color(0.07, 0.06, 0.08), Vector3(r.get_center().x, -0.42, r.get_center().y))
		e.material_override = Toon.unshaded(Color(0.05, 0.045, 0.06))
	var m := ShaderMaterial.new()
	m.shader = StreamShader
	m.set_shader_parameter("noise_tex", main.SEA_NOISE)
	m.set_shader_parameter("flow", 0.0)
	m.set_shader_parameter("deep", Color(0.01, 0.07, 0.11))
	m.set_shader_parameter("lit", Color(0.05, 0.34, 0.42))
	m.set_shader_parameter("across", 240.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		st.set_color(Color(0, 0, 0))
		st.set_uv(Vector2(v.x, v.y * 300.0))
		st.add_vertex(Vector3((v.x - 0.5) * 240.0, 0, (v.y - 0.5) * 300.0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.position = Vector3(26, -30, -116)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _cavern(track: Node3D, seed_: int) -> void:
	## Stone standing up out of the dark either side of the line, stone hanging down over it, and
	## whatever it was they were digging for.
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var stone := [[], [], []]
	var gems := [[], [], []]
	var s := 6.0
	while s < track.length:
		var f: Transform3D = track.frame(s)
		for side in [-1.0, 1.0]:
			var off := g.randf_range(6.5, 18.0)
			var p: Vector3 = f.origin + f.basis.x * side * off
			if _clear(p, 5.2):
				var w := g.randf_range(2.6, 5.4)
				if g.randf() < 0.62:
					var high := g.randf_range(9.0, 20.0)
					stone[g.randi() % 3].append(Transform3D(Basis(Vector3.UP, g.randf() * TAU).scaled(Vector3(w, high, w)), Vector3(p.x, -30.0 + high * 0.55, p.z)))
				else:
					var hang := g.randf_range(6.0, 13.0)
					stone[g.randi() % 3].append(Transform3D((Basis(Vector3.UP, g.randf() * TAU) * Basis(Vector3.RIGHT, PI)).scaled(Vector3(w * 0.8, hang, w * 0.8)), Vector3(p.x, f.origin.y + 9.0 + hang * 0.6, p.z)))
			if g.randf() < 0.55:
				var q: Vector3 = f.origin + f.basis.x * side * g.randf_range(3.6, 7.0) + Vector3(0, g.randf_range(-4.0, 1.0), 0)
				if _clear(q, 3.0):
					gems[g.randi() % 3].append(Transform3D(Basis.from_euler(Vector3(g.randf_range(-0.5, 0.5), g.randf() * TAU, g.randf_range(-0.5, 0.5))).scaled(Vector3.ONE * g.randf_range(0.8, 2.0)), q))
					stone[g.randi() % 3].append(Transform3D(Basis(Vector3.UP, g.randf() * TAU).scaled(Vector3(1.5, 2.6, 1.5)), q - Vector3(0, 2.2, 0)))
		s += 5.0
	for i in 3:
		_scatter(Landform.rock_mesh(7.0 + 11.0 * i), stone[i], Toon.mat_surface(Color(0.40, 0.36, 0.44).lerp(Color(0.44, 0.40, 0.38), i * 0.5), 3))
		var tint: Color = [Color(0.35, 0.95, 0.90), Color(0.75, 0.50, 1.0), Color(1.0, 0.70, 0.32)][i]
		var m := Toon.mat_unique(tint.darkened(0.15))
		m.set_shader_parameter("emission_color", Color(tint, 0.75))
		_scatter(Toon.model("dg_crystal_" + ["a", "b", "a"][i]), gems[i], m)
		for k in gems[i].size():
			if k % 3 == 0:
				kit.halo(self, (gems[i][k] as Transform3D).origin + Vector3(0, 0.8, 0), Color(tint, 0.5), 5.0)


func _clear(p: Vector3, room: float) -> bool:
	## Nowhere near any of the lines, and not through a wall of anywhere.
	if p.z > -16.0 and p.z < 12.0 and absf(p.x) < 14.0 or p.z < -140.0 and p.z > -260.0 and absf(p.x) < 24.0 and p.y > -10.0:
		return false
	for tr in [down, out]:
		if tr == null:
			continue
		var c: Vector3 = tr.curve.get_closest_point(Vector3(p.x, p.y, p.z))
		if Vector2(c.x - p.x, c.z - p.z).length() < room:
			return false
	return true


func _scatter(mesh: Mesh, where: Array, m: Material) -> void:
	if where.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = where.size()
	for i in where.size():
		mm.set_instance_transform(i, where[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


# ---------------------------------------------------------------- the rides

func _set_out(track: Node3D) -> void:
	for n in boards + kegs:
		if is_instance_valid(n):
			n.queue_free()
	boards.clear()
	kegs.clear()
	var list := [112.0, 206.0] if track == down else [100.0, 146.0]
	for s in list:
		var b := KegScript.new()
		b.main = main
		b.mine = self
		b.kind = "boards"
		b.at = s
		add_child(b)
		b.transform = track.frame(s)
		boards.append(b)
	if track == down:
		for q in KEGS:
			var k := KegScript.new()
			k.main = main
			k.mine = self
			var f: Transform3D = track.frame(q[0])
			k.position = f.origin + f.basis.x * q[1] + Vector3(0, q[2], 0)
			add_child(k)
			kegs.append(k)


func _ride_down() -> void:
	riding = "down"
	shot = 0
	cart.cruise = 0.0
	cart.top = 16.5
	cart.put_on(down, 0.6)
	_set_out(down)
	next_bats = [[74.0, 2], [134.0, 2], [184.0, 2]]
	cart.board()
	cart.v = 4.0
	main.play_sfx("whirr")
	main.hud.show_message("Forward to pump, back to brake. HOP the breaks, DUCK the beams with Shift.", 4.0)


func _ride_round() -> void:
	riding = "round"
	cart.put_on(round_, 0.4)
	cart.cruise = 8.0
	cart.focus = to_global(PIT + Vector3(0, 3, 0))
	cart.board()
	fight = "on"
	boss = BossScript.new()
	boss.main = main
	boss.mine = self
	boss.cart = cart
	boss.ring = RING
	boss.position = to_global(PIT)
	main.add_child(boss)
	cart.hint = boss.hint
	main.hud.show_boss_card("The Undermanager", "He was good at being a mole, so they promoted him.", "Danger %d" % (6 + main.might.raised))
	main.hud.show_message("Forward to go quicker, back to slow. Shoot him when he's stuck!", 4.0)


func _ride_out() -> void:
	riding = "out"
	fight = "done"
	cart.cruise = 0.0
	cart.top = 15.0
	cart.put_on(out, 0.5)
	cart.v = 9.0
	_set_out(out)
	chase = -26.0
	crash_t = 0.0
	main.hud.flash(Color(0, 0, 0, 1), 0.8)
	cart.face_on()
	main.hud.show_message("The roof's coming in!  GO!  Don't stop for anything!", 4.0)
	main.play_sfx("thunder")


func bats(n: int) -> void:
	for i in n:
		var b := BatScript.new()
		b.main = main
		b.cart = cart
		b.side = 1.0 if i % 2 == 0 else -1.0
		b.wait = 2.2 + 0.9 * i
		b.set_meta("danger", 6)
		main.add_child(b)


func keg_shot(at: Vector3) -> void:
	shot += 1
	main.glass += 6
	main.hitmarks.shout("%d of %d" % [shot, KEGS.size()], at + Vector3.UP)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get_script() == BatScript and e.global_position.distance_to(at) < 9.0:
			e.hit(Vector3.UP, 9)


func _event(what: String) -> void:
	match what:
		"end":
			if riding == "down":
				_arrive()
			elif riding == "out":
				_burst_out()
		"lost":
			if riding == "out":
				chase = cart.back_to - 24.0


func _arrive() -> void:
	riding = ""
	cart.alight(to_global(Vector3(0, 0.3, -153.0)))
	last_safe = Vector3(0, 0.3, -153.4)
	main.play_sfx("clang")
	if shot > main.mine_kegs:
		main.mine_kegs = shot
	main.hud.show_card("The Workings", "Mind the gap. Mind the other four gaps.", "Kegs shot  %d of %d      Best  %d" % [shot, KEGS.size(), main.mine_kegs])
	if shot == KEGS.size():
		main.hud.toast("Every keg on the line! +120 doubloons.", "quest", 5.0)
		main.glass += 120
	cart.put_on(down, down.length - 0.6)
	main.save_game()


# ---------------------------------------------------------------- the workings

func _workings() -> void:
	var c := Vector3(0, 0, -166)
	table = Node3D.new()
	table.position = c
	add_child(table)
	var wood := Color(0.40, 0.29, 0.20)
	Toon.add(table, Toon.cyl(2.1, 2.2, 0.16, 28), wood, Vector3(0, 0.06, 0)).material_override = Toon.mat_surface(wood, 4)
	Toon.add(table, Toon.torus(2.05, 2.3, 30, 6), Color(0.30, 0.30, 0.34), Vector3(0, 0.10, 0))
	for s in [-1.0, 1.0]:
		Toon.add(table, Toon.box(Vector3(0.07, 0.10, 4.0)), Color(0.52, 0.50, 0.52), Vector3(s * 0.46, 0.19, 0))
	Toon.add(table, Toon.cyl(0.0, 0.42, 0.7, 3), Color(1.0, 0.76, 0.22), Vector3(0, 0.20, -1.55), Vector3(-90, 0, 0), Vector3(1, 1, 0.3)).material_override = Toon.unshaded(Color(1.0, 0.76, 0.22))
	# Rails off it, all four ways, and what's at the end of them.
	for k in 4:
		var d := Vector3(sin(-k * PI * 0.5), 0, -cos(-k * PI * 0.5))
		d = [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][k]
		var len := 6.4 if k % 2 else 7.0
		for s in [-1.0, 1.0]:
			var r := Toon.add(self, Toon.box(Vector3(0.07, 0.10, len)), Color(0.52, 0.50, 0.52), c + d * (2.3 + len * 0.5) + d.cross(Vector3.UP) * s * 0.46 + Vector3(0, 0.19, 0))
			r.rotation.y = atan2(d.x, d.z)
		for i in 7:
			var sl := Toon.add(self, Toon.box(Vector3(1.42, 0.10, 0.24)), wood.darkened(0.15), c + d * (2.7 + i * 0.95) + Vector3(0, 0.09, 0))
			sl.rotation.y = atan2(d.x, d.z)
	for q in [[Vector3(9.3, 0, -166), "ENGINE", 0], [Vector3(-9.3, 0, -166), "PUMP", 1]]:
		var n := Node3D.new()
		n.position = q[0]
		n.rotation.y = -signf(q[0].x) * PI * 0.5
		add_child(n)
		kit.piece_on(n, "fg_tank")
		_box(Vector3(2.0, 4.0, 2.0), q[0] + Vector3(0, 2, 0))
		var bulb := Toon.add(n, Toon.sphere(0.30, 14, 8), Color(0.3, 0.1, 0.1), Vector3(0, 3.1, 1.25))
		bulb.material_override = Toon.unshaded(Color(0.95, 0.24, 0.18)).duplicate()
		var lb := Label3D.new()
		lb.text = q[1]
		lb.font_size = 72
		lb.outline_size = 18
		lb.pixel_size = 0.006
		lb.position = Vector3(0, 3.75, 1.2)
		lb.modulate = Color(1.0, 0.88, 0.60)
		lb.outline_modulate = Color(0.12, 0.09, 0.09)
		n.add_child(lb)
		lamps.append(bulb)
	ore = Node3D.new()
	ore.position = c + Vector3(0, 0.12, 0)
	add_child(ore)
	_tub(ore)
	for q in [[Vector3(-3.4, 0, -159.4), "E  Turn the table", _turn_table], [Vector3(3.4, 0, -159.4), "E  Send the ore", _send]]:
		var lv := Node3D.new()
		lv.position = q[0]
		add_child(lv)
		Toon.add(lv, Toon.box(Vector3(0.7, 0.35, 0.5)), Color(0.30, 0.30, 0.34), Vector3(0, 0.17, 0))
		var arm := Node3D.new()
		arm.position.y = 0.3
		arm.rotation.x = 0.5
		lv.add_child(arm)
		Toon.add(arm, Toon.cyl(0.04, 0.05, 1.1, 8), Color(0.55, 0.53, 0.55), Vector3(0, 0.55, 0))
		Toon.add(arm, Toon.sphere(0.11, 12, 6), Color(0.85, 0.24, 0.18), Vector3(0, 1.12, 0))
		_box(Vector3(0.7, 1.0, 0.5), q[0] + Vector3(0, 0.5, 0))
		var act: Callable = q[2]
		main.add_interactable(to_global(q[0] + Vector3(0, 0.6, 0)), 2.0, q[1], func():
			var tw := arm.create_tween()
			tw.tween_property(arm, "rotation:x", -0.5, 0.12)
			tw.tween_property(arm, "rotation:x", 0.5, 0.35)
			main.play_sfx("clang")
			act.call(), func(): return not main.mine_engine and not busy)
	gate_n = StaticBody3D.new()
	gate_n.collision_layer = 1
	gate_n.position = Vector3(0, 0, -177)
	add_child(gate_n)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(4.2, 4.0, 0.5)
	cs.shape = sh
	cs.position.y = 2.0
	gate_n.add_child(cs)
	kit.bars(gate_n)
	if main.mine_engine:
		fed = [true, true]
		_running(true)
		return
	var mid := to_global(Vector3(0, 0, -166))
	for q in [["maw", Vector3(-6, 1, -171)], ["maw", Vector3(6.4, 1, -171)], ["monkey", Vector3(-6.5, 1, -162)]]:
		_beast(q[0], to_global(q[1]), mid)


func _ladder(at: Vector3) -> void:
	## For anybody who's thought better of it.
	var wood := Color(0.50, 0.36, 0.24)
	for s in [-0.34, 0.34]:
		Toon.add(self, Toon.box(Vector3(0.10, 8.4, 0.10)), wood, at + Vector3(0, 4.2, s)).material_override = Toon.mat_surface(wood, 4)
	for k in 17:
		Toon.add(self, Toon.box(Vector3(0.07, 0.07, 0.66)), wood.lightened(0.08), at + Vector3(0, 0.45 + k * 0.48, 0), Vector3(3.0 * sin(k * 2.3), 0, 0))
	var l := OmniLight3D.new()
	l.light_color = Color(0.72, 0.88, 1.0)
	l.light_energy = 1.6
	l.omni_range = 6.5
	l.position = at + Vector3(0.9, 5.4, 0)
	add_child(l)
	kit.halo(self, at + Vector3(0.4, 7.2, 0), Color(0.75, 0.90, 1.0, 0.7), 5.0)
	main._sign(body, at + Vector3(0.7, 0, 1.7), "OUT. (Staff must be sat down before leaving.)")
	main.add_interactable(to_global(at + Vector3(0.6, 0.6, 0)), 1.9, "E  Climb out", main.exit_mine, func(): return riding == "")


func _tub(n: Node3D) -> void:
	var wood := Color(0.46, 0.32, 0.21)
	Toon.add(n, Toon.box(Vector3(1.1, 0.75, 1.6)), wood, Vector3(0, 0.72, 0)).material_override = Toon.mat_surface(wood, 4)
	for s in [-1.0, 1.0]:
		for z in [-0.5, 0.5]:
			Toon.add(n, Toon.cyl(0.2, 0.2, 0.09, 12), Color(0.26, 0.26, 0.30), Vector3(s * 0.46, 0.22, z), Vector3(0, 0, 90))
	for k in 7:
		var gem := k % 3 == 0
		var r := Toon.add(n, Toon.model("rock_" + ["a", "b", "c"][k % 3]), Color(0.36, 0.34, 0.40), Vector3(0.3 * sin(k * 2.2), 1.12 + 0.1 * (k % 2), 0.5 * cos(k * 1.7)), Vector3(k * 40, k * 70, 0), Vector3.ONE * 0.34)
		if gem:
			r.material_override = Toon.unshaded(Color(0.45, 0.95, 0.90))


func _beast(kind: String, at: Vector3, home: Vector3) -> void:
	var e: CharacterBody3D = main.STRAY_SCRIPTS[kind].new()
	e.main = main
	e.home = home
	e.home_radius = 9.5
	if kind == "maw":
		e.ground = "ash"
	e.position = at
	e.set_meta("danger", 6)
	e.set_meta("looked", true)
	main.add_child(e)


func _turn_table() -> void:
	busy = true
	table_way = (table_way + 1) % 4
	main.play_sfx("whirr")
	var tw := table.create_tween()
	tw.tween_property(table, "rotation:y", table.rotation.y - PI * 0.5, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(ore, "rotation:y", ore.rotation.y - PI * 0.5, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): busy = false)


func _send() -> void:
	busy = true
	var way := table_way
	var d: Vector3 = [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0)][way]
	var home := ore.position
	var far: float = [8.6, 7.2, 8.6, 7.2][way]
	main.play_sfx("whirr")
	var tw := ore.create_tween()
	tw.tween_property(ore, "position", home + d * far, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		main.play_sfx("boom")
		main.shake_camera(0.3)
		main.spawn_burst(ore.global_position + Vector3.UP, Color(0.62, 0.58, 0.66), 22, 0.22)
		_delivered(way))
	tw.tween_interval(0.5)
	tw.tween_callback(func(): ore.position = home + Vector3(0, 7.0, 0))
	tw.tween_property(ore, "position", home, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): busy = false; main.play_sfx("clang"))


func _delivered(way: int) -> void:
	if way == 1 or way == 3:
		var i := 0 if way == 1 else 1
		if fed[i]:
			main.hud.show_message("It's full. It says so by spitting some of it back.", 2.0)
			return
		fed[i] = true
		lamps[i].material_override.albedo_color = Color(0.40, 1.0, 0.45)
		main.play_sfx("chime")
		if fed[0] and fed[1]:
			main.mine_engine = true
			main.save_game()
			get_tree().create_timer(0.9).timeout.connect(_running.bind(false))
		else:
			main.hud.show_message("The %s coughs, and starts. One to go." % ["engine", "pump"][i], 2.4)
		return
	# Down the wrong line it finds somebody's lunch, and the somebody.
	main.hud.show_message("That's not where that goes. Somebody down there says so.", 2.4)
	var mid := to_global(Vector3(0, 0, -166))
	for k in 2:
		_beast("monkey", to_global(Vector3(-2.0 + 4.0 * k, 1, -174.0 if way == 0 else -158.0)), mid)


func _running(at_once: bool) -> void:
	for l in lamps:
		l.material_override.albedo_color = Color(0.40, 1.0, 0.45)
	if at_once:
		gate_n.position.y = 4.3
		return
	main.play_sfx("pearl")
	main.play_sfx("whirr")
	main.shake_camera(0.4)
	main.hud.show_message("Everything that can go round is going round. The gate goes up.", 3.0)
	gate_n.create_tween().tween_property(gate_n, "position:y", 4.3, 1.4).set_trans(Tween.TRANS_SINE)


# ---------------------------------------------------------------- the end of it

func on_boss_beaten() -> void:
	boss = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get_script() == BatScript:
			e.hit(Vector3.UP, 99)       # they know when to leave
	main.hud.set_boss("", 0.0)
	if riding == "round":
		_ride_out()


func _prize() -> void:
	main._chest(to_global(PIT + Vector3(-6.0, 0, 17.0)), "mine_prize", "heart_container", 0)


func _burst_out() -> void:
	## Out of the side of the hill, over the water, still going.
	riding = ""
	var first: bool = not main.mine_beaten
	cart.alight(cart.global_position)
	cart.put_on(down, 0.6)
	main.in_cave = false
	main._teleport(main.mainland.POS + Vector3(-66.0, 12.0, 8.0), PI)
	main.player.velocity = Vector3(0, 9.0, 6.0)
	main.player.knock = Vector3(0, 0, 24.0)
	main.player.facing = Vector3(0, 0, 1)
	main.hud.flash(Color(1, 1, 1, 1), 1.2)
	main.play_sfx("boom")
	main.shake_camera(1.0)
	FX.fireball(main, main.player.global_position - Vector3(0, 0, 5), 3.0)
	main.spawn_burst(main.player.global_position, Color(0.62, 0.55, 0.48), 40, 0.4)
	if first:
		main.mine_beaten = true
		main.glass += 320
		main.has_rifling = true
		_prize()
		main.play_sfx("pearl")
		main.save_game()
		get_tree().create_timer(5.0).timeout.connect(func():
			main.open_dialog("", ["You come up for air. A good deal of the hill comes down behind you, and then, politely, stops.",
				"There's something in your coat that wasn't there before: a set of steel rods, and a card. \"FOR BARRELS. Turn clockwise. Yours faithfully, G. Muckle.\"",
				"(MUCKLE'S RIFLING! Every gun you own hits a quarter harder. +320 doubloons. And you never did see what was round the back of that pit.)"]))


func inside() -> bool:
	return kit.bounds.grow(10.0).has_point(to_local(main.player.global_position))


func abandon_fight() -> void:
	if riding == "" and fight != "on":
		return
	riding = ""
	fight = "idle"
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	main.hud.set_boss("", 0.0)
	cart.going = false
	if main.player.cart == cart:
		main.player.cart = null
		main.cam_rig.distance = 9.0
		main.cam_rig.height = 1.6
	cart.put_on(down, 0.6)


func _process(delta: float) -> void:
	if not main.in_cave or main.player.health <= 0:
		abandon_fight()
		return
	if main.state != "play":
		return
	var p: CharacterBody3D = main.player
	var lp := to_local(p.global_position)
	if not kit.bounds.grow(10.0).has_point(lp):
		return
	if riding == "":
		if p.is_on_floor() and lp.y > -0.4:
			last_safe = lp + Vector3(0, 0.2, 0)
		if lp.y < -13.0:
			p.take_damage(1, Vector3.ZERO, true)
			main._teleport(to_global(last_safe), main.cam_rig.yaw)
			main.hud.flash(Color(0, 0, 0, 1), 0.7)
		if lp.z < -140.0 and cart.track == down and cart.s < 50.0:
			cart.put_on(down, down.length - 0.6)
		elif lp.z > -30.0 and cart.track == down and cart.s > 50.0:
			cart.put_on(down, 0.6)
		return
	# Anything across the line.
	for b in boards:
		if is_instance_valid(b) and not b.dead and absf(cart.s - b.at) < 0.9 and cart.up < 1.1:
			b.burst(true)
			cart.v *= 0.55
			p.take_damage(1, Vector3.ZERO, true)
			p.knock = Vector3.ZERO
			main.shake_camera(0.5)
	match riding:
		"down":
			if not next_bats.is_empty() and cart.s > next_bats[0][0]:
				bats(next_bats.pop_front()[1])
		"round":
			if is_instance_valid(boss) and boss.blocked(boss.angle_of(cart.s + signf(cart.v) * 1.2)) and cart.v > 0.0:
				p.take_damage(1, Vector3.ZERO, true)
				p.knock = Vector3.ZERO
				cart.knock_back()
		"out":
			_collapse(delta)


func _collapse(delta: float) -> void:
	## It's coming down behind you, and it's a bit quicker than you'd like.
	var pace := 9.6 + 2.4 * clampf(chase / out.length, 0.0, 1.0)
	if cart.s - chase > 34.0:
		pace += 6.0
	if cart.lost <= 0.0:
		chase += pace * delta
	crash_t -= delta
	if crash_t <= 0.0:
		crash_t = randf_range(0.16, 0.34)
		var at: Vector3 = to_global(out.at(clampf(chase + randf_range(-3.0, 2.0), 0.0, out.length)))
		main.spawn_burst(at + Vector3(randf_range(-2, 2), randf_range(0, 3), randf_range(-2, 2)), Color(0.55, 0.49, 0.44), 18, 0.34)
		main.shake_camera(0.18)
		if randf() < 0.45:
			main.play_sfx("boom")
		var r := Toon.add(main, Toon.model("rock_" + ["a", "b", "c", "d"][randi() % 4]), Color(0.40, 0.37, 0.40), at + Vector3(randf_range(-3, 3), 12.0, randf_range(-3, 3)), Vector3(randf() * 90, randf() * 360, 0), Vector3.ONE * randf_range(0.8, 1.9))
		var tw := r.create_tween()
		tw.tween_property(r, "position:y", r.position.y - 40.0, 1.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(r.queue_free)
	if chase > cart.s - 1.0 and cart.lost <= 0.0:
		main.player.take_damage(2, Vector3.ZERO, true)
		main.player.knock = Vector3.ZERO
		main.hitmarks.shout("MOVE!", main.player.global_position + Vector3.UP * 2.4)
		cart.v = maxf(cart.v, 12.0)
		chase = cart.s - 20.0
