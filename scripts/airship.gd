extends Node3D
## The Overhang: a Redsail ship slung between two very large bags of hot air. You get to her in the
## Up. Her guns are set for your height, not for you, so keep changing it. Come down on her deck and
## there's a crew to see to, and then her commander, who's been up here eleven years and hates it.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Bunting = preload("res://scripts/bunting.gd")
const DressScript = preload("res://scripts/dress.gd")
const Fighter = preload("res://scripts/fighter.gd")
const FlakScript = preload("res://scripts/flakgun.gd")
const RaidScript = preload("res://scripts/raidballoon.gd")
const LoftScript = preload("res://scripts/loft.gd")
const PirateScript = preload("res://scripts/pirate.gd")
const MusketeerScript = preload("res://scripts/musketeer.gd")

const ALT := 72.0
const ROUND := Vector2(68.0, 112.0)          # the beat she walks, out east
const MIDDLE := Vector3(126.0, 0.0, 6.0)
const HALF := Vector2(3.95, 13.2)            # the deck, out from its middle
const FORE := -13.2
const AFT := 7.7                             # where the step up to the quarterdeck is
const BAG_X := 9.1
const BAG_R := 4.3
const BAG_L := 20.0
const DANGER := 6
const FUSE := 2.1
const BLAST := 6.2
const PAY := 360
const PAINT := {3: Color(0.60, 0.46, 0.34), 4: Color(0.32, 0.20, 0.17), 5: Color(1.0, 0.62, 0.26, 1.4), 7: Color(0.22, 0.20, 0.30), 8: Color(0.95, 0.72, 0.30), 11: Color(0.24, 0.24, 0.30)}
const CLOTH := [Color(0.76, 0.17, 0.15), Color(0.93, 0.87, 0.74), Color(0.76, 0.17, 0.15), Color(0.93, 0.87, 0.74), Color(0.24, 0.20, 0.29)]
const TEMPLE := Vector3(-60.0, 0.0, 100.0)   # the only thing out there that's nearly as high as she is
const KNOTS := 13.0
const ROUNDS := "Just round and round"
const ATTIC := "The Attic"
const STANDS_OFF := Vector3(0, 0, 54)      # as near to it as Nev likes to go
const RAID_AFTER := 14.0         # seconds under way before anybody comes for her
const HELM := ["\"I'm Nev. That up the front's Nev as well. Where to?\"", "\"We'd have gone home, only we've not got one. This is nice, though. Where to?\"", "\"HE never let us go anywhere. Where to?\"",
	"\"Is it right you just WALKED up to him? With a sword? Anyway. Where to?\""]
const SHOUTS := ["\"Who's THAT? Who's on my SHIP? Is it still level?\"", "\"Don't run! You'll make it SWING!\"", "\"Don't lean on ANYTHING!\"", "\"Is anybody holding the WHEEL?\""]

var main: Node
var built := false
var beaten := false
var seen := false
var clean := false             # came through her guns without a scratch
var scorched := false
var phase := "watch"           # watch, crew, duel, won
var lap := 0.0
var going := 1.0               # how fast she's under way, of all she can do
var guns: Array = []
var flak_t := 2.0
var turn := 0
var shots := 0
var bursts: Array = []         # [where, how long it's got, what shows it, the shell, where from]
var foes: Array = []
var loft: Node3D
var gone := 0.0                # how long you've been off her
var called := 0.0
var been := false              # you were stood on her a moment ago
var lean := 0.0                # how far over the deck is
var lean_t := 0.0
var lean_side := 1.0
var barrels: Array = []
var fans: Array = []
var door: Node3D
var stove: CPUParticles3D
var berth: Node3D              # where the Up waits for you
var glow: Array = []
var t := 0.0
# Once she's yours.
var course := {}               # to, and name
var v := 0.0
var crew: Array = []
var helm := {}
var raids := 0                 # seen off, so far
var raid_day := -1             # the last morning they tried
var under_way := 0.0
var wave := 0
var waves := 0
var wave_wait := 0.0
var popped := 0


func _ready() -> void:
	add_to_group("airships")
	lap = 1.9
	_follow(0.0)


func there() -> bool:
	return main.balloon.owned and main.balloon.spoke and main.flagship_beaten and main.sky_cleared or beaten


# ---------------------------------------------------------------- what she's made of

func _make() -> void:
	built = true
	var body := StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	main._collider(body, Vector3(0, -2.1, -0.2), main._box_shape(Vector3(8.6, 4.2, 28.0)))
	main._collider(body, Vector3(0, 0.4, 10.75), main._box_shape(Vector3(8.6, 0.8, 5.9)))
	for side in [-1.0, 1.0]:
		main._collider(body, Vector3(4.18 * side, 0.55, -2.7), main._box_shape(Vector3(0.24, 1.1, 21.8)))
		main._collider(body, Vector3(4.18 * side, 1.35, 10.9), main._box_shape(Vector3(0.24, 1.1, 5.6)))
	main._collider(body, Vector3(0, 0.55, -13.6), main._box_shape(Vector3(8.6, 1.1, 0.24)))
	main._collider(body, Vector3(0, 1.35, 13.75), main._box_shape(Vector3(8.6, 1.1, 0.24)))
	# The Maw's sister, or she was, before somebody had an idea.
	var hull := Node3D.new()
	hull.scale = Vector3(1.35, 1.0, 1.25)
	add_child(hull)
	var wood := Color(0.34, 0.21, 0.20)
	for q in [["galleon_hull", wood], ["galleon_band", Color(0.24, 0.21, 0.32)], ["galleon_rail", wood.lightened(0.07)]]:
		Toon.add(hull, Toon.model(q[0]), q[1], Vector3(0, -2.3, -1.6), Vector3.ZERO, Vector3(7.0, 4.6, 27.0)).visibility_range_end = 0.0
	for q in [["maw_trim", Vector3.ZERO, 1.0], ["maw_deck", Vector3.ZERO, 1.0], ["maw_stern", Vector3(0, 0, 11.86), 2.3]]:
		var mi: MeshInstance3D = Beasts._scenery(hull, "isle", DressScript.BASE, q[0], q[1], 0.0, q[2], PAINT)
		if q[0] == "maw_deck":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1.0, 1.0]:
		_bag(body, side)
	_wheelhouse(body)
	_rig_out()
	for q in [Vector3(-BAG_X, -0.86, -8.5), Vector3(BAG_X, -0.86, -8.5), Vector3(-BAG_X, -0.86, 7.0), Vector3(BAG_X, -0.86, 7.0)]:
		var g := FlakScript.new()
		g.main = main
		g.ship = self
		g.position = q
		add_child(g)
		guns.append(g)
	berth = Node3D.new()
	berth.position = Vector3(0, 0.75, 16.3)
	add_child(berth)
	main.add_interactable(to_global(Vector3(0, 0.8, 12.6)), 2.7, "E  Back in the Up", _leave, func(): return _moored() and phase != "duel")
	set_meta("hop", main.interactables.back())


