extends Node3D
## Driftmarket: a town with no land under it. Old hulls lashed round a planked
## square, with stalls, a tavern, a carver of figureheads and a firework maker.

const Toon = preload("res://scripts/toon.gd")
const Join = preload("res://scripts/join.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Fighter = preload("res://scripts/fighter.gd")
const Fireworks = preload("res://scripts/fireworks.gd")
const DiceScript = preload("res://scripts/dice.gd")
const BigGame = preload("res://scripts/biggame.gd")
const FolkScript = preload("res://scripts/folk.gd")

const POS := Vector3(-226, 0, 158)
const DECK := 1.35
const HARPOON_PRICE := 120
const LANCE_PRICE := 220
const STARBURST_PRICE := 240
const STARS_EACH := 3
const CARVE_PRICE := 40
const FIGURES := {
	"Seabird": {"model": "", "perk": "the one she was launched with"},
	"Narwhal": {"model": "fig_narwhal", "perk": "sails closer to the wind"},
	"Dragon": {"model": "fig_dragon", "perk": "the cannon reloads faster"},
	"Turtle": {"model": "fig_turtle", "perk": "a third of all hits just bounce off"},
	"Stag": {"model": "fig_stag", "perk": "turns quicker, and more stars fall"},
}

var main: Node
var base: StaticBody3D
var near := 0.0
var crowd: Array = []
var bulbs: StandardMaterial3D
var lamps: Array = []
var show_left := 0
var show_t := 0.0
var greeted := false
var dice: Node3D
var hung: Node3D
var bobbers: Array = []
var bulb_spots: Array = []


func build() -> void:
	main.islands.append({"pos": POS, "r": 17.0, "name": "Driftmarket"})
	base = StaticBody3D.new()
	base.position = POS
	base.collision_layer = 1
	base.collision_mask = 0
	main.add_child(base)
	bulbs = Toon.unshaded(Color(1.0, 0.82, 0.48)).duplicate()
	_thin_near(bulbs)
	_square()
	_hull(Vector3(-2.0, 0, -13.2), 90.0, 6.6, 20.0, Color(0.42, 0.28, 0.19), Color(0.16, 0.40, 0.44))
	_hull(Vector3(16.6, 0, -1.6), 0.0, 6.4, 18.0, Color(0.36, 0.25, 0.20), Color(0.62, 0.22, 0.18))
	_hull(Vector3(-16.6, 0, -0.6), 180.0, 6.4, 18.0, Color(0.44, 0.32, 0.22), Color(0.80, 0.56, 0.20))
	_bridge(Vector3(3.6, DECK, -9.95), 0.0)
	_bridge(Vector3(13.45, DECK, 2.4), PI * 0.5)
	_bridge(Vector3(-13.45, DECK, -5.9), PI * 0.5)
	for q in [[Vector3(-11.4, 0, -9.95), Vector3(2.7, 0, -9.95)], [Vector3(4.5, 0, -9.95), Vector3(7.4, 0, -9.95)], [Vector3(13.45, 0, -10.0), Vector3(13.45, 0, 1.5)], [Vector3(13.45, 0, 3.3), Vector3(13.45, 0, 7.2)], [Vector3(-13.45, 0, -9.4), Vector3(-13.45, 0, -6.8)], [Vector3(-13.45, 0, -5.0), Vector3(-13.45, 0, 7.0)]]:
		_rail(q[0], q[1])
	# The hulls' own outer rails.
	for q in [[Vector3(-10.4, 0, -16.35), Vector3(5.6, 0, -16.35)], [Vector3(7.5, 0, -10.0), Vector3(7.5, 0, -16.2)], [Vector3(-11.8, 0, -10.6), Vector3(-10.6, 0, -16.2)],
			[Vector3(19.7, 0, -9.0), Vector3(19.7, 0, 1.5)], [Vector3(19.7, 0, 3.3), Vector3(19.7, 0, 5.6)], [Vector3(13.6, 0, 7.0), Vector3(19.4, 0, 7.0)], [Vector3(14.6, 0, -9.6), Vector3(18.8, 0, -9.6)],
			[Vector3(-19.7, 0, -7.8), Vector3(-19.7, 0, 0.6)], [Vector3(-19.7, 0, 2.4), Vector3(-19.7, 0, 6.6)], [Vector3(-19.4, 0, -9.0), Vector3(-13.6, 0, -9.0)], [Vector3(-18.8, 0, 7.6), Vector3(-14.6, 0, 7.6)]]:
		_rail(q[0], q[1])
	_house(Vector3(-4.0, DECK, -13.5), PI, 2.15, {})
	_house(Vector3(16.8, DECK, -3.6), PI * 0.5, 1.7, {9: Color(0.60, 0.22, 0.18)})
	_house(Vector3(-16.8, DECK, -2.4), -PI * 0.5, 1.7, {9: Color(0.38, 0.26, 0.48)})
	Beasts.drift(base, "tavern_sign", Vector3(0.4, DECK + 2.7, -11.2), PI, 1.5)
	Toon.add(base, Toon.cyl(0.05, 0.05, 2.2, 6), Color(0.30, 0.20, 0.14), Vector3(0.2, DECK + 3.5, -11.2), Vector3(0, 0, 90))
	# Stalls down both sides of the square.
	for q in [["stall_fish", Vector3(-2.6, DECK, 3.0), PI, {2: Color(0.93, 0.62, 0.20)}], ["stall_goods", Vector3(4.6, DECK, -6.4), PI, {2: Color(0.62, 0.30, 0.46)}], ["stall_fish", Vector3(8.6, DECK, 5.6), PI * 0.5, {}], ["stall_goods", Vector3(8.8, DECK, 1.6), PI * 0.5, {2: Color(0.20, 0.48, 0.60)}], ["stall_goods", Vector3(-8.8, DECK, 4.8), -PI * 0.5, {2: Color(0.36, 0.56, 0.30)}]]:
		Beasts.drift(base, q[0], q[1], q[2], 1.12, q[3])
		_solid(q[1] + Vector3(0, 0.6, 0), Vector3(1.1, 1.2, 2.6), q[2] - PI * 0.5)
	var crane := Vector3(5.2, DECK, 8.0)
	Beasts.drift(base, "scale_crane", crane, -PI * 0.5, 1.25)
	_solid(crane + Vector3(0, 1.2, -0.2), Vector3(1.2, 2.4, 0.8))
	hung = Node3D.new()
	hung.position = crane + Vector3(0, 1.75, 1.31)
	base.add_child(hung)
	main.theatre.build()
	main.add_child(main.balloon)
	main.balloon.build(self)
	_rigging()
	_clutter()
	_people()
	_passers_by()
	_edges()
	dice = DiceScript.new()
	dice.main = main
	dice.position = POS + Vector3(-5.2, DECK, -5.6)
	main.add_child(dice)
	_block(Vector3(-5.2, DECK + 0.45, -5.6), main._cyl_shape(0.62, 0.9))
	main._npc("weigher", POS + Vector3(3.0, DECK, 6.8), "Grett the Weighmaster", talk_grett)
	main._npc("carver", POS + Vector3(12.3, DECK, -1.4), "Fitch the Carver", talk_fitch)
	main._npc("spark", POS + Vector3(-12.3, DECK, -0.2), "Zuzu Sparks", talk_zuzu)
	main._sign(base, Vector3(1.2, DECK, 8.2), "\"DRIFTMARKET. No land, no landlords.\"\nFish weighed: Grett. Figureheads: Fitch. Loud things: Zuzu.\nThe otter is NOT to be lent money.")
	main._trade_board(base, Vector3(-3.4, DECK, 7.6), "Driftmarket")
	main._chest(POS + Vector3(6.0, DECK + 0.02, -13.8), "drift_deck", "glass", 110)
	main._chest(POS + Vector3(-16.6, DECK + 0.02, 6.4), "drift_stern", "glass", 70)
	show_catch()
	Join.run(base)
	Join.forget()


# ------------------------------------------------------------------ building

func _solid(pos: Vector3, size: Vector3, yaw := 0.0) -> void:
	main._collider(base, pos, main._box_shape(size), Vector3(0, rad_to_deg(yaw), 0))


func _block(pos: Vector3, shape: Shape3D) -> void:
	main._collider(base, pos, shape)


func _square() -> void:
	## Rafts of planking at slightly different angles, on barrels.
	_solid(Vector3(0, DECK - 0.3, -0.5), Vector3(26.6, 0.6, 18.6))
	var r := RandomNumberGenerator.new()
	r.seed = 5150
	for ix in 4:
		for iz in 3:
			var c := Vector3(-9.9 + ix * 6.6, DECK - 0.13 + r.randf_range(-0.012, 0.012), -6.6 + iz * 6.1)
			var wood := Color(0.56, 0.42, 0.29).darkened(r.randf_range(0.0, 0.16))
			var m := Toon.add(base, Toon.box(Vector3(6.56, 0.26, 6.06)), wood, c, Vector3(0, r.randf_range(-0.6, 0.6), 0))
			m.material_override = Toon.mat_surface(wood, 4)
			for k in 2:
				Toon.add(base, Toon.box(Vector3(6.4, 0.05, 0.16)), wood.darkened(0.35), c + Vector3(0, 0.135, -2.0 + k * 4.0))
	for ix in 7:
		for z in [-9.4, 8.6]:
			Toon.add(base, Toon.model("barrel_body"), Color(0.44, 0.31, 0.21), Vector3(-11.4 + ix * 3.8, 0.35, z), Vector3(90, 0, 90), Vector3(1.0, 1.6, 1.0))
			Toon.add(base, Toon.model("barrel_hoops"), Color(0.27, 0.26, 0.27), Vector3(-11.4 + ix * 3.8, 0.35, z), Vector3(90, 0, 90), Vector3(1.0, 1.6, 1.0))
	# Boats stop at the edge.
	var wall := StaticBody3D.new()
	wall.collision_layer = 2
	wall.collision_mask = 0
	base.add_child(wall)
	for q in [[Vector3(0, 0, -0.4), Vector3(28.0, 6, 19.6)], [Vector3(-2.0, 0, -13.2), Vector3(20.6, 6, 7.4)], [Vector3(16.6, 0, -1.6), Vector3(7.2, 6, 18.6)], [Vector3(-16.6, 0, -0.6), Vector3(7.2, 6, 18.6)]]:
		main._collider(wall, q[0], main._box_shape(q[1]))


func _hull(pos: Vector3, yaw: float, beam: float, length: float, wood: Color, paint: Color) -> void:
	## An old ship with her deck level with the square.
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = yaw
	base.add_child(n)
	n.set_meta("fixed", true)
	Toon.ship_parts(n, beam, 3.4, length, Vector3(0, DECK - 1.62, 0), wood, paint, Color(0.60, 0.46, 0.32))
	Toon.add(n, Toon.cyl(0.16, 0.24, 9.0, 10), wood.darkened(0.25), Vector3(0, DECK + 4.4, -length * 0.30), Vector3.ZERO)
	Toon.add(n, Toon.cyl(0.09, 0.09, 5.0, 8), wood.darkened(0.25), Vector3(0, DECK + 7.2, -length * 0.30), Vector3(0, 0, 90))
	Toon.add(n, Toon.sphere(0.2, 10, 5), Color(0.95, 0.74, 0.34), Vector3(0, DECK + 9.0, -length * 0.30))
	Toon.flag(n, Vector2(2.2, 0.8), paint, Vector3(0, DECK + 8.5, -length * 0.30), -60.0, Color(0, 0, 0, 0), -1, Color(0, 0, 0), 0.5, 0.25)
	main._collider(base, pos + Vector3(0, DECK - 0.5, 0), main._box_shape(Vector3(beam * 0.92, 1.0, length * 0.86)), Vector3(0, yaw, 0))
	var foot := pos + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -length * 0.30)
	_block(foot + Vector3(0, DECK + 2.0, 0), main._cyl_shape(0.25, 4.0))


