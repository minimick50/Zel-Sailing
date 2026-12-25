extends Node3D
## Grass. One patch of it, which goes about with you, and comes up wherever the ground is green.
## It asks the land how high it is; a look straight down says where there's a house in the way.

const Land = preload("res://scripts/land.gd")
const Toon = preload("res://scripts/toon.gd")
const SHADER = preload("res://shaders/meadow.gdshader")
const REACH := 26.0
const CELL := 0.5
const BLADES := 5
const LOOKS := 900             # looks down each tick, while it's finding its feet
const BARE := ["rimehold", "calving", "skerry", "ember", "storm"]     # no grass; there's still a beach
# Where there's a way down, nothing's growing in it. x, z, how far out.
const HOLES := {"ruin": [[-12.0, -5.0, 1.5]], "hookspire": [[3.0, 5.0, 1.3]]}
const SWEPT := {"ring": 11.4, "mire": 6.2}  # and this much of the middle's been fought on
# What washes up, where it isn't the usual: which of [cream shell, pink shell, star, pebble, stick], and what colour
const ODD := {
	"rimehold": {3: Color(0.70, 0.88, 0.98), 4: Color(0.44, 0.38, 0.36)}, "calving": {3: Color(0.70, 0.88, 0.98)}, "skerry": {3: Color(0.62, 0.74, 0.84), 4: Color(0.44, 0.38, 0.36)},
	"ember": {3: Color(0.30, 0.25, 0.27), 4: Color(0.16, 0.13, 0.13), 2: Color(0.86, 0.34, 0.18)}, "mire": {4: Color(0.30, 0.24, 0.19), 3: Color(0.36, 0.40, 0.30), 0: Color(0.66, 0.70, 0.52)},
	"storm": {3: Color(0.26, 0.28, 0.33), 4: Color(0.36, 0.33, 0.31)},
}

var main: Node
var patch: MultiMeshInstance3D
var mat: ShaderMaterial
var isle: Dictionary = {}
var maps := {}                 # key: {"img", "tex", "at", "size", "todo"}
var job := -1
var doing := ""
var tick := 0.0
var eye := Vector3(0, -999, 0)


func _ready() -> void:
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("reach", REACH)
	mat.set_shader_parameter("plot", CELL)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _clump()
	var spots: Array = []
	var n := int(REACH / CELL)
	for z in range(-n, n + 1):
		for x in range(-n, n + 1):
			if x * x + z * z <= n * n:
				spots.append(Vector3(x * CELL, 0, z * CELL))
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, Transform3D(Basis(), spots[i]))
	patch = MultiMeshInstance3D.new()
	patch.multimesh = mm
	patch.material_override = mat
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.custom_aabb = AABB(Vector3(-REACH - 1, -5, -REACH - 1), Vector3(REACH * 2 + 2, 90, REACH * 2 + 2))
	patch.visible = false
	add_child(patch)


static func _clump() -> ArrayMesh:
	## A few blades: across in UV.x, up in UV.y, which one in UV2.x. The rest's done where it stands.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in BLADES:
		for q in [[-1.0, 0.0], [1.0, 0.0], [1.0, 0.5], [-1.0, 0.0], [1.0, 0.5], [-1.0, 0.5], [-1.0, 0.5], [1.0, 0.5], [0.0, 1.0]]:
			st.set_uv(Vector2(q[0], q[1]))
			st.set_uv2(Vector2(b * 1.7 + 0.3, 0))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(q[0] * 0.03, q[1] * 0.3, 0))
	st.index()
	return st.commit()


func wanted() -> bool:
	return int(main.settings.get("gfx", 1.0)) > 0


func _process(delta: float) -> void:
	if main.cam_rig == null or main.state == "title" and main.player == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	# Most of it goes in front of you, where you're looking.
	var ahead := -cam.global_transform.basis.z * Vector3(1, 0, 1)
	ahead = ahead.normalized() if ahead.length() > 0.05 else Vector3.ZERO
	var to: Vector3 = main.player.global_position + ahead * 9.0 if cam == main.cam_rig.cam else cam.global_position + ahead * 16.0
	eye = to if eye.distance_to(to) > 40.0 else eye.lerp(to, clampf(5.0 * delta, 0.0, 1.0))
	tick -= delta
	if tick <= 0.0:
		tick = 0.35
		_choose(main.player.global_position if cam == main.cam_rig.cam else eye)
	if job >= 0 and WorkerThreadPool.is_task_completed(job):
		WorkerThreadPool.wait_for_task_completion(job)
		job = -1
	if isle.is_empty():
		patch.visible = false
		return
	var key: String = isle.land.key
	if not maps.has(key) or not maps[key].has("img"):
		patch.visible = false
		return
	var m: Dictionary = maps[key]
	if not m.todo.is_empty():
		_survey(m, isle)
		if m.todo.is_empty():
			if not m.has("tex"):
				_strand(m, isle)
			m.tex = ImageTexture.create_from_image(m.img)
			doing = ""
		elif not m.has("tex"):
			patch.visible = false
			return
	if key in BARE:
		doing = key
		patch.visible = false
		return
	if doing != key:
		doing = key
		_dress(m)
	patch.visible = true
	patch.global_position = Vector3(roundf(eye.x / CELL) * CELL, 0, roundf(eye.z / CELL) * CELL)
	mat.set_shader_parameter("eye", Vector2(eye.x, eye.z))
	mat.set_shader_parameter("hero", main.player.global_position)
	mat.set_shader_parameter("wind", Vector2(main.wind_dir.x, main.wind_dir.z))
	mat.set_shader_parameter("blow", clampf(0.55 + main.rain * 0.7, 0.0, 1.3))


