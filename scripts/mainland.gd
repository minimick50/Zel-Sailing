extends Node3D
## The Mainland. It isn't, but nobody's had the heart. The only isle you can get lost on: a
## harbour, a tor, a tarn, a wood, a moor with a ring of stones, and a way through the rock.
## Ishbel Muckle has lost six goats on it. The ram they went off after wants a word with you.

const Toon = preload("res://scripts/toon.gd")
const Land = preload("res://scripts/land.gd")
const Beasts = preload("res://scripts/beasts.gd")
const FX = preload("res://scripts/fx.gd")
const NpcScript = preload("res://scripts/npc.gd")
const DressScript = preload("res://scripts/dress.gd")
const GoatScript = preload("res://scripts/goat.gd")
const FolkScript = preload("res://scripts/folk.gd")
const LairdScript = preload("res://scripts/laird.gd")
const RentScript = preload("res://scripts/rent.gd")
const SteedScript = preload("res://scripts/steed.gd")
const StreamShader = preload("res://shaders/stream.gdshader")

const POS := Vector3(-205, 0, 292)
const R := 18.0
const WHO := "Ishbel Muckle"
const RING := Vector2(-50.0, 39.0)       # the stones, on the moor. Nothing else is to go in there (places.gd)
const PEN := Vector2(-4.2, 9.4)
const ROOF := Vector2(-8.6, -7.6)
# id, what she calls it, where it's got to (and how high, if it isn't on the ground), its coat, what there is to say
const HERD := [
	{"id": "button", "name": "Button", "at": Vector2(-8.6, -7.6), "up": 3.36, "over": {}, "clue": "Button's on my ROOF. I can hear her. She taps.", "say": "Button looks down at you. Button has always looked down at you."},
	{"id": "duchess", "name": "The Duchess", "at": Vector2(-32.0, -7.0), "up": 0.0, "over": {0: Color(0.94, 0.92, 0.86), 2: Color(0.86, 0.80, 0.70)}, "clue": "The Duchess likes a paddle. There's a tarn, half way up the tor.", "say": "The Duchess is standing in the exact middle of the tarn. She's been waiting for somebody to notice."},
	{"id": "nettle", "name": "Nettle", "at": Vector2(-57.0, -19.0), "up": 0.0, "over": {0: Color(0.24, 0.22, 0.24), 1: Color(0.60, 0.56, 0.54), 2: Color(0.16, 0.14, 0.16)}, "clue": "Nettle can't stand daylight. There's a way clean through the rock, from the tarn to the west side. I don't go in it. She does.", "say": "Two eyes in the dark. They're the wrong way round for a person. It's Nettle."},
	{"id": "biscuit", "name": "Biscuit", "at": Vector2(-96.0, 73.4), "up": 0.0, "over": {0: Color(0.80, 0.62, 0.40), 2: Color(0.62, 0.44, 0.27)}, "clue": "Biscuit walked out to the old tower when the tide was off. Now she thinks she's stuck. She isn't stuck.", "say": "Biscuit has eaten most of a rope. She looks pleased to be asked."},
	{"id": "clarence", "name": "Clarence", "at": Vector2(-85.4, -16.4), "up": 0.0, "over": {0: Color(0.62, 0.62, 0.66), 2: Color(0.44, 0.44, 0.50)}, "clue": "Clarence goes and looks at the sunset, off the west end. Every night. I think he's writing something.", "say": "Clarence doesn't turn round for a while. Then he sighs, and comes."},
	{"id": "wilf", "name": "Wilf", "at": Vector2(-2.0, -29.0), "up": 0.0, "over": {0: Color(0.46, 0.33, 0.24), 1: Color(0.86, 0.78, 0.66), 2: Color(0.33, 0.22, 0.15)}, "clue": "And Wilf's in the wood, north of here, the near side of the burn. He'll be the one eating the wood.", "say": "Wilf was a tree a moment ago. You'd have sworn to it."},
]
const PURSE := 220
const WAIT := 2.5              # seconds between whistles

var main: Node
var land := {}
var body: StaticBody3D
var goats := {}
var met := false
var home: Array = []           # goats in the pen
var called := false            # all six are, and he's heard about it
var beaten := false
var stones: Array = []
var laird: Node3D
var sitting: Node3D            # him, afterwards
var warned := false
var whistle_t := 0.0
var rent: Node3D
var horn := false               # the Laird comes when you point
var horn_t := 0.0
const BLOWN := 40.0


func _init() -> void:
	rent = RentScript.new()


func _ready() -> void:
	rent.main = main
	rent.den = self
	add_child(rent)


func build() -> void:
	body = main._island(POS, R, false, "The Mainland")
	land = body.get_meta("land")
	_water()
	_village()
	_stones()
	_wilds()
	var i := 0
	for h in HERD:
		_goat(h, i)
		i += 1
	if beaten:
		_sit_him_down()


func ground(at: Vector2) -> float:
	return Land.y_at(land, at.x, at.y)


func on(at: Vector2, up := 0.0) -> Vector3:
	return POS + Vector3(at.x, ground(at) + up, at.y)


# ---------------------------------------------------------------- water