func _bridge(at: Vector3, yaw: float) -> void:
	## Steps up and over a ship's rail. at is on the rail; yaw 0 crosses along z.
	var turn := Basis(Vector3.UP, yaw)
	var wood := Color(0.66, 0.51, 0.35)
	for q in [[Vector3(0, 0.48, 1.22), Vector3(1.8, 0.12, 1.86), 34.0], [Vector3(0, 0.98, 0), Vector3(1.8, 0.12, 1.0), 0.0], [Vector3(0, 0.48, -1.22), Vector3(1.8, 0.12, 1.86), -34.0]]:
		var tilt := turn * Basis(Vector3.RIGHT, deg_to_rad(q[2]))
		var m := Toon.add(base, Toon.box(q[1]), wood, at)
		m.material_override = Toon.mat_surface(wood, 4)
		m.transform = Transform3D(tilt, at + turn * q[0])
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = q[1]
		cs.shape = bs
		cs.transform = m.transform
		base.add_child(cs)
	for sx in [-0.92, 0.92]:
		Toon.add(base, Toon.box(Vector3(0.1, 1.0, 0.1)), wood.darkened(0.4), at + turn * Vector3(sx, 1.4, 0))


func _rail(a: Vector3, b: Vector3) -> void:
	var mid := (a + b) * 0.5
	var d := b - a
	_solid(mid + Vector3(0, DECK + 0.5, 0), Vector3(maxf(absf(d.x), 0.3), 1.0, maxf(absf(d.z), 0.3)))


