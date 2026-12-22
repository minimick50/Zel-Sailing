extends RefCounted
## Strings of flags: a rope sagging between two points with cloths flapping from it, as one mesh.

const Toon = preload("res://scripts/toon.gd")

static var _mats := {}


static func string(parent: Node3D, a: Vector3, b: Vector3, sag: float, colors: Array, size := Vector2(0.4, 0.5), gap := 0.12, torn := 0.0, rseed := 1) -> MeshInstance3D:
	## colors: up to 14 cloth colours, used in turn. torn shreds the lower edges.
	var g := RandomNumberGenerator.new()
	g.seed = rseed
	var flat := Vector3(b.x - a.x, 0, b.z - a.z)
	var length := maxf(flat.length(), 0.01)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(t: float) -> Vector3: return Vector3(t * length, (b.y - a.y) * t - sag * 4.0 * t * (1.0 - t), 0)
	var steps := maxi(6, int(length / 0.8))
	for i in steps:
		var p: Vector3 = at.call(float(i) / steps)
		var q: Vector3 = at.call(float(i + 1) / steps)
		for off in [[Vector3(0, 0.022, 0), Vector3(0, -0.022, 0)], [Vector3(0, 0, 0.022), Vector3(0, 0, -0.022)]]:
			_quad(st, [p + off[0], q + off[0], q + off[1], p + off[1]], [0.0, 0.0, 0.0, 0.0], 15)
	var rope := a.distance_to(b)
	var count := maxi(1, int(rope / (size.x + gap)))
	for i in count:
		var mid := (i + 0.5) / count
		var half := size.x * 0.5 / rope
		var l: Vector3 = at.call(mid - half)
		var r: Vector3 = at.call(mid + half)
		var slot := i % colors.size()
		var h := size.y * g.randf_range(0.88, 1.1)
		var rows := 4
		var cols := 3
		var hem: Array = []
		for c in cols + 1:
			hem.append(1.0 - torn * g.randf_range(0.0, 0.75))
		for j in rows:
			for c in cols:
				var pts: Array = []
				var us: Array = []
				for k in [[c, j], [c + 1, j], [c + 1, j + 1], [c, j + 1]]:
					var v: float = float(k[1]) / rows * hem[k[0]]
					pts.append(l.lerp(r, float(k[0]) / cols) + Vector3(0, -v * h, 0))
					us.append(v)
				_quad(st, pts, us, slot)
	st.index()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat(colors, size.y * 0.22)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.position = a
	mi.rotation.y = atan2(-flat.z, flat.x)
	mi.visibility_range_end = maxf(length * 14.0, 130.0)
	return mi


static func _quad(st: SurfaceTool, p: Array, u: Array, slot: int) -> void:
	st.set_color(Color((slot * 16 + 8) / 255.0, 1.0, 0.5))
	st.set_normal(Vector3(0, 0, 1))
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_uv(Vector2(u[k], 0.0))
		st.add_vertex(p[k])


static func _mat(colors: Array, flutter: float) -> ShaderMaterial:
	var key := str(colors) + str(flutter)
	if not _mats.has(key):
		var m := Toon.mat_double(Color.WHITE)
		var pal := PackedColorArray()
		for i in 15:
			pal.append(colors[i % colors.size()])
		pal.append(Color(0.46, 0.36, 0.25))
		m.set_shader_parameter("use_pal", true)
		m.set_shader_parameter("pal", pal)
		m.set_shader_parameter("surface", 0)
		m.set_shader_parameter("grain", 0.05)
		m.set_shader_parameter("flutter", flutter)
		_mats[key] = m
	return _mats[key]