func _water() -> void:
	for q in land.pools:
		var m := ShaderMaterial.new()
		m.shader = StreamShader
		m.set_shader_parameter("noise_tex", main.SEA_NOISE)
		m.set_shader_parameter("flow", 0.0)
		m.set_shader_parameter("across", float(q[2]) * 2.0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var r: float = float(q[2]) * 1.22
		var rings := [0.0, 0.35, 0.7, 1.0]
		for k in 3:
			for i in 40:
				for v in [[k, i], [k + 1, i], [k + 1, i + 1], [k, i], [k + 1, i + 1], [k, i + 1]]:
					var a: float = v[1] * TAU / 40.0
					st.set_color(Color(0, rings[v[0]], 0))
					st.set_uv(Vector2(0.5 + rings[v[0]] * 0.5 * cos(a), rings[v[0]] * r * sin(a)))
					st.add_vertex(Vector3(cos(a), 0, sin(a)) * r * rings[v[0]])
		_lay(st.commit(), m, Vector3(q[0], q[3], q[1]))
	for line in land.rivers:
		var w: float = line[0]
		var pts: Array = []
		for i in (line.size() - 1) / 3:
			pts.append(Vector3(line[1 + i * 3], line[3 + i * 3], line[2 + i * 3]))
		# Closer together, so the falls have a curve to them.
		var fine: Array = []
		for i in pts.size() - 1:
			var a: Vector3 = pts[maxi(i - 1, 0)]
			var d: Vector3 = pts[mini(i + 2, pts.size() - 1)]
			for k in 7:
				fine.append((pts[i] as Vector3).cubic_interpolate(pts[i + 1], a, d, k / 7.0))
		fine.append(pts[-1])
		var m := ShaderMaterial.new()
		m.shader = StreamShader
		m.set_shader_parameter("noise_tex", main.SEA_NOISE)
		m.set_shader_parameter("across", w * 2.0)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var run := 0.0
		var prev: Array = []
		for i in fine.size():
			var p: Vector3 = fine[i]
			var way: Vector3 = fine[mini(i + 1, fine.size() - 1)] - fine[maxi(i - 1, 0)]
			var flat := Vector3(way.x, 0, way.z).normalized()
			var side := flat.cross(Vector3.UP) * w * 0.98
			if i > 0:
				run += p.distance_to(fine[i - 1])
			var steep := clampf((-way.normalized().y - 0.18) * 1.7, 0.0, 1.0)
			var row := [p - side, p + side, run, steep]
			if not prev.is_empty():
				for v in [[prev, 0], [prev, 1], [row, 1], [prev, 0], [row, 1], [row, 0]]:
					st.set_color(Color(v[0][3], 0, 0))
					st.set_uv(Vector2(float(v[1]), v[0][2]))
					st.add_vertex(v[0][v[1]])
			prev = row
		_lay(st.commit(), m, Vector3.ZERO)
		# Where it lands.
		for i in fine.size() - 1:
			if fine[i].y - fine[i + 1].y > 0.9 and (i + 2 >= fine.size() or fine[i + 1].y - fine[i + 2].y < 0.5):
				_spray(fine[i + 1])


func _lay(mesh: Mesh, m: Material, at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 320.0
	body.add_child(mi)


func _spray(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 34
	p.lifetime = 1.3
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.5
	p.direction = Vector3.UP
	p.spread = 40.0
	p.gravity = Vector3(0, -2.4, 0)
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.4
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.5
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	q.material = Toon.soft(Color(0.90, 0.97, 1.0, 0.42))
	p.mesh = q
	p.position = at + Vector3(0, 0.3, 0)
	p.visibility_range_end = 120.0
	body.add_child(p)


# ---------------------------------------------------------------- the harbour

func _village() -> void:
	for q in [[ROOF, 2.4, 1.52, {}], [Vector2(9.6, 9.2), -0.9, 1.35, {2: Color(0.24, 0.44, 0.50), 9: Color(0.70, 0.30, 0.24)}], [Vector2(2.6, -14.4), 0.2, 1.25, {2: Color(0.54, 0.48, 0.30), 9: Color(0.34, 0.46, 0.30)}]]:
		var at := Vector3(q[0].x, maxf(ground(q[0]), 1.86) - 0.04, q[0].y)
		Beasts.drift(body, "hull_house", at, q[1], q[2], q[3])
		main._collider(body, at + Vector3(0, 0.75 * q[2], 0), main._box_shape(Vector3(2.5, 1.5, 2.0) * q[2]), Vector3(0, rad_to_deg(q[1]), 0))
		# And a roof the shape it looks. There's a goat on one of them.
		Beasts.hull_roof(body, at, q[1], q[2])
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.74, 0.40)
		l.omni_range = 7.0
		l.light_energy = 0.8
		l.position = at + Basis(Vector3.UP, q[1]) * Vector3(0.2, 1.2 * q[2], -1.6 * q[2])
		body.add_child(l)
	# Two crates and a barrel, stacked by somebody who'd never met a goat.
	var step := ROOF + Vector2(3.1, 1.7)
	for q in [[Vector2.ZERO, 0.0, 1.05], [Vector2(-0.95, -0.55), 0.0, 1.05], [Vector2(-1.0, -0.6), 1.2, 1.05]]:
		var p: Vector2 = step + q[0]
		var at := Vector3(p.x, 1.86 + 0.6 + q[1], p.y)
		Toon.add(body, Toon.model("crate_frame"), Color(0.60, 0.45, 0.28), at, Vector3(0, 24, 0), Vector3.ONE * q[2])
		main._collider(body, at, main._box_shape(Vector3(1.2, 1.2, 1.2)), Vector3(0, 24, 0))
	# The pen. There's nothing wrong with the pen.
	var wood := Color(0.50, 0.37, 0.24)
	var mid := Vector3(PEN.x, 1.84, PEN.y)
	for i in 14:
		var a := i * TAU / 14.0 + 0.2
		if i in [10, 11]:
			continue
		var p := mid + Vector3(cos(a), 0, sin(a)) * 3.7
		Toon.add(body, Toon.cyl(0.07, 0.09, 1.25, 7), wood, p + Vector3(0, 0.6, 0), Vector3(3 * sin(i * 3.0), 0, 3 * cos(i * 2.0)))
		if i != 9:
			var a2 := a + TAU / 14.0
			var p2 := mid + Vector3(cos(a2), 0, sin(a2)) * 3.7
			for y in [0.45, 0.95]:
				var rail := Toon.add(body, Toon.box(Vector3(0.05, 0.11, p.distance_to(p2) + 0.1)), wood.lightened(0.06), (p + p2) * 0.5 + Vector3(0, y, 0))
				rail.rotation.y = atan2(p2.x - p.x, p2.z - p.z)
	# A dock, out to where it's deep.
	var d := Node3D.new()
	d.position = Vector3(2.0, 0, -1.4)
	body.add_child(d)
	d.set_meta("fixed", true)
	for q in [["dock_planks", wood, 4], ["dock_beams", wood.darkened(0.3), 4], ["dock_posts", wood.darkened(0.12), 4]]:
		Toon.part(d, q[0], q[1], Vector3.ZERO, q[2])
	Toon.part(d, "dock_rope", Color(0.82, 0.72, 0.5), Vector3.ZERO, -1, false)
	Toon.part(d, "dock_ladder", wood.darkened(0.15), Vector3.ZERO, 4)
	main._collider(body, Vector3(23.2, 0.6, -1.4), main._box_shape(Vector3(13.3, 0.3, 2.3)))
	main._sign(body, Vector3(12.6, 1.85, 2.4), "\"THE MAINLAND\"\n(Somebody's added: It isn't.)\nUp: the tarn, the tor. Left at the top of the hill: the moor. Mind the stones. Mind who's in them.")
	var n := NpcScript.new()
	n.main = main
	n.style = "wren"
	n.who = WHO
	n.over = {1: Color(0.92, 0.72, 0.58), 2: Color(0.34, 0.40, 0.28), 3: Color(0.62, 0.28, 0.22), 12: Color(0.82, 0.76, 0.62), 9: Color(0.72, 0.30, 0.22)}
	n.position = POS + Vector3(-0.6, 1.85, 6.4)
	main.add_child(n)
	main.add_interactable(n.position, 2.8, "E  Talk to " + WHO, func(): main.favours.talk(WHO, talk))


func furnish() -> void:
	## What Dress has to be there for.
	main.dressing._put(body, "veg_patch", Vector3(6.6, 1.84, 2.6), 0.6, 1.0)
	main.dressing._put(body, "well", Vector3(-10.6, 1.82, 3.4), 0.4, 1.05)
	main.dressing._post(body, Vector3(-10.6, 1.8, 3.4), 0.9, 1.0)
	main.dressing._put(body, "net_rack", Vector3(12.4, 1.84, -6.4), 1.0, 1.05)
	main.dressing._put(body, "hives", Vector3(-12.0, 1.84, -2.4), 1.4, 1.0)
	main.dressing._fire(body, Vector3(2.2, 1.84, 4.6))
	_neighbours()


func _neighbours() -> void:
	## There are other Muckles. They've been told you're about.
	var folk := FolkScript.new()
	folk.main = main
	folk.position = POS
	folk.indoors = func(): return rent.on
	main.add_child(folk)
	var y := 1.86
	folk.add({"person": "ollie", "name": "Dougal Muckle", "at": Vector3(11.0, y, -5.4), "yaw": -2.3, "act": "hammer", "look": {0: Color(0.90, 0.66, 0.52), 1: Color(0.74, 0.40, 0.16), 2: Color(0.44, 0.40, 0.30)},
		"says": ["I'm mending the net. It's mostly hole. It's the hole that's the difficult bit.", "Ishbel's my sister. I've never lost a goat. I've never HAD a goat, mind.", "That's no the mainland. I've BEEN to the mainland. It's about the same."]})
	folk.add({"person": "wren", "name": "Granny Muckle", "at": Vector3(3.6, y + 0.02, 3.2), "yaw": 2.3, "act": "idle", "unless": func(): return main.indoors.houses.home_by_dark(), "look": {1: Color(0.93, 0.92, 0.90), 2: Color(0.36, 0.30, 0.44), 12: Color(0.58, 0.28, 0.30), 9: Color(0.86, 0.78, 0.60)},
		"says": ["When I was a girl the tor was over THERE.", "You'll have had your tea.", "There's a stone up on the moor I used to be sweet on. He never moved. They don't make them like that now."]})
	folk.add({"person": "tamsin", "name": "Morag Muckle", "pace": 1.2, "path": [Vector3(6.4, y, -9.4), Vector3(9.6, y, -3.0), Vector3(8.4, y, 4.8), Vector3(1.6, y, 9.6), Vector3(4.4, y, -2.0)], "look": {0: Color(0.88, 0.66, 0.54), 1: Color(0.66, 0.34, 0.14), 2: Color(0.28, 0.42, 0.34)},
		"says": ["I'm away to the well. I've been away to it three times. I keep getting talking.", "Is it right you're riding him about? The big one? Does he LET you?", "If you see a wee goat with a biscuit, that's not mine. That's nobody's. That's trouble, is what that is."]})
	for k in 2:
		folk.add({"person": ["tess", "ollie"][k], "size": 0.60, "look": [{0: Color(0.94, 0.74, 0.62), 1: Color(0.78, 0.44, 0.18), 12: Color(0.78, 0.44, 0.18), 2: Color(0.52, 0.30, 0.44)}, {0: Color(0.92, 0.70, 0.56), 1: Color(0.70, 0.38, 0.16), 2: Color(0.30, 0.44, 0.56)}][k],
			"round": Vector3(PEN.x + 0.6, y, PEN.y), "out": 5.2, "from": k * 0.9, "pace": 3.0,
			"ground": func(at: Vector3): return maxf(ground(Vector2(at.x, at.z)), y)})
	_cellar(folk)


func _cellar(folk: Node3D) -> void:
	## He said somewhere with a cellar. In the end he left out the rest.
	var spot := Vector2(13.6, 5.6)
	var lies := maxf(ground(spot), 1.80)
	var hole := Node3D.new()
	hole.position = Vector3(spot.x, lies, spot.y)
	hole.rotation.y = -0.7
	folk.add_child(hole)
	var stone := Color(0.60, 0.58, 0.56)
	Toon.add(hole, Toon.box(Vector3(1.7, 0.06, 1.5)), Color(0.07, 0.05, 0.07), Vector3(0, 0.05, 0))
	for q in [[Vector3(2.1, 0.22, 0.22), Vector3(0, 0.1, 0.84)], [Vector3(2.1, 0.22, 0.22), Vector3(0, 0.1, -0.84)], [Vector3(0.22, 0.22, 1.5), Vector3(0.95, 0.1, 0)], [Vector3(0.22, 0.22, 1.5), Vector3(-0.95, 0.1, 0)]]:
		Toon.add(hole, Toon.box(q[0]), stone, q[1]).material_override = Toon.mat_surface(stone, 1)
	for s in [-1.0, 1.0]:
		var flap := Toon.add(hole, Toon.box(Vector3(0.10, 0.92, 1.44)), Color(0.72, 0.18, 0.16), Vector3(1.24 * s, 0.50, 0), Vector3(0, 0, -34.0 * s))
		flap.material_override = Toon.mat_surface(Color(0.72, 0.18, 0.16), 4)
	for k in 2:
		Toon.add(hole, Toon.cyl(0.05, 0.05, 1.3, 7), Color(0.50, 0.37, 0.24), Vector3(0.28 - 0.56 * k, 0.42, -0.5), Vector3(-14, 0, 0))
	for k in 3:
		Toon.add(hole, Toon.box(Vector3(0.56, 0.06, 0.06)), Color(0.50, 0.37, 0.24), Vector3(0, 0.25 + 0.30 * k, -0.54 + 0.07 * k))
	Toon.add(hole, Toon.box(Vector3(1.5, 0.5, 0.06)), Color(0.90, 0.82, 0.64), Vector3(-1.9, 0.95, 0.5), Vector3(0, 0, 3))
	Toon.add(hole, Toon.cyl(0.05, 0.06, 1.1, 7), Color(0.50, 0.37, 0.24), Vector3(-1.9, 0.5, 0.56))
	for s in [0.0, PI]:
		var card := Label3D.new()
		card.text = "MUCH BETTER"
		card.font = preload("res://fonts/PirataOne-Regular.ttf")
		card.font_size = 44
		card.pixel_size = 0.0055
		card.modulate = Color(0.22, 0.14, 0.10)
		card.outline_size = 0
		card.position = Vector3(-1.9, 0.95, 0.5 + (0.04 if s == 0.0 else -0.04))
		card.rotation = Vector3(0, s, deg_to_rad(3.0 if s == 0.0 else -3.0))
		hole.add_child(card)
	hole.visible = false
	folk.add({"person": "loft", "name": "Mr Loft, retired", "at": Vector3(12.0, lies + 0.02, 7.0), "yaw": 2.4, "act": "idle", "size": 1.04,
		"unless": func():
			hole.visible = main.loft_beaten
			return not main.loft_beaten or main.indoors.houses.home_by_dark(),
		"says": ["\"It's four rungs down. FOUR. I counted them and then I lay on the floor and laughed.\"", "\"You still go up in that thing? On PURPOSE? I can't look. I'm not looking. Are you all right?\"",
			"\"There's a woman here says the tor's lovely this time of year. I said what's it like at the BOTTOM.\"", "\"I had a dream I was in the cellar. Then I woke up, and I WAS.\"",
			"\"They've written to me. The Redsails. They want their ship back. I've told them where it is. I've told them how high.\""]})


func pen_middle() -> Vector3:
	return POS + Vector3(PEN.x, 1.9, PEN.y)


func pen_spot(slot: int) -> Vector3:
	return pen_middle() + Vector3(cos(slot * 1.1), 0.1, sin(slot * 1.1)) * 1.8


# ---------------------------------------------------------------- the stones on the moor

func ring_middle() -> Vector3:
	return on(RING)


func _stones() -> void:
	for i in 9:
		var a := i * TAU / 9.0 + 0.35
		var at := RING + Vector2(cos(a), sin(a)) * 9.4
		var b := StaticBody3D.new()
		b.collision_layer = 1
		b.collision_mask = 0
		b.position = Vector3(at.x, ground(at) - 0.12, at.y)
		b.set_meta("loose", true)
		body.add_child(b)
		var mi := Beasts._scenery(b, "isle", DressScript.BASE, "menhir", Vector3.ZERO, atan2(-cos(a), -sin(a)), 1.35 + 0.18 * sin(i * 2.7), {0: Color(0.50, 0.50, 0.53), 5: Color(0.55, 0.80, 0.95, 1.4)})
		var cs := CollisionShape3D.new()
		cs.shape = main._cyl_shape(0.62, 4.0)
		cs.position.y = 1.9
		b.add_child(cs)
		stones.append({"body": b, "look": mi, "shape": cs, "left": 2})


func stone_near(p: Vector3, r: float) -> Dictionary:
	for s in stones:
		if s.left > 0 and Vector2(s.body.global_position.x - p.x, s.body.global_position.z - p.z).length() < r:
			return s
	return {}


func crack(s: Dictionary) -> void:
	## Somebody ran into it with their head.
	s.left -= 1
	var b: Node3D = s.body
	var tw := b.create_tween()
	if s.left > 0:
		tw.tween_property(b, "rotation", Vector3(randf_range(-0.14, 0.14), 0, randf_range(-0.14, 0.14)), 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		return
	s.shape.set_deferred("disabled", true)
	main.spawn_burst(b.global_position + Vector3.UP * 1.5, Color(0.6, 0.6, 0.62), 30, 0.3)
	var fall := (b.position - Vector3(RING.x, 0, RING.y)) * Vector3(1, 0, 1)
	fall = fall.normalized()
	tw.tween_property(b, "rotation", Vector3(fall.z, 0, -fall.x) * 1.42, 0.7).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)


func _stand_them_up() -> void:
	for s in stones:
		s.left = 2
		s.body.rotation = Vector3.ZERO
		s.shape.set_deferred("disabled", false)


# ---------------------------------------------------------------- the rest of it

func _wilds() -> void:
	var dice: int = main.rng.state
	# The old tower, out where you can walk to it. Sometimes.
	var tw := Vector2(-99.4, 74.6)
	var foot := Vector3(tw.x, ground(tw) - 0.9, tw.y)
	var n := Node3D.new()
	n.position = foot
	n.rotation = Vector3(0.03, 0.6, -0.05)
	body.add_child(n)
	n.set_meta("fixed", true)
	var stone := Color(0.52, 0.51, 0.52)
	for q in [["ft_core", Color(0.30, 0.29, 0.30)], ["ft_stone", stone], ["ft_slits", Color(0.08, 0.07, 0.09)]]:
		Toon.part(n, q[0], q[1])
	main._collider(body, foot + Vector3(0, 3.4, 0), main._cyl_shape(2.15, 6.6))
	for q in [["glass", 160, Vector2(-96.5, 70.5)], ["iron", 4, Vector2(-54.6, -19.6)], ["glass", 180, Vector2(-88.4, -13.0)], ["iron", 3, Vector2(-7.5, -19.5)], ["glass", 120, Vector2(37.0, -42.0)]]:
		main._chest(_dry(q[2]), "main_%d" % int(absf(q[2].x)), q[0], q[1])
	# Lamps in the tunnel. Somebody trims them. Nobody's asked who.
	for q in [Vector3(-66.2, 0, -16.6), Vector3(-57.6, 0, -18.7), Vector3(-51.4, 0, -13.4)]:
		var hit := _inside(q)
		Toon.add(body, Toon.model("lantern_frame"), Color(0.2, 0.2, 0.22), hit + Vector3(0, 2.3, 0), Vector3.ZERO, Vector3.ONE * 1.5)
		Toon.add(body, Toon.model("lantern_glass"), Color(1.0, 0.8, 0.45), hit + Vector3(0, 2.3, 0), Vector3.ZERO, Vector3.ONE * 1.5).material_override = Toon.unshaded(Color(1.0, 0.82, 0.48))
		Toon.add(body, Toon.cyl(0.018, 0.018, 2.4, 5), Color(0.2, 0.2, 0.22), hit + Vector3(0, 4.1, 0))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.78, 0.44)
		l.omni_range = 9.0
		l.light_energy = 1.7
		l.position = hit + Vector3(0, 2.2, 0)
		body.add_child(l)
	_adit()
	for q in [[Vector2(-30.4, 21.6), 1.2], [Vector2(-38.5, 2.0), 1.35], [Vector2(-43.5, 48.0), 1.1], [Vector2(-81.5, -14.6), 1.25]]:
		main.heights._put({"pos": POS, "land": land, "body": body}, "menhir", q[0], q[0].x, q[1], {0: Color(0.50, 0.50, 0.53)}, 0.08, 0.45, 2.6)
	# Who lives here.
	main.recording_spawns = true
	for q in [["spine", Vector2(-31.5, 27.5), 6.0], ["spine", Vector2(-45, 1), 5.0], ["spine", Vector2(-80, -19.5), 5.0], ["maw", Vector2(30, 24), 5.0], ["maw", Vector2(-16, -36), 5.0], ["spine", Vector2(3, -31), 6.0], ["hush", Vector2(-60, -18), 5.0], ["hush", Vector2(-40, -14), 6.0], ["monkey", Vector2(31, -37), 4.0], ["monkey", Vector2(37, -42), 4.0], ["spine", Vector2(-49, -44), 4.0], ["maw", Vector2(-57, 50), 5.0]]:
		var at := on(q[1], 1.1)
		if q[0] == "hush" and q[1].x < -50:
			at = POS + _inside(Vector3(q[1].x, 0, q[1].y)) + Vector3.UP * 1.1
		main.spawn_stray(q[0], at, at - Vector3.UP * 1.1, q[2], "sand" if q[0] == "maw" else "")
	main.spawn_mossguard(on(Vector2(-34, 34), 1.2), on(Vector2(-34, 34)), 7.0)
	main.spawn_mossguard(on(Vector2(-37, 41), 1.2), on(Vector2(-37, 41)), 4.0)
	main.spawn_shellback(on(Vector2(-5, -20), 0.9), on(Vector2(-5, -20)), 7.0)
	main.spawn_shellback(on(Vector2(20, 24), 0.9), on(Vector2(20, 24)), 7.0)
	main.recording_spawns = false
	main.rng.state = dice


func near() -> bool:
	## On it, or as good as: tied up at the dock, or halfway off a cliff.
	var p: Vector3 = main.player.global_position
	var off := p - POS
	return off.x > -118.0 and off.x < 62.0 and off.z > -66.0 and off.z < 84.0 and p.y < 90.0 and (not main.player.in_boat or Land.ground({"land": land, "pos": POS}, p) > -4.0)


func adit() -> Vector3:
	## The door in the side of the tunnel.
	return POS + _inside(Vector3(-60.8, 0, -20.4))


func _adit() -> void:
	var at := adit() - POS
	var n := Node3D.new()
	n.position = at
	n.rotation.y = 0.2
	body.add_child(n)
	n.set_meta("fixed", true)
	var wood := Color(0.44, 0.31, 0.21)
	for s in [-1.0, 1.0]:
		Toon.add(n, Toon.box(Vector3(0.36, 3.0, 0.40)), wood, Vector3(s * 1.25, 1.5, 0), Vector3(0, 0, s * 3.0))
	Toon.add(n, Toon.box(Vector3(3.3, 0.42, 0.5)), wood.darkened(0.06), Vector3(0, 3.05, 0), Vector3(0, 0, 1.5))
	Toon.add(n, Toon.box(Vector3(2.4, 2.9, 0.06)), Color(0.04, 0.03, 0.05), Vector3(0, 1.45, -0.12)).material_override = Toon.unshaded(Color(0.03, 0.025, 0.04))
	for q in [[0.7, 7.0], [1.5, -5.0], [2.3, 4.0]]:
		Toon.add(n, Toon.box(Vector3(2.7, 0.30, 0.09)), wood.lightened(0.08), Vector3(0, q[0], 0.14), Vector3(0, 0, q[1]))
	var plate := Toon.add(n, Toon.box(Vector3(1.5, 0.5, 0.07)), Color(0.86, 0.72, 0.40), Vector3(0, 1.92, 0.24), Vector3(0, 0, -3))
	plate.material_override = Toon.mat(Color(0.86, 0.72, 0.40))
	var lb := Label3D.new()
	lb.text = "MUCKLE'S"
	lb.font_size = 64
	lb.pixel_size = 0.005
	lb.modulate = Color(0.16, 0.10, 0.08)
	lb.outline_size = 0
	lb.position = Vector3(0, 1.92, 0.29)
	lb.rotation_degrees.z = -3
	n.add_child(lb)
	for s in [-1.0, 1.0]:
		Toon.add(n, Toon.box(Vector3(0.07, 0.09, 2.2)), Color(0.50, 0.48, 0.50), Vector3(s * 0.46, 0.16, 1.0))
	main.add_interactable(POS + at + Vector3(0, 0.6, 0.6), 2.4, "E  Muckle's Mine", main.try_mine)


func _dry(at: Vector2) -> Vector3:
	if at.x < -53.0 and at.y < -15.0 and at.x > -63.0:
		return POS + _inside(Vector3(at.x, 0, at.y))
	return on(at, 0.0)


func _inside(at: Vector3) -> Vector3:
	## The tunnel's floor at that spot. It's under the ground, so the height of the ground's no help.
	var line := [Vector3(-73.0, 8.4, -8.0), Vector3(-66.0, 9.6, -17.0), Vector3(-56.0, 11.8, -19.0), Vector3(-51.0, 14.0, -12.8), Vector3(-47.0, 15.3, -8.4)]
	var best := 1e9
	var out := at
	for i in line.size() - 1:
		var a := Vector2(line[i].x, line[i].z)
		var b := Vector2(line[i + 1].x, line[i + 1].z)
		var q := Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), a, b)
		var d := q.distance_to(Vector2(at.x, at.z))
		if d < best:
			best = d
			out = Vector3(at.x, lerpf(line[i].y, line[i + 1].y, clampf(a.distance_to(q) / a.distance_to(b), 0.0, 1.0)), at.z)
	return out