func _exit_tree() -> void:
	# It's still walking about out there with a tape measure. Let it finish before the ground goes.
	if job >= 0:
		WorkerThreadPool.wait_for_task_completion(job)
		job = -1


func again(key: String) -> void:
	## Something's been put up there. Have another look.
	if maps.has(key) and maps[key].has("tex"):
		maps[key].todo = maps[key].all.duplicate()


func start_over() -> void:
	## Everything's been put down now, and some of it was grass when we last looked.
	for key in maps:
		if maps[key].has("all"):
			maps[key].todo = maps[key].all.duplicate()


func _choose(from: Vector3) -> void:
	isle = {}
	if not wanted() or main.in_cave or from.y < -4.0 or from.y > 75.0:
		return
	var best := REACH + 9.0
	for isl in main.islands:
		var land: Dictionary = isl.get("land", {})
		if land.is_empty():
			continue
		var off: Vector3 = from - isl.pos
		var g: Array = land.grid
		# How far outside its map you are.
		var d := maxf(maxf(g[0] - off.x, off.x - (g[0] + g[2])), maxf(g[1] - off.z, off.z - (g[1] + g[3])))
		if d < 0.0 and Land.ground(isl, from) > 0.0:
			d = -999.0          # you're on it, never mind whose waters you're in
		if d < best:
			best = d
			isle = isl
	if isle.is_empty():
		return
	var key: String = isle.land.key
	if not maps.has(key) and job < 0:
		maps[key] = {}
		job = WorkerThreadPool.add_task(_map.bind(isle.land, isle.pos, maps[key]), false, "meadow")


static func _map(land: Dictionary, pos: Vector3, into: Dictionary) -> void:
	## The lie of the land as a picture: r how high, g whether it's free, b and a which way it leans.
	var g: Array = land.grid
	var w := int(g[2])
	var d := int(g[3])
	var high := PackedFloat32Array()
	high.resize(w * d)
	for k in d:
		for i in w:
			high[k * w + i] = Land.y_at(land, g[0] + i + 0.001, g[1] + k + 0.001)
	var px := PackedFloat32Array()
	px.resize(w * d * 4)
	var todo: Array = []
	for k in d:
		for i in w:
			var o := k * w + i
			var y := high[o]
			var dx := (high[k * w + mini(i + 1, w - 1)] - high[k * w + maxi(i - 1, 0)]) * 0.5
			var dz := (high[mini(k + 1, d - 1) * w + i] - high[maxi(k - 1, 0) * w + i]) * 0.5
			var n := Vector3(-dx, 1.0, -dz).normalized()
			px[o * 4] = clampf(y, -20.0, 200.0)
			px[o * 4 + 1] = 1.0
			px[o * 4 + 2] = n.x
			px[o * 4 + 3] = n.z
			if y > 0.25 and n.y > 0.72:
				todo.append(o)
	# Where feet go, and where water does.
	for line in land.get("path", []):
		for j in range(0, line.size() - 5, 3):
			_tread(px, w, d, g, Vector3(line[j], line[j + 2], line[j + 1]), Vector3(line[j + 3], line[j + 5], line[j + 4]), 1.15)
	for line in land.get("rivers", []):
		for j in range(1, line.size() - 5, 3):
			_tread(px, w, d, g, Vector3(line[j], line[j + 2], line[j + 1]), Vector3(line[j + 3], line[j + 5], line[j + 4]), float(line[0]) * 0.8)
	if SWEPT.has(land.key):
		for o in w * d:
			if Vector2(g[0] + o % w, g[1] + o / w).length() < SWEPT[land.key]:
				px[o * 4 + 1] = 0.0
	for q in land.get("pools", []) + HOLES.get(land.key, []):
		for k in d:
			for i in w:
				if Vector2(g[0] + i - q[0], g[1] + k - q[1]).length() < float(q[2]) + 0.6:
					px[(k * w + i) * 4 + 1] = 0.0
	var img := Image.create_from_data(w, d, false, Image.FORMAT_RGBAF, px.to_byte_array())
	img.convert(Image.FORMAT_RGBAH)
	into.at = Vector2(pos.x + g[0], pos.z + g[1])
	into.size = Vector2(w, d)
	into.todo = todo
	into.all = todo.duplicate()
	into.img = img


