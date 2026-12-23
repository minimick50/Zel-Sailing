extends Node3D
## Small things that live here and would rather you didn't stand on them: butterflies over the grass,
## gulls along the sand, and crabs the size of a doubloon.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Bird = preload("res://scripts/divebird.gd")
const FLIES := 9
const CRABS := 6
const GULLS := 4
const HUES := [Color(0.98, 0.86, 0.36), Color(0.97, 0.96, 0.92), Color(0.96, 0.56, 0.24), Color(0.44, 0.66, 0.95)]

var main: Node
var flies: Array = []
var wings: Array = []          # one MultiMesh to a colour
var crabs: Array = []
var gulls: Array = []
var t := 0.0
var look_t := 0.0
var sand: Array = []           # where there's some, near you
var sand_of := ""


func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector3(0, 0, -0.06), Vector3(0.13, 0, -0.11), Vector3(0.14, 0, 0.01), Vector3(0, 0, -0.06), Vector3(0.14, 0, 0.01), Vector3(0, 0, 0.04), Vector3(0, 0, 0.0), Vector3(0.10, 0, 0.03), Vector3(0.05, 0, 0.11)]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
	var wing := st.commit()
	for h in HUES:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = wing
		mm.instance_count = FLIES * 2
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Toon.mat_double(h, Color(h, 0.12))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-4000, -100, -4000), Vector3(8000, 400, 8000))
		add_child(mi)
		wings.append(mm)


func _process(delta: float) -> void:
	if main.player == null or main.cam_rig == null:
		return
	t += delta
	look_t -= delta
	var here: bool = not main.in_cave and main.meadow.wanted() and not main.meadow.isle.is_empty() and not main.player.in_boat and main.player.cart == null
	if look_t <= 0.0:
		look_t = 0.7
		_look_about(here)
	_flutter(delta)
	_scuttle(delta)
	_perch(delta)


func _look_about(here: bool) -> void:
	var p: Vector3 = main.player.global_position
	if here:
		_find_sand(p)
	else:
		sand = []
	var fine: bool = here and main.rain < 0.2 and main.night < 0.35 and main.meadow.patch.visible
	if fine and flies.size() < FLIES:
		var a := randf() * TAU
		var at := p + Vector3(cos(a), 0, sin(a)) * randf_range(6.0, 16.0)
		var g := _grass_at(at)
		if g > -50.0:
			at.y = g + randf_range(0.7, 1.4)
			flies.append({"at": at, "to": at, "hue": randi() % HUES.size(), "t": randf() * 9.0, "a": a, "size": 0.0, "off": false})
	for f in flies:
		if not fine or Vector2(f.at.x - p.x, f.at.z - p.z).length() > 26.0:
			f.off = true
	if sand.is_empty():
		return
	if crabs.size() < CRABS and randf() < 0.7:
		var c := _spot(p, 5.0, 17.0)
		if c != Vector3.INF:
			var n := Node3D.new()
			add_child(n)
			n.global_position = c
			var look := Beasts.piece(n, "crab", {0: [Color(0.90, 0.42, 0.28), Color(0.86, 0.60, 0.40), Color(0.52, 0.46, 0.50)][randi() % 3]})
			look.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.scale = Vector3.ONE * 0.01
			n.rotation.y = randf() * TAU
			crabs.append({"n": n, "t": randf() * 5.0, "run": Vector3.ZERO, "left": 0.0, "dig": 0.0, "up": 0.0, "size": randf_range(0.13, 0.20)})
	if gulls.size() < GULLS and randf() < 0.45 and main.night < 0.6:
		var c := _spot(p, 13.0, 30.0)
		if c != Vector3.INF:
			var n := Node3D.new()
			add_child(n)
			n.global_position = c
			n.rotation.y = randf() * TAU
			var rig := Beasts.make(n, "divebird", {0: Color(0.93, 0.95, 0.97), 1: Color(0.97, 0.97, 0.96), 2: Color(0.62, 0.68, 0.76), 8: Color(1.0, 0.72, 0.22)})
			rig.scale = Vector3.ONE * 0.62
			rig.position.y = 0.24
			gulls.append({"n": n, "rig": rig, "t": randf() * 9.0, "up": 0.0, "way": Vector3.ZERO, "fly": false, "beat": 0.0, "step": randf_range(2.0, 6.0)})