# ---------------------------------------------------------------- goats

func _goat(h: Dictionary, i: int) -> void:
	var g := GoatScript.new()
	g.main = main
	g.den = self
	g.id = h.id
	g.title = h.name
	g.over = h.over
	g.slot = i
	g.home = POS + _inside(Vector3(h.at.x, 0, h.at.y)) + Vector3.UP * 0.1 if h.id == "nettle" else POS + Vector3(h.at.x, 1.86 + h.up, h.at.y) if h.up > 0.0 else on(h.at, 0.1)
	g.state = "pen" if home.has(h.id) else "out"
	g.position = pen_spot(i) if g.state == "pen" else g.home
	add_child(g)
	goats[h.id] = g
	main.add_interactable(g.position, 2.3, "E  Have a word with " + h.name, _word.bind(h, g), func(): return g.state == "out" and not main.player.in_boat)
	g.ask = main.interactables.back()


func _word(h: Dictionary, g: Node3D) -> void:
	g.bleat()
	if not met:
		main.hud.show_message("It's a goat. It looks at you as if you're the one who's lost.\n(There's a cottage down by the harbour. Somebody might be missing this.)", 3.5)
		return
	g.state = "follow"
	main.hud.show_message(h.say, 3.2)
	main.hud.toast("%s is coming with you. Get her to the pen, down by the harbour." % h.name if not h.id in ["clarence", "wilf"] else "%s is coming with you. Get him to the pen, down by the harbour." % h.name, "quest", 5.0)


