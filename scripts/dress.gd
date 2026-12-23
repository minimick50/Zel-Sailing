extends Node3D
## Gives each island its own face: ground colours, a landmark or two, and the odds
## and ends of whoever lives there. Models come from tools/blender/make_isles.py.

const Land = preload("res://scripts/land.gd")
const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Fighter = preload("res://scripts/fighter.gd")

# sand_s and grass_s pick the shader's surface detail: 1 grass, 2 sand, 3 stone.
const GROUND := {
	"Breezy Isle": {"sand": Color(0.86, 0.77, 0.58), "earth": Color(0.54, 0.44, 0.32), "grass": Color(0.63, 0.66, 0.29), "leaf": Color(0.60, 0.62, 0.26)},
	"Stone Isle": {"sand": Color(0.60, 0.60, 0.61), "sand_s": 3, "earth": Color(0.40, 0.40, 0.42), "grass": Color(0.35, 0.50, 0.33), "rock": Color(0.42, 0.43, 0.46), "leaf": Color(0.24, 0.40, 0.30)},
	"Ruin Isle": {"sand": Color(0.80, 0.74, 0.62), "earth": Color(0.48, 0.44, 0.36), "grass": Color(0.30, 0.54, 0.38), "rock": Color(0.52, 0.51, 0.45), "leaf": Color(0.22, 0.48, 0.34)},
	"Gull Rock": {"sand": Color(0.74, 0.70, 0.60), "earth": Color(0.60, 0.58, 0.52), "grass": Color(0.46, 0.60, 0.32), "rock": Color(0.62, 0.61, 0.57)},
	"Brawler's Ring": {"sand": Color(0.82, 0.60, 0.42), "earth": Color(0.56, 0.33, 0.23), "grass": Color(0.58, 0.59, 0.28), "rock": Color(0.56, 0.38, 0.29)},
	"Windspire Islet": {"sand": Color(0.68, 0.65, 0.72), "earth": Color(0.42, 0.38, 0.45), "grass": Color(0.55, 0.44, 0.68), "rock": Color(0.46, 0.45, 0.54), "tuft": Color(0.64, 0.50, 0.80)},
	"Redsail Fort": {"sand": Color(0.72, 0.62, 0.47), "earth": Color(0.40, 0.31, 0.24), "grass": Color(0.50, 0.48, 0.27), "rock": Color(0.42, 0.38, 0.35)},
	"Hookspire": {"sand": Color(0.86, 0.76, 0.56), "earth": Color(0.50, 0.36, 0.26), "grass": Color(0.66, 0.50, 0.26), "rock": Color(0.50, 0.42, 0.37), "leaf": Color(0.88, 0.42, 0.15), "tuft": Color(0.82, 0.54, 0.20)},
	"Emberwick Isle": {"sand": Color(0.25, 0.23, 0.26), "earth": Color(0.30, 0.22, 0.21), "grass": Color(0.38, 0.33, 0.31), "rock": Color(0.23, 0.21, 0.24), "leaf": Color(0.56, 0.26, 0.13), "tuft": Color(0.58, 0.34, 0.18)},
	"Wreckers' Reach": {"sand": Color(0.64, 0.60, 0.53), "earth": Color(0.37, 0.33, 0.30), "grass": Color(0.45, 0.50, 0.33), "rock": Color(0.40, 0.39, 0.39), "leaf": Color(0.32, 0.42, 0.28)},
	"The Plot": {"sand": Color(0.94, 0.84, 0.62), "earth": Color(0.56, 0.42, 0.28), "grass": Color(0.44, 0.62, 0.26), "leaf": Color(0.36, 0.56, 0.24)},
	"Lenswick": {"sand": Color(0.74, 0.70, 0.75), "earth": Color(0.55, 0.50, 0.58), "grass": Color(0.40, 0.56, 0.44), "rock": Color(0.62, 0.60, 0.70), "leaf": Color(0.60, 0.36, 0.86)},
	"The Mainland": {"sand": Color(0.78, 0.71, 0.56), "earth": Color(0.42, 0.34, 0.27), "grass": Color(0.45, 0.55, 0.27), "rock": Color(0.47, 0.48, 0.52), "leaf": Color(0.29, 0.47, 0.25), "tuft": Color(0.50, 0.41, 0.50)},
	"Clinker's Rock": {"sand": Color(0.52, 0.49, 0.47), "earth": Color(0.36, 0.30, 0.27), "grass": Color(0.42, 0.50, 0.30), "rock": Color(0.36, 0.35, 0.37), "leaf": Color(0.44, 0.46, 0.24)},
	"Storm Isle": {"sand": Color(0.40, 0.42, 0.46), "sand_s": 3, "earth": Color(0.27, 0.28, 0.33), "grass": Color(0.27, 0.36, 0.38), "rock": Color(0.31, 0.32, 0.37), "leaf": Color(0.20, 0.32, 0.32), "tuft": Color(0.30, 0.46, 0.48)},
}
# Slots: 0 stone, 1 dark stone, 2 moss, 3 wood, 4 dark wood, 5 glow, 6 leaf, 7 red,
# 8 brass, 9 paint, 10 ink, 11 iron, 12 shell, 13 straw, 14 coral, 15 white.
const BASE := {
	0: Color(0.60, 0.59, 0.55), 1: Color(0.36, 0.36, 0.40), 2: Color(0.38, 0.52, 0.26), 3: Color(0.60, 0.44, 0.30), 4: Color(0.38, 0.27, 0.20),
	5: Color(0.45, 0.95, 0.88, 1.8), 6: Color(0.36, 0.58, 0.28), 7: Color(0.78, 0.26, 0.21), 8: Color(0.94, 0.73, 0.34), 9: Color(0.20, 0.50, 0.56),
	10: Color(0.09, 0.08, 0.11), 11: Color(0.26, 0.26, 0.31), 12: Color(0.94, 0.84, 0.72), 13: Color(0.86, 0.72, 0.42), 14: Color(0.94, 0.52, 0.30), 15: Color(0.94, 0.93, 0.88),
}

