extends RefCounted
## The lie of the land. Every isle has a green in the middle that main builds, and beyond it
## whatever tools/blender/lands.py says: hills, cliffs, bays, reefs. This raises that, and answers
## questions about it: how high is the ground here, how far is the shore that way.

const Toon = preload("res://scripts/toon.gd")
const Msh = preload("res://scripts/msh.gd")
const Landform = preload("res://scripts/landform.gd")
const TuftScript = preload("res://scripts/tuft.gd")
const TREE := 0
const STONE := 1
const TUFT := 2
const FLOWER := 3
const BEACH := 4

static var _book := {}
static var _raw := PackedByteArray()
static var _base := 0
static var _shapes := {}       # what each isle is to stand on: worked out once, kept for next time


static func _open() -> void:
	if not _book.is_empty():
		return
	var file := FileAccess.get_file_as_bytes("res://land/isles.dat")
	_raw = file.slice(4).decompress(file.decode_u32(0), FileAccess.COMPRESSION_DEFLATE)
	var n := _raw.decode_u32(0)
	_book = JSON.parse_string(_raw.slice(4, 4 + n).get_string_from_utf8())
	_base = 4 + n
	for key in _book:
		if key != "sea":
			_book[key]["key"] = key


static func at(centre: Vector3) -> Dictionary:
	## What there is to know about the isle whose green is here, or nothing.
	_open()
	for key in _book:
		if key != "sea" and absf(_book[key].at[0] - centre.x) < 1.0 and absf(_book[key].at[1] - centre.z) < 1.0:
			return _book[key]
	return {}


static func sea() -> Dictionary:
	## The map of shallows: {"px", "box", "data"}, two bytes a spot.
	_open()
	var s: Dictionary = _book.sea
	var from := _base + int(s.from)
	return {"px": int(s.px), "box": float(s.box), "data": _raw.slice(from, from + int(s.px) * int(s.px) * 2)}


static func y_at(land: Dictionary, x: float, z: float) -> float:
	## How high the ground is, x and z from the middle of the isle. Well under the sea if you're off it.
	if land.is_empty():
		return -99.0
	var g: Array = land.grid
	var w := int(g[2])
	var fx := x - float(g[0])
	var fz := z - float(g[1])
	if fx < 0.0 or fz < 0.0 or fx >= w - 1 or fz >= int(g[3]) - 1:
		return -99.0
	var i := int(fx)
	var k := int(fz)
	var o := _base + int(land.from) + (k * w + i) * 2
	var a := lerpf(_raw.decode_s16(o), _raw.decode_s16(o + 2), fx - i)
	var b := lerpf(_raw.decode_s16(o + w * 2), _raw.decode_s16(o + w * 2 + 2), fx - i)
	return lerpf(a, b, fz - k) * 0.01


static func ground(isl: Dictionary, p: Vector3) -> float:
	return y_at(isl.get("land", {}), p.x - isl.pos.x, p.z - isl.pos.z)


static func reach(isl: Dictionary, p: Vector3) -> float:
	## How far the isle goes in that direction. The same sort of number as isl.r, so what's
	## written for round isles still reads right.
	var land: Dictionary = isl.get("land", {})
	if land.is_empty():
		return isl.r
	var a := atan2(p.z - isl.pos.z, p.x - isl.pos.x)
	var far: Array = land.far
	var u := fposmod(a / TAU, 1.0) * far.size() - 0.5
	var i := posmod(floori(u), far.size())
	return maxf(lerpf(far[i], far[(i + 1) % far.size()], u - floorf(u)) / 1.06, isl.r)


static func afloat(p: Vector3, gap := 4.0) -> Vector3:
	## The same spot, or if the land's got there first, the nearest water to it.
	_open()
	for key in _book:
		if key == "sea":
			continue
		var land: Dictionary = _book[key]
		var mid := Vector3(land.at[0], 0, land.at[1])
		var out := (p - mid) * Vector3(1, 0, 1)
		var d := out.length()
		if d > 90.0 or d < 0.5:
			continue
		var dir := out / d
		while d < 120.0 and _near_land(land, dir * d, gap):
			d += 1.0
		p = Vector3(mid.x + dir.x * d, p.y, mid.z + dir.z * d)
	return p