func _in_you_go(g: Node3D) -> void:
	g.state = "pen"
	g.amble = pen_spot(g.slot)
	g.amble_t = 6.0
	g.bleat()
	home.append(g.id)
	main.play_sfx("chime")
	main.glass += 25
	main.hud.show_card("%s's In" % g.title, "The gate's shut. The gate was shut last time.", "Goats  %d of %d      +25 doubloons" % [home.size(), HERD.size()])
	if home.size() == HERD.size():
		called = true
		get_tree().create_timer(4.0).timeout.connect(func():
			main.play_sfx("bellow")
			main.shake_camera(0.5)
			main.hud.show_message("Something up on the moor has noticed.", 3.5))
	main.save_game()


# ---------------------------------------------------------------- the shepherd

func errand() -> String:
	if called:
		return "All home. Now have it out with the Laird, on the moor."
	var out: Array = HERD.filter(func(h): return not home.has(h.id)).map(func(h): return h.name)
	return "%d of %d home. Still out: %s" % [home.size(), HERD.size(), ", ".join(out.slice(0, 3)) + (" and %d more" % (out.size() - 3) if out.size() > 3 else "")]


func talk() -> void:
	if not met:
		met = true
		main.open_dialog(WHO, ["You're not a goat.", "No, I can see that. I've had it with GOATS. Six of them, gone, since the big fellow came down off the tor and shouted. The Laird, he calls himself. He's a RAM. He's not even the right animal.",
			"You find one, you have a word, it'll come. They're soft, really. Bring them to the pen. " + HERD[0].clue + " You could start there.",
			"(Six goats, all over the Mainland. Have a word with each and lead it back to the pen. They keep up.)"])
		main.save_game()
		return
	if home.size() < HERD.size():
		var out: Array = HERD.filter(func(h): return not home.has(h.id) and goats[h.id].state == "out")
		if out.is_empty():
			main.open_dialog(WHO, ["They're right BEHIND you. In the pen with them, go on, before they think of something."])
			return
		var h: Dictionary = out[randi() % out.size()]
		main.open_dialog(WHO, ["That's %d in, and %d to go." % [home.size(), HERD.size() - home.size()] if not home.is_empty() else "None yet? They'll have seen you coming.", h.clue])
		return
	if not beaten:
		main.open_dialog(WHO, ["All six! And you've still got your trousers. Most don't.", "He'll not like it, though. That was him, just now, up at the stones on the moor. He thinks they're HIS.",
			"I'd go and have it out with him. He runs in a straight line, and he can't stop. Never could. Stand in front of one of them stones, and don't be there when he is.\n(He's danger 5. Your blade and coat are good for %d.)" % main.might.ready_for()])
		return
	if rent.on:
		main.open_dialog(WHO, ["Not NOW!"])
		return
	if rent.ready_to():
		main.open_dialog(WHO, ["There's been a letter. From THEM. I've put it under the goat dish. Did you want to see it, or did you just come for a chat?" if rent.level == 0 else "Another letter's come. They've underlined things."], ["Show me the letter", "Just a chat"], func(c: int):
			if c == 0:
				rent.offer.call_deferred()
			else:
				_chat.call_deferred())
		return
	_chat()