func _house(pos: Vector3, yaw: float, s: float, over: Dictionary) -> void:
	Beasts.drift(base, "hull_house", pos, yaw, s, over)
	_solid(pos + Vector3(0, 1.1 * s, 0), Vector3(2.4, 2.2, 1.95) * s, yaw)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.74, 0.40)
	glow.omni_range = 7.0
	glow.light_energy = 0.8
	glow.position = pos + Basis(Vector3.UP, yaw) * Vector3(0.2, 1.2 * s, -1.6 * s)
	base.add_child(glow)
	lamps.append(glow)
	var smoke := CPUParticles3D.new()
	smoke.amount = 10
	smoke.lifetime = 3.6
	smoke.preprocess = 3.6
	smoke.direction = Vector3.UP
	smoke.spread = 8.0
	smoke.gravity = Vector3(0.3, 0.25, -0.1)
	smoke.initial_velocity_min = 0.6
	smoke.initial_velocity_max = 1.0
	smoke.scale_amount_min = 0.5
	smoke.scale_amount_max = 1.3
	var sq := QuadMesh.new()
	sq.size = Vector2(0.8, 0.8)
	sq.material = Toon.soft(Color(0.82, 0.82, 0.84, 0.32))
	smoke.mesh = sq
	smoke.position = pos + Basis(Vector3.UP, yaw) * Vector3(0.62, 2.5, 0.2) * s
	base.add_child(smoke)