var main: Node
var rotors: Array = []
var crowd: Array = []
var stands_at := Vector3.ZERO
var tick := 0.0


func build() -> void:
	for isl in main.islands:
		if not isl.has("body"):
			continue
		var b: StaticBody3D = isl.body
		match isl.name:
			"Home Isle": _home(b)
			"Breezy Isle": _breezy(b)
			"Stone Isle": _stone(b)
			"Ruin Isle": _ruin(b)
			"Gull Rock": _gull(b)
			"Brawler's Ring": _ring(b)
			"Windspire Islet": _windspire(b)
			"Redsail Fort": _fort(b)
			"Hookspire": _hook(b)
			"Emberwick Isle": _ember(b)
			"Wreckers' Reach": _reach(b)
			"Clinker's Rock": _fire(b, Vector3(-3.4, 1.82, 7.4))
		if not isl.name in ["Rimehold", "Wolf Skerry", "The Calving", "Lanternmire"]:
			_beach(b, isl)


func _put(b: Node3D, model: String, pos: Vector3, yaw := 0.0, s := 1.0, over := {}, far := 0.0) -> MeshInstance3D:
	var mi := Beasts._scenery(b, "isle", BASE, model, pos, yaw, s, over)
	if far > 0.0:
		mi.visibility_range_end = far
		mi.set_meta("vr", far)
		mi.add_to_group("vr")
	return mi


func _post(b: StaticBody3D, pos: Vector3, r: float, h: float) -> void:
	main._collider(b, pos + Vector3(0, h * 0.5, 0), main._cyl_shape(r, h))


func _slab(b: StaticBody3D, pos: Vector3, size: Vector3, yaw := 0.0) -> void:
	main._collider(b, pos + Vector3(0, size.y * 0.5, 0), main._box_shape(size), Vector3(0, rad_to_deg(yaw), 0))


static func _inward(p: Vector3) -> float:
	## The turn that points a model's front (-z) at the middle of its island.
	return atan2(p.x, p.z)


