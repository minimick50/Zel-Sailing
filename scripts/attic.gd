extends Node3D
## The Attic. It's where the Isles keep everything they've lost, a long way up over the north-west
## water, and nobody knows what's holding it. You'll want the Up. There are things in it that belong
## to people you know, and there's Mothilda, who's been eating the jumpers.

const Toon = preload("res://scripts/toon.gd")
const Join = preload("res://scripts/join.gd")
const Gear = preload("res://scripts/gear.gd")
const Beasts = preload("res://scripts/beasts.gd")
const MothildaScript = preload("res://scripts/mothilda.gd")
const MothletScript = preload("res://scripts/mothlet.gd")

const POS := Vector3(-95.0, 88.0, -115.0)
const LAND := Vector3(0, 0, 12)
const TRUNK := Vector3(-14.5, 0.6, 5.0)
const HAT := Vector3(-16.4, 8.4, -7.0)
const CLOCK := Vector3(12.3, 6.55, -2.7)
const BOOKS := Vector3(14.6, 0.4, 6.0)
const TOP := Vector3(0, 9.2, -23.0)       # the middle of her rug
const HALF := 13.6
const QUILT := 6.6                         # this far under it
const QUILT_HALF := 21.0
const LAMP_R := 9.0
const DANGER := 5
const WOODS := [Color(0.58, 0.42, 0.28), Color(0.52, 0.37, 0.25), Color(0.63, 0.47, 0.32), Color(0.48, 0.34, 0.24)]
const CLOTHS := [Color(0.74, 0.24, 0.22), Color(0.93, 0.85, 0.68), Color(0.20, 0.44, 0.50), Color(0.88, 0.62, 0.26), Color(0.42, 0.30, 0.48), Color(0.46, 0.58, 0.36), Color(0.84, 0.52, 0.48), Color(0.28, 0.34, 0.52)]
# Whose it is, what it is, where it's got to, what it looks like, and what they say.
const LOST := [
	["Captain Brine", "a ship in a bottle", Vector3(6.6, 0.0, 15.4), "bottle", ["That's the MARIGOLD! I built her when I was nine. I had smaller hands.", "I've looked under every bed in the Isles for that. I never once thought UP."]],
	["Pell the Trader", "a very small hat", Vector3(-16.2, 8.6, -9.9), "hat", ["Oh! That's the Admiral's. The CAT's. He wore it on Sundays.", "He'd never have lost it. I think he put it there. I think he wanted it kept."]],
	["Old Wren", "one knitting needle", Vector3(-11.4, 0.6, 1.8), "needle", ["The other one! I've been knitting with a needle and a spoon since before you were born, dearie.", "You've a scarf coming. It'll be twice as good."]],
	["Marlo", "a bear in shorts", Vector3(15.6, 4.35, 6.4), "bear", ["Never seen it before. Don't know whose that is. Give it here.", "...His name's Mr Punch, and he's undefeated. You didn't see this."]],
	["Ma Clinker", "a love letter, singed", Vector3(12.3, 8.05, -6.6), "letter", ["I put that in the FORGE. I put it in the forge MYSELF.", "He must have had very thick paper. ...He was a very thick man. Leave it on the side."]],
	["Zuzu Sparks", "an egg that's ticking", Vector3(-9.6, 9.2, -13.4), "egg", ["You found Gerald! Is he still going? He's still GOING!", "He's not a bomb. He's not NOT a bomb. He's for later."]],
	["Professor Quill", "the corner of a map", Vector3(10.2, 9.2, -32.6), "map", ["THAT'S where it ends! I've had a map with a hole in it for thirty years, and I've been telling people it was the hole that was interesting.", "It's just more sea. Look at that. Lovely, plain, ordinary sea."]],
	["Tamsin the Shipwright", "a shadow, folded up", Vector3(-10.8, 9.2, -33.2), "shadow", ["So THAT'S where it went. I've been borrowing the cat's.", "Hold still, you. It wants pressing. It's got a crease down the middle and it's going to make me look thin."]],
]

var main: Node
var base: StaticBody3D
var built := false
var seen := false
var beaten := false
var found: Array = []          # which of the lost things you've picked up
var given: Array = []          # and who's got theirs back
var things := {}
var lamps: Array = []          # {node, at, lit, smoke, glass, light, hop}
var moth: Node3D
var rest: Node3D               # and where she sleeps, now
var fight := false
var gone := 0.0
var been := false
var tossed := false            # the quilt has you
var out := Vector3.ZERO
var hands: Array = []
var pendulum: Node3D
var motes: CPUParticles3D
var t := 0.0


func build() -> void:
	built = true
	position = POS
	base = StaticBody3D.new()
	base.collision_layer = 1
	add_child(base)
	_landing()
	_trunk()
	_big_hat()
	_books()
	_clock()
	_top()
	_quilt()
	main._sign(base, LAND + Vector3(-6.4, 0.26, 4.2), "\"THE ATTIC\"\nEverything that's ever been put somewhere safe.\nNobody's sure what's holding it up. Best not to bring it up.")
	Join.run(base, [], 22.0)
	_lost()
	if beaten:
		_bed_down(TOP + Vector3(1.4, 1.25, -1.0))
		for l in lamps:
			_glow(l, true)
	motes = CPUParticles3D.new()
	motes.amount = 70
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(16, 6, 24)
	motes.position = Vector3(0, 9, -8)
	motes.gravity = Vector3(0, 0.05, 0)
	motes.initial_velocity_min = 0.1
	motes.initial_velocity_max = 0.5
	motes.scale_amount_min = 0.4
	var q := QuadMesh.new()
	q.size = Vector2(0.11, 0.11)
	q.material = Toon.soft(Color(1.0, 0.92, 0.68, 0.75))
	motes.mesh = q
	motes.visibility_range_end = 70.0
	add_child(motes)


# ---------------------------------------------------------------- floorboards