func _string(a: Vector3, b: Vector3, lit: bool, sag := 1.1) -> void:
	## A rope of bunting or lamps between two points.
	var span := a.distance_to(b)
	var n := int(span / 0.62)
	var along := (b - a).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hues := [Color(0.86, 0.26, 0.22), Color(0.96, 0.78, 0.30), Color(0.20, 0.52, 0.60), Color(0.95, 0.92, 0.82), Color(0.42, 0.60, 0.30)]
	var at := func(k: float) -> Vector3: return a.lerp(b, k) - Vector3.UP * sin(k * PI) * sag
	for i in n:
		var p0: Vector3 = at.call(float(i) / n)
		var p1: Vector3 = at.call(float(i + 1) / n)
		st.set_color(Color(0.40, 0.31, 0.22))
		for q in [[p0, p1, p1 + Vector3.UP * 0.03], [p0, p1 + Vector3.UP * 0.03, p0 + Vector3.UP * 0.03]]:
			for v in q:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
		if lit:
			if i % 3 == 1:
				bulb_spots.append(p0 - Vector3.UP * 0.18)
		else:
			st.set_color(hues[i % hues.size()])
			var mid := (p0 + p1) * 0.5
			for v in [p0 + along * 0.06, p1 - along * 0.06, mid - Vector3.UP * 0.46]:
				st.set_normal(along.cross(Vector3.UP).normalized())
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _bunting()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(mi)


var _cloth: StandardMaterial3D


static func _thin_near(m: StandardMaterial3D) -> void:
	## Strings and lamps melt away when the camera brushes past them.
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	m.distance_fade_min_distance = 1.2
	m.distance_fade_max_distance = 4.5


func _bunting() -> StandardMaterial3D:
	if _cloth == null:
		_cloth = StandardMaterial3D.new()
		_cloth.vertex_color_use_as_albedo = true
		_cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cloth.roughness = 1.0
		_cloth.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_thin_near(_cloth)
	return _cloth


func _rigging() -> void:
	var mast_n := Vector3(-8.0, DECK + 6.6, -13.2)
	var mast_e := Vector3(16.6, DECK + 6.6, -7.0)
	var mast_w := Vector3(-16.6, DECK + 6.6, 4.8)
	var posts := [Vector3(12.2, DECK, 8.2), Vector3(-12.2, DECK, 8.2), Vector3(10.6, DECK, -8.8)]
	for p in posts:
		Toon.add(base, Toon.cyl(0.08, 0.12, 5.4, 8), Color(0.36, 0.25, 0.17), p + Vector3(0, 2.7, 0))
		Toon.add(base, Toon.sphere(0.14, 8, 5), Color(0.95, 0.74, 0.34), p + Vector3(0, 5.45, 0))
		_block(p + Vector3(0, 1.5, 0), main._cyl_shape(0.15, 3.0))
	for p in [Vector3(-11.4, DECK, -10.2), Vector3(13.4, DECK, 1.0)]:
		Toon.add(base, Toon.cyl(0.07, 0.10, 5.6, 8), Color(0.36, 0.25, 0.17), p + Vector3(0, 2.8, 0))
	var tops: Array = posts.map(func(p): return p + Vector3(0, 5.2, 0))
	# The market pole, with a bench round its foot and lamps to every corner.
	var pole := Vector3(0.6, DECK, -1.6)
	Toon.add(base, Toon.cyl(0.13, 0.24, 8.6, 12), Color(0.40, 0.28, 0.19), pole + Vector3(0, 4.3, 0))
	for k in 5:
		Toon.add(base, Toon.torus(0.15, 0.24, 14, 5), [Color(0.80, 0.24, 0.20), Color(0.95, 0.90, 0.78)][k % 2], pole + Vector3(0, 1.4 + k * 0.5, 0), Vector3.ZERO, Vector3(1, 1.6, 1))
	Toon.add(base, Toon.model("crows_nest"), Color(0.58, 0.41, 0.27), pole + Vector3(0, 7.2, 0), Vector3.ZERO, Vector3.ONE * 1.3)
	Toon.flag(base, Vector2(2.6, 1.0), Color(0.93, 0.62, 0.20), pole + Vector3(0, 8.4, 0), -60.0, Color(0, 0, 0, 0), -1, Color(0, 0, 0), 0.5, 0.25)
	Toon.add(base, Toon.cyl(1.25, 1.25, 0.10, 8), Color(0.64, 0.48, 0.32), pole + Vector3(0, 0.50, 0))
	Toon.add(base, Toon.cyl(0.85, 0.95, 0.46, 8), Color(0.42, 0.30, 0.20), pole + Vector3(0, 0.23, 0))
	_block(pole + Vector3(0, 0.27, 0), main._cyl_shape(1.2, 0.55))
	_block(pole + Vector3(0, 2.5, 0), main._cyl_shape(0.25, 5.0))
	var hub := pole + Vector3(0, 6.6, 0)
	for q in [tops[0], tops[1], tops[2], mast_w, Vector3(-11.4, DECK + 5.6, -10.2), Vector3(13.4, DECK + 5.4, 1.0)]:
		_string(hub, q, true, 1.5)
	_string(mast_n, mast_e, true, 2.4)
	_string(mast_w, mast_n, false, 1.4)
	_string(mast_w, tops[0], true, 2.6)
	_string(mast_e, tops[0], false, 1.0)
	_string(tops[1], tops[0], false, 1.7)
	_string(mast_n, tops[0], false, 2.6)
	_string(tops[1], mast_n, true, 2.0)
	# Every lamp on every string in one go.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Toon.sphere(0.13, 10, 6)
	mm.instance_count = bulb_spots.size()
	for i in bulb_spots.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, bulb_spots[i]))
	var lit := MultiMeshInstance3D.new()
	lit.multimesh = mm
	lit.material_override = bulbs
	lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.add_child(lit)
	for q in [Vector3(1.8, DECK + 4.2, 1.2), Vector3(-8, DECK + 3.8, 2), Vector3(9.0, DECK + 3.8, 3.5), Vector3(-3.0, DECK + 3.8, -7.0)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.78, 0.44)
		l.omni_range = 17.0
		l.light_energy = 0.0
		l.position = q
		base.add_child(l)
		lamps.append(l)