func _beach(b: StaticBody3D, isl: Dictionary) -> void:
	## Driftwood, shells and dune grass between the bank and the surf.
	var r: float = isl.r
	var g := RandomNumberGenerator.new()
	g.seed = hash(isl.pos)
	var dark: bool = isl.name == "Emberwick Isle"
	for i in int(r * 0.95):
		var a := g.randf() * TAU
		if isl.name == "Home Isle" and absf(wrapf(a, -PI, PI)) < 0.5:
			continue
		var roll := g.randf()
		var d := r * g.randf_range(0.90, 0.975)
		var p := Vector3(cos(a) * d, 0.69, sin(a) * d)
		if Land.y_at(isl.get("land", {}), p.x, p.z) > 0.8:
			continue                          # the land goes on past here now
		if roll < 0.22:
			_put(b, "drift_log", p, g.randf() * TAU, g.randf_range(0.7, 1.15), {3: Color(0.30, 0.25, 0.24)} if dark else {3: Color(0.74, 0.66, 0.56)}, 90.0)
		elif roll < 0.58:
			_put(b, "shells", p, g.randf() * TAU, g.randf_range(0.8, 1.2), {14: [Color(0.94, 0.52, 0.30), Color(0.86, 0.36, 0.42), Color(0.62, 0.44, 0.74)][g.randi() % 3]}, 45.0)
		else:
			_put(b, "dune_grass", Vector3(p.x * 0.95, 0.70, p.z * 0.95), g.randf() * TAU, g.randf_range(0.8, 1.25), {13: Color(0.46, 0.30, 0.20)} if dark else {13: Color(0.74, 0.70, 0.40)}, 70.0)
	for q in Land.grown(isl.get("land", {}), Land.BEACH):
		var roll := g.randf()
		if roll < 0.2:
			_put(b, "drift_log", q[0], q[1], q[2], {3: Color(0.30, 0.25, 0.24)} if dark else {3: Color(0.74, 0.66, 0.56)}, 90.0)
		elif roll < 0.5:
			_put(b, "shells", q[0], q[1], q[2], {14: [Color(0.94, 0.52, 0.30), Color(0.86, 0.36, 0.42), Color(0.62, 0.44, 0.74)][g.randi() % 3]}, 45.0)
		else:
			_put(b, "dune_grass", q[0], q[1], q[2], {13: Color(0.46, 0.30, 0.20)} if dark else {13: Color(0.74, 0.70, 0.40)}, 70.0)


func _home(b: StaticBody3D) -> void:
	_put(b, "well", Vector3(4.6, 1.80, 9.0), 0.5, 1.0)
	_post(b, Vector3(4.6, 1.8, 9.0), 0.85, 1.0)
	_put(b, "veg_patch", Vector3(-3.4, 1.82, 9.0), 0.18, 1.0)
	_put(b, "hives", Vector3(-7.4, 1.80, 7.6), _inward(Vector3(-7.4, 0, 7.6)), 1.0)
	_slab(b, Vector3(-7.4, 1.8, 7.6), Vector3(1.7, 1.0, 0.6), _inward(Vector3(-7.4, 0, 7.6)))
	_put(b, "net_rack", Vector3(13.7, 0.95, 5.2), 1.1, 0.95)
	_fire(b, Vector3(1.4, 1.82, 9.4))


func _breezy(b: StaticBody3D) -> void:
	var i := 0
	for p in [Vector3(9.6, 1.80, 3.4), Vector3(-2.6, 1.80, 9.8), Vector3(7.6, 1.80, -7.0), Vector3(-9.9, 1.80, 1.6), Vector3(1.4, 1.80, -10.0), Vector3(3.6, 3.78, -2.4), Vector3(9.9, 1.80, 1.0)]:
		_pinwheel(b, p, 1.0 + 0.12 * (i % 3), i)
		i += 1