func _wood(size: Vector3, c: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := Toon.add(base, Toon.box(size), c, pos, rot)
	mi.material_override = Toon.mat_surface(c, 4)
	return mi


func _solid(pos: Vector3, size: Vector3, rot := Vector3.ZERO) -> void:
	main._collider(base, pos, main._box_shape(size), rot)


func _boards(at: Vector3, size: Vector2, seed_: int) -> void:
	## A piece of somebody's floor, come away. Boards run along z, and the joists are still on.
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	var n := int(round(size.x / 1.5))
	var w := size.x / n
	for i in n:
		var x := -size.x * 0.5 + (i + 0.5) * w
		var a := g.randf_range(-0.9, 1.1)
		var b := g.randf_range(-0.9, 1.1)
		var c: Color = WOODS[g.randi() % WOODS.size()]
		_wood(Vector3(w - 0.07, 0.42, size.y + a + b), c, at + Vector3(x, -0.21 + g.randf_range(-0.015, 0.015), (b - a) * 0.5))
		for e in [-1.0, 1.0]:
			for s in [-0.3, 0.3]:
				Toon.add(base, Toon.cyl(0.09, 0.09, 0.05, 8), Color(0.28, 0.27, 0.30), at + Vector3(x + s, 0.012, e * (size.y * 0.5 - 0.9)))
	for k in [-0.36, 0.0, 0.36]:
		_wood(Vector3(size.x + g.randf_range(0.6, 1.8), 1.0, 0.62), WOODS[3].darkened(0.2), at + Vector3(g.randf_range(-0.4, 0.4), -0.92, size.y * k))
	_solid(at + Vector3(0, -0.4, 0), Vector3(size.x, 0.8, size.y))


func _landing() -> void:
	_boards(LAND, Vector2(18, 13), 7)
	# The good rug. It's still got the crease where the piano was.
	var y := 0.03
	for q in [[Vector2(11.4, 7.6), CLOTHS[0].darkened(0.1)], [Vector2(10.6, 6.8), CLOTHS[1]], [Vector2(10.0, 6.2), CLOTHS[0]], [Vector2(8.6, 4.8), CLOTHS[2]], [Vector2(8.0, 4.2), CLOTHS[0].darkened(0.12)]]:
		Toon.add(base, Toon.box(Vector3(q[0].x, 0.05, q[0].y)), q[1], LAND + Vector3(0.8, y, -0.4))
		y += 0.012
	for k in 3:
		for lay in [[1.9, CLOTHS[3]], [1.25, CLOTHS[1]], [0.65, CLOTHS[2]]]:
			Toon.add(base, Toon.box(Vector3(lay[0], 0.05, lay[0])), lay[1], LAND + Vector3(0.8 + (k - 1) * 2.7, y, -0.4), Vector3(0, 45, 0))
			y += 0.001
	for k in 24:
		for s in [-1.0, 1.0]:
			Toon.add(base, Toon.box(Vector3(0.5, 0.05, 0.13)), CLOTHS[1], LAND + Vector3(0.8 + s * 5.9, 0.03, -4.0 + k * 0.312), Vector3(0, 6.0 * sin(k * 2.3), 0))
	# A box somebody meant to label.
	_wood(Vector3(2.4, 1.7, 2.0), Color(0.78, 0.62, 0.42), LAND + Vector3(6.6, 0.85, 3.2), Vector3(0, 14, 0))
	_solid(LAND + Vector3(6.6, 0.85, 3.2), Vector3(2.4, 1.7, 2.0), Vector3(0, 14, 0))
	_say_on("MISC.", LAND + Vector3(6.6, 0.95, 3.2) + Basis(Vector3.UP, deg_to_rad(14)) * Vector3(0, 0, -1.02), 14.0 + 180.0, 0.016)


func _say_on(text: String, at: Vector3, yaw: float, big: float, ink := Color(0.24, 0.15, 0.10)) -> void:
	var l := Label3D.new()
	l.text = text
	l.font = preload("res://fonts/PirataOne-Regular.ttf")
	l.font_size = 64
	l.pixel_size = big
	l.modulate = ink
	l.outline_size = 0
	l.position = at
	l.rotation_degrees.y = yaw
	l.set_meta("loose", true)
	add_child(l)


# ---------------------------------------------------------------- the trunk

func _trunk() -> void:
	_boards(TRUNK, Vector2(9.0, 8.0), 21)
	var skin := Color(0.36, 0.24, 0.19)
	var brass := Color(0.90, 0.68, 0.30)
	for q in [[Vector3(5.6, 2.3, 0.26), Vector3(0, 1.15, 1.75)], [Vector3(5.6, 2.3, 0.26), Vector3(0, 1.15, -1.75)], [Vector3(0.26, 2.3, 3.5), Vector3(2.7, 1.15, 0)], [Vector3(0.26, 2.3, 3.5), Vector3(-2.7, 1.15, 0)]]:
		Toon.add(base, Toon.box(q[0]), skin, TRUNK + q[1])
		_solid(TRUNK + q[1], q[0])
	for x in [-1.7, 1.7]:
		for z in [-1.9, 1.9]:
			_wood(Vector3(0.42, 2.36, 0.10), Color(0.56, 0.40, 0.26), TRUNK + Vector3(x, 1.18, z))
	for x in [-2.72, 2.72]:
		for z in [-1.78, 1.78]:
			Toon.add(base, Toon.box(Vector3(0.42, 0.5, 0.42)), brass, TRUNK + Vector3(x, 2.1, z))
			Toon.add(base, Toon.box(Vector3(0.42, 0.5, 0.42)), brass, TRUNK + Vector3(x, 0.25, z))
	Toon.add(base, Toon.box(Vector3(0.8, 0.7, 0.14)), brass, TRUNK + Vector3(0, 1.9, -1.95))
	# The lid's back, and it's stuck there.
	var lid := Basis(Vector3.RIGHT, -0.30)
	for k in 5:
		var a := -0.62 + k * 0.31
		var mi := Toon.add(base, Toon.box(Vector3(5.7, 1.10, 0.20)), skin.lightened(0.03 * (k % 2)), Vector3.ZERO)
		mi.transform = Transform3D(lid * Basis(Vector3.RIGHT, -a), TRUNK + Vector3(0, 2.35, 1.9) + lid * Vector3(0, 1.85 + sin(a) * 3.1, cos(a) * 3.1 - 2.55))
	for x in [-1.7, 1.7]:
		var strap := _wood(Vector3(0.42, 3.6, 0.10), Color(0.56, 0.40, 0.26), Vector3.ZERO)
		strap.transform = Transform3D(lid, TRUNK + Vector3(x, 2.35, 1.9) + lid * Vector3(0, 1.85, 0.72))
	_solid(TRUNK + Vector3(0, 4.0, 3.0), Vector3(5.6, 3.4, 0.4), Vector3(-17, 0, 0))
	# Jumpers. What's left of them.
	var g := RandomNumberGenerator.new()
	g.seed = 5
	for k in 15:
		Toon.add(base, Toon.sphere(1.0, 14, 8), CLOTHS[k % CLOTHS.size()], TRUNK + Vector3(g.randf_range(-1.9, 1.9), 1.55 + g.randf_range(-0.1, 0.35), g.randf_range(-1.0, 1.0)), Vector3(g.randf_range(-20, 20), g.randf() * 360.0, 0), Vector3(1.05, 0.42, 0.72)).material_override = Toon.mat_surface(CLOTHS[k % CLOTHS.size()], 0)
	Toon.add(base, Toon.cyl(0.26, 0.34, 1.9, 10), CLOTHS[0], TRUNK + Vector3(2.55, 1.9, -1.8), Vector3(18, 0, -34))
	_solid(TRUNK + Vector3(0, 0.95, 0), Vector3(5.2, 1.5, 3.3))


# ---------------------------------------------------------------- a hat, and some reading

func _big_hat() -> void:
	var hat := Gear.make(base, "hat_straw")
	hat.position = HAT + Vector3(0, -0.2, 0)
	hat.scale = Vector3.ONE * 8.6
	hat.set_meta("loose", true)
	# Where the brim is, by looking.
	main._collider(base, HAT + Vector3(0, -0.25, 0), main._cyl_shape(4.4, 0.5))
	main._collider(base, HAT + Vector3(0, 0.75, 0), main._cyl_shape(2.1, 1.7))


func _book(at: Vector3, size: Vector3, yaw: float, c: Color, title := "") -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	for y in [-0.5, 0.5]:
		Toon.add(base, Toon.box(Vector3(size.x, 0.13, size.z)), c, at + Vector3(0, y * (size.y - 0.13), 0), Vector3(0, yaw, 0))
	Toon.add(base, Toon.box(Vector3(size.x - 0.42, size.y - 0.24, size.z - 0.34)), Color(0.93, 0.88, 0.74), at + b * Vector3(0.10, 0, 0), Vector3(0, yaw, 0))
	Toon.add(base, Toon.box(Vector3(0.16, size.y, size.z)), c.darkened(0.12), at + b * Vector3(-size.x * 0.5, 0, 0), Vector3(0, yaw, 0))
	for z in [-0.32, 0.32]:
		Toon.add(base, Toon.box(Vector3(0.18, size.y + 0.02, 0.16)), Color(0.90, 0.70, 0.34), at + b * Vector3(-size.x * 0.5, 0, size.z * z), Vector3(0, yaw, 0))
	if title != "":
		_say_on(title, at + b * Vector3(-size.x * 0.5 - 0.10, 0, 0), yaw - 90.0, 0.0072, Color(0.98, 0.86, 0.52))
	_solid(at, size, Vector3(0, yaw, 0))


func _books() -> void:
	_boards(BOOKS, Vector2(9.0, 9.0), 33)
	_book(BOOKS + Vector3(-1.0, 0.5, 0.6), Vector3(6.4, 1.0, 5.0), -8.0, CLOTHS[2], "KNOTS, vol. I")
	_book(BOOKS + Vector3(0.0, 1.5, 0.0), Vector3(5.4, 1.0, 4.2), 9.0, CLOTHS[0], "MORE KNOTS")
	_book(BOOKS + Vector3(0.9, 2.45, -0.5), Vector3(4.4, 0.9, 3.6), -4.0, CLOTHS[4], "KNOTS: AN APOLOGY")
	_book(BOOKS + Vector3(1.2, 3.35, 0.2), Vector3(3.6, 0.9, 2.8), 14.0, CLOTHS[5], "SOUPS")


func _clock() -> void:
	## Lying down. It's still right, more or less.
	var tilt := 21.0
	var mid := CLOCK
	var b := Basis(Vector3.RIGHT, deg_to_rad(tilt))
	var put := func(size: Vector3, c: Color, at: Vector3, wood := true) -> void:
		var mi := Toon.add(base, Toon.box(size), c, mid + b * at, Vector3(tilt, 0, 0))
		if wood:
			mi.material_override = Toon.mat_surface(c, 4)
	var body_ := Color(0.40, 0.25, 0.19)
	put.call(Vector3(3.0, 1.6, 7.6), body_, Vector3(0, -0.8, 0.8))
	put.call(Vector3(3.8, 2.0, 3.8), body_.lightened(0.05), Vector3(0, -1.0, -4.3))
	put.call(Vector3(3.9, 1.9, 2.2), body_.darkened(0.1), Vector3(0, -0.95, 5.4))
	put.call(Vector3(4.2, 2.2, 0.4), Color(0.88, 0.66, 0.30), Vector3(0, -1.0, -6.3), false)
	put.call(Vector3(4.1, 0.18, 0.3), Color(0.88, 0.66, 0.30), Vector3(0, 0.0, -2.35), false)
	put.call(Vector3(1.9, 0.06, 5.2), Color(0.16, 0.12, 0.15), Vector3(0, 0.0, 0.9), false)
	_solid(mid + b * Vector3(0, -0.8, -0.2), Vector3(3.6, 1.6, 12.4), Vector3(tilt, 0, 0))
	# Its face, looking straight up.
	var face := Node3D.new()
	face.transform = Transform3D(b, mid + b * Vector3(0, 0.02, -4.3))
	add_child(face)
	Toon.add(face, Toon.cyl(1.72, 1.72, 0.08, 36), Color(0.88, 0.66, 0.30))
	Toon.add(face, Toon.cyl(1.55, 1.55, 0.10, 36), Color(0.95, 0.91, 0.80))
	for k in 12:
		var a := k * TAU / 12.0
		Toon.add(face, Toon.box(Vector3(0.10 if k % 3 else 0.18, 0.04, 0.34)), Color(0.18, 0.13, 0.14), Vector3(sin(a) * 1.26, 0.06, -cos(a) * 1.26), Vector3(0, -rad_to_deg(a), 0))
	for q in [[0.86, 0.13], [1.18, 0.08]]:
		var hand := Node3D.new()
		hand.position.y = 0.08 + 0.02 * hands.size()
		face.add_child(hand)
		Toon.add(hand, Toon.box(Vector3(q[1], 0.03, q[0])), Color(0.16, 0.12, 0.15), Vector3(0, 0, -q[0] * 0.45))
		hands.append(hand)
	# The pendulum fell out of the bottom, and it's kept going.
	pendulum = Node3D.new()
	pendulum.position = mid + b * Vector3(0, -1.6, 2.2)
	add_child(pendulum)
	Toon.add(pendulum, Toon.cyl(0.07, 0.07, 4.6, 8), Color(0.88, 0.66, 0.30), Vector3(0, -2.3, 0))
	Toon.add(pendulum, Toon.cyl(0.85, 0.85, 0.20, 26), Color(0.95, 0.74, 0.34), Vector3(0, -4.8, 0), Vector3(90, 0, 0))


# ---------------------------------------------------------------- the top, with the window

func _top() -> void:
	_boards(TOP, Vector2(HALF * 2.0, HALF * 2.0), 50)
	# A rag rug, round, and a good deal bigger than the room it was for.
	for k in 9:
		var r := 11.6 - k * 1.28
		var wool: Color = CLOTHS[(k * 3 + 2) % CLOTHS.size()].lerp(Color(0.66, 0.56, 0.47), 0.42)
		for half in 2:
			# Two strips to a plait, one a bit darker.
			var rr := r - half * 0.64
			Toon.add(base, Toon.cyl(rr, rr, 0.05, 52), wool, TOP + Vector3(0, 0.03 + k * 0.012 + half * 0.006, 0)).material_override = Toon.mat_surface(wool.darkened(0.13 * half), 0)
	# One end wall, with the window in it. The rest of the house is somewhere else.
	var z := TOP.z - HALF + 0.3
	var peak := 13.2
	var eye := Vector2(0, 6.6)
	var hole := 3.3
	for i in 23:
		var x := (i - 11) * 1.14
		var c: Color = WOODS[(i * 7) % 4].darkened(0.10)
		var high := peak - absf(x) * 0.80
		if absf(x) < hole:
			var half := sqrt(hole * hole - x * x)
			_wood(Vector3(1.09, eye.y - half, 0.36), c, Vector3(x, TOP.y + (eye.y - half) * 0.5, z))
			_wood(Vector3(1.09, high - eye.y - half, 0.36), c, Vector3(x, TOP.y + (high + eye.y + half) * 0.5, z))
		else:
			var short: float = [0.0, 1.6, 0.4, 2.6][(i * 5) % 4] if absf(x) > 9.0 else 0.0
			_wood(Vector3(1.09, high - short, 0.36), c, Vector3(x, TOP.y + (high - short) * 0.5, z))
	_solid(Vector3(0, TOP.y + 4.0, z), Vector3(26, 8, 0.6))
	var frame := Toon.add(base, Toon.torus(hole - 0.10, hole + 0.42, 40, 8), Color(0.93, 0.88, 0.76), Vector3(0, TOP.y + eye.y, z), Vector3(90, 0, 0))
	frame.visibility_range_end = 0.0
	for q in [Vector3(hole * 2.0, 0.26, 0.26), Vector3(0.26, hole * 2.0, 0.26)]:
		Toon.add(base, Toon.box(q), Color(0.93, 0.88, 0.76), Vector3(0, TOP.y + eye.y, z))
	var pane := Toon.add(base, Toon.cyl(hole, hole, 0.05, 36), Color.WHITE, Vector3(0, TOP.y + eye.y, z), Vector3(90, 0, 0))
	pane.material_override = Toon.unshaded(Color(0.80, 0.93, 1.0, 0.30), true)
	pane.set_meta("loose", true)
	# Rafters, a ridge, and what the weather's left of the roof.
	var beam := func(a: Vector3, b_: Vector3, w: float) -> void:
		var mi := _wood(Vector3(w, a.distance_to(b_), w), WOODS[3].darkened(0.12), (a + b_) * 0.5)
		mi.basis = Basis(Quaternion(Vector3.UP, (b_ - a).normalized()))
	for dz in [0.9, 6.4, 11.6]:
		for s in [-1.0, 1.0]:
			beam.call(Vector3(12.6 * s, TOP.y + peak - 12.6 * 0.80, z + dz), Vector3(-0.3 * s, TOP.y + peak + 0.24, z + dz), 0.52)
		_wood(Vector3(9.0, 0.44, 0.44), WOODS[3].darkened(0.12), Vector3(0, TOP.y + peak - 3.6, z + dz))
	_wood(Vector3(0.6, 0.6, 14.0), WOODS[3].darkened(0.2), Vector3(0, TOP.y + peak + 0.2, z + 6.4))
	for s in [-1.0, 1.0]:
		_wood(Vector3(0.6, peak - 10.1, 0.6), WOODS[3], Vector3(12.5 * s, TOP.y + (peak - 10.1) * 0.5, z + 6.4))
		_wood(Vector3(0.6, peak - 10.1, 0.6), WOODS[3], Vector3(12.5 * s, TOP.y + (peak - 10.1) * 0.5, z + 11.6))
		_solid(Vector3(12.5 * s, TOP.y + 1.5, z + 6.4), Vector3(0.7, 3.0, 0.7))
		_solid(Vector3(12.5 * s, TOP.y + 1.5, z + 11.6), Vector3(0.7, 3.0, 0.7))
	var g := RandomNumberGenerator.new()
	g.seed = 12
	for row in 11:
		for s in [-1.0, 1.0]:
			var x: float = (1.0 + row * 1.10) * s
			var long := g.randf_range(2.0, 12.8) if row % 3 else g.randf_range(6.0, 13.0)
			if g.randf() < 0.16:
				continue
			_wood(Vector3(1.40, 0.14, long), [Color(0.34, 0.33, 0.42), Color(0.30, 0.30, 0.38), Color(0.40, 0.37, 0.44)][g.randi() % 3], Vector3(x, TOP.y + peak - absf(x) * 0.80 + 0.52, z + long * 0.5 - 0.4), Vector3(0, 0, -38.66 * s))
	for i in 5:
		_lamp(i)


func _lamp(i: int) -> void:
	## Oil lamps. There's always one more match.
	var a := PI * 0.5 + i * TAU / 5.0
	var at := TOP + Vector3(cos(a), 0, sin(a)) * LAMP_R
	var brass := Color(0.90, 0.66, 0.30)
	Toon.add(base, Toon.cyl(0.62, 0.92, 0.30, 20), brass, at + Vector3(0, 0.20, 0))
	Toon.add(base, Toon.sphere(0.72, 20, 12), brass.darkened(0.08), at + Vector3(0, 0.72, 0), Vector3.ZERO, Vector3(1, 0.62, 1))
	Toon.add(base, Toon.cyl(0.34, 0.40, 0.26, 16), brass, at + Vector3(0, 1.18, 0))
	Toon.add(base, Toon.torus(0.36, 0.50, 20, 6), brass, at + Vector3(0, 1.30, 0))
	Toon.add(base, Toon.cyl(0.05, 0.05, 0.24, 6), Color(0.20, 0.16, 0.16), at + Vector3(0, 1.42, 0))
	main._collider(base, at + Vector3(0, 0.95, 0), main._cyl_shape(0.62, 1.9))
	var glass := Toon.add(self, Toon.sphere(0.46, 18, 12), Color.WHITE, at + Vector3(0, 1.78, 0), Vector3.ZERO, Vector3(1, 1.25, 1))
	glass.material_override = Toon.unshaded(Color(0.80, 0.90, 0.95, 0.28), true)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flame := Toon.add(self, Toon.cyl(0.0, 0.13, 0.5, 10), Color.WHITE, at + Vector3(0, 1.74, 0))
	flame.material_override = Toon.unshaded(Color(1.0, 0.86, 0.45))
	flame.visible = false
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.78, 0.44)
	light.omni_range = 11.0
	light.light_energy = 2.4
	light.position = at + Vector3(0, 2.3, 0)
	light.visible = false
	add_child(light)
	var l := {"at": at, "lit": false, "cold": 0.0, "glass": glass, "flame": flame, "light": light}
	lamps.append(l)
	main.add_interactable(to_global(at + Vector3(0, 0.6, 0)), 2.5, "E  Light the lamp", func(): light_up(l), func(): return not l.lit and l.cold <= 0.0)