func _clutter() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 88
	for q in [Vector3(10.8, DECK, -7.6), Vector3(11.6, DECK, -6.8), Vector3(-11.0, DECK, -7.8), Vector3(-11.4, DECK, 7.0), Vector3(8.4, DECK, -8.8), Vector3(-10.4, DECK, 7.4)]:
		main._barrels(base, [q])
	for q in [[Vector3(11.0, 0.55, 3.8), 1.0], [Vector3(11.4, 1.58, 3.7), 0.8], [Vector3(10.6, 0.5, 4.9), 0.9], [Vector3(-11.6, 0.55, 2.8), 1.0], [Vector3(-11.2, 0.45, 3.8), 0.8], [Vector3(-7.0, 0.5, -9.0), 0.9], [Vector3(16.0, 0.55, 5.0), 1.0], [Vector3(17.6, 0.5, 4.2), 0.9]]:
		var s: float = q[1]
		Toon.add(base, Toon.model("crate_frame"), Color(0.60, 0.45, 0.30).darkened(r.randf() * 0.2), q[0] + Vector3(0, DECK, 0), Vector3(0, r.randf() * 90.0, 0), Vector3.ONE * 0.98 * s)
		_solid(q[0] + Vector3(0, DECK, 0), Vector3.ONE * 1.05 * s)
	for q in [Vector3(0.6, DECK + 0.05, 4.4), Vector3(9.4, DECK + 0.05, -3.4), Vector3(-9.8, DECK + 0.05, -4.6)]:
		for k in 3:
			Toon.add(base, Toon.torus(0.20, 0.42 - k * 0.05, 16, 6), Color(0.76, 0.64, 0.44), q + Vector3(0, k * 0.08, 0), Vector3.ZERO, Vector3(1, 0.7, 1))
	# Dinghies tied up alongside.
	for q in [[Vector3(15.0, 0, 10.8), 0.5, Color(0.80, 0.52, 0.20)], [Vector3(-14.6, 0, 11.0), -0.4, Color(0.22, 0.46, 0.50)], [Vector3(13.0, 0, -13.8), 1.2, Color(0.60, 0.24, 0.20)]]:
		var b := Node3D.new()
		b.position = POS + q[0]
		b.rotation.y = q[1]
		main.add_child(b)
		Toon.ship_parts(b, 1.5, 0.9, 3.6, Vector3(0, 0.15, 0), Color(0.52, 0.37, 0.25), q[2], Color(0.62, 0.48, 0.33))
		Toon.add(b, Toon.box(Vector3(1.2, 0.07, 0.34)), Color(0.62, 0.48, 0.33), Vector3(0, 0.62, 0.3))
		bobbers.append(b)


func _people() -> void:
	var looks := [
		["ollie", "sit", Vector3(1.45, DECK + 0.50, -2.1), -2.0, {1: Color(0.55, 0.28, 0.12), 2: Color(0.30, 0.44, 0.34), 0: Color(0.60, 0.41, 0.29)}],
		["ollie", "lookout", Vector3(6.9, DECK, 3.4), -1.3, {1: Color(0.14, 0.11, 0.11), 2: Color(0.62, 0.40, 0.22), 0: Color(0.48, 0.31, 0.22)}],
		["tess", "idle", Vector3(-7.0, DECK, 3.0), 1.3, {1: Color(0.86, 0.72, 0.42), 12: Color(0.86, 0.72, 0.42), 2: Color(0.30, 0.52, 0.56), 9: Color(0.72, 0.26, 0.24)}],
		["pell", "wave", Vector3(-1.6, DECK, -8.6), 2.8, {1: Color(0.16, 0.12, 0.12), 12: Color(0.16, 0.12, 0.12), 0: Color(0.56, 0.37, 0.26), 2: Color(0.62, 0.30, 0.44), 9: Color(0.92, 0.74, 0.34)}],
		["ollie", "hammer", Vector3(15.3, DECK, 0.3), -0.6, {1: Color(0.72, 0.70, 0.68), 2: Color(0.44, 0.34, 0.50), 0: Color(0.92, 0.70, 0.56)}],
		["redsail", "idle", Vector3(-2.8, DECK, 5.2), 0.2, {0: Color(0.86, 0.62, 0.48), 1: Color(0.66, 0.42, 0.18), 2: Color(0.24, 0.40, 0.44), 5: Color(0.40, 0.34, 0.28), 12: Color(0.88, 0.70, 0.28), 13: Color(0, 0, 0, 0), 14: Color(0.66, 0.42, 0.18, 1.0)}],
		["wren", "sit", Vector3(-0.15, DECK + 0.38, -0.7), 2.6, {1: Color(0.40, 0.24, 0.14), 2: Color(0.60, 0.30, 0.26), 12: Color(0.26, 0.42, 0.50)}],
		["tamsin", "idle", Vector3(6.8, DECK, 0.4), -1.4, {1: Color(0.42, 0.18, 0.10), 0: Color(0.93, 0.72, 0.58), 2: Color(0.70, 0.46, 0.22)}],
	]
	for l in looks:
		var f = Fighter.crew(base, l[0], l[1], l[2], l[3], 0.96, l[4])
		crowd.append(f)
		if l[1] != "sit":
			_block(l[2] + Vector3(0, 0.9, 0), main._cyl_shape(0.38, 1.8))


