extends Node3D
## The Sky Temple: a chain of floating islands high above Windspire Islet.
## Ride the great updraft, then throw a rope to the ring on the next isle and climb.
## The Thunderhawk guards the shrine at the top.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const Bunting = preload("res://scripts/bunting.gd")
const TuftScript = preload("res://scripts/tuft.gd")
const Landform = preload("res://scripts/landform.gd")
const FALLS_SHADER = preload("res://shaders/falls.gdshader")
const RUNE := Color(0.45, 1.0, 0.85)
const UpdraftScript = preload("res://scripts/updraft.gd")
const HawkScript = preload("res://scripts/thunderhawk.gd")

const BASE := Vector3(-60, 0, 150)
# Floating isles: centre (top surface height in y) and radius.
const ISLES := [
	{"c": Vector3(-60, 48, 136), "r": 7.0},
	{"c": Vector3(-46, 57, 120), "r": 7.5},
	{"c": Vector3(-60, 66, 98), "r": 12.0},
]

var main: Node
var hawk: Node3D
var exit_spot := Vector3.ZERO

const STONE := {0: Color(0.50, 0.48, 0.52), 2: Color(0.38, 0.50, 0.30), 4: Color(0.36, 0.27, 0.21), 5: Color(0.42, 1.0, 0.86, 1.7)}
const SHRINE := {0: Color(0.80, 0.77, 0.70), 1: Color(0.50, 0.49, 0.50), 2: Color(0.46, 0.56, 0.36), 5: Color(0.42, 1.0, 0.86, 1.8), 8: Color(0.86, 0.62, 0.30), 9: Color(0.18, 0.42, 0.52)}
const TURF := [Color(0.46, 0.60, 0.30), Color(0.50, 0.62, 0.32), Color(0.44, 0.58, 0.40)]
const FLAGS := [Color(0.86, 0.30, 0.24), Color(0.96, 0.78, 0.34), Color(0.95, 0.92, 0.84), Color(0.24, 0.55, 0.60), Color(0.42, 0.34, 0.58)]
var floaters: Array = []   # [node, rest height, phase]
var bells: Array = []
var skirts: Array = []
var ring_out := 0.0
var hawk_mode := ""
var falls_mat: ShaderMaterial
var clock := 0.0


func build() -> void:
	var body: StaticBody3D = main._island(BASE, 10.0, false, "Windspire Islet")
	main._sign(body, Vector3(3.0, 1.85, 5.0), "\"Windspire\"\nStand in the middle and mind your hat. It goes up a long way.\nThere's a ring on the edge of everything up there. Throw a rope at it (X), jump, and climb (E).")
	_vent(BASE + Vector3(0, 1.85, 0), 62.0)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		main._rock(body, Vector3(cos(a) * 5.5, 1.85, sin(a) * 5.5), 0.9)
	# Sky isles.
	for i in ISLES.size():
		_sky_isle(ISLES[i].c, ISLES[i].r, i)
	_vent(ISLES[0].c + Vector3(-1.5, 0, -2.0), 13.0)
	_vent(ISLES[1].c + Vector3(2.0, 0, -2.5), 13.0)
	# A ring to throw at, on the near edge of each.
	var before := BASE
	for q in ISLES:
		var way: Vector3 = ((before - q.c) * Vector3(1, 0, 1)).normalized()
		_ring(q.c + way * (q.r - 0.6), way)
		before = q.c
	# Foes on the way up.
	var c0: Vector3 = ISLES[0].c
	main.spawn_enemy(c0 + Vector3(3, 1.0, 2), c0, 5.0, Color(0.55, 0.75, 1.0))
	main.spawn_enemy(c0 + Vector3(-3, 1.0, 3), c0, 5.0, Color(0.55, 0.75, 1.0))
	main.spawn_divebird(c0, 4.5, c0.y)
	var c1: Vector3 = ISLES[1].c
	main.spawn_shellback(c1 + Vector3(-2, 1.0, 3), c1, 5.0)
	main.spawn_crab(c1 + Vector3(3, 1.0, 2), c1, 5.0)
	# The shrine on the top isle.
	var top: Vector3 = ISLES[2].c
	var shrine := StaticBody3D.new()
	shrine.position = top
	main.add_child(shrine)
	for k in 6:
		var a := k * TAU / 6.0
		var pp := Vector3(cos(a) * 10.8, 0, sin(a) * 10.8)
		# Wind-pillars whose stone wings all but meet overhead. Two have lost one.
		var broken := k == 1 or k == 4
		_put(shrine, "wing_broken" if broken else "wing_pylon", pp, atan2(pp.x, pp.z), 2.0, SHRINE)
		if not broken:
			var out := Vector3(cos(a), 0, sin(a))
			for side in [-1.0, 1.0]:
				_bell(shrine, pp + Vector3(-out.z, 0, out.x) * 1.62 * side + Vector3(0, 3.06, 0), atan2(pp.x, pp.z), 1.15)
		main._collider(shrine, pp + Vector3(0, 2.25, 0), main._cyl_shape(0.55, 4.5))
	_put(shrine, "sky_dais", Vector3.ZERO, 0.0, 2.4, SHRINE)
	main._collider(shrine, Vector3(0, 0.2, 0), main._cyl_shape(3.3, 0.4))
	_dress_sky()
	exit_spot = top + Vector3(0, 0.45, 0)
	if main.sky_cleared:
		_spawn_rewards()
	else:
		hawk = HawkScript.new()
		hawk.main = main
		hawk.arena_center = top
		hawk.arena_r = ISLES[2].r
		main.add_child.call_deferred(hawk)