func _glow(l: Dictionary, on: bool) -> void:
	l.lit = on
	l.flame.visible = on
	l.light.visible = on
	l.glass.material_override.albedo_color = Color(1.0, 0.86, 0.50, 0.62) if on else Color(0.80, 0.90, 0.95, 0.28)


func light_up(l: Dictionary) -> void:
	if l.lit or l.cold > 0.0:
		return
	_glow(l, true)
	main.play_sfx("pop")
	main.spawn_burst(to_global(l.at + Vector3(0, 1.8, 0)), Color(1.0, 0.82, 0.46), 10, 0.1)
	if is_instance_valid(moth):
		moth.fancy(l)


func snuff(l: Dictionary, sec := 9.0) -> void:
	_glow(l, false)
	l.cold = sec
	main.FX.smoke(main, to_global(l.at + Vector3(0, 2.0, 0)), 0.6, 4, Color(0.42, 0.40, 0.42))


# ---------------------------------------------------------------- the quilt

func _quilt_y(x: float, z: float) -> float:
	## How it hangs: pegged at the corners, and heavy in the middle.
	var u := clampf(x / QUILT_HALF, -1.0, 1.0)
	var v := clampf(z / QUILT_HALF, -1.0, 1.0)
	return TOP.y - QUILT + 1.9 * (u * u * v * v) - 1.5 * (1.0 - u * u) * (1.0 - v * v) - 0.9 * (1.0 - absf(u) * absf(v))


