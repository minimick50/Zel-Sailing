extends Node3D
## Rimehold: the frozen north. A longhouse, a grave mound, three rune stones
## gripped by ice and the drowned Jarl they hold down.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const WolfScript = preload("res://scripts/rimewolf.gd")
const JarlScript = preload("res://scripts/jarl.gd")
const SealScript = preload("res://scripts/frostseal.gd")
const PirateScript = preload("res://scripts/pirate.gd")
const AURORA = preload("res://shaders/aurora.gdshader")

const POS := Vector3(-95, 0, -305)
const SKERRY := Vector3(-42, 0, -318)
const CALVING := Vector3(-146, 0, -330)
const LOOK := {"snow": true, "sand": Color(0.55, 0.61, 0.68), "earth": Color(0.36, 0.40, 0.46), "grass": Color(0.73, 0.80, 0.90), "rock": Color(0.44, 0.49, 0.56)}
const RAM_PRICE := 220
const GOLD_PAY := 250

var main: Node
var isl: StaticBody3D
var door: Node3D
var barrow_at := Vector3.ZERO
var arena := Vector3.ZERO
var jarl: Node3D
var floes: Array = []
var snow: CPUParticles3D
var curtains: Array = []
var near := 0.0
var greeted := false
var called: Array = []
var fire_at := Vector3.ZERO
var howl_t := 25.0


func build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7741
	_build_main_isle(rng)
	_build_skerry(rng)
	_build_calving(rng)
	_build_ice_field(rng)
	_build_sky()


# ------------------------------------------------------------------ building

func _solid(body: StaticBody3D, pos: Vector3, shape: Shape3D, yaw := 0.0) -> void:
	main._collider(body, pos, shape, Vector3(0, rad_to_deg(yaw), 0))