static func _profile(k: float) -> float:
	## How fat a bag is, k from its nose (-1) to its tail (1).
	return BAG_R * pow(maxf(1.0 - pow(absf(k), 2.7), 0.0), 0.5) * (1.0 - 0.10 * maxf(k, 0.0))


func _bag(body: StaticBody3D, side: float) -> void:
	var at := Vector3(BAG_X * side, -5.2, 0.6)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := RandomNumberGenerator.new()
	g.seed = 40 + int(side)
	var gores := 10
	var cols := 5
	var rows := 22
	var p := func(row: int, col: int) -> Vector3:
		var k := -1.0 + 2.0 * float(row) / rows
		k = signf(k) * pow(absf(k), 0.82)
		var a := TAU * float(col) / (gores * cols)
		var r := _profile(k) * (1.0 + 0.045 * sin(float(col % cols) / cols * PI))
		return Vector3(sin(a) * r, cos(a) * r, k * BAG_L)
	for i in gores:
		for row in rows:
			var tint: Color = CLOTH[i % 2]
			if row <= 1 or row >= rows - 2:
				tint = CLOTH[4]
			elif g.randf() < 0.05:
				tint = [Color(0.62, 0.30, 0.22), Color(0.84, 0.70, 0.50), Color(0.30, 0.26, 0.36)][g.randi() % 3]
			tint = tint.darkened(g.randf() * 0.05)
			for c in cols:
				var col := i * cols + c
				var q := [p.call(row, col), p.call(row + 1, col), p.call(row + 1, col + 1), p.call(row, col + 1)]
				var seam := tint.darkened(0.16) if c == 0 else tint
				st.set_color(Color(seam.r, seam.g, seam.b, 1.0))
				for tri in [[0, 1, 2], [0, 2, 3]]:
					for n in tri:
						var v: Vector3 = q[n]
						st.set_normal(Vector3(v.x, v.y, v.z * 0.12).normalized() if absf(v.z) < BAG_L * 0.9 else v.normalized())
						st.add_vertex(v)
	var bag := MeshInstance3D.new()
	bag.mesh = st.commit()
	bag.position = at
	var skin: ShaderMaterial = main.balloon._paint()
	skin.set_shader_parameter("emission_color", Color(1.0, 0.55, 0.30, 0.04))
	bag.material_override = skin
	glow.append(skin)
	add_child(bag)
	var pts := PackedVector3Array()
	for row in 13:
		var k := -1.0 + row / 6.0
		for i in 12:
			var a := i * TAU / 12.0
			pts.append(Vector3(sin(a) * _profile(k), cos(a) * _profile(k), k * BAG_L))
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	main._collider(body, at, sh)
	# She's got her eyes shut. They painted them that way because he asked.
	for s in [-1.0, 1.0]:
		var lid := []
		for k in 8:
			var b := PI + PI * k / 7.0
			lid.append(Vector2(s * 1.12 + cos(b) * 0.72, 0.72 + sin(b) * 0.52))
		_paint_line(at, lid, 0.17)
		for k in 3:
			var b2 := PI + PI * (k + 0.9) / 3.8
			_paint_line(at, [Vector2(s * 1.12 + cos(b2) * 0.74, 0.72 + sin(b2) * 0.54), Vector2(s * 1.12 + cos(b2) * 1.02, 0.72 + sin(b2) * 0.86)], 0.12)
		_paint_line(at, [Vector2(s * 0.42, 1.78), Vector2(s * 1.0, 1.72), Vector2(s * 1.55, 1.42)], 0.20)
	var gulp := []
	for k in 9:
		gulp.append(Vector2(-0.8 + 0.2 * k, -1.02 + 0.10 * (1.0 if k % 2 else -1.0)))
	_paint_line(at, gulp, 0.15)
	for z in [-13.4, -8.0, -2.6, 2.8, 8.2, 13.2]:
		var band := Toon.add(self, Toon.torus(0.985, 1.022, 48, 6), Color(0.52, 0.38, 0.26), at + Vector3(0, 0, z), Vector3(90, 0, 0), Vector3.ONE * _profile(z / BAG_L) * 1.05)
		band.scale.y *= 1.6
		band.visibility_range_end = 0.0
	# Struts, straps, fins and a fan at the back of each.
	for z in [-11.0, -4.2, 2.6, 9.4]:
		var inner := Vector3(4.25 * side, -1.3, z)
		var outer := Vector3((BAG_X - 0.6) * side, -1.0, z)
		_beam(inner + Vector3(0, -1.6, 0), at + Vector3(-BAG_R * 0.72 * side, 0.4, z - 0.6), 0.16, Color(0.40, 0.27, 0.20))
		_beam(inner, outer, 0.10, Color(0.40, 0.27, 0.20))
	for up in [Vector3(0, 1, 0), Vector3(side, 0, 0), Vector3(0, -1, 0)]:
		var fin := MeshInstance3D.new()
		var ft := SurfaceTool.new()
		ft.begin(Mesh.PRIMITIVE_TRIANGLES)
		var root: float = BAG_R * 0.55
		var f := [up * root + Vector3(0, 0, -4.2), up * (root + 3.1) + Vector3(0, 0, 0.2), up * (root + 2.6) + Vector3(0, 0, 2.4), up * 0.5 + Vector3(0, 0, 1.4)]
		ft.set_color(CLOTH[4])
		for tri in [[0, 1, 2], [0, 2, 3]]:
			for n in tri:
				ft.set_normal(up.cross(Vector3.BACK).normalized())
				ft.add_vertex(f[n])
		fin.mesh = ft.commit()
		fin.material_override = main.balloon._paint()
		fin.position = at + Vector3(0, 0, BAG_L - 3.4)
		add_child(fin)
		_beam(fin.position + f[0], fin.position + f[1], 0.09, Color(0.86, 0.62, 0.28))
		_beam(fin.position + f[1], fin.position + f[2], 0.09, Color(0.86, 0.62, 0.28))
	var fan := Node3D.new()
	fan.position = at + Vector3(0, 0, BAG_L + 0.5)
	add_child(fan)
	Toon.add(fan, Toon.cyl(0.34, 0.5, 1.3, 14), Color(0.30, 0.29, 0.34), Vector3.ZERO, Vector3(90, 0, 0))
	for k in 4:
		var blade := Toon.add(fan, Toon.box(Vector3(0.62, 2.3, 0.10)), Color(0.80, 0.56, 0.32), Vector3.ZERO)
		blade.transform = Transform3D(Basis(Vector3.BACK, k * PI * 0.5) * Basis(Vector3.UP, 0.42), Basis(Vector3.BACK, k * PI * 0.5) * Vector3(0, 1.35, 0.45))
		blade.material_override = Toon.mat_surface(Color(0.80, 0.56, 0.32), 4)
	Toon.add(fan, Toon.sphere(0.36, 14, 8), Color(0.92, 0.68, 0.28), Vector3(0, 0, 0.72))
	fans.append(fan)


