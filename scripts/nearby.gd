extends Node
## How much detail a thing's drawn with goes by how far off it is, and the engine measures that to one corner of it. For
## anything wide (a wood, a cliff, all the rocks on a beach) the corner can be thirty metres from the bit you're stood
## next to, and you'd get the version meant for the horizon. This works out how far off the nearest bit really is.

const WIDE := 3.0              # metres across; anything smaller, a corner's near enough
const FAR := 150.0

var things: Array = []         # [node, its box, where it was when that was measured]
var known := {}                # which nodes those are, so nothing's down twice
var turn := 0


func _ready() -> void:
	process_priority = 60
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		_weigh(n)
	get_tree().node_added.connect(func(n: Node):
		if n is GeometryInstance3D:
			_weigh.call_deferred(n))


func _weigh(n: Variant) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree() or known.has(n.get_instance_id()):
		return
	var m: Mesh = null
	if n is MeshInstance3D:
		m = n.mesh
	elif n is MultiMeshInstance3D and n.multimesh != null:
		m = n.multimesh.mesh
	if m == null or not m.has_meta("lods"):
		return
	var box: AABB = n.global_transform * n.get_aabb()
	if box.get_longest_axis_size() > WIDE:
		things.append([n, box, n.global_position])
		known[n.get_instance_id()] = true


func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or things.is_empty():
		return
	var eye := cam.global_position
	var back := cam.global_basis.z
	var gone := false
	for i in ceili(things.size() / 5.0):
		turn = (turn + 1) % things.size()
		var q: Array = things[turn]
		var n: Variant = q[0]
		if not is_instance_valid(n) or not n.is_inside_tree():
			gone = true
			continue
		var at: Vector3 = n.global_position
		if at != q[2]:
			q[1] = n.global_transform * n.get_aabb()
			q[2] = at
		var box: AABB = q[1]
		var near := eye.distance_to(eye.clamp(box.position, box.end))
		var bias := 1.0
		if near < FAR and near > 0.0:
			var corner := box.position + Vector3(box.size.x if back.x > 0.0 else 0.0, box.size.y if back.y > 0.0 else 0.0, box.size.z if back.z > 0.0 else 0.0)
			bias = clampf(eye.distance_to(corner) / maxf(near, 0.5), 1.0, 60.0)
		if absf(n.lod_bias - bias) > 0.05 * bias:
			n.lod_bias = bias
	if gone:
		things = things.filter(func(t): return is_instance_valid(t[0]) and t[0].is_inside_tree())
		turn = 0
		known.clear()
		for t in things:
			known[t[0].get_instance_id()] = true