func _pine(body: StaticBody3D, pos: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	Beasts.frost(body, "snow_pine", pos, rng.randf() * TAU, s)
	_solid(body, pos + Vector3(0, s, 0), main._cyl_shape(0.09 * s, s * 2.0))


func _drifts(body: StaticBody3D, r: float, count: int, rng: RandomNumberGenerator) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var d := r * sqrt(rng.randf()) * 0.68
		var s := rng.randf_range(0.7, 1.9)
		var heap := Toon.add(body, Toon.sphere(1.0, 20, 9), LOOK.grass, Vector3(cos(a) * d, 1.80, sin(a) * d), Vector3(0, rng.randf() * 360.0, 0), Vector3(s * 1.3, 0.22 * s, s))
		heap.material_override = Toon.mat_snow(LOOK.grass)


func _build_main_isle(rng: RandomNumberGenerator) -> void:
	isl = main._island(POS, 18.0, false, "Rimehold", LOOK)
	_drifts(isl, 18.0, 16, rng)
	# The longhouse.
	var hall := Vector3(5.6, 1.80, -6.2)
	var yaw := -0.42
	Beasts.frost(isl, "longhouse", hall, yaw, 4.0)
	_solid(isl, hall + Vector3(0, 1.5, 0), main._box_shape(Vector3(9.0, 3.0, 5.3)), yaw)
	for s in [-1.0, 1.0]:
		var rs := CollisionShape3D.new()
		var rb := BoxShape3D.new()
		rb.size = Vector3(9.6, 0.3, 4.6)
		rs.shape = rb
		rs.transform = Transform3D(Basis(Vector3.UP, yaw), hall) * Transform3D(Basis(Vector3.RIGHT, 0.905 * s), Vector3(0, 2.95, 1.42 * s))
		isl.add_child(rs)
	var hearth := OmniLight3D.new()
	hearth.light_color = Color(1.0, 0.72, 0.4)
	hearth.omni_range = 9.0
	hearth.light_energy = 0.9
	hearth.position = hall + Basis(Vector3.UP, yaw) * Vector3(0, 1.9, 4.2)
	isl.add_child(hearth)
	hearth.set_meta("fixed", true)
	var smoke := CPUParticles3D.new()
	smoke.amount = 12
	smoke.lifetime = 4.0
	smoke.preprocess = 4.0
	smoke.direction = Vector3.UP
	smoke.spread = 8.0
	smoke.gravity = Vector3(0.3, 0.25, -0.1)
	smoke.initial_velocity_min = 0.6
	smoke.initial_velocity_max = 1.0
	smoke.scale_amount_min = 0.6
	smoke.scale_amount_max = 1.5
	smoke.mesh = Toon.smoke(Color(0.90, 0.92, 0.96, 0.62), 1.4)
	smoke.position = hall + Vector3(0, 4.9, 0)
	isl.add_child(smoke)
	# The grave mound and the gate of ice.
	var bs := 3.2
	barrow_at = Vector3(-6.6, 1.80, -5.2)
	Beasts.frost(isl, "barrow", barrow_at, 0.35, bs)
	var turn := Basis(Vector3.UP, 0.35)
	var dome := PackedVector3Array([Vector3(0, 2.66, 0)])
	for q in [[3.5, -0.1], [3.3, 0.9], [2.6, 1.72], [1.4, 2.40]]:
		for k in 14:
			dome.append(Vector3(sin(k * TAU / 14.0) * q[0], q[1], cos(k * TAU / 14.0) * q[0]))
	var mound := ConvexPolygonShape3D.new()
	mound.points = dome
	_solid(isl, barrow_at + turn * Vector3(0, 0, -0.40 * bs), mound)
	_solid(isl, barrow_at + turn * Vector3(0, 1.2, 0.35 * bs), main._box_shape(Vector3(3.6, 2.6, 1.9)), 0.35)
	door = Beasts.frost(isl, "ice_door", barrow_at, 0.35, bs)
	arena = POS + barrow_at + turn * Vector3(0, 0.05, 7.4)
	# Campfire where Halla keeps watch.
	var camp := Vector3(6.6, 1.85, 3.4)
	for k in 7:
		var a := k * TAU / 7.0
		Toon.add(isl, Toon.model("rock_a"), Color(0.42, 0.44, 0.48), camp + Vector3(cos(a) * 0.62, 0.02, sin(a) * 0.62), Vector3(0, a * 90.0, 0), Vector3.ONE * 0.22)
	for k in 3:
		Toon.add(isl, Toon.cyl(0.06, 0.08, 0.9, 6), Color(0.30, 0.20, 0.14), camp + Vector3(0, 0.18, 0), Vector3(72, k * 60.0, 0))
	var fire := CPUParticles3D.new()
	fire.amount = 14
	fire.lifetime = 0.55
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.16
	fire.direction = Vector3.UP
	fire.spread = 12.0
	fire.gravity = Vector3(0, 1.6, 0)
	fire.initial_velocity_min = 0.7
	fire.initial_velocity_max = 1.5
	fire.scale_amount_min = 0.5
	fire.scale_amount_max = 1.0
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.7))
	fade.add_point(Vector2(0.25, 1.0))
	fade.add_point(Vector2(1, 0.0))
	fire.scale_amount_curve = fade
	fire.mesh = Toon.fire(0.72)
	fire.position = camp + Vector3(0, 0.25, 0)
	isl.add_child(fire)
	fire_at = POS + camp + Vector3(0, 0.7, 0)
	main.galley.pot(POS + camp)
	var fl := OmniLight3D.new()
	fl.light_color = Color(1.0, 0.7, 0.36)
	fl.omni_range = 8.0
	fl.light_energy = 1.1
	fl.position = camp + Vector3(0, 0.9, 0)
	isl.add_child(fl)
	main._npc("harpooner", POS + Vector3(5.2, 1.85, 4.6), "Halla the Harpooner", talk)
	# The Jarl's own ship, locked in the shore ice.
	var ship := Node3D.new()
	ship.position = Vector3(-15.0, 0.75, 7.0)
	ship.rotation = Vector3(0.10, 0.75, 0.26)
	isl.add_child(ship)
	ship.set_meta("fixed", true)
	Toon.ship_parts(ship, 2.6, 1.3, 7.6, Vector3(0, 0.3, -0.5), Color(0.30, 0.34, 0.40), Color(0.22, 0.32, 0.44), Color(0.62, 0.70, 0.78))
	Toon.add(ship, Toon.cyl(0.12, 0.17, 5.6, 8), Color(0.28, 0.27, 0.30), Vector3(0, 3.2, -0.4), Vector3(0, 0, 6))
	Toon.add(ship, Toon.cyl(0.07, 0.07, 3.4, 6), Color(0.28, 0.27, 0.30), Vector3(-0.3, 4.9, -0.4), Vector3(0, 0, 78))
	for k in 5:
		var z := -2.6 + k * 1.2
		for s in [-1.0, 1.0]:
			Toon.add(ship, Toon.cyl(0.42, 0.42, 0.07, 16), [Color(0.55, 0.22, 0.20), Color(0.30, 0.42, 0.56)][(k + int(s > 0)) % 2], Vector3(1.42 * s * (1.0 - absf(z + 0.4) * 0.07), 0.95, z), Vector3(0, 0, 90 - 12 * s))
	for g in [[Vector3(-13.2, 0.1, 10.2), 1.5], [Vector3(-17.8, -0.2, 8.6), 1.9], [Vector3(-17.0, -0.1, 3.4), 1.5], [Vector3(-12.6, 0.6, 4.0), 0.9]]:
		Beasts.frost(isl, "ice_spikes", g[0], rng.randf() * TAU, g[1])
	_solid(isl, Vector3(-15.0, 1.6, 7.0), main._box_shape(Vector3(2.6, 2.4, 7.0)), 0.75)
	_seal("hall", isl, Vector3(-9.6, 1.80, 4.6), 2.3)
	if not main.rime_seals.has("hall"):
		for p in [Vector3(-8.0, 2.2, 6.4), Vector3(-10.8, 2.2, 2.6), Vector3(-7.0, 2.2, 3.2)]:
			rimebound(POS + p, POS + Vector3(-9.0, 1.85, 4.4), 6.0)
	for p in [[Vector3(11.0, 1.8, 1.0), 2.3], [Vector3(-1.0, 1.8, -11.6), 2.8], [Vector3(2.2, 1.8, -10.4), 2.1], [Vector3(10.8, 1.8, -2.6), 2.7], [Vector3(-12.0, 1.8, -1.6), 2.4], [Vector3(8.6, 1.8, -10.0), 2.4], [Vector3(-2.8, 1.8, 11.4), 2.5]]:
		_pine(isl, p[0], p[1], rng)
	for p in [[Vector3(0.6, 1.75, -8.4), 0.9], [Vector3(9.4, 1.75, 7.6), 0.8], [Vector3(-3.0, 1.75, -10.0), 1.1]]:
		Beasts.frost(isl, "ice_spikes", p[0], rng.randf() * TAU, p[1])
		_solid(isl, p[0] + Vector3(0, 0.6, 0), main._cyl_shape(0.4 * p[1], 1.4))
	main._sign(isl, Vector3(7.6, 1.85, 9.0), "\"Rimehold\"\nThree stones hold him down.\nLeave the ice alone.")
	main._trade_board(isl, Vector3(1.0, 1.85, 9.6), "Rimehold", func(): return main.jarl_beaten)
	main._chest(POS + Vector3(-12.2, 1.85, 5.6), "rime_ship", "glass", 90)
	if main.jarl_beaten:
		_open_door(false)