func _quilt() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g := RandomNumberGenerator.new()
	g.seed = 90
	var n := 12
	var cut := 3
	var step := QUILT_HALF * 2.0 / n
	for i in n:
		for j in n:
			var c: Color = CLOTHS[g.randi() % CLOTHS.size()]
			if (i + j) % 2:
				c = c.lerp(Color(0.95, 0.88, 0.74), 0.45)
			var kind := g.randi() % 3
			for a in cut:
				for b in cut:
					var tint := c
					if kind == 1 and (a + b) % 2:
						tint = c.lightened(0.18)
					elif kind == 2 and a == 1 and b == 1:
						tint = CLOTHS[(i * 3 + j) % CLOTHS.size()]
					var pts := []
					for q in [Vector2(a, b), Vector2(a + 1, b), Vector2(a + 1, b + 1), Vector2(a, b + 1)]:
						var x: float = -QUILT_HALF + (i + q.x / cut) * step
						var z: float = -QUILT_HALF + (j + q.y / cut) * step
						# Each patch is stuffed a bit.
						var puff := 0.22 * sin(q.x / cut * PI) * sin(q.y / cut * PI)
						pts.append(Vector3(x, _quilt_y(x, z) + puff, z))
					st.set_color(tint)
					for tri in [[0, 1, 2], [0, 2, 3]]:
						var nn: Vector3 = (pts[tri[2]] - pts[tri[0]]).cross(pts[tri[1]] - pts[tri[0]]).normalized()
						st.set_normal(nn if nn.y > 0.0 else -nn)
						for k in tri:
							st.add_vertex(pts[k])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = main.balloon._paint()
	mi.position = Vector3(0, 0, TOP.z)
	add_child(mi)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var peg := Vector3(QUILT_HALF * sx, _quilt_y(QUILT_HALF * sx, QUILT_HALF * sz), TOP.z + QUILT_HALF * sz)
			var hook := Vector3((HALF + 0.2) * sx, TOP.y - 0.8, TOP.z + (HALF - 1.4) * sz)
			var line := Toon.add(base, Toon.cyl(0.08, 0.08, peg.distance_to(hook), 6), Color(0.84, 0.74, 0.54), (peg + hook) * 0.5)
			line.basis = Basis(Quaternion(Vector3.UP, (hook - peg).normalized()))
			_wood(Vector3(0.34, 1.7, 0.42), Color(0.80, 0.62, 0.40), peg + Vector3(0, 0.3, 0), Vector3(0, 45, 12.0 * sx))