func _paint_line(at: Vector3, pts: Array, wide: float) -> void:
	## A brush stroke on the front of a bag, given as you'd see it from dead ahead.
	var on := func(q: Vector2) -> Vector3:
		var r := minf(q.length() / BAG_R, 0.99)
		return Vector3(q.x, q.y, -pow(1.0 - r * r, 1.0 / 2.7) * BAG_L)
	for i in pts.size() - 1:
		var a: Vector3 = on.call(pts[i])
		var b: Vector3 = on.call(pts[i + 1])
		var mid: Vector3 = on.call((pts[i] + pts[i + 1]) * 0.5)
		var dx: Vector3 = on.call((pts[i] + pts[i + 1]) * 0.5 + Vector2(0.05, 0)) - mid
		var dy: Vector3 = on.call((pts[i] + pts[i + 1]) * 0.5 + Vector2(0, 0.05)) - mid
		var n := dy.cross(dx).normalized()
		var along := (b - a).normalized()
		var mi := Toon.add(self, Toon.box(Vector3(1, 1, 1)), Color(0.95, 0.88, 0.74), at + mid + n * 0.03)
		mi.basis = Basis(along * (a.distance_to(b) + wide * 0.55), n.cross(along).normalized() * wide, n * 0.10)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _beam(a: Vector3, b: Vector3, r: float, c: Color) -> MeshInstance3D:
	var mi := Toon.add(self, Toon.cyl(r, r, a.distance_to(b), 7), c, (a + b) * 0.5)
	mi.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized())) if absf((b - a).normalized().y) < 0.999 else Basis()
	return mi


func _wheelhouse(body: StaticBody3D) -> void:
	## As far from any edge as it could be put. No windows on the sides. He was firm about that.
	var at := Vector3(0, 0.8, 11.4)
	var wood := Color(0.46, 0.30, 0.22)
	Toon.add(self, Toon.box(Vector3(3.3, 2.3, 2.7)), wood, at + Vector3(0, 1.15, 0)).material_override = Toon.mat_surface(wood, 4)
	main._collider(body, at + Vector3(0, 1.3, 0), main._box_shape(Vector3(3.4, 2.6, 2.8)))
	for s in [-1.0, 1.0]:
		for z in [-1.35, 1.35]:
			Toon.add(self, Toon.box(Vector3(0.24, 2.5, 0.24)), wood.darkened(0.3), at + Vector3(1.62 * s, 1.22, z))
		var slope := Toon.add(self, Toon.box(Vector3(2.15, 0.16, 3.3)), Color(0.24, 0.21, 0.32), at + Vector3(0.95 * s, 2.72, 0), Vector3(0, 0, -24.0 * s))
		slope.material_override = Toon.mat_surface(Color(0.24, 0.21, 0.32), 4)
	Toon.add(self, Toon.cyl(0.11, 0.11, 3.4, 8), Color(0.92, 0.68, 0.28), at + Vector3(0, 3.12, 0), Vector3(90, 0, 0))
	door = Node3D.new()
	door.position = at + Vector3(-0.55, 0, -1.38)
	add_child(door)
	Toon.add(door, Toon.box(Vector3(1.1, 1.95, 0.12)), Color(0.72, 0.18, 0.16), Vector3(0.55, 0.98, 0))
	for k in 3:
		Toon.add(door, Toon.box(Vector3(1.06, 0.10, 0.05)), Color(0.24, 0.24, 0.30), Vector3(0.55, 0.40 + 0.55 * k, -0.08))
	Toon.add(door, Toon.sphere(0.08, 10, 6), Color(0.95, 0.72, 0.30), Vector3(0.95, 0.95, -0.12))
	var card := Label3D.new()
	card.text = "THIS WAY IS DOWN.\nDO NOT GO THIS WAY."
	card.font = preload("res://fonts/PirataOne-Regular.ttf")
	card.font_size = 40
	card.pixel_size = 0.0040
	card.modulate = Color(0.20, 0.13, 0.10)
	card.outline_size = 0
	card.position = Vector3(0, 1.42, 13.58)
	card.rotation.y = PI
	add_child(card)
	Toon.add(self, Toon.box(Vector3(1.5, 0.52, 0.05)), Color(0.90, 0.82, 0.64), Vector3(0, 1.42, 13.64))
	var plate := Label3D.new()
	plate.text = "OVERHANG"
	plate.font = preload("res://fonts/PirataOne-Regular.ttf")
	plate.font_size = 96
	plate.pixel_size = 0.0072
	plate.modulate = Color(1.0, 0.80, 0.36)
	plate.outline_modulate = Color(0.16, 0.05, 0.04)
	plate.outline_size = 18
	plate.position = Vector3(0, 0.99, 15.28)
	add_child(plate)
	# The wheel's out front, with a seat, a blanket and a bucket.
	var wheel := Node3D.new()
	wheel.position = Vector3(0, 0.8, 8.55)
	add_child(wheel)
	Toon.add(wheel, Toon.box(Vector3(0.34, 0.9, 0.34)), wood.darkened(0.2), Vector3(0, 0.45, 0))
	Toon.add(wheel, Toon.torus(0.44, 0.56, 24, 8), Color(0.60, 0.40, 0.26), Vector3(0, 1.1, 0.24), Vector3(90, 0, 0))
	for k in 4:
		Toon.add(wheel, Toon.cyl(0.035, 0.035, 1.45, 6), Color(0.70, 0.50, 0.32), Vector3(0, 1.1, 0.24), Vector3(0, 0, 45.0 * k))
	# Boilers, one each side of him, and a great deal of smoke.
	for s in [-1.0, 1.0]:
		var b := at + Vector3(2.75 * s, 0, 0.5)
		Toon.add(self, Toon.cyl(0.62, 0.70, 1.7, 16), Color(0.72, 0.42, 0.28), b + Vector3(0, 0.85, 0))
		Toon.add(self, Toon.sphere(0.62, 16, 8), Color(0.80, 0.50, 0.32), b + Vector3(0, 1.7, 0), Vector3.ZERO, Vector3(1, 0.55, 1))
		for y in [0.35, 1.25]:
			Toon.add(self, Toon.torus(0.60, 0.74, 20, 6), Color(0.92, 0.70, 0.32), b + Vector3(0, y, 0))
		Toon.add(self, Toon.cyl(0.20, 0.24, 2.3, 12), Color(0.24, 0.23, 0.28), b + Vector3(0, 3.0, 0))
		Toon.add(self, Toon.cyl(0.32, 0.22, 0.30, 12), Color(0.24, 0.23, 0.28), b + Vector3(0, 4.2, 0))
		var hatch := Toon.add(self, Toon.box(Vector3(0.44, 0.36, 0.06)), Color.WHITE, b + Vector3(0, 0.72, -0.68))
		hatch.material_override = Toon.unshaded(Color(1.0, 0.62, 0.22))
		main._collider(body, b + Vector3(0, 1.0, 0), main._cyl_shape(0.72, 2.2))
	stove = CPUParticles3D.new()
	stove.amount = 26
	stove.lifetime = 3.6
	stove.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	stove.emission_points = PackedVector3Array([Vector3(-2.75, 0, 0), Vector3(2.75, 0, 0)])
	stove.position = at + Vector3(0, 4.5, 0.5)
	stove.direction = Vector3(0, 1, 0.5)
	stove.spread = 12.0
	stove.gravity = Vector3(0, 0.5, 1.2)
	stove.initial_velocity_min = 1.6
	stove.initial_velocity_max = 2.8
	stove.scale_amount_min = 0.7
	stove.scale_amount_max = 2.0
	var q := QuadMesh.new()
	q.size = Vector2(1.3, 1.3)
	q.material = Toon.soft(Color(0.30, 0.28, 0.32, 0.36))
	stove.mesh = q
	add_child(stove)