func _chat() -> void:
	main.open_dialog(WHO, [["He's been down for his tea. He wiped his feet.", "They follow him about, you know. The goats. He pretends he hasn't noticed.", "People say this is an island. I say, look at the SIZE of it."][randi() % 3],
		"It's gone very quiet in the mine. We've had a card. It says he's \"pursuing other opportunities\"." if main.mine_beaten else "If you're bored, there's the family mine, off the side of the tunnel. We shut it. Something's moved in since and it keeps sending us TIMESHEETS. Take a good gun, and hold on to the cart.",
		"You just whistle, if you want him. He'll come. He'll make out he was passing.\n(Press Y on dry land to call the Laird, and Y again to get down. It's on the pause menu, too.)"], [] if not main.crumb.met else (["Leave Crumb with you for a bit", "Best be off"] if main.crumb.with else ["Come on, Crumb", "Best be off"]), func(c: int):
			if c != 0 or not main.crumb.met:
				return
			if main.crumb.with:
				main.crumb.stay()
				main.open_dialog.call_deferred(WHO, ["In you go, you little article. She'll have the gate off by Thursday."])
			else:
				main.crumb.come()
				main.open_dialog.call_deferred(WHO, ["She's been sat facing the dock since you left. Don't tell her I said."]))


# ---------------------------------------------------------------- the Laird