# ---------------------------------------------------------------- what people have lost

func _lost() -> void:
	for i in LOST.size():
		if found.has(i):
			continue
		var n := Node3D.new()
		n.position = LOST[i][2]
		add_child(n)
		_make_thing(n, LOST[i][3])
		things[i] = n


static func _make_thing(n: Node3D, what: String) -> void:
	var brass := Color(0.92, 0.70, 0.32)
	match what:
		"bottle":
			var g := Toon.add(n, Toon.sphere(0.30, 16, 10), Color.WHITE, Vector3(0, 0.75, 0), Vector3.ZERO, Vector3(1.5, 0.9, 0.9))
			g.material_override = Toon.unshaded(Color(0.70, 0.92, 0.88, 0.38), true)
			var neck := Toon.add(n, Toon.cyl(0.09, 0.12, 0.30, 10), Color.WHITE, Vector3(0.55, 0.75, 0), Vector3(0, 0, 90))
			neck.material_override = g.material_override
			Toon.add(n, Toon.cyl(0.08, 0.08, 0.12, 8), Color(0.62, 0.42, 0.26), Vector3(0.74, 0.75, 0), Vector3(0, 0, 90))
			Toon.add(n, Toon.box(Vector3(0.40, 0.09, 0.13)), Color(0.46, 0.29, 0.20), Vector3(0, 0.66, 0))
			Toon.add(n, Toon.box(Vector3(0.02, 0.26, 0.20)), Color(0.96, 0.92, 0.82), Vector3(0.02, 0.82, 0))
		"hat":
			Toon.add(n, Toon.cyl(0.30, 0.30, 0.03, 18), Color(0.16, 0.22, 0.42), Vector3(0, 0.62, 0), Vector3(8, 0, 0))
			Toon.add(n, Toon.cyl(0.17, 0.19, 0.20, 16), Color(0.16, 0.22, 0.42), Vector3(0, 0.73, 0.01), Vector3(8, 0, 0))
			Toon.add(n, Toon.torus(0.17, 0.21, 16, 6), brass, Vector3(0, 0.66, 0), Vector3(8, 0, 0))
		"needle":
			Toon.add(n, Toon.cyl(0.035, 0.012, 1.3, 8), Color(0.78, 0.80, 0.86), Vector3(0, 0.75, 0), Vector3(0, 0, 38))
			Toon.add(n, Toon.sphere(0.085, 10, 6), Color(0.80, 0.24, 0.24), Vector3(-0.42, 1.27, 0))
			Toon.add(n, Toon.sphere(0.24, 14, 8), Color(0.24, 0.52, 0.58), Vector3(0.24, 0.46, 0))
		"bear":
			var fur := Color(0.66, 0.45, 0.27)
			Toon.add(n, Toon.sphere(0.24, 14, 8), fur, Vector3(0, 0.56, 0), Vector3.ZERO, Vector3(1, 1.1, 0.9))
			Toon.add(n, Toon.sphere(0.20, 14, 8), fur, Vector3(0, 0.93, 0))
			Toon.add(n, Toon.sphere(0.25, 14, 8), Color(0.78, 0.22, 0.20), Vector3(0, 0.44, 0), Vector3.ZERO, Vector3(1, 0.62, 0.95))
			Toon.add(n, Toon.sphere(0.09, 10, 6), Color(0.86, 0.70, 0.50), Vector3(0, 0.88, -0.16))
			for s in [-1.0, 1.0]:
				Toon.add(n, Toon.sphere(0.08, 10, 6), fur, Vector3(0.15 * s, 1.09, 0))
				Toon.add(n, Toon.sphere(0.10, 10, 6), fur, Vector3(0.26 * s, 0.66, -0.06), Vector3(0, 0, 30 * s), Vector3(0.8, 1.6, 0.8))
				Toon.add(n, Toon.sphere(0.11, 10, 6), fur, Vector3(0.13 * s, 0.30, -0.14), Vector3.ZERO, Vector3(0.9, 0.9, 1.4))
				Toon.add(n, Toon.sphere(0.024, 8, 4), Color(0.08, 0.06, 0.08), Vector3(0.07 * s, 0.97, -0.18))
		"letter":
			Toon.add(n, Toon.box(Vector3(0.62, 0.42, 0.03)), Color(0.95, 0.90, 0.78), Vector3(0, 0.75, 0), Vector3(12, 0, 8))
			Toon.add(n, Toon.box(Vector3(0.16, 0.14, 0.035)), Color(0.24, 0.17, 0.14), Vector3(0.25, 0.60, 0), Vector3(12, 0, 24))
			Toon.add(n, Toon.sphere(0.07, 10, 6), Color(0.80, 0.18, 0.20), Vector3(-0.02, 0.77, -0.03), Vector3.ZERO, Vector3(1, 1, 0.4))
		"egg":
			Toon.add(n, Toon.sphere(0.27, 16, 10), Color(0.93, 0.89, 0.78), Vector3(0, 0.70, 0), Vector3.ZERO, Vector3(0.88, 1.2, 0.88))
			Toon.add(n, Toon.torus(0.22, 0.27, 20, 6), brass, Vector3(0, 0.70, 0))
			Toon.add(n, Toon.cyl(0.11, 0.11, 0.05, 14), brass, Vector3(0, 0.80, -0.21), Vector3(78, 0, 0))
			Toon.add(n, Toon.cyl(0.02, 0.02, 0.16, 6), brass, Vector3(0, 1.08, 0))
			Toon.add(n, Toon.box(Vector3(0.18, 0.05, 0.03)), brass, Vector3(0, 1.15, 0))
		"map":
			Toon.add(n, Toon.box(Vector3(0.66, 0.50, 0.02)), Color(0.88, 0.78, 0.56), Vector3(0, 0.76, 0), Vector3(10, 0, -7))
			Toon.add(n, Toon.box(Vector3(0.34, 0.03, 0.03)), Color(0.30, 0.46, 0.52), Vector3(-0.05, 0.80, -0.02), Vector3(10, 0, 14))
			Toon.add(n, Toon.box(Vector3(0.24, 0.03, 0.03)), Color(0.30, 0.46, 0.52), Vector3(0.08, 0.68, -0.02), Vector3(10, 0, -18))
		"shadow":
			for k in 4:
				Toon.add(n, Toon.box(Vector3(0.56 - 0.02 * k, 0.05, 0.42)), Color(0.13, 0.12, 0.20).lightened(0.04 * (k % 2)), Vector3(0.01 * k, 0.58 + k * 0.062, 0), Vector3(0, 6.0 * k, 0))
			Toon.add(n, Toon.box(Vector3(0.06, 0.28, 0.46)), Color(0.78, 0.66, 0.44), Vector3(0, 0.67, 0), Vector3(0, 10, 0))