func _rig_out() -> void:
	## Two short masts with lamps, a great deal of string, and no sails at all.
	var pole := Color(0.38, 0.25, 0.18)
	var tops := []
	for z in [-14.9, 8.2]:
		for s in ([0.0] if z < 0.0 else [-1.0, 1.0]):
			var foot := Vector3(4.0 * s, 0.0 if z < 0.0 else 0.8, z)
			var h := 5.4 if z < 0.0 else 4.6
			Toon.add(self, Toon.cyl(0.10, 0.15, h, 8), pole, foot + Vector3(0, h * 0.5, 0))
			tops.append(foot + Vector3(0, h - 0.2, 0))
	Toon.flag(self, Vector2(2.6, 1.4), Color(0.12, 0.10, 0.13), tops[0] + Vector3(0, 0.9, 0.05), -90.0, Color(0.95, 0.9, 0.8), 1, Color(0.12, 0.1, 0.13), 0.0, 0.25)
	Toon.add(self, Toon.cyl(0.05, 0.08, 1.6, 6), pole, tops[0] + Vector3(0, 0.8, 0))
	var bits := [CLOTH[0], CLOTH[1], CLOTH[4]]
	for s in [1, 2]:
		Bunting.string(self, tops[0], tops[s], 1.1, bits, Vector2(0.62, 0.58), 0.34, 0.8, 9 + s)
	for q in tops:
		var lan := Node3D.new()
		lan.position = q + Vector3(0, -0.9, 0.35)
		lan.scale = Vector3.ONE * 1.3
		add_child(lan)
		Toon.add(lan, Toon.model("lantern_frame"), Color(0.18, 0.18, 0.2))
		Toon.add(lan, Toon.model("lantern_glass"), Color(1.0, 0.66, 0.3)).material_override = Toon.unshaded(Color(1.0, 0.70, 0.34))
	# Everything that can be tied down is, twice.
	for p in [Vector3(3.45, 0, -12.4), Vector3(-3.45, 0, -12.4), Vector3(3.45, 0, 6.9), Vector3(-3.5, 0, 6.9)]:
		Beasts._scenery(self, "isle", DressScript.BASE, "rope_coil", p + Vector3(0, 0.02, 0), p.z, 0.8, PAINT)
	for p in [Vector3(3.5, 0, -9.0), Vector3(-3.5, 0, 1.4)]:
		Beasts._scenery(self, "isle", DressScript.BASE, "shot_stack", p + Vector3(0, 0.02, 0), PI * 0.5 * signf(p.x), 0.5, PAINT)


# ---------------------------------------------------------------- where she is

func _at(a: float) -> Vector3:
	return MIDDLE + Vector3(cos(a) * ROUND.x, ALT, sin(a) * ROUND.y)


func _follow(delta: float) -> void:
	var step := Vector2(sin(lap) * ROUND.x, cos(lap) * ROUND.y).length()
	lap = fmod(lap + 3.4 * going * delta / step, TAU)
	var here := _at(lap)
	var ahead := _at(lap + 0.02) - here
	global_position = here
	rotation = Vector3(0, atan2(-ahead.x, -ahead.z), 0)


func on_deck(slack := 0.0) -> bool:
	var l := to_local(main.player.global_position)
	return absf(l.x) < 4.4 + slack and l.z > -14.0 - slack and l.z < 14.0 + slack and l.y > -0.7 - slack and l.y < 7.0 + slack


func aboard() -> bool:
	## Anywhere on her, bags and all.
	var l := to_local(main.player.global_position)
	return absf(l.x) < 16.0 and absf(l.z) < 23.0 and l.y > -13.0 and l.y < 16.0


func _moored() -> bool:
	return berth != null and not main.balloon.going and main.balloon.global_position.distance_to(berth.global_position) < 1.0


func _moor() -> void:
	## It drifts round to the stern and waits there, looking innocent.
	var b: Node3D = main.balloon
	b.adrift = 0.0
	b.overboard = false
	b.landed = true
	b.v = Vector3.ZERO
	b.settle = 0.5
	b.global_position = berth.global_position


func _leave() -> void:
	main.player.velocity = Vector3.ZERO
	main.balloon._get_in()
	main.balloon.landed = true