func _rouse() -> void:
	_stand_them_up()
	laird = LairdScript.new()
	laird.main = main
	laird.den = self
	laird.home = ring_middle()
	var away: Vector3 = (ring_middle() - main.player.global_position) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.5 else Vector3.BACK
	laird.position = ring_middle() + away * 6.5 + Vector3.UP * 0.6
	main.add_child(laird)
	main.hud.show_boss_card("The Laird", "All of this is his.", "Danger %d" % main.might.danger_of(laird))


func laird_rest() -> void:
	## You've gone, or gone down. He has the place to himself again.
	if is_instance_valid(laird):
		laird.queue_free()
	laird = null
	main.hud.set_boss("", 0.0)


func on_laird_beaten(at: Vector3) -> void:
	beaten = true
	main.laird_beaten = true
	if is_instance_valid(laird):
		laird.queue_free()
	laird = null
	main.glass += PURSE
	main.play_sfx("win")
	for i in 8:
		main.spawn_pickup("glass", 5, at + Vector3(randf_range(-3, 3), 1.0, randf_range(-3, 3)), true)
	_sit_him_down()
	main.open_dialog("", ["The Laird sits down. You get the idea he's never done that in front of anybody before.", "He looks at you for a long time. Then he gets up, comes over, and leans on you, quite hard.",
		"(THE LAIRD'S YOURS. Or you're his. Press Y on dry land to whistle him up and ride: he's quicker than you, he jumps higher than you, and he'll put his head down and butt if you swing. Y again to get off. +%d doubloons)" % PURSE])
	main.save_game()