func _passers_by() -> void:
	## The rest of the town, going about its business. None of it's your business.
	var folk := FolkScript.new()
	folk.main = main
	folk.position = POS
	main.add_child(folk)
	folk.add({"person": "tamsin", "name": "A woman with a list", "look": {0: Color(0.62, 0.42, 0.30), 1: Color(0.20, 0.13, 0.11), 2: Color(0.30, 0.42, 0.56)}, "path": [Vector3(2.8, DECK, 1.4), Vector3(5.2, DECK, -2.4), Vector3(9.4, DECK, -4.4), Vector3(10.4, DECK, -1.0), Vector3(5.8, DECK, -1.0)],
		"says": ["Eggs. Rope. A new Gerald. That's the list.", "I came for one onion. That was in March.", "Don't buy the pies from the one on the left. Don't tell him I said."]})
	folk.add({"person": "ollie", "name": "An old sailor", "look": {0: Color(0.86, 0.62, 0.50), 1: Color(0.88, 0.87, 0.85), 2: Color(0.20, 0.26, 0.38)}, "pace": 0.85, "path": [Vector3(-8.0, DECK, -3.0), Vector3(-8.8, DECK, 1.0), Vector3(-4.6, DECK, 0.9), Vector3(-3.4, DECK, -2.8)],
		"says": ["I've been round the world twice. It's mostly round.", "See that whirlpool? I've had that whirlpool. Lovely fella.", "They say there's no land under us. There is. It's just a long way down, and wet."]})
	folk.add({"person": "pell", "name": "A man selling nothing", "look": {0: Color(0.93, 0.74, 0.62), 1: Color(0.24, 0.17, 0.12), 12: Color(0.24, 0.17, 0.12), 2: Color(0.44, 0.28, 0.46), 9: Color(0.86, 0.60, 0.24)}, "pace": 1.1, "path": [Vector3(-6.4, DECK, 6.8), Vector3(-0.9, DECK, 7.0), Vector3(1.0, DECK, 5.2), Vector3(1.0, DECK, 1.4), Vector3(-4.8, DECK, 1.4)],
		"says": ["Nothing! Get your nothing! Lovely fresh nothing!", "It's a very easy job. The hours are terrible.", "I had SOMETHING on Tuesday. Went in minutes."]})
	folk.add({"person": "tess", "name": "Somebody early for the play", "unless": func(): return main.theatre.on, "look": {0: Color(0.84, 0.62, 0.48), 1: Color(0.56, 0.24, 0.12), 12: Color(0.56, 0.24, 0.12), 2: Color(0.62, 0.52, 0.24), 9: Color(0.34, 0.20, 0.30)}, "pace": 1.0, "path": [Vector3(22.7, DECK, -5.8), Vector3(22.7, DECK, -1.6), Vector3(26.6, DECK, 0.6), Vector3(30.6, DECK, 0.6), Vector3(30.6, DECK, -6.4), Vector3(26.0, DECK, -6.7)],
		"says": ["I've seen this one eleven times. The goat gets me every time.", "Is it you in it tonight? You're shorter than you.", "I've brought a cabbage. It's for if it's good OR if it's bad."]})
	for k in 2:
		folk.add({"person": ["ollie", "tess"][k], "size": 0.62, "look": [{0: Color(0.92, 0.70, 0.56), 1: Color(0.60, 0.34, 0.14), 2: Color(0.24, 0.50, 0.42)}, {0: Color(0.52, 0.35, 0.26), 1: Color(0.13, 0.10, 0.10), 12: Color(0.13, 0.10, 0.10), 2: Color(0.80, 0.42, 0.22)}][k],
			"round": Vector3(0.6, DECK, -1.6), "out": 2.35, "from": k * 1.25, "pace": 3.3})


func _edges() -> void:
	## Ladders, so nobody who falls in stays in.
	for q in [Vector3(-8, 0, 9.4), Vector3(8, 0, 9.4), Vector3(0, 0, 9.4), Vector3(20.4, 0, 0), Vector3(20.4, 0, -8), Vector3(-20.4, 0, 0), Vector3(-20.4, 0, 7), Vector3(-9, 0, -17), Vector3(5, 0, -17), Vector3(13, 0, 9), Vector3(-13, 0, 9.4), Vector3(12, 0, -11.5), Vector3(-14, 0, -11.5)]:
		var at: Vector3 = POS + q
		var up: Vector3 = POS + Vector3(clampf(q.x, -18.0, 18.0) * 0.86, DECK + 0.5, clampf(q.z, -13.0, 7.6))
		if absf(q.x) > 16.0:
			up.x = POS.x + signf(q.x) * 15.0
			up.z = POS.z + (5.4 if q.z > -5.0 and q.x > 0.0 else (3.4 if q.x < 0.0 else -7.6))
		main.add_interactable(Vector3(at.x, 0.0, at.z), 5.2, "E  Climb up", func():
			main.player.global_position = up
			main.player.velocity = Vector3.ZERO
			main.play_sfx("splash"), func(): return main.player.swimming)
		var lad := Vector3(q.x, 0, q.z)
		if absf(q.z - 9.4) < 0.1:
			for k in 4:
				Toon.add(base, Toon.box(Vector3(0.7, 0.07, 0.07)), Color(0.42, 0.30, 0.20), Vector3(lad.x, 0.05 + k * 0.36, 9.0))
			for sx in [-0.36, 0.36]:
				Toon.add(base, Toon.box(Vector3(0.08, 1.9, 0.08)), Color(0.36, 0.25, 0.17), Vector3(lad.x + sx, 0.75, 9.0))