func _pinwheel(b: StaticBody3D, p: Vector3, s: float, i: int) -> void:
	var over: Dictionary = [{7: Color(0.86, 0.28, 0.22), 9: Color(0.95, 0.74, 0.28)}, {7: Color(0.22, 0.52, 0.60), 9: Color(0.90, 0.42, 0.52)}, {7: Color(0.56, 0.36, 0.66), 9: Color(0.40, 0.66, 0.36)}][i % 3]
	var n := Node3D.new()
	n.position = p
	n.scale = Vector3.ONE * s
	b.add_child(n)
	_put(n, "pinwheel", Vector3.ZERO, 0.0, 1.0, over)
	var hub := Node3D.new()
	hub.position = Vector3(0, 2.05, -0.17)
	n.add_child(hub)
	_put(hub, "pin_rotor", Vector3.ZERO, 0.0, 1.25, over)
	_post(b, p, 0.10, 2.0 * s)
	rotors.append([n, hub, 0.8 + 0.13 * i])


func _stone(b: StaticBody3D) -> void:
	for a in [165.0, 238.0, 275.0, 318.0, 352.0, 128.0]:
		var p := Vector3(cos(deg_to_rad(a)) * 8.75, 1.78, sin(deg_to_rad(a)) * 8.75)
		_put(b, "menhir", p, _inward(p), 1.05 + 0.14 * sin(a), {0: Color(0.52, 0.53, 0.56)})
		_post(b, p, 0.42, 2.6)


func _ruin(b: StaticBody3D) -> void:
	_put(b, "fallen_head", Vector3(-6.2, 0.55, -15.0), 0.22, 1.75)
	_post(b, Vector3(-6.2, 0.0, -15.0), 1.75, 4.2)
	_put(b, "statue_hand", Vector3(9.4, 0.55, -13.6), -0.35, 1.75)
	_post(b, Vector3(9.4, 0.0, -13.6), 0.60, 4.0)
	for q in [Vector3(12.0, 1.80, -2.4), Vector3(-11.9, 1.80, 2.8)]:
		_put(b, "menhir", q, _inward(q), 0.9, {5: Color(0.95, 0.80, 0.42, 1.5)})
		_post(b, q, 0.36, 2.2)


func _gull(b: StaticBody3D) -> void:
	var p := Vector3(12.6, 0.55, 9.4)
	var yaw := atan2(p.x, p.z)
	_put(b, "chalk_arch", p, yaw, 2.35, {1: Color(0.48, 0.47, 0.49), 6: Color(0.46, 0.58, 0.32), 15: Color(0.76, 0.74, 0.68)})
	for s in [-1.0, 1.0]:
		_post(b, p + Basis(Vector3.UP, yaw) * Vector3(2.55 * s, 0, 0), 1.0, 3.4)
	for q in [Vector3(-9.8, 1.82, 1.6), Vector3(6.4, 1.82, -8.4), Vector3(-1.6, 1.82, 9.9), Vector3(3.2, 3.80, 2.6), Vector3(9.9, 1.82, 4.0)]:
		_put(b, "gull_nest", q, q.x, 1.25, {}, 70.0)


func _ring(b: StaticBody3D) -> void:
	stands_at = b.position
	var g := RandomNumberGenerator.new()
	g.seed = 11
	for a in [205.0, 246.0, 294.0, 335.0]:
		var d := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
		var p := d * 14.1 + Vector3(0, 1.15, 0)
		var yaw := atan2(-d.x, -d.z)
		_put(b, "bleacher", p, yaw, 1.15)
		_slab(b, p + Vector3(0, -0.2, 0), Vector3(3.6, 1.5, 1.9), yaw)
		for k in 2:
			var row := g.randi() % 3
			var seat := Vector3(-0.75 + 1.5 * k + g.randf_range(-0.3, 0.3), 0.48 + 0.40 * row, 0.45 - 0.50 * row) * 1.15
			var look := Fighter.raider(g.randi())
			look[2] = [Color(0.30, 0.46, 0.50), Color(0.62, 0.42, 0.24), Color(0.44, 0.32, 0.50), Color(0.50, 0.56, 0.32)][g.randi() % 4]
			look[12] = [Color(0.92, 0.74, 0.32), Color(0.30, 0.50, 0.62), Color(0.72, 0.30, 0.28)][g.randi() % 3]
			look[13] = Color(0, 0, 0, 0)
			var f = Fighter.crew(b, "ollie" if g.randf() < 0.5 else "redsail", "sit", p + Basis(Vector3.UP, yaw) * seat, yaw + PI, 0.95, look)
			f.set_process(false)
			crowd.append(f)
	for q in [Vector3(-2.4, 1.72, 11.4), Vector3(2.4, 1.72, 11.4)]:
		_put(b, "totem", q, PI, 1.25)
		_post(b, q, 0.5, 2.6)