func _sit_him_down() -> void:
	## Where he is when he isn't under you.
	if sitting != null:
		return
	sitting = Node3D.new()
	sitting.position = ring_middle()
	add_child(sitting)
	var r := Beasts.make(sitting, "laird")
	r.scale = Vector3.ONE * LairdScript.SCALE
	r.name = "Rig"
	for s in ["l", "r"]:
		r.joint("fore_" + s).rotation.x = 1.35
		r.joint("paw_" + s).rotation.x = -2.2
		r.joint("hind_" + s).rotation.x = -1.2
		r.joint("hock_" + s).rotation.x = 2.0
	r.position.y = -0.42
	r.pose()


# ---------------------------------------------------------------- all the time

func can_call(from_menu := false) -> bool:
	var p: Node3D = main.player
	return beaten and (from_menu or main.state == "play") and not p.in_boat and not p.swimming and not p.diving and not main.in_cave and main.hud.boss_name == "" and not main.arena.active and p.health > 0 and not (main.quiet and main.quiet.inside)


func whistle() -> void:
	## Y. He was only passing.
	var p: Node3D = main.player
	var foe: Node3D = main.looking_at_foe(30.0) if horn else null
	if foe != null and not p.riding and not main.in_cave and not main.arena.active and not p.swimming:
		_through(foe)
		return
	if p.riding:
		p.get_down()
		return
	if whistle_t > 0.0:
		return
	if not can_call():
		main.hud.show_message("He's not coming in here." if beaten else "You whistle. Somewhere, a goat looks up, and then doesn't.", 1.8)
		return
	whistle_t = WAIT
	main.play_sfx("bellow")
	p.get_up_on()