func _build_skerry(rng: RandomNumberGenerator) -> void:
	var b: StaticBody3D = main._island(SKERRY, 10.0, false, "Wolf Skerry", LOOK)
	_drifts(b, 10.0, 7, rng)
	_seal("skerry", b, Vector3(0, 1.80, -3.0), 0.0)
	for p in [[Vector3(4.6, 1.8, -3.6), 2.0], [Vector3(-5.0, 1.8, -2.4), 2.4], [Vector3(-3.6, 1.8, 4.4), 1.8], [Vector3(5.2, 1.8, 2.8), 2.3]]:
		_pine(b, p[0], p[1], rng)
	for p in [[Vector3(2.6, 1.7, -5.0), 1.2], [Vector3(-2.4, 1.7, -5.2), 1.0]]:
		Beasts.frost(b, "ice_spikes", p[0], rng.randf() * TAU, p[1])
	# Where they sleep, what they've had, and the stone they sing at.
	var rock := {0: Color(0.35, 0.36, 0.40), 1: Color(0.26, 0.26, 0.30), 5: Color(0.74, 0.92, 1.0, 1.9), 9: Color(0.74, 0.91, 1.0), 10: Color(0.05, 0.05, 0.08), 15: Color(0.96, 0.97, 1.0)}
	Beasts.frost(b, "ws_den", Vector3(0.3, 1.62, 6.1), 0.0, 0.92, rock)
	_solid(b, Vector3(-1.5, 2.6, 6.2), main._box_shape(Vector3(1.7, 2.4, 3.0)))
	_solid(b, Vector3(2.05, 2.5, 6.3), main._box_shape(Vector3(1.7, 2.2, 2.8)))
	_solid(b, Vector3(0.3, 2.8, 7.4), main._box_shape(Vector3(3.2, 2.6, 1.6)))
	_solid(b, Vector3(0.3, 3.7, 6.0), main._box_shape(Vector3(4.4, 0.7, 3.2)))
	for q in [[Vector3(-7.0, 1.66, 0.9), 1.0], [Vector3(6.9, 1.62, -0.6), 0.72]]:
		Beasts.frost(b, "ws_stone", q[0], atan2(q[0].x, q[0].z), q[1], rock)
		_solid(b, q[0] + Vector3(0, 1.8 * q[1], 0), main._box_shape(Vector3(1.2, 3.6, 0.7) * q[1]))
	Beasts.frost(b, "ws_bones", Vector3(-5.4, 1.70, -5.3), 2.3, 0.95, {15: Color(0.90, 0.86, 0.75), 10: Color(0.12, 0.10, 0.10)})
	Beasts.frost(b, "ws_bones", Vector3(3.2, 1.55, 2.2), -0.7, 0.42, {15: Color(0.90, 0.86, 0.75), 10: Color(0.12, 0.10, 0.10)})
	if not main.rime_seals.has("skerry"):
		for k in 3:
			var a := k * TAU / 3.0 + 0.5
			wolf(SKERRY + Vector3(cos(a) * 4.0, 2.2, sin(a) * 4.0), SKERRY + Vector3(0, 1.85, 0), 6.6)