func _ring(at: Vector3, way: Vector3) -> void:
	## A post with an arm on it, and a ring on the arm, hung out over nothing.
	var wood := Color(0.44, 0.32, 0.22)
	var brass := Color(0.95, 0.75, 0.3)
	Toon.add(main, Toon.cyl(0.10, 0.14, 3.4, 8), wood, at + Vector3.UP * 1.7)
	var arm := Toon.add(main, Toon.cyl(0.07, 0.09, 3.0, 6), wood, at + Vector3.UP * 3.2 + way * 1.4)
	arm.basis = Basis(Quaternion(Vector3.UP, way))
	var hoop := Toon.add(main, Toon.torus(0.26, 0.40), brass, at + Vector3.UP * 2.75 + way * 2.6)
	hoop.basis = Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.RIGHT, PI * 0.5)
	hoop.material_override = Toon.mat(brass, Color(0.4, 0.28, 0.06))
	main._collider(main.islands[0].body, at + Vector3.UP * 1.6 - main.islands[0].pos, main._cyl_shape(0.18, 3.2))
	main.rope.add_point(at + Vector3.UP * 2.75 + way * 2.6, at - way * 1.6 + Vector3.UP * 0.3)


func _vent(pos: Vector3, h: float) -> void:
	var v := UpdraftScript.new()
	v.main = main
	v.height = h
	v.position = pos
	main.add_child(v)


func _sky_isle(c: Vector3, r: float, idx: int) -> void:
	var body := StaticBody3D.new()
	body.position = c
	body.collision_layer = 1
	body.collision_mask = 0
	main.add_child(body)
	# Torn-off chunks of the old isles: broken beds of rock with a lip of turf hanging over.
	var g := RandomNumberGenerator.new()
	g.seed = 90 + idx
	_put(body, ["sky_isle_a", "sky_isle_b", "sky_isle_c"][idx], Vector3.ZERO, [0.6, 2.2, 1.1][idx], r, STONE)
	var turf := MeshInstance3D.new()
	turf.mesh = Landform.turf(r * 1.01, 1.0, idx * 7.0)
	turf.material_override = Toon.mat_surface(TURF[idx], 1)
	turf.position.y = -0.5
	body.add_child(turf)
	main._collider(body, Vector3(0, -0.5, 0), main._cyl_shape(r, 1.0))
	# Cloud caught round the lower third, turning slowly with the wind.
	var skirt := Node3D.new()
	skirt.position.y = -r * 0.92
	body.add_child(skirt)
	for k in 6:
		var a := k * TAU / 6.0 + g.randf_range(-0.25, 0.25)
		var d := r * g.randf_range(0.42, 0.62)
		var cl := MeshInstance3D.new()
		cl.mesh = Toon.model(["cloud_a", "cloud_b", "cloud_c"][k % 3])
		cl.material_override = main.cloud_mat
		cl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var s := r * g.randf_range(0.26, 0.40)
		cl.scale = Vector3(s * 1.2, s * 0.8, s)
		cl.position = Vector3(cos(a) * d, g.randf_range(-0.16, 0.16) * r, sin(a) * d)
		cl.rotation.y = -a + PI * 0.5
		skirt.add_child(cl)
	skirts.append(skirt)
	# Boulders that never quite let go.
	for k in 4 if idx == 2 else 3:
		var a := k * TAU / (4.0 if idx == 2 else 3.0) + idx * 1.3 + 0.5
		var s := g.randf_range(1.5, 2.9)
		var p := Vector3(cos(a) * (r + s * 0.9 + g.randf_range(0.6, 2.4)), g.randf_range(-3.5, 0.6), sin(a) * (r + s * 0.9 + g.randf_range(0.6, 2.4)))
		_floater(body, p, g.randf() * TAU, s, k == 0)
	# Grass and wind-bent pines, clear of the vents and the way across.
	var i := 0
	while i < int(r * 1.7):
		var a := g.randf() * TAU
		var d := sqrt(g.randf()) * r * 0.86
		if idx == 2 and d < 4.2:
			continue
		i += 1
		var tuft := TuftScript.new()
		tuft.main = main
		tuft.position = c + Vector3(cos(a) * d, 0.0, sin(a) * d)
		tuft.rotation.y = g.randf() * TAU
		tuft.color = TURF[idx].lightened(0.08)
		main.add_child(tuft)
	for a in [[2.7, 4.1], [3.5, 0.25], [0.55, 2.55, 3.75]][idx]:
		var p := Vector3(cos(a), 0, sin(a)) * r * 0.95
		_put(body, "wind_pine", p, -a + g.randf_range(-0.3, 0.3), g.randf_range(1.35, 1.9), STONE.merged({6: Color(0.24, 0.42, 0.30)}))


