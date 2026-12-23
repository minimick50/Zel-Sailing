extends Node3D
## A run of rails: where it goes, where it's broken, what hangs over it, and everything you see of it.

const Toon = preload("res://scripts/toon.gd")

const GAUGE := 0.46
const STEEL := Color(0.52, 0.50, 0.52)
const TIMBER := Color(0.42, 0.30, 0.20)

var curve := Curve3D.new()
var length := 0.0
var gaps: Array = []           # Vector2(from, to), in metres along it
var beams: Array = []          # metres along: duck
var chains: Array = []         # Vector2(from, to): it hauls you up
var loop := false
var fallen := -1.0             # everything before this has gone
var bits: Array = []           # [metres along, node]: what falls when it goes


static func lay(points: Array, broken := [], low := [], hauls := [], round_ := false) -> Node3D:
	var n := new()
	n.gaps = broken
	n.beams = low
	n.chains = hauls
	n.loop = round_
	n.curve.bake_interval = 0.25
	var m := points.size()
	for i in m:
		var a: Vector3 = points[(i - 1 + m) % m] if round_ else points[maxi(i - 1, 0)]
		var b: Vector3 = points[(i + 1) % m] if round_ else points[mini(i + 1, m - 1)]
		var here: Vector3 = points[i]
		var t := (b - a).normalized()
		n.curve.add_point(here, -t * here.distance_to(a) * 0.33, t * here.distance_to(b) * 0.33)
	if round_:
		var t0: Vector3 = ((points[1] as Vector3) - (points[m - 1] as Vector3)).normalized()
		n.curve.add_point(points[0], -t0 * (points[0] as Vector3).distance_to(points[m - 1]) * 0.33, t0)
	n.length = n.curve.get_baked_length()
	return n


func round_to(s: float) -> float:
	return fposmod(s, length) if loop else clampf(s, 0.0, length)


func at(s: float) -> Vector3:
	return curve.sample_baked(round_to(s), true)


func way(s: float) -> Vector3:
	var a := at(s - 0.5) if loop or s > 0.5 else at(0.0)
	var b := at(s + 0.5) if loop or s < length - 0.5 else at(length)
	return (b - a).normalized()


func lean(s: float) -> float:
	## How much it banks: into the bend, a bit.
	var a := way(s - 2.0)
	var b := way(s + 2.0)
	return clampf(a.cross(b).y * 0.75, -0.42, 0.42)


func frame(s: float) -> Transform3D:
	var f := way(s)
	var b := Basis.looking_at(f, Vector3.UP)
	return Transform3D(b * Basis(Vector3.FORWARD, -lean(s)), at(s))


func broken_at(s: float) -> bool:
	for g in gaps:
		if s > g.x and s < g.y:
			return true
	return false


func _ready() -> void:
	_rails()
	_sleepers()
	_trestles()
	for g in gaps:
		_broken_end(g.x, 1.0)
		_broken_end(g.y, -1.0)
		_lantern(g.x - 13.0, Color(1.0, 0.26, 0.18))
	for s in beams:
		_beam(s)


func _rails() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shape := [Vector2(-0.035, 0.0), Vector2(-0.035, 0.11), Vector2(0.035, 0.11), Vector2(0.035, 0.0)]
	var n := int(length / 0.7)
	for side in [-1.0, 1.0]:
		for i in n:
			var s0 := i * length / n
			var s1 := (i + 1) * length / n
			if broken_at((s0 + s1) * 0.5):
				continue
			var a := frame(s0)
			var b := frame(s1)
			for k in 3:
				var p: Vector2 = shape[k]
				var q: Vector2 = shape[k + 1]
				var nn := Vector3(p.y - q.y, q.x - p.x, 0).normalized()
				var v := [a * Vector3(side * GAUGE + p.x, p.y, 0), a * Vector3(side * GAUGE + q.x, q.y, 0), b * Vector3(side * GAUGE + q.x, q.y, 0), b * Vector3(side * GAUGE + p.x, p.y, 0)]
				for j in [0, 1, 2, 0, 2, 3]:
					st.set_normal((a if j < 2 else b).basis * nn)
					st.add_vertex(v[j])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := Toon.mat(STEEL).duplicate() as ShaderMaterial
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _many(mesh: Mesh, color: Color, where: Array, surface := 4) -> void:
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
	mi.material_override = Toon.mat_surface(color, surface)
	add_child(mi)