func _build_calving(rng: RandomNumberGenerator) -> void:
	## Steps of ice round a tall berg, with the last stone on top.
	var b: StaticBody3D = main._island(CALVING, 9.0, false, "The Calving", LOOK)
	Beasts.frost(b, "berg_a", Vector3(-1.4, 1.2, -1.8), 0.4, 3.4)
	Beasts.frost(b, "berg_b", Vector3(4.2, 1.0, -3.4), 1.8, 2.2)
	var steps := [[Vector3(4.4, 0, 3.0), 3.1, 1.5], [Vector3(1.6, 0, 5.2), 4.4, 1.4], [Vector3(-2.0, 0, 5.0), 5.7, 1.4], [Vector3(-5.0, 0, 2.6), 7.0, 1.5], [Vector3(-5.6, 0, -1.4), 8.2, 1.4], [Vector3(-3.2, 0, -5.0), 9.4, 1.5], [Vector3(0.4, 0, -5.6), 10.6, 2.6]]
	for s in steps:
		var top: float = s[1]
		var r: float = s[2]
		var at: Vector3 = s[0]
		_ice_column(b, at, top, r, rng)
	_seal("calving", b, Vector3(0.4, 10.56, -5.9), 0.3)
	main._chest(CALVING + Vector3(1.8, 10.62, -4.6), "rime_calf", "heart_container", 0)
	_drifts(b, 9.0, 5, rng)
	for p in [[Vector3(5.6, 1.8, 0.0), 1.7], [Vector3(-6.0, 1.8, 5.0), 1.9]]:
		_pine(b, p[0], p[1], rng)
	if not main.rime_seals.has("calving"):
		for p in [Vector3(3.0, 2.4, 0.6), Vector3(-3.4, 2.4, 1.6)]:
			main.spawn_enemy(CALVING + p, CALVING + Vector3(0, 1.85, 0), 6.0, Color(0.46, 0.70, 0.86), 1.15)


func _ice_column(b: StaticBody3D, at: Vector3, top: float, r: float, rng: RandomNumberGenerator) -> void:
	var h := top - 1.0
	var yaw := rng.randf() * TAU
	Beasts.frost(b, "ice_column", Vector3(at.x, 1.0, at.z), yaw, 1.0).scale = Vector3(r * 1.08, h + 0.02, r * 1.08)
	Beasts.frost(b, "ice_cap", Vector3(at.x, top + 0.02, at.z), yaw, r)
	_solid(b, Vector3(at.x, 1.0 + h * 0.5 + 0.05, at.z), main._cyl_shape(r * 0.95, h + 0.1))