func _process(delta: float) -> void:
	if not there():
		visible = false
		return
	if not built:
		_make()
	visible = true
	t += delta
	var p: Node3D = main.player
	var flat := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
	var up: bool = p.global_position.y > 18.0 and not main.in_cave and flat < 150.0
	# She heaves to when somebody comes for her. He likes to see trouble from a standstill.
	if not beaten:
		going = move_toward(going, 0.0 if up else 1.0, delta * 0.4)
	if beaten:
		going = v / KNOTS
	elif going > 0.0 and not aboard():
		_follow(delta)
	for f in fans:
		f.rotation.z += delta * (2.2 + 7.0 * going)
	var close: bool = p.global_position.distance_to(global_position) < 260.0
	stove.emitting = close
	for m in glow:
		m.set_shader_parameter("emission_color", Color(1.0, 0.55, 0.30, 0.04 + 0.16 * main.night + 0.02 * sin(t * 2.3)))
	get_meta("hop").pos = to_global(Vector3(0, 0.8, 12.6))
	door.rotation.y = lerp_angle(door.rotation.y, 1.9 if phase in ["duel", "won"] else 0.0, clampf(4.0 * delta, 0.0, 1.0))


func _physics_process(delta: float) -> void:
	if not built or main.in_cave:
		return
	_run_bursts(delta)
	if beaten:
		_sail(delta)
	if main.state != "play":
		return
	_bounce()
	_run_lean(delta)
	var p: CharacterBody3D = main.player
	var near: float = p.global_position.distance_to(global_position)
	if near > 200.0:
		if phase == "watch" and guns.any(func(g): return g.dead) and near > 260.0 and not beaten:
			for g in guns:
				g.mend()
		return
	if not seen and near < 120.0 and p.global_position.y > 22.0:
		seen = true
		main.play_sfx("horn")
		main.hud.show_message("THE OVERHANG, Redsail airship.\nHer guns are set for your height. Keep changing it!", 5.0)
		main.save_game()
	var on := on_deck()
	match phase:
		"watch":
			_flak(delta)
			if on and p.is_on_floor():
				if not main.balloon.going:
					_moor()
				if beaten:
					phase = "won"
				else:
					_beat_to_quarters()
		"crew":
			called -= delta
			if called <= 0.0:
				called = 7.0
				main.crew.subs.line("Loft", SHOUTS[randi() % SHOUTS.size()])
			foes = foes.filter(func(e): return is_instance_valid(e) and not e.dead)
			for e in foes:
				if to_local(e.global_position).y < -7.0:
					e.hit(Vector3.DOWN, 99)
			if foes.is_empty():
				_call_loft()
		"won":
			if not aboard():
				phase = "watch"
			elif v > 6.0 and main.day_count != raid_day:
				under_way += delta
				if under_way > RAID_AFTER:
					_raid()
		"raid":
			_run_raid(delta)
	if on and p.is_on_floor() and not main.balloon.going and not _moored():
		_moor()
	if phase in ["crew", "duel", "raid"]:
		gone = 0.0 if aboard() and p.cart == null else gone + delta
		if gone > 2.5 or p.health <= 0:
			_stand_easy()
	if on and p.is_on_floor():
		been = true
	elif been and not aboard() and p.cart == null:
		been = false
		main.balloon.overboard = true      # over the side: your boat had better come round


func _bounce() -> void:
	## There's a great deal of hot air in there, and it doesn't care to be stood on.
	var p: CharacterBody3D = main.player
	if not p.is_on_floor() or p.cart != null:
		return
	var l := to_local(p.global_position)
	if absf(l.x) < 4.5 or absf(l.x) > BAG_X + BAG_R or absf(l.z) > BAG_L + 1.0 or l.y > -0.4 or l.y < -11.0:
		return
	p.velocity.y = sqrt(2.0 * 24.0 * (3.1 - l.y))
	if absf(l.x) > BAG_X + 1.4:
		# And it's got a side it'd rather you came down on.
		p.knock = global_transform.basis.x * -signf(l.x) * 7.0
	main.play_sfx("pop")
	main.play_sfx("whirr")
	main.spawn_burst(p.global_position, Color(0.95, 0.88, 0.74), 8, 0.14)


# ---------------------------------------------------------------- her guns

func _flak(delta: float) -> void:
	var b: Node3D = main.balloon
	if beaten or not b.going or b.landed or on_deck(6.0):
		return
	var up := guns.filter(func(g): return not g.dead)
	var away: float = b.global_position.distance_to(global_position)
	if up.is_empty() or away > 118.0:
		return
	flak_t -= delta
	if flak_t > 0.0:
		return
	flak_t = 1.25 + 0.55 * (4 - up.size()) + randf() * 0.4
	turn += 1
	shots += 1
	var g: Node3D = up[turn % up.size()]
	var at: Vector3 = b.global_position + Vector3(b.v.x, b.v.y * 0.35, b.v.z) * FUSE * 0.92 + Vector3(randf_range(-1.6, 1.6), 1.4 + randf_range(-1.0, 1.0), randf_range(-1.6, 1.6))
	g.fire(at)
	_burst_at(at, g.muzzle())


func _burst_at(at: Vector3, from: Vector3) -> void:
	var ball := MeshInstance3D.new()
	ball.mesh = Toon.sphere(1.0, 22, 12)
	ball.material_override = Toon.unshaded(Color(1.0, 0.22, 0.12, 0.10), true)
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(ball)
	ball.global_position = at
	ball.scale = Vector3.ONE * BLAST
	var core := MeshInstance3D.new()
	core.mesh = ball.mesh
	core.material_override = Toon.unshaded(Color(1.0, 0.55, 0.18, 0.22), true)
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ball.add_child(core)
	var shell := Toon.add(main, Toon.sphere(0.30, 10, 6), Color(0.14, 0.13, 0.16))
	shell.global_position = from
	bursts.append({"at": at, "t": FUSE, "ball": ball, "core": core, "shell": shell, "from": from})
	main.play_sfx("tick")


func _run_bursts(delta: float) -> void:
	for q in bursts:
		q.t -= delta
		var k: float = clampf(1.0 - q.t / FUSE, 0.0, 1.0)
		q.core.scale = Vector3.ONE * maxf(k, 0.02)
		q.ball.material_override.albedo_color.a = 0.07 + 0.10 * k + (0.08 if k > 0.7 and fmod(q.t, 0.16) < 0.08 else 0.0)
		q.shell.global_position = q.from.lerp(q.at, k) + Vector3.UP * sin(k * PI) * 7.0
		if q.t <= 0.0:
			_go_off(q)
	bursts = bursts.filter(func(q): return q.t > 0.0)


