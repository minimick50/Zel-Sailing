extends RefCounted
## Irregular, faceted land meshes: jagged banks, shorelines and rock lumps,
## so islands don't read as neat round tiers.


static func _wobble(a: float, rseed: float, amount: float) -> float:
	return (sin(a * 3.0 + rseed) * 0.5 + sin(a * 7.0 + rseed * 2.3) * 0.3 + sin(a * 13.0 + rseed * 4.1) * 0.2) * amount


## A frustum whose top and bottom edges wander in and out.
## Centred on the origin: y runs from -h/2 to h/2. Optional flat top cap.
static func bank(r_top: float, r_bot: float, h: float, segs: int, jitter: float, rseed: float, cap := true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0xFFFFFFFF)
	var top: Array[Vector3] = []
	var bot: Array[Vector3] = []
	for i in segs:
		var a := TAU * i / segs
		var d := Vector3(cos(a), 0, sin(a))
		var rt := r_top + _wobble(a, rseed, jitter)
		var rb := r_bot + _wobble(a + 0.4, rseed + 1.7, jitter * 1.3)
		top.append(d * rt + Vector3(0, h * 0.5 + _wobble(a, rseed + 3.0, jitter * 0.12), 0))
		bot.append(d * rb + Vector3(0, -h * 0.5, 0))
	for i in segs:
		var j := (i + 1) % segs
		st.add_vertex(top[i])
		st.add_vertex(bot[i])
		st.add_vertex(bot[j])
		st.add_vertex(top[i])
		st.add_vertex(bot[j])
		st.add_vertex(top[j])
		if cap:
			st.add_vertex(Vector3(0, h * 0.5, 0))
			st.add_vertex(top[i])
			st.add_vertex(top[j])
	st.generate_normals()
	return st.commit()


## A pillar of weathered rock: tilted strata with ledges, chamfers and flat faces.
## Centred on the origin like bank(), and it stays close to the same radii.
static func strata(r_top: float, r_bot: float, h: float, segs: int, rseed: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0xFFFFFFFF)
	var layers := maxi(2, int(round(h / 1.5)))
	var ys: Array[float] = [0.0]
	for i in range(1, layers):
		ys.append((i + sin(rseed * 3.7 + i * 2.1) * 0.34) / layers)
	ys.append(1.0)
	var under: Array[Vector3] = []
	for l in layers:
		var f0 := ys[l]
		var f1 := ys[l + 1]
		var th := (f1 - f0) * h
		var turn := rseed + l * 1.7
		var grow := 1.0 + sin(rseed * 1.9 + l * 2.7) * 0.075
		var shift := Vector3(sin(turn * 1.3), 0, cos(turn * 2.1)) * lerpf(r_bot, r_top, f0) * 0.05
		var lip := minf(0.2, th * 0.2)
		# Bed lines tilt and ripple, except at the very top and bottom.
		var tilt0 := 0.0 if l == 0 else 0.16
		var tilt1 := 0.0 if l == layers - 1 else 0.16
		var rows: Array = [[f0, 0.0, 0.93, tilt0], [f0, lip, 1.0, tilt0], [f1, -lip, 0.985, tilt1], [f1, 0.0, 0.92, tilt1]]
		var rings: Array = []
		for row in rows:
			var ring: Array[Vector3] = []
			for i in segs:
				var a := TAU * i / segs
				# Broad flats and corners rather than a smooth round.
				var facet := 1.0 + 0.06 * sin(a * 4.0 + turn) + 0.045 * sin(a * 7.0 + turn * 2.3) + 0.02 * sin(a * 13.0 + turn)
				var bed: float = rseed * 2.0 + row[0] * 40.0
				var y: float = -h * 0.5 + row[0] * h + row[1] + (sin(a + bed) + 0.4 * sin(a * 3.0 + bed * 1.7)) * row[3]
				var r: float = lerpf(r_bot, r_top, row[0]) * grow * row[2] * facet
				ring.append(Vector3(cos(a) * r, y, sin(a) * r) + shift)
			rings.append(ring)
		if not under.is_empty():
			_join(st, under, rings[0], segs)
		for k in 3:
			_join(st, rings[k], rings[k + 1], segs)
		under = rings[3]
	for i in segs:
		st.add_vertex(Vector3(0, h * 0.5, 0))
		st.add_vertex(under[i])
		st.add_vertex(under[(i + 1) % segs])
	st.generate_normals()
	return st.commit()


## A pancake of turf: a soft domed top whose ragged skirt hangs over the rock below.
static func turf(r: float, h: float, rseed: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var segs := 56
	var rings: Array = []
	for row in [[0.55, 0.0, 0.0], [0.88, -0.02, 0.0], [0.98, -0.1, 0.1], [1.03, -0.26, 0.5], [1.0, -0.42, 1.0], [0.9, -0.4, 1.0]]:
		var ring: Array[Vector3] = []
		for i in segs:
			var a := TAU * i / segs
			var edge := 1.0 + _wobble(a, rseed, 0.05)
			var drip := pow(absf(sin(a * 4.0 + rseed)) * 0.6 + absf(sin(a * 7.0 + rseed * 1.7)) * 0.4, 2.0) * 0.55
			ring.append(Vector3(cos(a) * r * row[0] * edge, h * 0.5 + row[1] - drip * row[2], sin(a) * r * row[0] * edge))
		rings.append(ring)
	for k in rings.size() - 1:
		_join(st, rings[k + 1], rings[k], segs)
	for i in segs:
		st.add_vertex(Vector3(0, h * 0.5, 0))
		st.add_vertex(rings[0][i])
		st.add_vertex(rings[0][(i + 1) % segs])
	st.index()
	st.generate_normals()
	return st.commit()


static func _join(st: SurfaceTool, lo: Array, hi: Array, segs: int) -> void:
	for i in segs:
		var j := (i + 1) % segs
		for v in [hi[i], lo[i], lo[j], hi[i], lo[j], hi[j]]:
			st.add_vertex(v)


## One of the chiselled Blender rocks (radius about 1, flat base at y -0.35).
static func rock_mesh(rseed: float) -> Mesh:
	var names := ["rock_a", "rock_b", "rock_c", "rock_d", "rock_a", "rock_b"]
	return load("res://scripts/toon.gd").model(names[int(absf(rseed) * 7.0) % names.size()])


## A low, faceted boulder with a flattened base.
static func boulder(size: float, rseed: float) -> ArrayMesh:
	var sm := SphereMesh.new()
	sm.radius = size
	sm.height = size * 2.0
	sm.radial_segments = 7
	sm.rings = 4
	var arrays := sm.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for k in verts.size():
		var v := verts[k]
		var n := sin(v.x * 3.1 + rseed) * cos(v.z * 2.7 + rseed * 1.3) * 0.22 + sin(v.y * 4.0 + rseed * 0.7) * 0.1
		v *= 1.0 + n
		v.y = maxf(v.y, -size * 0.35)
		verts[k] = v
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0xFFFFFFFF)
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for k in idx.size():
		st.add_vertex(verts[idx[k]])
	st.generate_normals()
	return st.commit()