func _windspire(b: StaticBody3D) -> void:
	var i := 0
	for a in [1.25, 2.75, 4.35, 5.85]:
		_pinwheel(b, Vector3(cos(a) * 6.2, 1.80, sin(a) * 6.2), 1.15, i)
		i += 1
	# A gate of two stone wings, from when people walked up to the Sky Temple's wind on purpose.
	var shrine := {0: Color(0.80, 0.77, 0.70), 1: Color(0.50, 0.49, 0.50), 2: Color(0.48, 0.42, 0.60), 8: Color(0.86, 0.62, 0.30), 9: Color(0.18, 0.42, 0.52)}
	for q in [["wing_pylon", Vector3(7.0, 1.72, -0.2)], ["wing_broken", Vector3(-7.0, 1.72, 0.2)]]:
		_put(b, q[0], q[1], _inward(q[1]), 1.55, shrine)
		_post(b, q[1], 0.75, 3.6)
	# What the wind has done to the trees, and what has come down from above.
	var turf := {6: Color(0.47, 0.37, 0.60)}
	for q in [[Vector3(0.4, 1.72, -7.3), 1.5], [Vector3(-5.0, 1.72, 5.4), 1.15], [Vector3(4.4, 1.72, -6.0), 1.05]]:
		_put(b, "wind_pine", q[0], 0.6 + q[0].x * 0.05, q[1], turf)
		_post(b, q[0], 0.22, 1.8)
	for q in [[Vector3(-3.6, 1.45, 8.9), 1.7, 3.6], [Vector3(8.6, 1.45, -4.4), 1.6, 2.2]]:
		_put(b, "sky_rock", q[0], q[2], q[1], shrine.merged(turf)).rotation.x = 1.15
		_post(b, q[0] - Vector3(0, 0.9, 0), 0.45 * q[1], 1.3)


func _fort(b: StaticBody3D) -> void:
	var h := Vector3(-b.position.x, 0, -b.position.z).normalized()
	var s := Vector3(h.z, 0, -h.x)
	_fire(b, h * 1.6 - s * 1.0 + s * 4.2 + Vector3(0, 1.82, 0))
	for q in [h * 5.6 - s * 5.0, -h * 7.4 - s * 3.4, h * 7.0 + s * 4.2]:
		var p: Vector3 = q + Vector3(0, 1.82, 0)
		_put(b, "shot_stack", p, _inward(p) + 0.4, 1.05)
		_slab(b, p, Vector3(1.7, 0.8, 1.2), _inward(p) + 0.4)


func _fire(b: StaticBody3D, p: Vector3, yours := Callable()) -> void:
	_put(b, "cook_pot", p, p.x, 1.1)
	main.galley.pot(b.to_global(p), yours)
	_post(b, p, 0.45, 1.0)
	var f := CPUParticles3D.new()
	f.amount = 14
	f.lifetime = 0.5
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.16
	f.direction = Vector3.UP
	f.spread = 12.0
	f.gravity = Vector3(0, 1.4, 0)
	f.initial_velocity_min = 0.3
	f.initial_velocity_max = 0.8
	var q := QuadMesh.new()
	q.size = Vector2(0.30, 0.30)
	q.material = Toon.soft(Color(1.0, 0.60, 0.20, 0.6))
	f.mesh = q
	var c := Curve.new()
	c.add_point(Vector2(0, 0.7))
	c.add_point(Vector2(0.3, 1.0))
	c.add_point(Vector2(1, 0))
	f.scale_amount_curve = c
	f.position = p + Vector3(0, 0.15, 0)
	b.add_child(f)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.68, 0.34)
	l.omni_range = 6.0
	l.light_energy = 0.9
	l.position = p + Vector3(0, 0.7, 0)
	b.add_child(l)