func _pick_up(i: int) -> void:
	found.append(i)
	var n: Node3D = things[i]
	things.erase(i)
	main.play_sfx("pearl")
	main.spawn_burst(n.global_position + Vector3.UP * 0.7, Color(1.0, 0.92, 0.66), 20, 0.16)
	n.queue_free()
	main.glass += 15
	main.hud.toast("You've found %s. That'll be %s's.  (%d of %d)" % [LOST[i][1], _short(LOST[i][0]), found.size(), LOST.size()], "quest", 6.0)
	main.save_game()


static func _short(who: String) -> String:
	return {"Captain Brine": "Brine", "Pell the Trader": "Pell", "Old Wren": "Old Wren", "Zuzu Sparks": "Zuzu", "Professor Quill": "Quill", "Tamsin the Shipwright": "Tamsin"}.get(who, who)


func due(who: String) -> int:
	for i in found:
		if LOST[i][0] == who and not given.has(i):
			return i
	return -1


func hand_back(who: String) -> void:
	var i := due(who)
	given.append(i)
	var all: bool = given.size() == LOST.size()
	main.glass += 60
	main.play_sfx("chime")
	var pages: Array = LOST[i][4].duplicate()
	pages[-1] += "\n(You gave back %s. +60 doubloons. %d of %d.)" % [LOST[i][1], given.size(), LOST.size()]
	if all:
		main.might.iron += 6
		main.heart_upgrades += 1
		main.player.max_health += 2
		main.player.health = main.player.max_health
		pages.append("That's all of it. Everything that anybody's ever put somewhere safe.\n(You got a VIGOR CHARM, and 6 storm iron. It was down the back of something.)")
	main.save_game()
	main.open_dialog(who, pages)