func _find_sand(p: Vector3) -> void:
	## Every bit of beach on this isle, once.
	var key: String = main.meadow.isle.land.key
	if key == sand_of and not sand.is_empty():
		return
	var m: Dictionary = main.meadow.maps.get(key, {})
	sand = []
	if not m.has("tex"):
		return
	sand_of = key
	var w := int(m.size.x)
	var mid := Vector2(main.meadow.isle.pos.x, main.meadow.isle.pos.z)
	var bank: float = main.meadow.isle.r * 0.98      # the green's own bank comes down this far, and it's earth
	for o in m.all:
		var c: Color = m.img.get_pixel(o % w, o / w)
		if c.g > 0.9 and c.r > 0.35 and c.r < 1.15 and Vector2(c.b, c.a).length() < 0.45 and mid.distance_to(m.at + Vector2(o % w, o / w)) > bank:
			sand.append(Vector3(m.at.x + o % w, c.r, m.at.y + o / w))


func _spot(p: Vector3, near: float, far: float) -> Vector3:
	for k in 14:
		var s: Vector3 = sand[randi() % sand.size()]
		var d := Vector2(s.x - p.x, s.z - p.z).length()
		if d > near and d < far:
			return s
	return Vector3.INF


func _grass_at(at: Vector3) -> float:
	var m: Dictionary = main.meadow.maps.get(main.meadow.isle.land.key, {})
	if not m.has("tex"):
		return -99.0
	var i := int(round(at.x - m.at.x))
	var k := int(round(at.z - m.at.y))
	if i < 0 or k < 0 or i >= int(m.size.x) or k >= int(m.size.y):
		return -99.0
	var c: Color = m.img.get_pixel(i, k)
	return c.r if c.g > 0.8 and c.r > 1.6 else -99.0


func _flutter(delta: float) -> void:
	var p: Vector3 = main.player.global_position + Vector3.UP
	var count := [0, 0, 0, 0]
	for f in flies.duplicate():
		f.t += delta
		f.size = move_toward(f.size, 0.0 if f.off else 1.0, delta * 1.5)
		if f.off and f.size <= 0.0:
			flies.erase(f)
			continue
		if f.at.distance_to(f.to) < 0.4 or fmod(f.t, 4.0) < delta:
			var a := randf() * TAU
			f.to = f.at + Vector3(cos(a), 0, sin(a)) * randf_range(1.0, 3.2)
			var g := _grass_at(f.to) if not main.meadow.isle.is_empty() else -99.0
			f.to.y = g + randf_range(0.45, 1.5) if g > -50.0 else f.at.y
			if g < -50.0:
				f.to = f.at - (f.to - f.at)
		var away: Vector3 = f.at - p
		var shy := clampf(1.0 - away.length() / 1.8, 0.0, 1.0)
		var step: Vector3 = (f.to - f.at).normalized() * 1.1 + away.normalized() * shy * 3.2 + Vector3(0, 0.7 * sin(f.t * 5.3) + shy * 1.4, 0)
		f.at += step * delta
		f.a = lerp_angle(f.a, atan2(-step.x, -step.z), clampf(4.0 * delta, 0.0, 1.0))
		var open := 0.25 + 0.95 * absf(sin(f.t * 11.0))
		var mm: MultiMesh = wings[f.hue]
		for s in [1.0, -1.0]:
			var b := Basis(Vector3.UP, f.a) * Basis(Vector3.BACK, s * open) * Basis.from_scale(Vector3(s, 1, 1) * f.size)
			mm.set_instance_transform(count[f.hue], Transform3D(b, f.at))
			count[f.hue] += 1
	for i in 4:
		wings[i].visible_instance_count = count[i]