# ------------------------------------------------------------------ folk

func show_catch() -> void:
	## Grett hangs up the best fish you've brought her.
	for c in hung.get_children():
		c.queue_free()
	var best := ""
	for k in main.game_best:
		if best == "" or int(main.game_best[k]) > int(main.game_best[best]):
			best = k
	if best == "":
		return
	var rig := Beasts.make(hung, best)
	rig.scale = Vector3.ONE * 1.15
	rig.rotation = Vector3(PI * 0.5, 0, PI * 0.5)
	rig.position = Vector3(0, -1.0, 0)


func talk_grett() -> void:
	var who := "Grett the Weighmaster"
	if not main.has_harpoon:
		main.open_dialog(who, ["Weighed, gutted and paid for on the spot, that's me. But not tiddlers off a dock. I mean FISH. Things with opinions.",
			"You'll want a bow harpoon for that. Hook one, reel while it's tired, and ease off when it runs. It'll drag crates in too, and pull planks off anyone who deserves it."],
			["Fit a bow harpoon  (%d doubloons)" % HARPOON_PRICE, "Not now"], func(c):
				if c == 0:
					main._buy(HARPOON_PRICE, fit_harpoon, who))
		return
	if not main.game_catch.is_empty():
		var pay := 0
		var lines: Array = []
		var record := ""
		for f in main.game_catch:
			var sp: Dictionary = BigGame.KINDS[f[0]]
			var p := int(round(float(f[1]) * float(sp.rate)))
			pay += p
			lines.append("%s, %d lb: %d doubloons." % [sp.name, int(f[1]), p])
			if int(f[1]) > int(main.game_best.get(f[0], 0)):
				if main.game_best.has(f[0]):
					record = "And that %s is your best yet!" % sp.name
				main.game_best[f[0]] = int(f[1])
		main.glass += pay
		main.game_sold += main.game_catch.size()
		main.game_catch.clear()
		main.boat.show_catch([])
		main.play_sfx("win")
		show_catch()
		var pages: Array = ["Up on the hook with it, let's see...\n" + "\n".join(lines), "That's %d doubloons. %s" % [pay, record]]
		if main.game_best.size() >= 3 and not main.angler_paid:
			main.angler_paid = true
			main.heart_upgrades += 1
			main.player.max_health += 2
			main.player.health = main.player.max_health
			pages.append("Gildfin, moonfish AND a sabre marlin? Nobody's landed all three since my mother. Here, this was hers.\n(A VIGOR CHARM. You feel a good deal sturdier.)")
		main.save_game()
		main.open_dialog(who, pages)
		return
	if not main.game_best.is_empty() and not main.might.arms.has("Whale Lance"):
		main.open_dialog(who, ["You've landed one, so you know which end is sharp. This was my mother's LANCE. Reaches twice as far as that sword of yours, and nothing gets a tooth in while you're behind it.",
			"It's no use on the wall. %d doubloons and it's yours." % LANCE_PRICE], ["Buy the Whale Lance  (%d doubloons)" % LANCE_PRICE, "Not now"], func(c):
				if c == 0:
					main._buy(LANCE_PRICE, func(): main.might.give_arm("Whale Lance"), who))
		return
	var talk: Array = ["Gildfin are common enough. Moonfish are heavy but lazy. A sabre marlin will fight you all afternoon, and pays best. Bring me whatever you hook, I buy it all. Three to a deck, mind."]
	if not main.shipback_beaten:
		talk.append("And if you see a wreck sitting far up in the north-east corner, past Redsail Fort, with its lamps still lit... leave it be. Wrecks don't breathe. That one does.")
		if main.game_sold >= 2:
			talk.append("Old Shipback, we call it. My brother swore the trick was to hook those iron plates and haul them off, THEN shoot. He never did get to try it.")
	else:
		talk.append("You put down Old Shipback! There's a broadside's worth of guns off that hull on your boat now, and good luck to anyone alongside.")
	main.open_dialog(who, talk)


func fit_harpoon() -> void:
	main.has_harpoon = true
	main.boat.set_harpoon(true)
	main.hud.show_message("BOW HARPOON fitted!\nAt sea, look at your target and press G. Hold G to reel.", 5.0)