# ---------------------------------------------------------------- every frame

func here(slack := 0.0) -> bool:
	var l := to_local(main.player.global_position)
	return absf(l.x) < 26.0 + slack and l.z > -46.0 - slack and l.z < 24.0 + slack and l.y > -8.0 - slack


func on_top() -> bool:
	var l := to_local(main.player.global_position) - TOP
	return absf(l.x) < HALF + 0.5 and absf(l.z) < HALF + 0.5 and l.y > -0.6 and l.y < 9.0


func _physics_process(delta: float) -> void:
	visible = main.state != "title"      # it gets behind the name
	if not built or main.in_cave:
		return
	t += delta
	var p: CharacterBody3D = main.player
	var near: float = p.global_position.distance_to(to_global(Vector3(0, 6, -8)))
	motes.emitting = near < 90.0
	if near > 120.0:
		if fight:
			_give_up()
		return
	hands[0].rotation.y = -main.tod * TAU * 2.0
	hands[1].rotation.y = -main.tod * TAU * 24.0
	pendulum.rotation.z = 0.42 * sin(t * 1.9)
	for i in things:
		things[i].rotation.y += delta * 1.2
		things[i].position.y = LOST[i][2].y + 0.10 * sin(t * 2.0 + i)
	for l in lamps:
		l.cold = maxf(l.cold - delta, 0.0)
		if l.lit:
			l.flame.scale = Vector3(1, 1.0 + 0.14 * sin(t * 31.0 + l.at.x), 1)
			l.light.light_energy = 2.2 + 0.4 * sin(t * 17.0 + l.at.z)
	if is_instance_valid(rest):
		rest.visible = near < 95.0
		MothletScript.flutter(rest.get_child(0), -0.10 + 0.05 * sin(t * 1.3), 1.0, t * 0.5)
	if main.state != "play":
		return
	if p.cart != null:
		# Off in the Up? She'll go back to the window.
		if fight:
			gone += delta
			if gone > 1.5:
				_give_up()
		return
	for i in things.keys():
		if p.global_position.distance_to(things[i].global_position + Vector3(0, 0.4, 0)) < 1.5:
			_pick_up(i)
			break
	_springs(p)
	if p.is_on_floor() and here():
		been = true
		main.balloon.overboard = false
		if not seen:
			seen = true
			main.play_sfx("chime")
			main.hud.show_card("The Attic", "Everything that's ever been put somewhere safe.", "Danger %d" % DANGER)
			main.save_game()
	elif been and not here(6.0) and p.global_position.y < POS.y - 14.0:
		been = false
		main.balloon.overboard = true
	if fight:
		gone = 0.0 if here() and p.health > 0 else gone + delta
		if gone > 1.5 or p.health <= 0:
			_give_up()
	elif not beaten and on_top() and p.is_on_floor() and (to_local(p.global_position) - TOP).length() < 10.5:
		_begin()