func _build_ice_field(rng: RandomNumberGenerator) -> void:
	# Standing bergs: solid to boats. Drift ice: bumps a bare hull, shatters on a ram.
	for q in [[Vector3(-70, 0, -288), 5.0, "berg_a"], [Vector3(-150, 0, -266), 6.0, "berg_b"], [Vector3(-66, 0, -334), 5.5, "berg_b"], [Vector3(-120, 0, -350), 7.0, "berg_a"], [Vector3(-168, 0, -306), 6.0, "berg_a"], [Vector3(-22, 0, -296), 4.6, "berg_b"], [Vector3(-92, 0, -345), 5.0, "berg_a"]]:
		var body := StaticBody3D.new()
		body.collision_layer = 1 | 2
		body.collision_mask = 0
		body.position = q[0]
		add_child(body)
		Beasts.frost(body, q[2], Vector3(0, -0.4, 0), rng.randf() * TAU, q[1])
		var cs := CollisionShape3D.new()
		cs.shape = main._cyl_shape(q[1] * 0.95, 14.0)
		body.add_child(cs)
	for i in 34:
		var a := rng.randf() * TAU
		var d := rng.randf_range(27.0, 72.0)
		var at := POS + Vector3(cos(a) * d, 0, sin(a) * d)
		if at.distance_to(SKERRY) < 16.0 or at.distance_to(CALVING) < 15.0:
			continue
		var n := Node3D.new()
		n.position = at
		add_child(n)
		var s := rng.randf_range(1.0, 2.1)
		Beasts.frost(n, "ice_floe", Vector3(0, 0.05, 0), rng.randf() * TAU, s)
		floes.append({"node": n, "at": at, "r": s * 0.95, "phase": rng.randf() * TAU, "drift": Vector3.ZERO, "gone": 0.0, "cool": 0.0})