func talk_fitch() -> void:
	var who := "Fitch the Carver"
	var opts: Array = []
	var acts: Array = []
	for f in FIGURES:
		if f == "Seabird" and main.figures.is_empty():
			continue
		if f == "Seabird" or main.figures.has(f):
			opts.append("Mount the %s: %s%s" % [f, FIGURES[f].perk, "  (now)" if main.figure == f else ""])
			acts.append(["use", f])
		else:
			opts.append("Carve a %s: %s  (%d stars, %d doubloons)" % [f, FIGURES[f].perk, STARS_EACH, CARVE_PRICE])
			acts.append(["buy", f])
	opts.append("Just looking")
	acts.append(["none", ""])
	var pages: Array = ["A ship without a figurehead is just a big box, isn't it? Now, ordinary wood gives you an ordinary bird. But carve one with star-iron in it, and the thing wakes up a little."]
	if main.stars_total == 0:
		pages.append("Fallen stars, yes! On clear nights they come down in showers. Look for the shafts of light on the water and be quick, they fizzle out. Three stars does a figurehead.")
	else:
		pages = ["Let's see... %d star%s in your pocket. What shall we wake up today?" % [main.star_iron, "" if main.star_iron == 1 else "s"]]
	main.open_dialog(who, pages, opts, func(c):
		var a: Array = acts[c]
		if a[0] == "use":
			mount(a[1])
		elif a[0] == "buy":
			if main.star_iron < STARS_EACH:
				main.open_dialog(who, ["That's %d star%s short, I'm afraid. Clear nights, out on open water. You can't miss them." % [STARS_EACH - main.star_iron, "" if STARS_EACH - main.star_iron == 1 else "s"]])
			else:
				main._buy(CARVE_PRICE, carve.bind(a[1]), who))


func carve(f: String) -> void:
	main.star_iron -= STARS_EACH
	main.figures.append(f)
	mount(f)


func mount(f: String) -> void:
	main.figure = f
	main.boat.set_figure(f)
	main.play_sfx("chime")
	main.hud.show_message("The %s rides your bow: %s." % [f, FIGURES[f].perk], 3.5)
	main.save_game()


func talk_zuzu() -> void:
	var who := "Zuzu Sparks"
	var opts: Array = []
	var acts: Array = []
	if not main.weapons.owned.has("Starburst"):
		opts.append("Starburst  (%d doubloons): a hand mortar that fires fireworks" % STARBURST_PRICE)
		acts.append("gun")
	if main.balloon.for_sale():
		opts.push_front("What's all that rope for?")
		acts.push_front("up")
	opts.append("Set off a show!  (15 doubloons)")
	acts.append("show")
	opts.append("Back away slowly")
	acts.append("")
	var pages: Array = ["Hi! Stand there. No, THERE. Perfect, that bit's not on fire."]
	if main.weapons.owned.has("Starburst"):
		pages = [["Have you pointed it at a Bogtoad yet? Tell me everything.", "Tess at the fort could make it louder. LOUDER.", "My eyebrows are growing back! Want to fix that?"][randi() % 3]]
	else:
		pages.append("Every night at Driftmarket has fireworks, and every firework is mine. This one's special: I put a handle on it. Boom goes wherever you're looking!")
	main.open_dialog(who, pages, opts, func(c):
		if acts[c] == "gun":
			main._buy(STARBURST_PRICE, main._gun_bought.bind("Starburst"), who)
		elif acts[c] == "up":
			main.balloon.pitch.call_deferred()
		elif acts[c] == "show":
			main._buy(15, start_show, who))


func start_show() -> void:
	show_left = 14
	show_t = 0.4
	main.hud.show_message("\"LIGHTING FUSES! EVERYBODY LOOK UP!\"", 2.5)


# ------------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if main.player == null or main.cam_rig == null:
		return
	var at: Vector3 = main.cam_rig.global_position
	var d := Vector2(at.x - POS.x, at.z - POS.z).length()
	near = clampf(1.0 - (d - 26.0) / 40.0, 0.0, 1.0) if not main.in_cave and at.y < 90.0 else 0.0
	var awake := d < 60.0
	for f in crowd:
		if f.is_processing() != awake:
			f.set_process(awake)
	if d > 260.0:
		return
	var n: float = main.night
	bulbs.albedo_color = Color(0.86, 0.74, 0.52).lerp(Color(1.0, 0.84, 0.46), clampf(n * 2.0, 0.0, 1.0))
	for i in lamps.size():
		lamps[i].light_energy = (0.35 + 1.6 * n) if i < 3 else 2.9 * n
	for b in bobbers:
		b.position.y = main.wave_height(b.position.x, b.position.z) - 0.05
		b.rotation.z = 0.05 * sin(main.time * 1.3 + b.position.x)
	if show_left > 0 or (n > 0.6 and d < 200.0 and main.rain < 0.3):
		show_t -= delta
		if show_t <= 0.0:
			var from := POS + Vector3(-16.8 + randf_range(-1.5, 1.5), DECK + 4.5, -8.0 + randf_range(-1.5, 1.5))
			Fireworks.launch(main, from, 26.0)
			if show_left > 0:
				show_left -= 1
				show_t = randf_range(0.35, 0.8)
			else:
				show_t = randf_range(5.0, 11.0)
	if main.state == "play" and not greeted and d < 34.0:
		greeted = true
		if not main.has_harpoon:
			main.hud.show_message("Driftmarket. A town with no land under it.", 3.0)