func _go_off(q: Dictionary) -> void:
	q.ball.queue_free()
	q.shell.queue_free()
	FX.fireball(main, q.at, 2.4)
	FX.smoke(main, q.at, 2.6, 9, Color(0.16, 0.14, 0.18))
	FX.sparks(main, q.at, Color(1.0, 0.72, 0.36), 16, 0.22)
	main.play_sfx("boom")
	var b: Node3D = main.balloon
	var d: Vector3 = b.global_position + Vector3(0, 1.4, 0) - q.at
	var far := d.length()
	if far < 40.0:
		main.shake_camera(clampf(0.5 - far * 0.012, 0.05, 0.4))
	if b.going and not b.landed and far < BLAST:
		scorched = true
		main.player.take_damage(2, d.normalized() if far > 0.2 else Vector3.UP, true)
		main.hurt_by = "airship"
		b.v += d.normalized() * 8.0 if far > 0.2 else Vector3.UP * 8.0


func on_gun_lost(g: Node3D) -> void:
	main.glass += 20
	main.play_sfx("chime")
	var left := guns.filter(func(x): return not x.dead).size()
	main.hud.show_message("One gun down. %d to go.  (+20 doubloons)" % left if left > 0 else "Her guns are out!  (+20 doubloons)\nCome down on the deck. Mind his flowerbox.", 3.0)


# ---------------------------------------------------------------- on deck

func _enlist(e: Node3D, at: Vector3, room := 9.0) -> void:
	e.main = main
	e.home = to_global(Vector3(0, 0.1, clampf(at.z, -9.0, 4.0)))
	e.home_radius = room
	e.position = to_global(at)
	e.set_meta("danger", DANGER)
	e.add_to_group("always_awake")
	main.add_child.call_deferred(e)
	foes.append(e)


func _beat_to_quarters() -> void:
	if not scorched and shots > 0:
		clean = true
	scorched = false
	shots = 0
	phase = "crew"
	gone = 0.0
	called = 1.2
	foes = []
	main.play_sfx("bell")
	main.hud.show_message("\"BOARDERS! From ABOVE! That's not even a DIRECTION!\"", 3.0)
	var l := to_local(main.player.global_position)
	var far := -1.0 if l.z > -2.0 else 1.0
	for i in 5:
		var e: Node3D = MusketeerScript.new() if i == 2 else main.STRAY_SCRIPTS.monkey.new() if i == 4 else PirateScript.new()
		var z := clampf(l.z + far * (5.0 + i * 1.3), -11.5, 6.0)
		_enlist(e, Vector3([-2.4, 2.4, 0.0, -1.4, 1.6][i], 0.3, z))


func _call_loft() -> void:
	phase = "duel"
	gone = 0.0
	foes = []
	loft = LoftScript.new()
	loft.main = main
	loft.ship = self
	add_child(loft)
	loft.position = Vector3(0, 0.9, 9.2)
	main.play_sfx("clang")
	if main.might.told("loft"):
		main.open_dialog("Air Commodore Loft", ["\"Right. RIGHT. That was my whole watch, that was. Stay THERE. In the MIDDLE. That's the good part, the middle.\"",
			"\"Eleven years I've been up here. They said it was a promotion. They said, 'You'll be going up in the world.' I thought it was a DESK.\"",
			"\"I've not looked over the edge once and I'll not start for you.\""])


func call_hands() -> void:
	for x in [-2.6, 2.6]:
		_enlist(PirateScript.new(), Vector3(x, 0.4, -10.0))


func _stand_easy() -> void:
	## You've gone, one way or another. They'll be ready next time. They'll say they were.
	if phase == "raid":
		for b in get_tree().get_nodes_in_group("raidballoons"):
			b.queue_free()
		if main.player.health > 0:
			main.hud.show_message("\"We saw them off! Without you! Both of us! It was mostly the other Nev!\"", 3.5)
	if phase == "duel" and main.player.health > 0:
		main.hud.show_message("\"And STAY down there! Actually, what's it like? Is it nice?\"", 3.5)
	for e in foes:
		if is_instance_valid(e) and not e.dead:
			e.dead = true
			e.queue_free()
	foes = []
	if is_instance_valid(loft):
		loft.clear()
		loft.queue_free()
		main.hud.set_boss("", 0.0)
	loft = null
	_level()
	phase = "watch"
	gone = 0.0


func heel() -> void:
	## Hard over. Everything not tied down goes to the low side, him included.
	if lean_t > 0.0:
		return
	lean_t = 4.6
	lean_side = -1.0 if randf() < 0.5 else 1.0
	main.play_sfx("horn")
	main.hud.show_message("HOLD ON!  She's going over to %s!" % ("starboard" if lean_side > 0.0 else "port"), 1.6)


func heeling() -> bool:
	return lean > 0.55


func low_side() -> Vector3:
	return global_transform.basis.x * lean_side


func _level() -> void:
	lean_t = 0.0
	lean = 0.0
	main.cam_rig.roll = 0.0
	for b in barrels:
		b.node.queue_free()
	barrels = []


func _run_lean(delta: float) -> void:
	if lean_t > 0.0:
		var was := lean_t
		lean_t -= delta
		if was > 3.5 and lean_t <= 3.5:
			_loose()
	lean = move_toward(lean, 1.0 if lean_t > 0.9 and lean_t < 4.0 else 0.0, delta * 1.5)
	if lean > 0.0 or main.cam_rig.roll != 0.0:
		# The horizon goes, not the ship: your feet are on the ship.
		var right := Vector3(cos(main.cam_rig.yaw), 0, -sin(main.cam_rig.yaw))
		main.cam_rig.roll = 0.17 * smoothstep(0.0, 1.0, lean) * low_side().dot(right) if lean > 0.0 else 0.0
	var p: CharacterBody3D = main.player
	if lean > 0.3 and on_deck() and p.is_on_floor() and p.cart == null:
		var pull := low_side() * 5.2 * lean
		if Vector3(p.knock.x, 0, p.knock.z).dot(low_side()) < pull.length():
			p.knock = pull
	for b in barrels:
		b.v = minf(b.v + 9.0 * delta, 8.5)
		b.at.x += b.v * lean_side * delta
		var l: Vector3 = b.at
		if b.over:
			b.drop -= 20.0 * delta
			b.at.y += b.drop * delta
			# Off the bag, once, for luck.
			if b.at.y < -0.9 + 0.4 and b.drop < 0.0 and absf(b.at.x) < BAG_X + 2.0 and not b.bounced:
				b.bounced = true
				b.drop = 7.5
				main.play_sfx("pop")
		elif absf(l.x) > HALF.x and signf(l.x) == lean_side:
			b.over = true
			b.drop = 6.5
			main.play_sfx("clang")
		b.node.position = b.at + Vector3(0, 0.46, 0)
		b.node.rotation.z -= b.v * lean_side * delta / 0.46
		if not b.over and not b.hit:
			var q := to_local(p.global_position)
			if absf(q.x - l.x) < 0.78 and absf(q.z - l.z) < 0.95 and q.y < 0.75:
				b.hit = true
				p.take_damage(2, low_side())
				main.hurt_by = "loft"
	barrels = barrels.filter(func(b):
		if b.at.y > -30.0:
			return true
		b.node.queue_free()
		return false)