func _hook(b: StaticBody3D) -> void:
	_fire(b, Vector3(-1.2, 1.82, -5.2))
	var p := Vector3(7.6, 1.80, 4.2)
	_put(b, "net_rack", p, _inward(p), 1.05)
	_slab(b, p, Vector3(2.7, 1.6, 0.4), _inward(p))
	# The rigger's practice mast: a crow's nest, stays pegged out all round, and his colours.
	var foot := Vector3(7.4, 1.80, -0.8)
	var wood := Color(0.46, 0.31, 0.19)
	Toon.add(b, Toon.cyl(0.10, 0.17, 6.8, 10), wood, foot + Vector3(0, 3.4, 0))
	Toon.add(b, Toon.cyl(0.06, 0.06, 3.0, 8), wood, foot + Vector3(0, 4.3, 0), Vector3(0, 0, 90))
	Toon.add(b, Toon.model("crows_nest"), Color(0.58, 0.41, 0.27), foot + Vector3(0, 5.0, 0), Vector3.ZERO, Vector3.ONE * 1.35)
	Toon.flag(b, Vector2(1.5, 0.6), Color(0.20, 0.46, 0.52), foot + Vector3(0, 6.45, 0), -50.0, Color(0, 0, 0, 0), -1)
	_post(b, foot, 0.2, 4.0)
	for a in [0.5, 1.9, 3.3, 5.0]:
		var peg := foot + Vector3(cos(a) * 2.3, 0.05, sin(a) * 2.3)
		_line(b, foot + Vector3(0, 4.9, 0), peg)
		Toon.add(b, Toon.cyl(0.03, 0.05, 0.4, 6), wood, peg)
	for q in [[Vector3(5.6, 1.82, -7.6), 1.3], [Vector3(3.2, 1.82, -7.9), 1.0], [Vector3(8.6, 1.82, 1.0), 0.9]]:
		_put(b, "rope_coil", q[0], q[0].x, q[1])
	for q in [Vector3(-7.6, 1.80, -5.6), Vector3(-6.6, 1.80, -6.4)]:
		Toon.add(b, Toon.model("barrel_body"), Color(0.58, 0.40, 0.24), q + Vector3(0, 0.52, 0), Vector3(0, q.x * 40.0, 0), Vector3(0.9, 1.05, 0.9))
		Toon.add(b, Toon.model("barrel_hoops"), Color(0.30, 0.28, 0.30), q + Vector3(0, 0.52, 0), Vector3(0, q.x * 40.0, 0), Vector3(0.9, 1.05, 0.9))
		_post(b, q, 0.45, 1.0)
	Toon.add(b, Toon.model("anchor_iron"), Color(0.24, 0.24, 0.28), Vector3(-7.3, 2.42, 4.25), Vector3(-14, 6, 0), Vector3.ONE * 1.15)


func _line(b: StaticBody3D, from: Vector3, to: Vector3) -> void:
	var mi := Toon.add(b, Toon.cyl(0.018, 0.018, from.distance_to(to), 5), Color(0.62, 0.52, 0.36), (from + to) * 0.5)
	mi.basis = Basis(Quaternion(Vector3.UP, (from - to).normalized()))


func _reach(b: StaticBody3D) -> void:
	_fire(b, Vector3(-4.2, 1.82, 5.0))
	for p in [Vector3(9.4, 1.80, 2.4), Vector3(-9.6, 1.80, -4.8)]:
		_put(b, "net_rack", p, _inward(p), 1.05)
		_slab(b, p, Vector3(2.7, 1.6, 0.4), _inward(p))