static func _near_land(land: Dictionary, q: Vector3, gap: float) -> bool:
	for o in [Vector3.ZERO, Vector3(gap, 0, 0), Vector3(-gap, 0, 0), Vector3(0, 0, gap), Vector3(0, 0, -gap)]:
		if y_at(land, q.x + o.x, q.z + o.z) > -1.2:
			return true
	return false


static func aside(land: Dictionary, p: Vector3, room := 2.6) -> Vector3:
	## p, or just off to the side if there's a path through it.
	for line in land.get("path", []):
		for i in line.size() / 3 - 1:
			var a := Vector2(line[i * 3], line[i * 3 + 1])
			var b := Vector2(line[i * 3 + 3], line[i * 3 + 4])
			var q := Vector2(p.x, p.z)
			var near := Geometry2D.get_closest_point_to_segment(q, a, b)
			var off := q - near
			if off.length() < room:
				var side := off.normalized() if off.length() > 0.05 else (b - a).orthogonal().normalized()
				near += side * room
				p = Vector3(near.x, p.y, near.y)
	return p


static func off_path(land: Dictionary, at: Vector2) -> float:
	## How far it is to the nearest path.
	var best := 999.0
	for line in land.get("path", []):
		for i in line.size() / 3 - 1:
			best = minf(best, Geometry2D.get_closest_point_to_segment(at, Vector2(line[i * 3], line[i * 3 + 1]), Vector2(line[i * 3 + 3], line[i * 3 + 4])).distance_to(at))
	return best


static func grown(land: Dictionary, kind: int) -> Array:
	## [position, turn, size] of everything of that sort.
	var out: Array = []
	for g in land.get("grow", []):
		if int(g[0]) == kind:
			out.append([Vector3(g[1], g[2], g[3]), float(g[4]), float(g[5])])
	return out


static func coasts(land: Dictionary) -> Array:
	var out: Array = []
	for ring in land.get("shore", []):
		var p := PackedVector2Array()
		for i in ring.size() / 2:
			p.append(Vector2(ring[i * 2], ring[i * 2 + 1]))
		out.append(p)
	return out


# ---------------------------------------------------------------- raising it

static func shape_(model: String) -> ConcavePolygonShape3D:
	## Something to stand on, the very shape it looks.
	if not _shapes.has(model):
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(Msh.faces(model))
		_shapes[model] = shape
	return _shapes[model]


static func paint_(paint: Dictionary) -> ShaderMaterial:
	var m := Toon.mat_unique(paint.rock)
	m.set_shader_parameter("surface", 7)
	m.set_shader_parameter("albedo2", paint.grass)
	m.set_shader_parameter("land_sand", paint.sand)
	m.set_shader_parameter("land_earth", paint.earth)
	m.set_shader_parameter("grass_line", 1.42)
	return m


static func raise_(main: Node, body: StaticBody3D, land: Dictionary, paint: Dictionary, snow := false) -> void:
	## paint: sand, earth, grass, rock.
	var mi := MeshInstance3D.new()
	mi.name = "Land"
	mi.mesh = Msh.mesh("land_" + land.key)
	var m := paint_(paint)
	if snow:
		m.set_shader_parameter("cling", 0.52)
	mi.material_override = m
	mi.set_meta("loose", true)
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.shape = shape_("land_" + land.key)
	body.add_child(cs)
	# What a hull bumps into: posts and rails, just off the shore.
	var wall := StaticBody3D.new()
	wall.collision_layer = 2
	wall.collision_mask = 0
	body.add_child(wall)
	for ring in land.wall:
		var n: int = ring.size() / 2
		for i in n:
			var a := Vector2(ring[i * 2], ring[i * 2 + 1])
			var j := (i + 1) % n
			var d := Vector2(ring[j * 2], ring[j * 2 + 1]) - a
			var box := BoxShape3D.new()
			box.size = Vector3(d.length() + 0.5, 6.0, 1.1)
			var rail := CollisionShape3D.new()
			rail.shape = box
			var mid := a + d * 0.5
			rail.position = Vector3(mid.x, 0, mid.y)
			rail.rotation.y = -d.angle()
			wall.add_child(rail)