func _put(b: Node3D, model_name: String, pos: Vector3, yaw := 0.0, s := 1.0, over := {}) -> MeshInstance3D:
	return Beasts._scenery(b, "isle", DressScript.BASE, model_name, pos, yaw, s, over)


func _floater(body: Node3D, pos: Vector3, yaw: float, s: float, tree := false) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	body.add_child(n)
	_put(n, "sky_rock", Vector3.ZERO, yaw, s, STONE.merged({6: TURF[0].darkened(0.06)}))
	if tree:
		_put(n, "wind_pine", Vector3(0, 0.02, 0), yaw + 1.0, s * 0.42, STONE.merged({6: Color(0.24, 0.42, 0.30)}))
	floaters.append([n, pos.y, yaw])
	return n


func _bell(body: Node3D, pos: Vector3, yaw: float, s: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = yaw
	body.add_child(n)
	_put(n, "wind_bell", Vector3.ZERO, 0.0, s, SHRINE)
	bells.append([n, yaw * 2.0 + bells.size()])


func _dress_sky() -> void:
	## What hangs between the isles: flag lines along the way, a waterfall, the nest.
	for leg in 2:
		var from: Dictionary = ISLES[leg]
		var to: Dictionary = ISLES[leg + 1]
		var way: Vector3 = to.c - from.c
		way.y = 0.0
		way = way.normalized()
		var across := Vector3(-way.z, 0, way.x)
		for side in [-1.0, 1.0]:
			var a: Vector3 = from.c + (way * 0.86 + across * 0.42 * side) * from.r
			var b: Vector3 = to.c + (-way * 0.90 + across * 0.36 * side) * to.r
			_pole(a, 2.3)
			_pole(b, 1.9)
			Bunting.string(main, a + Vector3.UP * 2.2, b + Vector3.UP * 1.8, 1.1, FLAGS, Vector2(0.42, 0.52), 0.16, 0.35, leg * 2 + int(side))
	var top: Vector3 = ISLES[2].c
	var crag := Node3D.new()
	crag.position = top + Vector3(1.5, 1.2, -18.5)
	main.add_child(crag)
	_put(crag, "sky_rock", Vector3.ZERO, 0.7, 6.4, STONE.merged({6: TURF[2].darkened(0.06)}))
	_put(crag, "storm_nest", Vector3(0, 0.05, 0), 0.0, 1.9, SHRINE.merged({3: Color(0.52, 0.42, 0.34), 13: Color(0.74, 0.64, 0.42), 9: Color(0.46, 0.60, 0.84)}))
	floaters.append([crag, crag.position.y, 2.0])
	_falls(top, ISLES[2].r)


func _pole(p: Vector3, h: float) -> void:
	Toon.add(main, Toon.cyl(0.045, 0.075, h + 0.3, 7), Color(0.44, 0.32, 0.22), p + Vector3(0, h * 0.5 - 0.15, 0))
	var cap := _put(main, "sky_rock", p + Vector3(0, 0.14, 0), h, 0.62, STONE.merged({6: STONE[0]}))
	cap.visibility_range_end = 90.0


func _falls(top: Vector3, r: float) -> void:
	## A spring that runs off the edge and never reaches the sea.
	var way := Vector3(cos(deg_to_rad(-30.0)), 0, sin(deg_to_rad(-30.0)))
	var side := Vector3(-way.z, 0, way.x)
	var path: Array = []
	for k in 5:
		path.append([way * lerpf(r * 0.70, r * 0.985, k / 4.0) + Vector3(0, 0.035, 0) + side * sin(k * 1.4) * 0.25, 0.55 + 0.13 * k])
	path.append([way * (r * 1.045) + Vector3(0, -0.22, 0), 1.1])
	for k in range(1, 15):
		var t := k / 14.0
		path.append([way * (r * 1.045 + 2.3 * sqrt(t)) + Vector3(0, -0.22 - 27.0 * t * (0.35 + 0.65 * t), 0), 1.1 + 1.5 * t])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run: Array = [0.0]
	for i in path.size() - 1:
		run.append(run[i] + (path[i + 1][0] as Vector3).distance_to(path[i][0]))
	var total: float = run[path.size() - 1]
	for i in path.size() - 1:
		for q in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]:
			st.set_uv(Vector2(q[1], run[q[0]] / total))
			st.add_vertex(path[q[0]][0] + side * path[q[0]][1] * (q[1] - 0.5))
	falls_mat = ShaderMaterial.new()
	falls_mat.shader = FALLS_SHADER
	falls_mat.set_shader_parameter("len", total)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = falls_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = top
	main.add_child(mi)
	for k in 3:
		var rock := _put(main, ["rock_a", "rock_b", "rock_c"][k], top + way * (r * 0.66 - 0.1 * k) + side * (k - 1) * 0.62 + Vector3(0, 0.06, 0), k * 2.0, 0.42, {})
		rock.material_override = Toon.mat(Color(0.50, 0.48, 0.52))
	var mist := CPUParticles3D.new()
	mist.amount = 14
	mist.lifetime = 3.2
	mist.preprocess = 3.2
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	mist.emission_sphere_radius = 1.4
	mist.direction = Vector3.DOWN
	mist.spread = 30.0
	mist.gravity = Vector3(0.4, 0.2, 0)
	mist.initial_velocity_min = 1.0
	mist.initial_velocity_max = 2.4
	mist.scale_amount_min = 0.7
	mist.scale_amount_max = 1.6
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.0))
	ramp.set_color(1, Color(1, 1, 1, 0.0))
	ramp.add_point(0.35, Color(1, 1, 1, 0.42))
	mist.color_ramp = ramp
	var qm := QuadMesh.new()
	qm.size = Vector2(3.4, 3.4)
	qm.material = Toon.soft(Color(0.93, 0.97, 1.0))
	mist.mesh = qm
	mist.position = top + way * (r * 1.045 + 1.9) + Vector3(0, -17.0, 0)
	mist.visibility_range_end = 260.0
	main.add_child(mist)