func _scuttle(delta: float) -> void:
	var p: Vector3 = main.player.global_position
	for c in crabs.duplicate():
		var n: Node3D = c.n
		c.t += delta
		var off: Vector3 = (n.global_position - p) * Vector3(1, 0, 1)
		var d := off.length()
		if d > 34.0 or sand.is_empty() and d > 12.0:
			crabs.erase(c)
			n.queue_free()
			continue
		if c.dig > 0.0:
			c.dig += delta
			c.up = maxf(c.up - delta * 2.6, 0.0)
			if c.up <= 0.0:
				crabs.erase(c)
				n.queue_free()
				continue
		else:
			c.up = minf(c.up + delta * 1.8, 1.0)
			if c.left > 0.0:
				c.left -= delta
				var to: Vector3 = n.global_position + c.run * delta
				var floor_ := _floor(to)
				if floor_ > -0.05 and floor_ < 1.7:
					n.global_position = Vector3(to.x, floor_, to.z)
				else:
					c.left = 0.0
				# Sideways. It's the only way they know.
				n.rotation.y = lerp_angle(n.rotation.y, atan2(c.run.x, c.run.z) + PI * 0.5, clampf(10.0 * delta, 0.0, 1.0))
				if c.left <= 0.0 and d < 5.0:
					c.dig = 0.01
			elif d < 3.6:
				c.run = off.normalized().rotated(Vector3.UP, randf_range(-0.8, 0.8)) * randf_range(3.0, 4.2)
				c.left = randf_range(0.7, 1.4)
			elif fmod(c.t, 3.5) < delta:
				c.run = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 0.9
				c.left = randf_range(0.3, 0.8)
		var hop := 0.12 * absf(sin(c.t * 26.0)) if c.left > 0.0 else 0.0
		n.scale = Vector3(1, c.up, 1) * c.size * maxf(c.up, 0.05)
		n.get_child(0).position.y = hop


func _floor(at: Vector3) -> float:
	var m: Dictionary = main.meadow.maps.get(sand_of, {})
	if not m.has("tex"):
		return -99.0
	var x: float = at.x - m.at.x
	var z: float = at.z - m.at.y
	var i := int(x)
	var k := int(z)
	if i < 0 or k < 0 or i >= int(m.size.x) - 1 or k >= int(m.size.y) - 1:
		return -99.0
	var img: Image = m.img
	return lerpf(lerpf(img.get_pixel(i, k).r, img.get_pixel(i + 1, k).r, x - i), lerpf(img.get_pixel(i, k + 1).r, img.get_pixel(i + 1, k + 1).r, x - i), z - k)


func _perch(delta: float) -> void:
	var p: Vector3 = main.player.global_position
	for g in gulls.duplicate():
		var n: Node3D = g.n
		g.t += delta
		var off: Vector3 = (n.global_position - p) * Vector3(1, 0, 1)
		var d := off.length()
		if d > 60.0 or n.global_position.y > 34.0:
			gulls.erase(g)
			n.queue_free()
			continue
		if not g.fly:
			g.step -= delta
			if g.step <= 0.0:
				g.step = randf_range(1.5, 6.0)
				g.way = Vector3(0, randf() * TAU, 0)
			n.rotation.y = lerp_angle(n.rotation.y, g.way.y, clampf(3.0 * delta, 0.0, 1.0))
			Bird.pose_bird(g.rig, -0.35, 1.0, 0.8, 0.0, 0.0)
			if d < 7.5:
				# Everybody up.
				g.fly = true
				g.way = (off.normalized().rotated(Vector3.UP, randf_range(-0.6, 0.6)) + Vector3.UP * randf_range(0.55, 0.9)).normalized()
				if randf() < 0.5:
					main.play_sfx("squawk")
				for other in gulls:
					if not other.fly and other.n.global_position.distance_to(n.global_position) < 6.0:
						other.fly = true
						other.way = g.way.rotated(Vector3.UP, randf_range(-0.7, 0.7))
			continue
		g.up = minf(g.up + delta * 1.6, 1.0)
		g.beat += delta * 13.0
		n.global_position += g.way * lerpf(2.5, 9.0, g.up) * delta
		n.rotation.y = lerp_angle(n.rotation.y, atan2(-g.way.x, -g.way.z), clampf(6.0 * delta, 0.0, 1.0))
		Bird.pose_bird(g.rig, sin(g.beat), 0.0, 1.0 - g.up, 0.0, g.t)