func _loose() -> void:
	## Six rows. He's put a gap in, though not on purpose.
	var gap := randi() % 6
	for i in 6:
		if i == gap or i == (gap + 3) % 6:
			continue
		var n := Node3D.new()
		add_child(n)
		Toon.add(n, Toon.model("barrel_body"), Color(0.50, 0.35, 0.22), Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE * 0.95)
		Toon.add(n, Toon.model("barrel_hoops"), Color(0.30, 0.28, 0.28), Vector3.ZERO, Vector3(90, 0, 0), Vector3.ONE * 0.95)
		var at := Vector3(-3.6 * lean_side, 0, -11.2 + i * 3.4 + randf_range(-0.4, 0.4))
		n.position = at + Vector3(0, 0.46, 0)
		barrels.append({"node": n, "at": at, "v": 0.5 + randf() * 1.5, "over": false, "drop": 0.0, "bounced": false, "hit": false})


# ---------------------------------------------------------------- yours

func _man_her() -> void:
	## Two of them stopped on. They'd only have had to walk.
	if not crew.is_empty():
		return
	for q in [[Vector3(0, 0.8, 9.45), "tiller", 41], [Vector3(2.0, 0, -11.9), "lookout", 88]]:
		crew.append(Fighter.crew(self, "redsail", q[1], q[0], 0.0, 0.95, Fighter.raider(q[2])))
	main.add_interactable(to_global(Vector3(0, 0.8, 7.5)), 2.5, "E  Give Nev a course", _ask, func(): return beaten and on_deck())
	helm = main.interactables.back()
	main.add_interactable(to_global(Vector3(2.0, 0, -11.5)), 2.0, "E  Talk to the other Nev", func():
		main.open_dialog("The Other Nev", [["\"I do the looking. It's mostly up here. Some of it's down there.\"", "\"You can jump on the bags. HE never knew. We did it every night.\"", "\"See that? That's a gull. We're above it. It HATES that.\"",
			"\"If you go off the front, don't let go of your cape. The one before you let go of his cape.\""][randi() % 4]]), func(): return beaten and on_deck())
	crew[1].set_meta("ask", main.interactables.back())


func _ask() -> void:
	var names: Array = []
	var spots: Array = []
	for isl in main.islands:
		if isl.name == "" or isl.name == "The Lodger" or not main.visited.has(isl.name) or isl.name == "Storm Isle" and not main.boss_defeated:
			continue
		names.append(isl.name)
		spots.append(isl.pos)
	if main.attic.seen:
		names.append(ATTIC)
		spots.append(main.attic.POS + STANDS_OFF)
	var stop := not course.is_empty()
	names.append(ROUNDS)
	if stop:
		names.append("Stop here")
	names.append("Never mind")
	main.open_dialog("Nev, at the wheel", [HELM[randi() % HELM.size()]], names, func(c: int):
		if c < 0 or names[c] == "Never mind":
			return
		if names[c] == "Stop here":
			course = {}
			main.crew.subs.line("Nev", "\"Stopping. It takes a bit. She's mostly air.\"")
			return
		set_course(names[c], spots[c] if c < spots.size() else Vector3.ZERO))


func set_course(called_: String, to: Vector3) -> void:
	course = {"name": called_, "to": to}
	main.play_sfx("bell")
	main.crew.subs.line("Nev", "\"%s it is! Mind yourself. HE'S not here to shout at you, so I've got to do it.\"" % (called_ if called_ != ROUNDS else "Round and round"))


func raid_danger() -> int:
	return DANGER + mini(raids, 6) / 2


func _raid() -> void:
	## They'd like it back. They've sent a few of them to say so.
	phase = "raid"
	raid_day = main.day_count
	under_way = 0.0
	wave = 0
	waves = mini(2 + raids / 2, 5)
	wave_wait = 2.6
	popped = 0
	gone = 0.0
	foes = []
	main.play_sfx("horn")
	main.shake_camera(0.2)
	main.hud.show_message("\"BAGS! Bags coming in! It's THEM! They want it BACK!\"\nShoot them down before they're over the deck.", 4.5)


func _run_raid(delta: float) -> void:
	foes = foes.filter(func(e): return is_instance_valid(e) and not e.dead)
	for e in foes:
		if to_local(e.global_position).y < -7.0:
			e.hit(Vector3.DOWN, 99)
	var coming := get_tree().get_nodes_in_group("raidballoons").filter(func(b): return b.mode in ["in", "over"])
	if not foes.is_empty() or not coming.is_empty():
		return
	wave_wait -= delta
	if wave_wait > 0.0:
		return
	if wave >= waves:
		_raid_won()
		return
	wave += 1
	wave_wait = 1.6
	var n := mini(1 + (raids + wave) / 2, 4)
	for i in n:
		var b := RaidScript.new()
		b.main = main
		b.ship = self
		b.set_meta("danger", raid_danger())
		b.kinds = [[0, 0, 1], [0, 2, 0], [1, 0, 0]][(wave + i) % 3]
		b.load_ = 2 if n > 2 else 3
		b.spot = Vector3(randf_range(-1.6, 1.6), 0, lerpf(-9.0, 4.5, (i + 0.5) / n))
		main.add_child(b)
		var a := (PI * 0.5 if i % 2 == 0 else -PI * 0.5) + randf_range(-0.5, 0.5)
		b.global_position = to_global(Vector3(sin(a) * 88.0, 15.0 + 4.0 * i, cos(a) * 88.0 - 8.0))
	main.play_sfx("bell")
	if wave > 1:
		main.hud.show_message("More of them!  (%d of %d)" % [wave, waves], 2.2)


func raider_down(kind: int, at: Vector3) -> void:
	var e: Node3D = PirateScript.new() if kind == 0 else MusketeerScript.new() if kind == 1 else main.STRAY_SCRIPTS.monkey.new()
	_enlist(e, Vector3(clampf(at.x, -3.0, 3.0), at.y, clampf(at.z, -12.0, 6.5)))
	e.set_meta("danger", raid_danger())


func raid_burst(aboard_: int) -> void:
	popped += 1
	main.glass += 10 * aboard_