func _build_sky() -> void:
	snow = CPUParticles3D.new()
	snow.amount = 420
	snow.lifetime = 5.0
	snow.preprocess = 5.0
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(22, 1, 22)
	snow.direction = Vector3.DOWN
	snow.spread = 25.0
	snow.gravity = Vector3(0.5, -0.5, 0.2)
	snow.initial_velocity_min = 1.6
	snow.initial_velocity_max = 2.8
	snow.scale_amount_min = 0.4
	snow.scale_amount_max = 1.0
	snow.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(0.11, 0.11)
	q.material = Toon.soft(Color(1, 1, 1, 0.9))
	snow.mesh = q
	snow.emitting = false
	add_child(snow)
	for k in 3:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(300.0 - k * 40.0, 52.0 + k * 10.0)
		pm.subdivide_width = 60
		pm.subdivide_depth = 4
		pm.orientation = PlaneMesh.FACE_Z
		mi.mesh = pm
		var m := ShaderMaterial.new()
		m.shader = AURORA
		m.set_shader_parameter("shift", k * 3.7)
		if k == 1:
			m.set_shader_parameter("low_col", Color(0.25, 0.85, 1.0))
		mi.material_override = m
		mi.position = POS + Vector3(-20.0 + k * 34.0, 92.0 + k * 12.0, -130.0 - k * 34.0)
		mi.rotation_degrees = Vector3(8, -10.0 + k * 12.0, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 60.0
		mi.visible = false
		add_child(mi)
		curtains.append(mi)


func _seal(id: String, body: StaticBody3D, pos: Vector3, yaw: float) -> void:
	var s := SealScript.new()
	s.main = main
	s.seal_id = id
	s.broken = main.rime_seals.has(id)
	s.position = body.position + pos
	s.rotation.y = yaw + PI
	add_child(s)


# ------------------------------------------------------------------ foes

func wolf(pos: Vector3, home: Vector3, r: float) -> Node3D:
	var w := WolfScript.new()
	w.main = main
	w.home = home
	w.home_radius = r
	w.position = pos
	main.add_child(w)
	return w


func rimebound(pos: Vector3, home: Vector3, r: float) -> Node3D:
	var p := PirateScript.new()
	p.main = main
	p.home = home
	p.home_radius = r
	p.frozen_crew = true
	p.health = 5
	p.position = pos
	main.add_child(p)
	return p


func call_wolves(n: int) -> void:
	for k in n:
		var a := randf() * TAU
		called.append(wolf(arena + Vector3(cos(a) * 7.0, 0.6, sin(a) * 7.0), arena, 9.0))


# ------------------------------------------------------------------ quest

func on_seal(id: String) -> void:
	if main.rime_seals.has(id):
		return
	main.rime_seals.append(id)
	var n: int = main.rime_seals.size()
	if n < 3:
		main.hud.show_message("The rune wakes! %d of 3 stones freed.\nFar off, something shifts under the ice." % n, 4.0)
	else:
		main.hud.show_message("All three stones burn. The barrow at Rimehold is waking!", 4.5)
		main.play_sfx("thunder")
		main.shake_camera(0.5)
	main.save_game()


func _open_door(fresh: bool) -> void:
	if is_instance_valid(door):
		if fresh:
			for k in 4:
				main.spawn_burst(door.global_position + Basis(Vector3.UP, 0.35) * Vector3(randf_range(-0.8, 0.8), 0.6 + k * 0.4, 2.2), Color(0.75, 0.94, 1.0), 20, 0.28)
		door.queue_free()
		door = null


func jarl_rest() -> void:
	jarl = null
	for w in called:
		if is_instance_valid(w) and not w.dead:
			w._die(false)
	called.clear()


func on_jarl_beaten(at: Vector3) -> void:
	jarl_rest()
	main.jarl_beaten = true
	main.glass += GOLD_PAY
	main.weapons.give("Rimelock")
	if not main.hats_owned.has("Horned Helm"):
		main.hats_owned.append("Horned Helm")
	main.play_sfx("win")
	main.hud.flash(Color(0.8, 0.95, 1.0, 0.8), 1.0)
	for i in 8:
		main.spawn_pickup("glass", 5, at + Vector3(randf_range(-2, 2), 1.0, randf_range(-2, 2)), true)
	main.open_dialog("", ["The Rime Jarl is beaten. In the shards of his armour lies a gun with a heart of ice.",
		"The RIMELOCK's yours, and %d doubloons from his barrow!" % GOLD_PAY,
		"It freezes foes solid. Hit a frozen foe to shatter it. Fire at the sea and the water freezes: a raft of ice you can stand on, for a while.",
		"Press 5 to draw it. His HORNED HELM is yours too: Pell can fit it. Halla will want to hear about this."])
	main.save_game()


func talk() -> void:
	var who := "Halla the Harpooner"
	if not main.jarl_beaten:
		var n: int = main.rime_seals.size()
		var pages: Array
		if n >= 3:
			pages = ["You've done it. All three stones are awake and the gate is cracking.", "He'll come out swinging. When that axe goes over his head, get off the line and hit him while it's stuck.", "And he hates fire. Shoot a crossbow bolt through my campfire here and see what it does to him."]
		elif n > 0:
			pages = ["%d of the three stones freed. I felt it in the ice." % n, "One stands by the frozen ship here, one on Wolf Skerry to the east, and one high on the Calving, out west."]
		else:
			pages = ["A sailor! Come to the fire before your fingers drop off. I'm Halla. I hunt what the ice hides.",
				"See that mound? The Rime Jarl lies under it. He drowned with his whole crew, and the cold wouldn't let him go.",
				"Three rune stones used to hold him quiet. Now the ice has choked them, and every winter he gets louder.",
				"Break the ice off the stones and he'll have to come out and face us. One by his frozen ship, one on Wolf Skerry to the east, one at the top of the Calving, to the west.",
				"Mind the drift ice on the way. It'll hole you if you hit it fast."]
		main.open_dialog(who, pages)
		return
	if not main.has_ram:
		main.open_dialog(who, ["The ice is quiet for the first time in a hundred years. You've got the north's thanks.",
			"I can give you more than thanks. I'll shoe your bow with an ICE RAM for %d doubloons. Drift ice will burst on it, and so will a Redsail's ribs." % RAM_PRICE],
			["Fit the Ice Ram  (%d doubloons)" % RAM_PRICE, "Not today"], func(c):
				if c == 0:
					main._buy(RAM_PRICE, func():
						main.has_ram = true
						main.boat.set_ram(true)
						main.hud.show_message("ICE RAM fitted!\nHit enemy ships and drift ice at speed to smash them.", 4.5), who))
		return
	main.open_dialog(who, ["That ram suits her. Get the wind on your beam, pick your target and don't blink.", "Come back at night if you can. The lights are worth the cold."])


# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if main.player == null or main.cam_rig == null:
		return
	var at: Vector3 = main.cam_rig.global_position
	var d := Vector2(at.x - POS.x, at.z - POS.z).length()
	near = clampf(1.0 - (d - 60.0) / 70.0, 0.0, 1.0) if not main.in_cave and at.y < 120.0 else 0.0
	snow.emitting = near > 0.15
	snow.visible = near > 0.0
	if near > 0.0:
		snow.global_position = at + Vector3(0, 9, 0)
	var glow: float = clampf(1.0 - (d - 90.0) / 170.0, 0.0, 1.0) * main.night
	for c in curtains:
		c.visible = glow > 0.02
		(c.material_override as ShaderMaterial).set_shader_parameter("strength", glow * 0.85)
	if near > 0.0:
		for s in get_tree().get_nodes_in_group("shots"):
			if s.kind == "bolt" and not s.aflame and s.global_position.distance_to(fire_at) < 1.5:
				s.set_aflame()
		_update_floes(delta)
		_update_quest()
		howl_t -= delta * (2.0 if main.night > 0.5 else 1.0)
		if howl_t <= 0.0 and main.state == "play":
			howl_t = randf_range(28.0, 60.0)
			main.play_sfx("howl")


func _update_quest() -> void:
	if main.state != "play" or main.player.in_boat:
		return
	var p: Vector3 = main.player.global_position
	if not greeted and Vector2(p.x - POS.x, p.z - POS.z).length() < 16.0:
		greeted = true
		if not main.jarl_beaten and main.rime_seals.is_empty():
			main.hud.show_message("Rimehold. The cold bites. Someone has a fire going.", 3.0)
	if main.rime_seals.size() >= 3 and not main.jarl_beaten and jarl == null and main.player.health > 0:
		if Vector2(p.x - arena.x, p.z - arena.z).length() < 6.5 and absf(p.y - arena.y) < 3.0:
			_open_door(true)
			jarl = JarlScript.new()
			jarl.main = main
			jarl.home = arena
			jarl.position = arena + Basis(Vector3.UP, 0.35) * Vector3(0, 0.2, -3.2)
			jarl.face = Basis(Vector3.UP, 0.35) * Vector3(0, 0, 1)
			main.add_child(jarl)
			main.hud.show_message("THE RIME JARL", 2.6)


func _update_floes(delta: float) -> void:
	var boat: Node3D = main.boat
	for f in floes:
		var n: Node3D = f.node
		if f.gone > 0.0:
			f.gone -= delta
			if f.gone <= 0.0:
				n.position = f.at
				n.visible = true
			continue
		f.cool = maxf(f.cool - delta, 0.0)
		f.drift = (f.drift as Vector3).move_toward(Vector3.ZERO, delta * 1.5)
		n.position += f.drift * delta
		n.position.y = main.wave_height(n.position.x, n.position.z) + 0.02
		n.rotation = Vector3(sin(main.time * 0.8 + f.phase) * 0.05, f.phase + main.time * 0.02, cos(main.time * 0.7 + f.phase) * 0.05)
		if not main.player.in_boat or f.cool > 0.0:
			continue
		var fwd: Vector3 = boat.forward()
		var to: Vector3 = n.position - boat.global_position
		to.y = 0.0
		var along := clampf(to.dot(fwd), -3.0, 3.6)
		if (to - fwd * along).length() > f.r + 1.0:
			continue
		var sp: float = absf(boat.speed)
		if main.has_ram and sp > 3.5 and along > 1.0:
			main.spawn_burst(n.position + Vector3.UP * 0.4, Color(0.75, 0.94, 1.0), 30, 0.26)
			main.play_sfx("ice")
			main.shake_camera(0.2)
			if randf() < 0.35:
				main.spawn_pickup("glass", 5, n.position + Vector3.UP * 0.4, false, true)
			boat.speed *= 0.9
			n.visible = false
			f.gone = 75.0
			continue
		f.cool = 1.2
		f.drift = to.normalized() * 3.0 if to.length() > 0.1 else fwd * 3.0
		main.play_sfx("ice")
		if sp > 7.5:
			main.sea_bite(-to.normalized())
		else:
			boat.speed *= 0.55
			main.shake_camera(0.15)
