extends RefCounted
## Joins the fixed pieces of a place into a few meshes once it is built, so the
## graphics card is asked for tens of things instead of hundreds. Plain painted
## pieces melt together, each keeping its colour on its points; bigger or swaying
## ones that repeat become one batch. Anything that moves later must be left out:
## give it a script, an unshaded or glowing paint, a Node3D of its own, set_meta("loose",
## true), or name it in `keep`. Holders that never move can be opened with set_meta("fixed", true).

const Toon = preload("res://scripts/toon.gd")
const SMALL := 260        # triangles; bigger pieces keep their simpler far-off versions
const BIG := 1200         # and these are batched a patch at a time, so the far side of an isle is drawn simply
const PATCH := 38.0

static var _paints := {}
static var _raw := {}
static var _looks := {}


static func run(root: Node3D, keep: Array = [], cell := 16.0, small := SMALL, own := false) -> Array:
	## Returns the paints it used. `own` gives this place its own, for things that flash when hit.
	var paints := {} if own else _paints
	var melt := {}
	var batch := {}
	var home := root.global_transform.affine_inverse()
	var stack: Array = root.get_children()
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.get_script() or n.has_meta("loose") or n in keep or not n is Node3D or not n.visible:
			continue
		if not n is MeshInstance3D:
			# A bare Node3D is often a hinge or a hub, so only go inside when told it stays put.
			if n.has_meta("fixed"):
				stack.append_array(n.get_children())
			continue
		if n.get_child_count() > 0 or n.mesh == null or n.mesh.get_surface_count() != 1 or n.skin != null or n.top_level:
			continue
		var m := n.material_override as ShaderMaterial
		if m == null or m.next_pass != null or not m.shader in [Toon.TOON_SHADER, Toon.DOUBLE_SHADER] or m.get_shader_parameter("flash") != null or m.get_shader_parameter("flutter") != null:
			continue
		var glow: Variant = m.get_shader_parameter("emission_color")
		if glow is Color and glow.a > 0.0:
			continue
		var surface := int(m.get_shader_parameter("surface")) if m.get_shader_parameter("surface") != null else 0
		var plain: bool = m.shader == Toon.TOON_SHADER and m.get_shader_parameter("use_pal") == null
		var bends: bool = m.get_shader_parameter("sway") != null
		for p in ["grain", "shade_tint", "albedo2", "can_fade", "emblem_color", "snowy"]:
			plain = plain and m.get_shader_parameter(p) == null
		var xf: Transform3D = home * n.global_transform
		var range_: float = n.visibility_range_end
		var reach := 0 if range_ == 0.0 else (1 if range_ > 260.0 else (2 if range_ > 130.0 else 3))
		if plain and not bends and surface != 6 and surface <= 8 and _triangles(n.mesh) < small and xf.basis.determinant() > 0.0:
			var at := (xf.origin / cell).round()
			var key := [n.cast_shadow, reach, at.x, at.z]
			if not melt.has(key):
				melt[key] = []
			# Its colour, and what it is made of where the alpha would be.
			melt[key].append([n, xf, Color(m.get_shader_parameter("albedo"), surface / 8.0)])
		else:
			# Same shape, any colour, if the paint is plain; otherwise the very same paint. Leaves have
			# light and shade on their points, and only want a colour to go with it.
			var many: bool = plain and surface != 6 and not (surface != 8 and not n.mesh.has_meta("grey") and n.mesh is ArrayMesh and n.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_COLOR)
			var patch := Vector2i((Vector2(xf.origin.x, xf.origin.z) / PATCH).round()) if _triangles(n.mesh) >= BIG else Vector2i.ZERO
			var key := [n.mesh.get_instance_id(), [surface, bends, m.get_shader_parameter("sway_floor")] if many else _look(m), n.cast_shadow, reach, patch]
			if not batch.has(key):
				batch[key] = []
			var c: Color = m.get_shader_parameter("albedo") if many else Color.WHITE
			if bends:
				c.a = m.get_shader_parameter("sway")
			batch[key].append([n, xf, m, many, c])
	for key in melt:
		if melt[key].size() > 1:
			_melt(root, melt[key], paints)
	for key in batch:
		if batch[key].size() > (1 if key[-1] is Vector2i and _triangles(batch[key][0][0].mesh) >= BIG else 2):
			_batch(root, batch[key], paints)
	return paints.values()