func _raid_won() -> void:
	phase = "won"
	raids += 1
	var pay := 90 + 40 * mini(raids, 8) + 15 * popped
	var ore := 2 + mini(raids, 6) / 2
	main.glass += pay
	main.might.iron += ore
	main.play_sfx("pearl")
	main.play_sfx("cheer")
	main.save_game()
	main.hud.show_message("\"And DON'T come back! ...They'll come back. Not till tomorrow, though.\"\n(+%d doubloons, +%d storm iron)" % [pay, ore], 5.0)


func _height_at(at: Vector3) -> float:
	# Up beside the Attic, but only if that's where she's going, or where she's stopped.
	var by: Vector3 = main.attic.POS + STANDS_OFF
	if course.get("name", "") == ATTIC or course.is_empty() and v < 2.0:
		var off := Vector2(at.x - by.x, at.z - by.z).length()
		if off < 90.0:
			return ALT + 25.0 * smoothstep(90.0, 40.0, off)
	return ALT + 14.0 * smoothstep(135.0, 85.0, Vector2(at.x - TEMPLE.x, at.z - TEMPLE.z).length())


func _sail(delta: float) -> void:
	_man_her()
	helm.pos = to_global(Vector3(0, 0.8, 7.5))
	crew[1].get_meta("ask").pos = to_global(Vector3(2.0, 0, -11.5))
	var was := global_transform
	var want := 0.0
	if not course.is_empty() and phase != "raid":
		if course.name == ROUNDS:
			# A bit further round than she's got.
			var a := atan2((global_position.z - MIDDLE.z) / ROUND.y, (global_position.x - MIDDLE.x) / ROUND.x)
			course.to = _at(a + 0.5)
		var to: Vector3 = (course.to - global_position) * Vector3(1, 0, 1)
		var left := to.length()
		var dir := to / maxf(left, 0.1)
		if not main.boss_defeated:
			# Round the weather, not through it.
			var off: Vector3 = (global_position - main.STORM_CENTER) * Vector3(1, 0, 1)
			var out := off / maxf(off.length(), 0.1)
			if off.length() < 165.0 and dir.dot(out) < 0.35:
				var side := out.cross(Vector3.UP)
				dir = (dir + side * signf(side.dot(dir) + 0.001) * 1.4 + out * (165.0 - off.length()) / 30.0).normalized()
		var over := angle_difference(rotation.y, atan2(-dir.x, -dir.z))
		rotation.y += clampf(over, -0.40 * delta, 0.40 * delta) * clampf(absf(over) * 4.0, 0.05, 1.0)
		want = minf(KNOTS * clampf(cos(over), 0.18, 1.0), sqrt(3.6 * maxf(left - 4.0, 0.0)) if course.name != ROUNDS else KNOTS * 0.6)
		if left < 9.0 and course.name != ROUNDS:
			main.crew.subs.line("Nev", "\"%s. It's straight down. It's all straight down, up here.\"" % course.name if course.name != ATTIC else "\"That's as near as I'm going. You'll have to jump it. HE'D have had a fit.\"")
			main.play_sfx("bell")
			course = {}
			main.save_game()
	v = move_toward(v, want, delta * 2.4)
	global_position += -global_transform.basis.z * v * delta
	global_position.y = move_toward(global_position.y, _height_at(global_position), delta * 3.0)
	if not was.is_equal_approx(global_transform):
		_carry(was)


func _carry(was: Transform3D) -> void:
	## Whatever's on her goes where she goes.
	var d := global_transform * was.affine_inverse()
	var p: CharacterBody3D = main.player
	var turned := angle_difference(was.basis.get_euler().y, rotation.y)
	var riding := func(at: Vector3) -> bool:
		var l := was.affine_inverse() * at
		return absf(l.x) < 16.0 and absf(l.z) < 23.0 and l.y > -13.0 and l.y < 16.0
	if p.cart == null and not p.in_boat and riding.call(p.global_position):
		p.global_position = d * p.global_position
		p.facing = p.facing.rotated(Vector3.UP, turned)
		main.cam_rig.yaw += turned
		main.cam_rig.global_position = d * main.cam_rig.global_position
	if main.crumb.with and riding.call(main.crumb.global_position):
		main.crumb.global_position = d * main.crumb.global_position
	var b: Node3D = main.balloon
	if not b.going and b.adrift <= 0.0 and b.global_position.distance_to(was * berth.position) < 1.0:
		b.global_position = berth.global_position


# ---------------------------------------------------------------- and after

func on_loft_beaten() -> void:
	for e in foes:
		if is_instance_valid(e) and not e.dead:
			e.dead = true
			e.queue_free()
	foes = []
	_level()
	phase = "won"
	beaten = true
	main.loft_beaten = true
	raid_day = main.day_count      # they'll give you today
	main.hud.set_boss("", 0.0)
	main.glass += PAY
	main.balloon.fit_screw()
	if not main.hats_owned.has("Loft's Flying Cap"):
		main.hats_owned.append("Loft's Flying Cap")
	main.play_sfx("pearl")
	main.save_game()
	get_tree().create_timer(1.8).timeout.connect(func():
		main.open_dialog("Air Commodore Loft", ["\"All right! All RIGHT! I surrender! You're in charge! Does that mean you can order me to go DOWN?\"",
			"\"It does? You would? Oh, that's. Nobody's ever. Eleven YEARS.\"",
			"\"She's yours. The Nevs'll stop on, they LIKE it, I don't know what's wrong with them. Tell the one at the wheel where you want to be, and she'll go. She's got no choice. I never let her.\"",
			"\"Here. Take her spare screw, it'll bolt on to that contraption of yours. I shan't want it. I'm going to go and live somewhere with a cellar.\"\n\n(LOFT'S SCREW! The Up goes where you point it now, whichever way the wind's blowing. And he's left his FLYING CAP on the rail. +%d doubloons.)" % PAY]))


func pack() -> Dictionary:
	return {"beaten": beaten, "seen": seen, "clean": clean, "raids": raids, "raid_day": raid_day, "at": [global_position.x, global_position.z, rotation.y] if beaten else []}


func unpack(d: Dictionary) -> void:
	beaten = bool(d.get("beaten", false))
	seen = bool(d.get("seen", false))
	clean = bool(d.get("clean", false))
	raids = maxi(int(d.get("raids", 0)), 0)
	raid_day = int(d.get("raid_day", -1))
	main.loft_beaten = beaten
	var at: Variant = d.get("at", [])
	if beaten and typeof(at) == TYPE_ARRAY and at.size() == 3 and absf(float(at[0])) < 420.0 and absf(float(at[1])) < 420.0:
		global_position = Vector3(float(at[0]), 0, float(at[1]))
		global_position.y = _height_at(global_position)
		rotation.y = float(at[2])
