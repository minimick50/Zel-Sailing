extends RefCounted
## Reads the packed models in models/ (made by tools/pack_models.py). The buffers
## inside are already in the form Godot keeps them, so nothing is done per point.

static var _open := {}
static var _solid := {}         # land and hills, until they have been stood on


static func mesh(model: String) -> ArrayMesh:
	return _read(model).mesh


static func bones(model: String) -> Array:
	## [name, parent, [x, y, z]] for each joint, parents first.
	return _read(model).bones


static func faces(model: String) -> PackedVector3Array:
	## Its triangles, for standing on. Only for plain models (no bones, no face).
	_read(model)
	var s: Dictionary = _solid[model]
	var box: AABB = s.aabb
	var v: PackedByteArray = s.vertex_data
	var n: int = s.vertex_count
	var pts := PackedVector3Array()
	pts.resize(n)
	var step := box.size / 65535.0
	for i in n:
		pts[i] = box.position + Vector3(v.decode_u16(i * 8), v.decode_u16(i * 8 + 2), v.decode_u16(i * 8 + 4)) * step
	var d: PackedByteArray = s.index_data
	var out := PackedVector3Array()
	out.resize(s.index_count)
	var wide := n > 65535
	for i in s.index_count:
		out[i] = pts[d.decode_u32(i * 4) if wide else d.decode_u16(i * 2)]
	_solid.erase(model)
	return out


static func _read(model: String) -> Dictionary:
	if _open.has(model):
		return _open[model]
	var file := FileAccess.get_file_as_bytes("res://models/%s.msh" % model)
	if file.is_empty():
		push_error("No model called " + model)
		return {"mesh": ArrayMesh.new(), "bones": []}
	var d := file.slice(4).decompress(file.decode_u32(0), FileAccess.COMPRESSION_BROTLI)
	var at := 4 + d.decode_u32(0)
	var h: Dictionary = JSON.parse_string(d.slice(4, at).get_string_from_utf8())
	var s := {"format": int(h.format), "primitive": Mesh.PRIMITIVE_TRIANGLES, "vertex_count": int(h.n), "index_count": int(h.i),
		"aabb": AABB(Vector3(h.box[0], h.box[1], h.box[2]), Vector3(h.box[3], h.box[4], h.box[5]))}
	var part := 0
	for k in ["vertex_data", "attribute_data", "skin_data", "index_data"]:
		var size := int(h.sizes[part])
		part += 1
		if size > 0:
			s[k] = d.slice(at, at + size)
			at += size
	var lods: Array = []
	for l in h.lods:
		lods.append_array([float(l[0]), d.slice(at, at + int(l[1]))])
		at += int(l[1])
	if not lods.is_empty():
		s["lods"] = lods
	if h.has("bone_boxes"):
		s["bone_aabbs"] = h.bone_boxes.map(func(b): return AABB(Vector3(b[0], b[1], b[2]), Vector3(b[3], b[4], b[5])))
	var m := ArrayMesh.new()
	m.set("_surfaces", [s])
	if not lods.is_empty():
		m.set_meta("lods", true)
	if model.begins_with("land_") or model == "kn_knoll":
		_solid[model] = s
	if model.begins_with("rock_") or model == "bark":
		# Only light and shade on its points, so any colour of it can go in one batch.
		m.set_meta("grey", true)
	var out := {"mesh": m, "bones": h.get("bones", [])}
	_open[model] = out
	return out