func _sleepers() -> void:
	var where: Array = []
	var s := 0.3
	var k := 0
	while s < length:
		if not broken_at(s):
			var f := frame(s)
			where.append(Transform3D(f.basis * Basis(Vector3.UP, 0.05 * sin(k * 5.1)), f * Vector3(0.04 * sin(k * 3.7), -0.06, 0)))
		s += 0.86
		k += 1
	_many(Toon.box(Vector3(1.42, 0.12, 0.26)), TIMBER, where)


func _trestles() -> void:
	if loop:
		return
	var posts: Array = []
	var ties: Array = []
	var s := 3.0
	while s < length:
		if not broken_at(s):
			var f := frame(s)
			var flat := Basis(Vector3.UP, f.basis.get_euler().y)
			for side in [-1.0, 1.0]:
				posts.append(Transform3D(flat * Basis(Vector3.FORWARD, side * 0.12), f.origin + flat * Vector3(side * 1.35, -7.1, 0)))
			ties.append(Transform3D(flat, f.origin + Vector3(0, -0.24, 0)))
			ties.append(Transform3D(flat * Basis(Vector3.FORWARD, 0.72).scaled(Vector3(1.7, 1, 1)), f.origin + Vector3(0, -2.2, 0)))
			ties.append(Transform3D(flat * Basis(Vector3.FORWARD, -0.72).scaled(Vector3(1.7, 1, 1)), f.origin + Vector3(0, -2.2, 0)))
		s += 5.6
	_many(Toon.box(Vector3(0.24, 14.0, 0.24)), TIMBER.darkened(0.25), posts)
	_many(Toon.box(Vector3(1.9, 0.2, 0.2)), TIMBER.darkened(0.12), ties)


func _broken_end(s: float, dir: float) -> void:
	## Two rails curling off into nothing.
	var f := frame(s)
	for side in [-1.0, 1.0]:
		for k in 3:
			Toon.add(self, Toon.box(Vector3(0.07, 0.11, 0.42)), STEEL.darkened(0.1), Vector3.ZERO).transform = f * Transform3D(Basis(Vector3.RIGHT, -dir * -0.28 * (k + 1)), Vector3(side * GAUGE + side * 0.05 * k * k, -0.10 * k * k, -dir * (0.2 + 0.36 * k)))


func _lantern(s: float, tint: Color) -> void:
	var f := frame(maxf(s, 1.0))
	var p := f * Vector3(1.35, 0, 0)
	Toon.add(self, Toon.cyl(0.05, 0.06, 2.2, 6), TIMBER, p + Vector3(0, 0.9, 0))
	Toon.add(self, Toon.model("lantern_frame"), Color(0.2, 0.2, 0.22), p + Vector3(0, 2.1, 0), Vector3.ZERO, Vector3.ONE * 1.5)
	var g := Toon.add(self, Toon.model("lantern_glass"), tint, p + Vector3(0, 2.1, 0), Vector3.ZERO, Vector3.ONE * 1.5)
	g.material_override = Toon.unshaded(tint.lightened(0.25))
	var l := OmniLight3D.new()
	l.light_color = tint
	l.omni_range = 7.0
	l.light_energy = 1.6
	l.position = p + Vector3(-0.3, 2.1, 0)
	l.distance_fade_enabled = true
	l.distance_fade_begin = 45.0
	l.distance_fade_length = 12.0
	add_child(l)


func _beam(s: float) -> void:
	## Low bridge.
	var f := frame(s)
	var flat := Transform3D(Basis(Vector3.UP, f.basis.get_euler().y), f.origin)
	for side in [-1.0, 1.0]:
		Toon.add(self, Toon.box(Vector3(0.34, 3.4, 0.34)), TIMBER, Vector3.ZERO).transform = flat * Transform3D(Basis(Vector3.FORWARD, side * 0.05), Vector3(side * 1.75, 0.9, 0))
	Toon.add(self, Toon.box(Vector3(4.3, 0.5, 0.5)), TIMBER.lightened(0.05), Vector3.ZERO).transform = flat * Transform3D(Basis(), Vector3(0, 1.98, 0))
	for k in 5:
		var strip := Toon.add(self, Toon.box(Vector3(0.36, 0.52, 0.03)), Color(0.96, 0.76, 0.18) if k % 2 == 0 else Color(0.14, 0.12, 0.13), Vector3.ZERO)
		strip.transform = flat * Transform3D(Basis(Vector3.FORWARD, 0.0), Vector3(-1.0 + k * 0.5, 1.98, 0.27))
		strip.material_override = Toon.unshaded(Color(0.96, 0.76, 0.18)) if k % 2 == 0 else Toon.mat(Color(0.14, 0.12, 0.13))
	_lantern(s - 9.0, Color(1.0, 0.78, 0.30))