static func _tread(px: PackedFloat32Array, w: int, d: int, g: Array, a: Vector3, b: Vector3, r: float) -> void:
	var a2 := Vector2(a.x - g[0], a.z - g[1])
	var b2 := Vector2(b.x - g[0], b.z - g[1])
	var far := r + 1.2
	for k in range(maxi(int(minf(a2.y, b2.y) - far), 0), mini(int(maxf(a2.y, b2.y) + far) + 2, d)):
		for i in range(maxi(int(minf(a2.x, b2.x) - far), 0), mini(int(maxf(a2.x, b2.x) + far) + 2, w)):
			var at := Vector2(i, k)
			var near := Geometry2D.get_closest_point_to_segment(at, a2, b2)
			var o := (k * w + i) * 4
			var y := lerpf(a.y, b.y, clampf(a2.distance_to(near) / maxf(a2.distance_to(b2), 0.01), 0.0, 1.0))
			if absf(px[o] - y) < 2.0:
				px[o + 1] = minf(px[o + 1], smoothstep(r * 0.7, r + 0.9, at.distance_to(near)))


func _survey(m: Dictionary, isl: Dictionary) -> void:
	## A look down at each spot of green. Anything standing on it, and it's not green.
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.new()
	q.collision_mask = 1
	var w := int(m.size.x)
	var img: Image = m.img
	var mound: float = isl.get("mound", 0.0)
	for n in mini(LOOKS, m.todo.size()):
		var o: int = m.todo.pop_back()
		var i := o % w
		var k := o / w
		var c := img.get_pixel(i, k)
		var at := Vector3(m.at.x + i, c.r, m.at.y + k)
		q.from = at + Vector3.UP * 4.0
		q.to = at + Vector3.DOWN * 0.8
		var hit := space.intersect_ray(q)
		if mound > 0.0 and not hit.is_empty() and absf(hit.position.y - 3.8) < 0.15 and Vector2(at.x - isl.pos.x, at.z - isl.pos.z).length() < mound:
			# The hump in the middle of some of them.
			img.set_pixel(i, k, Color(hit.position.y, 1.0, 0.0, 0.0))
		elif not hit.is_empty() and (hit.position.y > c.r + 0.35 or hit.normal.y < 0.55):
			c.g = 0.0
			img.set_pixel(i, k, c)
		elif not hit.is_empty():
			# What's really there, to the inch.
			c.r = hit.position.y
			img.set_pixel(i, k, c)


# ---------------------------------------------------------------- what the sea leaves