static func plant(main: Node, body: StaticBody3D, land: Dictionary, ground_: Dictionary, paint: Dictionary, wild: bool) -> void:
	## Stones everywhere; trees, grass and flowers only where the isle doesn't see to its own.
	var g := RandomNumberGenerator.new()
	g.seed = hash(land.key)
	for q in grown(land, STONE):
		var s: float = q[2]
		var mi := Toon.add(body, Landform.rock_mesh(g.randf() * 50.0), paint.rock, q[0] - Vector3(0, s * 0.1, 0), Vector3(g.randf_range(-8, 8), rad_to_deg(q[1]), g.randf_range(-8, 8)), Vector3(s, s * g.randf_range(0.75, 1.15), s))
		mi.material_override = Toon.mat(paint.rock.darkened([0.0, 0.05, 0.1, 0.15][g.randi() % 4]))
		mi.visibility_range_end = 150.0 if s < 0.9 else 0.0
		if s > 0.85:
			var ball := SphereShape3D.new()
			ball.radius = s * 0.8
			main._collider(body, q[0], ball)
	if wild:
		return
	var dice: int = main.rng.state
	for q in grown(land, TREE):
		main._palm(body, q[0] - Vector3(0, 0.12, 0), q[2])
	main.rng.state = dice
	# One tuft in five can be cut. The rest is a carpet.
	var green: Color = ground_.get("tuft", paint.grass.lightened(0.06)) if ground_.has("grass") else Color(0.36, 0.68, 0.26)
	var carpet: Array = []
	var k := 0
	for q in grown(land, TUFT):
		k += 1
		if k % 5 == 0:
			var tuft := TuftScript.new()
			tuft.main = main
			tuft.position = body.position + q[0]
			tuft.rotation.y = q[1]
			tuft.color = green
			main.add_child(tuft)
		else:
			carpet.append(Transform3D(Basis(Vector3.UP, q[1]).scaled(Vector3.ONE * g.randf_range(0.8, 1.35)), q[0] + Vector3(0, 0.22, 0)))
	_carpet(body, TuftScript.TUFT_MESH, carpet, green, 0.3, -0.22)
	var leaves: Array = []
	var petals := [[], []]
	for q in grown(land, FLOWER):
		var xf := Transform3D(Basis(Vector3.UP, q[1]).scaled(Vector3.ONE * q[2]), q[0] - Vector3(0, 0.02, 0))
		leaves.append(xf)
		petals[g.randi() % 2].append(xf)
	var cols := [Color(0.66, 0.42, 0.82), Color(0.95, 0.5, 0.6), Color(0.97, 0.95, 0.88), Color(0.98, 0.72, 0.28)]
	var first := g.randi() % 4
	_carpet(body, Toon.model("flower_leaves"), leaves, Color(0.3, 0.5, 0.24), 0.12, 0.0)
	_carpet(body, Toon.model("flower_hearts"), leaves, Color(0.98, 0.78, 0.3), 0.12, 0.0)
	for i in 2:
		_carpet(body, Toon.model("flower_petals"), petals[i], cols[(first + i * (1 + g.randi() % 3)) % 4], 0.12, 0.0)


static func _carpet(body: Node3D, mesh: Mesh, where: Array, color: Color, sway: float, floor_: float) -> void:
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
	mi.material_override = Toon.mat_double_sway(color, sway, floor_)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 120.0
	mi.add_to_group("carpets")
	body.add_child(mi)