func _through(foe: Node3D) -> void:
	## You point. He's been waiting for somebody to point.
	if horn_t > 0.0:
		main.hud.show_message("He's getting his breath back.  %d seconds." % ceili(horn_t), 1.4)
		return
	horn_t = BLOWN
	main.play_sfx("bellow")
	var p: Node3D = main.player
	var way: Vector3 = ((foe.global_position - p.global_position) * Vector3(1, 0, 1)).normalized()
	if way.length() < 0.5:
		way = p.facing
	var s := SteedScript.new()
	main.add_child(s)
	s.global_position = p.global_position - way * 9.0 + way.cross(Vector3.UP) * 1.2
	way = ((foe.global_position - s.global_position) * Vector3(1, 0, 1)).normalized()
	s.rotation.y = atan2(-way.x, -way.z)
	s.go_through(main, way)


func _process(delta: float) -> void:
	whistle_t = maxf(whistle_t - delta, 0.0)
	horn_t = maxf(horn_t - delta, 0.0)
	var p: Node3D = main.player
	if Input.is_action_just_pressed("whistle") and main.state == "play" and not p.in_boat:
		whistle()
	if p.riding and (p.swimming or not can_call(true)):
		p.get_down()
		if p.swimming:
			main.hud.show_message("He doesn't do water. He'd like you to know it's a choice.", 2.5)
	if sitting != null:
		sitting.visible = not p.riding and p.global_position.distance_to(sitting.global_position) < 160.0
	var far := Vector2(p.global_position.x - POS.x, p.global_position.z - POS.z).length()
	if far > 150.0:
		return
	if goats.is_empty() or main.state != "play":
		return
	# Anybody who's followed you as far as the gate goes in of their own accord.
	for id in goats:
		var g: Node3D = goats[id]
		if g.state == "follow" and Vector2(g.global_position.x - POS.x - PEN.x, g.global_position.z - POS.z - PEN.y).length() < 6.4:
			_in_you_go(g)
			break
	var off := p.global_position - ring_middle()
	var near := Vector2(off.x, off.z).length()
	if called and not beaten and laird == null and near < 6.5 and absf(off.y) < 3.0 and p.is_on_floor() and p.health > 0:
		_rouse()
	elif not called and not warned and near < 9.0:
		warned = true
		main.hud.toast("A ring of stones, and the grass in the middle all trodden flat. Something's been pacing.", "quest", 5.0)


func pack() -> Dictionary:
	return {"met": met, "home": home, "beaten": beaten, "horn": horn, "rent": rent.pack()}


func unpack(d: Dictionary) -> void:
	met = bool(d.get("met", false))
	home = Array(d.get("home", [])).filter(func(id): return HERD.any(func(h): return h.id == id))
	beaten = bool(d.get("beaten", false))
	called = home.size() == HERD.size()
	main.laird_beaten = beaten
	horn = bool(d.get("horn", false))
	var r: Variant = d.get("rent", {})
	rent.unpack(r if typeof(r) == TYPE_DICTIONARY else {})