func _process(delta: float) -> void:
	clock += delta
	for f in floaters:
		f[0].position.y = f[1] + sin(clock * 0.45 + f[2]) * 0.35
		f[0].rotation.y = sin(clock * 0.21 + f[2] * 2.0) * 0.10
	for k in skirts.size():
		skirts[k].rotation.y += delta * (0.035 if k % 2 == 0 else -0.028)
	var glow := lerpf(1.0, 0.34, main.night)
	falls_mat.set_shader_parameter("light", Vector3(glow, glow, minf(glow * 1.12, 1.0)))
	# The wind of the hawk's dive sets every bell going.
	if is_instance_valid(hawk) and hawk.mode != hawk_mode:
		hawk_mode = hawk.mode
		if hawk_mode == "dive":
			ring_out = 1.0
			main.play_sfx("chime")
	ring_out = maxf(ring_out - delta * 0.4, 0.0)
	var sway := 0.07 + 0.62 * ring_out
	for b in bells:
		b[0].rotation.x = sin(clock * (1.3 + 5.5 * minf(ring_out * 3.0, 1.0)) + b[1]) * sway
		b[0].rotation.z = sin(clock * 0.9 + b[1] * 1.7) * sway * 0.4


func _spawn_rewards() -> void:
	var top: Vector3 = ISLES[2].c
	main._chest(top + Vector3(0, 0.45, -5.0), "sky_prize", "heart_container", 0)
	main.add_interactable(exit_spot, 2.6, "E  Ride the wind back down", func():
		main._teleport(BASE + Vector3(0, 2.3, 6.0), 0.0)
		main.hud.flash(Color(1, 1, 1, 1), 0.8))
	var glyph := MeshInstance3D.new()
	glyph.mesh = Toon.cyl(2.2, 2.2, 0.05, 24)
	glyph.material_override = Toon.unshaded(Color(RUNE.r, RUNE.g, RUNE.b, 0.5), true)
	main.add_child(glyph)
	glyph.global_position = exit_spot + Vector3(0, 0.03, 0)


func on_hawk_defeated() -> void:
	_spawn_rewards()