func _springs(p: CharacterBody3D) -> void:
	var l := to_local(p.global_position)
	# The jumpers.
	var j := l - TRUNK
	if p.is_on_floor() and absf(j.x) < 2.6 and absf(j.z) < 1.65 and j.y > 1.4 and j.y < 2.4:
		p.velocity.y = 21.0
		main.play_sfx("pop")
		main.play_sfx("whirr")
		main.spawn_burst(p.global_position, CLOTHS[randi() % CLOTHS.size()], 16, 0.18)
	# The quilt. It's only for if you fall off, but nobody could stop you.
	var q := l - Vector3(0, 0, TOP.z)
	if p.velocity.y < 0.0 and absf(q.x) < QUILT_HALF and absf(q.z) < QUILT_HALF:
		var y := _quilt_y(q.x, q.z)
		if l.y < y + 0.35 and l.y > y - 2.6:
			tossed = true
			var under := maxf(absf(q.x), absf(q.z)) < HALF + 1.2
			out = Vector3(signf(q.x), 0, 0) if absf(q.x) > absf(q.z) else Vector3(0, 0, signf(q.z))
			# If there's floor over your head it's out first, and then up.
			p.velocity.y = 9.5 if under else sqrt(2.0 * 24.0 * (TOP.y + 2.6 - l.y))
			main.play_sfx("pop")
			main.spawn_burst(p.global_position, Color(0.96, 0.92, 0.84), 12, 0.2)
	if tossed:
		var far := maxf(absf(q.x), absf(q.z))
		if l.y > TOP.y + 0.4 or p.is_on_floor() or far > QUILT_HALF:
			tossed = false
		else:
			# No use holding on towards the boards from down here. It's got you.
			p.velocity.x = 0.0
			p.velocity.z = 0.0
			p.knock = out * clampf((HALF + 1.9 - far) * 7.0, 0.0, 24.0)


# ---------------------------------------------------------------- Mothilda

func _begin() -> void:
	fight = true
	gone = 0.0
	moth = MothildaScript.new()
	moth.main = main
	moth.den = self
	add_child(moth)
	moth.position = TOP + Vector3(0, 6.4, -HALF + 1.6)
	main.play_sfx("whirr")
	if main.might.told("mothilda"):
		main.open_dialog("", ["Something very large and very soft has been sat in the window, and it's just turned round.", "It's wearing most of a jumper. There's a name tape in the collar. MOTHILDA.",
			"She looks at you. She looks at your coat. She looks at your coat for quite a long time.\n(She can't help herself with a light. There's a match by every lamp.)"])


func _bed_down(at: Vector3) -> void:
	## In the middle of the rug, with the lamps on.
	rest = Node3D.new()
	rest.position = at
	rest.rotation.y = 2.6
	add_child(rest)
	var r := Beasts.make(rest, "mothilda")
	r.scale = Vector3.ONE * MothildaScript.SPAN
	MothletScript.flutter(r, -0.10, 1.0, 0.0)
	main.add_interactable(to_global(at), 3.4, "E  Scratch Mothilda", func():
		main.play_sfx("whirr")
		main.spawn_burst(rest.global_position + Vector3.UP * 1.2, Color(0.97, 0.92, 0.84), 18, 0.2)
		main.open_dialog("", [["She's very soft, and quite dusty. So are you, now.", "She purrs. You didn't know they did that. Neither did she.", "She's looking at your scarf. She's trying very hard not to.",
			"She's asleep, with her eyes open. She's dreaming about cardigans.", "There's a new name tape in the jumper. It's got YOUR name on it. It isn't your jumper."][randi() % 5]]))


func spawn_moths(n: int) -> void:
	var have := get_tree().get_nodes_in_group("mothlets").size()
	for i in mini(n, 4 - have):
		var m := MothletScript.new()
		m.main = main
		m.home = to_global(TOP)
		m.ground_y = to_global(TOP).y
		m.home_radius = 13.0
		main.add_child(m)


func _clear_moths() -> void:
	for m in get_tree().get_nodes_in_group("mothlets"):
		m.queue_free()


func _give_up() -> void:
	fight = false
	gone = 0.0
	if is_instance_valid(moth):
		moth.clear()
		moth.queue_free()
	moth = null
	_clear_moths()
	main.hud.set_boss("", 0.0)
	for l in lamps:
		if l.lit:
			snuff(l, 0.0)


func on_moth_beaten() -> void:
	fight = false
	var lies: Vector3 = moth.position
	moth.queue_free()
	moth = null
	_bed_down(lies)
	var first := not beaten
	beaten = true
	main.moth_beaten = true
	main.has_silk = true
	_clear_moths()
	main.hud.set_boss("", 0.0)
	for l in lamps:
		if not l.lit:
			l.cold = 0.0
			light_up(l)
	if not first:
		return
	main.glass += 260
	main.play_sfx("pearl")
	main.player.dress_wing()
	main.save_game()
	get_tree().create_timer(1.6).timeout.connect(func():
		main.open_dialog("", ["She sits down in the middle of the rug, all at once, like a dropped cushion, and sneezes.", "Then she shuffles over, and gives you what's left of the jumper. It's been chewed very soft. It weighs about as much as a good idea.",
			"(MOTHSILK! You've sewn it into your cape. You glide a good deal further on it, and a bit further than you meant to. +260 doubloons.)\n\nShe'd like the lamps left on, if you're not using them."]))


# ---------------------------------------------------------------- keeping it

func pack() -> Dictionary:
	return {"seen": seen, "beaten": beaten, "found": found, "given": given}


func unpack(d: Dictionary) -> void:
	seen = bool(d.get("seen", false))
	beaten = bool(d.get("beaten", false))
	main.moth_beaten = beaten
	main.has_silk = beaten
	found = []
	given = []
	for k in ["found", "given"]:
		var list: Variant = d.get(k, [])
		if typeof(list) != TYPE_ARRAY:
			continue
		for i in list:
			if int(i) >= 0 and int(i) < LOST.size() and not get(k).has(int(i)):
				get(k).append(int(i))