static func _triangles(m: Mesh) -> int:
	if m is ArrayMesh:
		return m.surface_get_array_index_len(0) / 3 if m.surface_get_array_index_len(0) > 0 else m.surface_get_array_len(0) / 3
	return 200


static func _look(m: ShaderMaterial) -> int:
	## The same for two paints that would draw the same.
	var id := m.get_instance_id()
	if not _looks.has(id):
		var all: Array = [m.shader.get_instance_id()]
		for u in m.shader.get_shader_uniform_list():
			all.append(m.get_shader_parameter(u.name))
		_looks[id] = hash(all)
	return _looks[id]


static func _arrays(m: Mesh) -> Array:
	var id := m.get_instance_id()
	if not _raw.has(id):
		_raw[id] = m.surface_get_arrays(0)
	return _raw[id]


static func forget() -> void:
	## Lets go of what was only needed while joining.
	_raw.clear()
	_looks.clear()


static func _paint(paints: Dictionary, surface: int, bends := false, floor_y: Variant = null) -> ShaderMaterial:
	var key := [surface, bends, floor_y]
	if not paints.has(key):
		var m := ShaderMaterial.new()
		m.shader = Toon.TOON_SHADER
		m.set_shader_parameter("tinted", true)
		m.set_shader_parameter("surface", surface)
		if bends:
			m.set_shader_parameter("sway", 1.0)
			m.set_shader_parameter("sway_floor", floor_y)
		paints[key] = m
	return paints[key]


static func _melt(root: Node3D, list: Array, paints: Dictionary) -> void:
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var far := 0.0
	for q in list:
		var a := _arrays(q[0].mesh)
		var xf: Transform3D = q[1]
		var base := pts.size()
		var count: int = a[Mesh.ARRAY_VERTEX].size()
		pts.append_array(xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		nrm.append_array(Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		var c := PackedColorArray()
		c.resize(count)
		c.fill(q[2])
		col.append_array(c)
		var from := idx.size()
		if a[Mesh.ARRAY_INDEX] == null:
			idx.resize(from + count)
			for i in count:
				idx[from + i] = base + i
		else:
			idx.append_array(a[Mesh.ARRAY_INDEX])
			for i in range(from, idx.size()):
				idx[i] += base
		far = maxf(far, q[0].visibility_range_end)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrm
	arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _paint(paints, -1)
	_settle(root, mi, list, far)


static func _batch(root: Node3D, list: Array, paints: Dictionary) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = list[0][0].mesh
	var many: bool = list[0][3]
	mm.use_colors = many
	mm.instance_count = list.size()
	var far := 0.0
	for i in list.size():
		mm.set_instance_transform(i, list[i][1])
		if many:
			mm.set_instance_color(i, list[i][4])
		far = maxf(far, list[i][0].visibility_range_end)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m: ShaderMaterial = list[0][2]
	var at: Variant = m.get_shader_parameter("surface")
	mi.material_override = _paint(paints, int(at) if at != null else 0, m.get_shader_parameter("sway") != null, m.get_shader_parameter("sway_floor")) if many else m
	_settle(root, mi, list, far)


static func _settle(root: Node3D, mi: GeometryInstance3D, list: Array, far: float) -> void:
	mi.cast_shadow = list[0][0].cast_shadow
	mi.visibility_range_end = far
	if far > 0.0:
		mi.visibility_range_end_margin = 8.0
		mi.set_meta("vr", far)
		mi.add_to_group("vr")
	root.add_child(mi)
	for q in list:
		q[0].get_parent().remove_child(q[0])
		q[0].free()