func _ember(b: StaticBody3D) -> void:
	for q in [[Vector3(11.4, 1.75, 5.2), 1.15], [Vector3(-11.6, 1.75, 5.4), 1.3], [Vector3(1.2, 1.75, -12.2), 1.2], [Vector3(7.8, 1.75, 9.2), 1.0], [Vector3(-7.4, 1.75, 9.6), 0.95]]:
		_put(b, "char_tree", q[0], q[0].x * 2.0, q[1], {5: Color(1.0, 0.42, 0.12, 2.2)})
		_post(b, q[0], 0.25, 2.4)
	var i := 0
	for a in [25.0, 68.0, 112.0, 150.0, 192.0, 236.0, 288.0, 330.0]:
		var d := Vector3(cos(deg_to_rad(a)), 0, sin(deg_to_rad(a)))
		var s: float = [1.7, 1.2, 1.4, 2.0, 1.5, 2.1, 1.6, 1.3][i]
		_put(b, "basalt_columns", d * 15.6 + Vector3(0, 0.55, 0), a, s)
		_post(b, d * 15.6 + Vector3(0, 0.4, 0), 0.85 * s, 1.3 * s)
		i += 1
	for q in [Vector3(13.4, 1.0, -2.6), Vector3(-13.2, 1.0, -2.0), Vector3(-4.6, 1.75, -11.4), Vector3(5.6, 1.75, -12.0), Vector3(3.4, 0.9, 14.0)]:
		_put(b, "obsidian", q, q.z, 1.15)
		_post(b, q, 0.35, 1.0)
	# Seams of lava showing through the black sand.
	for q in [Vector3(9.6, 0.72, 11.4), Vector3(-14.4, 0.72, 3.2), Vector3(-8.2, 0.72, -12.6)]:
		var rim := Toon.add(b, Toon.cyl(1.25, 1.45, 0.16, 14), Color(0.20, 0.17, 0.18), q, Vector3.ZERO, Vector3(1.25, 1, 0.85))
		rim.material_override = Toon.mat_surface(Color(0.22, 0.19, 0.20), 3)
		var pool := Toon.add(b, Toon.cyl(1.05, 1.05, 0.05, 14), Color(1.0, 0.45, 0.1), q + Vector3(0, 0.09, 0), Vector3.ZERO, Vector3(1.25, 1, 0.85))
		pool.material_override = Toon.unshaded(Color(1.0, 0.46, 0.12))
		var heart := Toon.add(b, Toon.cyl(0.62, 0.62, 0.05, 12), Color(1.0, 0.8, 0.3), q + Vector3(0.1, 0.105, 0), Vector3.ZERO, Vector3(1.25, 1, 0.8))
		heart.material_override = Toon.unshaded(Color(1.0, 0.80, 0.34))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.46, 0.16)
		l.omni_range = 5.5
		l.light_energy = 1.5
		l.position = q + Vector3(0, 0.8, 0)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 70.0
		b.add_child(l)


func _process(delta: float) -> void:
	if main.cam_rig == null:
		return
	var at: Vector3 = main.cam_rig.global_position
	var w: Vector3 = main.wind_dir
	var yaw := atan2(w.x, w.z)
	for r in rotors:
		var n: Node3D = r[0]
		if n.global_position.distance_squared_to(at) > 8100.0:
			continue
		n.rotation.y = lerp_angle(n.rotation.y, yaw + 0.12 * sin(main.time * 1.3 + r[2] * 9.0), clampf(delta * 1.5, 0.0, 1.0))
		r[1].rotation.z += delta * (4.5 + 3.0 * sin(main.time * 0.6 + r[2] * 5.0)) * main.wind_strength
	tick -= delta
	if tick <= 0.0:
		tick = 0.5
		var near := at.distance_to(stands_at) < 45.0
		var rowdy: bool = main.arena != null and main.arena.active
		for i in crowd.size():
			crowd[i].set_process(near)
			crowd[i].act = "wave" if rowdy and randf() < 0.3 else "sit"