func _strand(m: Dictionary, isl: Dictionary) -> void:
	## Shells, stars, pebbles and sticks, along the sand. Most of it at the tidemark, where you'd look.
	var from: ShaderMaterial = null
	var land: MeshInstance3D = isl.body.get_node_or_null("Land")
	if land != null:
		from = land.material_override
	var rock: Color = from.get_shader_parameter("albedo") if from != null else Color(0.5, 0.5, 0.5)
	var g := RandomNumberGenerator.new()
	g.seed = hash(isl.land.key) + 5
	var heaps := [[], [], [], [], []]
	var w := int(m.size.x)
	for o in m.all:
		var c: Color = m.img.get_pixel(o % w, o / w)
		if c.g < 0.9 or c.r < 0.40 or c.r > 1.42:
			continue
		var tide := clampf(1.0 - absf(c.r - 0.72) / 0.45, 0.0, 1.0)
		if g.randf() > 0.15 + 0.30 * tide:
			continue
		var at := Vector3(m.at.x + o % w + g.randf_range(-0.45, 0.45), 0, m.at.y + o / w + g.randf_range(-0.45, 0.45))
		var near := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * (c.r + 1.5), at + Vector3.UP * (c.r - 0.8), 1))
		if near.is_empty() or near.normal.y < 0.75 or absf(near.position.y - c.r) > 0.35:
			continue
		var up: Vector3 = near.normal
		var turn := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, g.randf() * TAU)
		var kind: int = [0, 0, 0, 1, 1, 2, 3, 3, 3, 3, 4][g.randi() % 11]
		var s := g.randf_range(0.95, 1.75)
		heaps[kind].append(Transform3D(turn.scaled(Vector3.ONE * s), near.position + up * [0.0, 0.0, 0.01, -0.02, 0.03][kind]))
		if kind == 3:
			# Pebbles keep company.
			for k in g.randi() % 3:
				var off := turn * Vector3(g.randf_range(-0.5, 0.5), 0, g.randf_range(-0.5, 0.5))
				heaps[3].append(Transform3D(Basis(up, g.randf() * TAU).scaled(Vector3.ONE * s * g.randf_range(0.4, 0.8)), near.position + off - up * 0.02))
	var looks := [[_shell(), Color(0.96, 0.89, 0.78)], [_shell(), Color(0.93, 0.64, 0.58)], [_star(), Color(0.92, 0.46, 0.26)], [_pebble(), rock.lightened(0.12)], [_stick(), Color(0.62, 0.54, 0.45)]]
	var odd: Dictionary = ODD.get(isl.land.key, {})
	for k in 5:
		if heaps[k].is_empty() or not odd.is_empty() and not odd.has(k):
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = looks[k][0]
		mm.instance_count = heaps[k].size()
		for i in heaps[k].size():
			mm.set_instance_transform(i, heaps[k][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Toon.mat_double(odd.get(k, looks[k][1]))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_to_group("strand")
		add_child(mi)
	m["strand"] = heaps.map(func(h): return h.size())


static func _shell() -> ArrayMesh:
	## A fan, ribbed, lying on its face.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	var rim: Array = []
	for i in n + 1:
		var a := lerpf(-1.25, 1.25, float(i) / n)
		var r := 0.15 * (1.0 if i % 2 else 0.90)
		rim.append([Vector3(sin(a) * r * 0.62, 0.050 if i % 2 else 0.036, -cos(a) * r * 0.62), Vector3(sin(a) * r, 0.004, -cos(a) * r)])
	var hinge := Vector3(0, 0.022, 0.035)
	for i in n:
		for tri in [[hinge, rim[i][0], rim[i + 1][0]], [rim[i][0], rim[i][1], rim[i + 1][1]], [rim[i][0], rim[i + 1][1], rim[i + 1][0]]]:
			var nrm: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
			st.set_normal(nrm if nrm.y > 0.0 else -nrm)
			for v in tri:
				st.add_vertex(v)
	return st.commit()


static func _star() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top := Vector3(0, 0.055, 0)
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		var ra := 0.19 if i % 2 == 0 else 0.066
		var rb := 0.19 if i % 2 == 1 else 0.066
		var p := Vector3(cos(a) * ra, 0.004, sin(a) * ra)
		var q := Vector3(cos(b) * rb, 0.004, sin(b) * rb)
		var nrm := (q - top).cross(p - top).normalized()
		st.set_normal(nrm if nrm.y > 0.0 else -nrm)
		for v in [top, p, q]:
			st.add_vertex(v)
	return st.commit()


static func _pebble() -> Mesh:
	var s := SphereMesh.new()
	s.radius = 0.10
	s.height = 0.115
	s.radial_segments = 8
	s.rings = 4
	return s


static func _stick() -> ArrayMesh:
	## Something that was part of something.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line := [Vector3(-0.42, 0.0, 0.05), Vector3(-0.10, 0.035, -0.03), Vector3(0.18, 0.02, 0.04), Vector3(0.45, 0.05, -0.05)]
	var fat := [0.022, 0.040, 0.034, 0.012]
	for k in 3:
		for i in 5:
			var a := TAU * i / 5.0
			var b := TAU * (i + 1) / 5.0
			var u := Vector3(0, cos(a), sin(a))
			var v := Vector3(0, cos(b), sin(b))
			for q in [[line[k] + u * fat[k], u], [line[k + 1] + u * fat[k + 1], u], [line[k + 1] + v * fat[k + 1], v], [line[k] + u * fat[k], u], [line[k + 1] + v * fat[k + 1], v], [line[k] + v * fat[k], v]]:
				st.set_normal(q[1])
				st.add_vertex(q[0])
	return st.commit()


func _dress(m: Dictionary) -> void:
	mat.set_shader_parameter("lay", m.tex)
	# Spots are at the corners of the grid, not the middles of the squares.
	mat.set_shader_parameter("lay_box", Vector4(m.at.x - 0.5, m.at.y - 0.5, m.size.x, m.size.y))
	var land: MeshInstance3D = isle.body.get_node_or_null("Land")
	if land == null:
		return
	var from: ShaderMaterial = land.material_override
	for p in ["albedo2", "grass_line", "cling", "shade_tint"]:
		var v = from.get_shader_parameter(p)
		if v != null:
			mat.set_shader_parameter(p, v)
	var green: Color = from.get_shader_parameter("albedo2")
	var ground: Dictionary = isle.body.get_meta("ground", {})
	mat.set_shader_parameter("tip", (ground.get("tuft", green.lightened(0.16)) as Color).lerp(green.lightened(0.16), 0.5).lerp(Color(0.86, 0.84, 0.44), 0.16))
