extends Node
## Nothing in the game is allowed to get plainer. docs/quality.json is how much detail there is in every model (all of
## it, and what's left of it at each distance), on every isle, and in the picture settings. Less than that is a failure.
## UPDATE=1 raises the marks to what's there now, and never lowers one. To lower one somebody has to type it in.
const Msh = preload("res://scripts/msh.gd")
const FILE := "res://docs/quality.json"
const FAR := [3, 6, 12, 25, 50]
var bad := 0
var good := 0
var now := {"models": {}, "seen": {}, "isles": {}, "things": {}, "settings": {}, "sounds": {}}


func ok(what: String, yes: bool, note := "") -> void:
	if yes: good += 1
	else:
		bad += 1
		print("[quality] FAIL  %s  %s" % [what, note])


func _ready() -> void:
	_models()
	_sounds()
	var main: Node = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	for i in 30: await get_tree().physics_frame
	_settings(main)
	_isles(main)
	# (Only with a screen: without one nothing's got a size. tools/bench/looks.sh does it with one.)
	if DisplayServer.get_name() != "headless": await _up_close(main)
	var was: Dictionary = {}
	if FileAccess.file_exists(FILE): was = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	_compare(was)
	if OS.get_environment("UPDATE") != "": _save(was)
	print("[quality] %d models, %d of them people or creatures, %d isles" % [now.models.size(), now.seen.size(), now.isles.size()])
	print("[quality] done ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)


func _models() -> void:
	for f in DirAccess.get_files_at("res://models"):
		if not f.ends_with(".msh"): continue
		var b := FileAccess.get_file_as_bytes("res://models/" + f)
		var d := b.slice(4).decompress(b.decode_u32(0), FileAccess.COMPRESSION_BROTLI)
		var h: Dictionary = JSON.parse_string(d.slice(4, 4 + d.decode_u32(0)).get_string_from_utf8())
		var n := f.trim_suffix(".msh")
		now.models[n] = int(h.i) / 3
		if h.get("bones", []).size() < 4: continue
		# What's drawn of it that far away, on a 1080 screen, with Graphics on Normal.
		var wide := 4 if int(h.n) > 65535 else 2
		var row: Array = []
		for m in FAR:
			var let: float = 2.5 * m * 2.0 * tan(deg_to_rad(30.0)) / 1080.0
			var tris := int(h.i) / 3
			for l in h.lods:
				if float(l[0]) <= let: tris = int(l[1]) / wide / 3
			row.append(tris)
		now.seen[n] = row


func _sounds() -> void:
	for f in DirAccess.get_files_at("res://audio"):
		if f.ends_with(".import"): continue
		now.sounds[f] = FileAccess.get_file_as_bytes("res://audio/" + f).size()


func _settings(main: Node) -> void:
	for level in [1, 2]:
		main.settings["gfx"] = float(level)
		main._apply_gfx(level)
		now.settings["edges_%d" % level] = int(get_viewport().msaa_3d)
		now.settings["keeps_%d" % level] = 100.0 / get_viewport().mesh_lod_threshold
		now.settings["sharpness_%d" % level] = snappedf(get_viewport().scaling_3d_scale, 0.001)
		now.settings["shadows_%d" % level] = main.sun.directional_shadow_max_distance if main.sun.shadow_enabled else 0.0


func tris(m: Mesh) -> int:
	if m == null: return 0
	if not m is ArrayMesh:
		var a: Array = m.get_mesh_arrays() if m is PrimitiveMesh else []
		return a[Mesh.ARRAY_INDEX].size() / 3 if a.size() > Mesh.ARRAY_INDEX and a[Mesh.ARRAY_INDEX] != null else 0
	var n := 0
	for i in m.get_surface_count():
		var k: int = m.surface_get_array_index_len(i)
		n += (k if k > 0 else m.surface_get_array_len(i)) / 3
	return n


func _isles(main: Node) -> void:
	var seen := {}
	for isl in main.islands:
		if isl.name != "":
			now.isles[isl.name] = 0
			now.things[isl.name] = 0
	var all: Array = main.find_children("*", "GeometryInstance3D", true, false)
	for g in all:
		var n := 0
		if g is MeshInstance3D: n = _of(g.mesh, seen)
		elif g is MultiMeshInstance3D and g.multimesh != null: n = _of(g.multimesh.mesh, seen) * g.multimesh.instance_count
		if n == 0: continue
		var at: Vector3 = g.global_position
		if g is MultiMeshInstance3D and g.multimesh.instance_count > 0 and at.length() < 1.0: at = g.global_transform * g.multimesh.get_instance_transform(0).origin
		for isl in main.islands:
			if isl.name != "" and Vector2(at.x - isl.pos.x, at.z - isl.pos.z).length() < main.Land.reach(isl, at) + 4.0 and at.y > -8.0 and at.y < 70.0:
				now.isles[isl.name] += n
				# (Things somebody's sculpted. A board made of fourteen boxes isn't fourteen things.)
				if not ((g.mesh if g is MeshInstance3D else g.multimesh.mesh) is PrimitiveMesh): now.things[isl.name] += 1
				break


func _of(m: Mesh, seen: Dictionary) -> int:
	if not seen.has(m): seen[m] = tris(m)
	return seen[m]


func _up_close(main: Node) -> void:
	## Stood next to a wood or a beach full of rocks, you get the good ones: the engine goes by a corner of the lot of them.
	var cam := Camera3D.new()
	main.add_child(cam)
	cam.make_current()
	main.cam_rig.set_process(false)
	var tried := 0
	for g in main.find_children("*", "MultiMeshInstance3D", true, false):
		if tried >= 12 or g.multimesh == null or g.multimesh.mesh == null or not g.multimesh.mesh.has_meta("lods") or g.multimesh.instance_count < 4 or not g.is_visible_in_tree(): continue
		var box: AABB = g.global_transform * g.get_aabb()
		if box.size.x < 14.0 or box.size.z < 8.0: continue
		tried += 1
		for way in [Vector3.RIGHT, Vector3.BACK]:
			cam.global_position = box.get_center() + way * (box.size * 0.5 + Vector3.ONE * 2.0)
			cam.look_at(box.get_center())
			for i in 8: await get_tree().process_frame
			var back := cam.global_basis.z
			var far := cam.global_position.distance_to(box.position + Vector3(box.size.x if back.x > 0.0 else 0.0, box.size.y if back.y > 0.0 else 0.0, box.size.z if back.z > 0.0 else 0.0))
			ok("two metres from a lot of things, they're drawn as if you're two metres away", far / g.lod_bias < 3.2, "as if %.1f" % (far / g.lod_bias))
	ok("somewhere to stand", tried > 5, str(tried))


func _compare(was: Dictionary) -> void:
	for n in was.get("models", {}):
		ok("%s is still in the game" % n, now.models.has(n))
		if now.models.has(n): ok("%s is as good as it was" % n, now.models[n] >= int(was.models[n]) * 0.99, "%d triangles, was %d" % [now.models[n], was.models[n]])
	for n in was.get("seen", {}):
		if not now.seen.has(n): continue
		for i in FAR.size():
			ok("%s from %d metres" % [n, FAR[i]], now.seen[n][i] >= int(was.seen[n][i]) * 0.99, "%d triangles, was %d" % [now.seen[n][i], was.seen[n][i]])
	for k in ["isles", "things"]:
		for n in was.get(k, {}):
			ok("%s: %s" % [n, "as much detail" if k == "isles" else "as much on it"], now[k].get(n, 0) >= int(was[k][n]) * 0.95, "%d, was %d" % [now[k].get(n, 0), was[k][n]])
	for n in was.get("settings", {}):
		ok("picture setting %s" % n, float(now.settings.get(n, 0)) >= float(was.settings[n]) - 0.01, "%s, was %s" % [now.settings.get(n, 0), was.settings[n]])
	for n in was.get("sounds", {}):
		ok("sound %s" % n, now.sounds.get(n, 0) >= int(was.sounds[n]) * 0.95, "%d bytes, was %d" % [now.sounds.get(n, 0), was.sounds[n]])


func _save(was: Dictionary) -> void:
	for k in now:
		for n in was.get(k, {}):
			if not now[k].has(n): now[k][n] = was[k][n]
			elif now[k][n] is Array:
				for i in now[k][n].size(): now[k][n][i] = maxi(now[k][n][i], int(was[k][n][i]))
			elif now[k][n] is int: now[k][n] = maxi(now[k][n], int(was[k][n]))
			else: now[k][n] = maxf(now[k][n], float(was[k][n]))
	var f := FileAccess.open(ProjectSettings.globalize_path(FILE), FileAccess.WRITE)
	f.store_string(JSON.stringify(now, "\t", true).replace(",\n\t\t\t", ", ").replace("[\n\t\t\t", "[").replace("\n\t\t]", "]") + "\n")
