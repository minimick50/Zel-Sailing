extends Node3D
## What grows under things. Ferns and toadstools where there's shade, bushes about the place,
## reeds along the wet edge, ivy down the cliffs. It leans out of your way, it can be cut, and
## it's back by the time you are.

const Toon = preload("res://scripts/toon.gd")
const Land = preload("res://scripts/land.gd")
const CELL := 40.0
const FAR := 105.0
const REGROW := 130.0
const KINDS := {
	# parts: model, which colour; then how it sways, how big, whether it throws a shadow, how wide it is to a sword
	"fern": {"parts": [["ug_fern", "leaf"]], "sway": 0.16, "size": [0.75, 1.35], "shade": false, "wide": 0.6},
	"bush": {"parts": [["ug_bush", "dark"], ["ug_berries", "berry"]], "sway": 0.05, "size": [0.9, 1.9], "shade": true, "wide": 0.7},
	"broad": {"parts": [["ug_broad", "leaf"]], "sway": 0.10, "size": [0.8, 1.4], "shade": false, "wide": 0.5},
	"reed": {"parts": [["ug_reed", "reed"], ["ug_tails", "tail"]], "sway": 0.12, "size": [0.75, 1.2], "shade": false, "wide": 0.4},
	"spike": {"parts": [["ug_spike", "leaf"], ["ug_bells", "bell"]], "sway": 0.12, "size": [0.85, 1.35], "shade": false, "wide": 0.35},
	"caps": {"parts": [["ug_caps", "cap"], ["ug_stems", "stem"]], "sway": 0.0, "size": [0.8, 1.7], "shade": false, "wide": 0.35},
	"ivy": {"parts": [["ug_ivy", "dark"]], "sway": 0.02, "size": [0.95, 1.6], "shade": false, "wide": 0.0},
}
# How much of each, by isle: under the trees, out in the open, and how thick. No line means the usual.
const USUAL := {"shade": {"fern": 5, "broad": 2, "caps": 2, "bush": 2, "spike": 1}, "open": {"bush": 3, "spike": 3, "broad": 1, "fern": 1}, "thick": 1.0, "reeds": true}
const WILD := {
	"Home Isle": {"berry": Color(0.86, 0.20, 0.22), "bell": [Color(0.88, 0.52, 0.72), Color(0.97, 0.92, 0.84), Color(0.62, 0.50, 0.86)]},
	"Breezy Isle": {"berry": Color(0.95, 0.62, 0.18), "bell": [Color(0.98, 0.80, 0.30), Color(0.96, 0.56, 0.28), Color(0.98, 0.95, 0.86)]},
	"Stone Isle": {"berry": Color(0.36, 0.42, 0.78), "bell": [Color(0.56, 0.62, 0.92), Color(0.92, 0.94, 0.98)], "cap": Color(0.58, 0.48, 0.40)},
	"Ruin Isle": {"berry": Color(0.90, 0.30, 0.40), "bell": [Color(0.98, 0.94, 0.90), Color(0.94, 0.60, 0.70)], "thick": 1.3},
	"Windspire Islet": {"berry": Color(0.98, 0.88, 0.50), "bell": [Color(0.96, 0.90, 0.98), Color(0.98, 0.70, 0.86)], "cap": Color(0.94, 0.80, 0.50)},
	"Hookspire": {"berry": Color(0.80, 0.16, 0.12), "bell": [Color(0.86, 0.26, 0.20), Color(0.98, 0.76, 0.32)], "cap": Color(0.76, 0.42, 0.18)},
	"Redsail Fort": {"berry": Color(0.24, 0.16, 0.30), "bell": [Color(0.90, 0.84, 0.66)], "thick": 0.8},
	"Emberwick Isle": {"shade": {"fern": 3, "caps": 2, "bush": 2}, "open": {"bush": 2, "fern": 2}, "berry": Color(1.0, 0.46, 0.14), "cap": Color(0.95, 0.40, 0.14), "thick": 0.6, "reeds": false},
	"Brawler's Ring": {"berry": Color(0.84, 0.34, 0.16), "bell": [Color(0.94, 0.44, 0.26), Color(0.98, 0.84, 0.48)], "thick": 0.7},
	"Lenswick": {"berry": Color(0.60, 0.94, 0.92), "bell": [Color(0.72, 0.92, 0.98), Color(0.94, 0.84, 1.0)], "cap": Color(0.46, 0.66, 0.86)},
	"The Mainland": {"berry": Color(0.80, 0.16, 0.20), "bell": [Color(0.78, 0.44, 0.76), Color(0.96, 0.92, 0.88), Color(0.66, 0.40, 0.72)], "thick": 0.8},
	"Lanternmire": {"shade": {"fern": 5, "caps": 4, "broad": 3}, "open": {"caps": 4, "fern": 4, "broad": 3, "reed": 3, "spike": 2}, "leaf": Color(0.20, 0.46, 0.34), "dark": Color(0.13, 0.32, 0.27), "berry": Color(0.55, 0.96, 0.90),
		"cap": Color(0.72, 0.34, 0.78), "bell": [Color(0.60, 0.92, 0.94), Color(0.82, 0.58, 0.96), Color(0.98, 0.88, 0.62)], "thick": 1.5},
	"Storm Isle": {"thick": 0.0, "reeds": false},
	"Rimehold": {"shade": {"bush": 1}, "open": {"bush": 1}, "berry": Color(0.90, 0.10, 0.14), "leaf": Color(0.20, 0.36, 0.32), "thick": 0.5, "reeds": false, "ivy": false},
	"Wolf Skerry": {"thick": 0.0, "reeds": false}, "The Calving": {"thick": 0.0, "reeds": false}, "The Lodger": {"thick": 0.0, "reeds": false}, "Driftmarket": {"thick": 0.0, "reeds": false},
}

var doors: Array = []          # where people have to be able to get in
var main: Node
var isles: Array = []
var aside: Array = []          # stood out of shot          # {pos, r, items, cut}
var paints := {}
var shown := true
var tick := 0.0
var g := RandomNumberGenerator.new()


func build() -> void:
	# Once there's something to stand on. The ground knows better than the map does where it is.
	await get_tree().physics_frame
	await get_tree().physics_frame
	await get_tree().physics_frame      # and once the benches are down
	if not main.places.done:
		await main.places.finished       # and the cottages
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	var busy: Array = []
	for q in main.interactables:
		busy.append(Vector2(q.pos.x, q.pos.z))
		if ["E  Into", "E  Down", "E  Go in", "E  Knock"].any(func(w): return str(q.prompt).begins_with(w)):
			doors.append(Vector2(q.pos.x, q.pos.z))
	for isl in main.islands:
		if isl.has("body") and isl.has("land") and not isl.land.is_empty():
			_isle(isl, busy)
	_heed()


func _paint(kind: Dictionary) -> ShaderMaterial:
	var key: float = kind.sway
	if not paints.has(key):
		var m := ShaderMaterial.new()
		m.shader = Toon.DOUBLE_SHADER
		m.set_shader_parameter("tinted", true)
		m.set_shader_parameter("surface", 8)
		m.set_shader_parameter("can_fade", false)
		m.set_shader_parameter("rim_strength", 0.0)
		if key > 0.0:
			m.set_shader_parameter("sway", key)
			m.set_shader_parameter("brush", true)
		paints[key] = m
	return paints[key]


func _pick(from: Dictionary) -> String:
	var all := 0
	for k in from:
		all += from[k]
	var n := g.randi() % maxi(all, 1)
	for k in from:
		n -= from[k]
		if n < 0:
			return k
	return from.keys()[0]


func _isle(isl: Dictionary, busy: Array) -> void:
	var ways: Dictionary = USUAL.merged(WILD.get(isl.name, {}), true)
	if ways.thick <= 0.0:
		return
	g.seed = hash(isl.name if isl.name != "" else str(isl.pos))
	var land: Dictionary = isl.land
	var space := get_world_3d().direct_space_state
	var here: Vector3 = isl.pos
	var near: Array = busy.filter(func(q): return q.distance_to(Vector2(here.x, here.z)) < isl.r + 70.0)
	var items: Array = []
	var taken := {}
	var put := func(kind: String, at: Vector2, low := 1.75, room := 0.7) -> bool:
		## at is off the isle's middle. Only where it's flat, dry, and nobody's built.
		var y := Land.y_at(land, at.x, at.y)
		if at.length() < isl.r * 0.71:
			y = maxf(y, 1.88)      # the old middle of the isle sits a bit proud
		if y < low:
			return false
		var w := Vector2(here.x + at.x, here.z + at.y)
		var slot := Vector2i((w / room).round())
		if taken.has(slot):
			return false
		for q in near:
			if q.distance_squared_to(w) < 2.6:
				return false
		if kind != "reed" and Land.off_path(land, at) < 1.5:
			return false      # feet go there
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(w.x, here.y + y + 5.0, w.y), Vector3(w.x, here.y + y - 1.5, w.y), 1))
		if hit.is_empty() or hit.normal.y < 0.80 or absf(hit.position.y - here.y - y) > 0.40:
			return false
		taken[slot] = true
		var k: Dictionary = KINDS[kind]
		var s := g.randf_range(k.size[0], k.size[1])
		var up: Vector3 = (Vector3.UP * 2.0 + hit.normal).normalized()
		var b := Basis(Quaternion(Vector3.UP, up)) * Basis(Vector3.UP, g.randf() * TAU)
		items.append([kind, Transform3D(b.scaled(Vector3.ONE * s), hit.position - Vector3(0, 0.03, 0)), 0])
		return true
	# Under the trees, and round the feet of stones.
	for q in isl.body.get_meta("trees", []):
		for i in int(round(g.randf_range(6.0, 12.0) * ways.thick)):
			var a := g.randf() * TAU
			put.call(_pick(ways.shade), Vector2(q.x, q.z) + Vector2(cos(a), sin(a)) * g.randf_range(0.8, 3.8))
	for q in Land.grown(land, Land.STONE):
		if q[2] > 0.5 and g.randf() < 0.65 * ways.thick:
			var a := g.randf() * TAU
			put.call(_pick(ways.shade), Vector2(q[0].x, q[0].z) + Vector2(cos(a), sin(a)) * (q[2] * 0.95 + 0.25))
	# Out in the open it comes in patches.
	var wide: float = isl.r * 1.25 + 14.0
	var patches := int(wide * wide / 21.0 * ways.thick)
	for i in patches:
		var a := g.randf() * TAU
		var mid := Vector2(cos(a), sin(a)) * sqrt(g.randf()) * wide
		var what := _pick(ways.open)
		for n in g.randi_range(3, 8):
			put.call(what if g.randf() < 0.75 else _pick(ways.open), mid + Vector2(g.randf_range(-1.9, 1.9), g.randf_range(-1.9, 1.9)))
	# Reeds at the wet edge, where it isn't all beach.
	if ways.reeds:
		for ring in Land.coasts(land):
			var i := 0
			while i < ring.size():
				i += 5 + g.randi() % 9
				if i >= ring.size() or g.randf() < 0.25:
					continue
				var p: Vector2 = ring[i]
				var inward: Vector2 = (-p).normalized()
				for n in g.randi_range(3, 7):
					put.call("reed", p + inward * g.randf_range(0.3, 1.9) + Vector2(g.randf_range(-1.3, 1.3), g.randf_range(-1.3, 1.3)), 0.12, 0.45)
	if ways.get("ivy", true):
		_ivy(isl, land, space, items, ways.thick)
	# Nothing grows across a doorway. (Afterwards, so that everything else comes up where it always did.)
	items = items.filter(func(it): return not doors.any(func(q): return Vector2(it[1].origin.x - q.x, it[1].origin.z - q.y).length() < 3.3))
	_lay(isl, items, ways)
	print_verbose("[undergrowth] %s %d" % [isl.name, items.size()])
	isles.append({"pos": here, "r": wide + 20.0, "items": items, "cut": []})


func _ivy(isl: Dictionary, land: Dictionary, space: PhysicsDirectSpaceState3D, items: Array, thick: float) -> void:
	## Finds the tops of drops, and hangs some off them.
	var wide := int(isl.r * 1.25 + 14.0)
	var most := int(wide * 2.4 * thick)
	for go in most * 14:
		if most <= 0:
			return
		var at := Vector2(g.randf_range(-wide, wide), g.randf_range(-wide, wide))
		var y := Land.y_at(land, at.x, at.y)
		if y < 3.6:
			continue
		var a := g.randf() * TAU
		var d := Vector2(cos(a), sin(a))
		if y - Land.y_at(land, at.x + d.x * 1.6, at.y + d.y * 1.6) < 2.2:
			continue
		# From a way out, looking back at the wall just under the edge.
		var from := Vector3(isl.pos.x + at.x + d.x * 3.2, isl.pos.y + y - 0.7, isl.pos.z + at.y + d.y * 3.2)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - Vector3(d.x, 0, d.y) * 4.2, 1))
		if hit.is_empty() or absf(hit.normal.y) > 0.45:
			continue
		var face := Vector3(hit.normal.x, 0, hit.normal.z).normalized()
		var s := g.randf_range(0.95, 1.6)
		var b := Basis(Vector3.UP.cross(face), Vector3.UP, face)
		# Leaning back the way the rock does.
		b = Basis(b.x, asin(clampf(hit.normal.y, -0.4, 0.45)) * -0.8) * b
		items.append(["ivy", Transform3D(b.scaled(Vector3.ONE * s), hit.position + Vector3.UP * 0.55), 0])
		most -= 1


func _lay(isl: Dictionary, items: Array, ways: Dictionary) -> void:
	var ground: Dictionary = isl.body.get_meta("ground", {})
	var leaf: Color = ways.get("leaf", ground.get("leaf", Color(0.27, 0.50, 0.22)))
	# Not so near the colour of the grass that you'd never know it was there.
	var turf: Color = ground.get("grass", Color(0.42, 0.60, 0.28))
	if absf(leaf.get_luminance() - turf.get_luminance()) < 0.13 and not ways.has("leaf"):
		leaf = leaf.lerp(Color(0.10, 0.34, 0.20), 0.34).darkened(0.12)
	var bells: Array = ways.get("bell", [Color(0.88, 0.52, 0.72), Color(0.97, 0.92, 0.84), Color(0.62, 0.50, 0.86)])
	var hues := {"berry": ways.get("berry", Color(0.86, 0.20, 0.22)), "cap": ways.get("cap", Color(0.84, 0.24, 0.18)), "stem": Color(0.94, 0.90, 0.80), "tail": Color(0.44, 0.27, 0.16), "reed": leaf.lerp(Color(0.62, 0.66, 0.34), 0.55), "dark": leaf.darkened(0.10)}
	var heaps := {}
	for i in items.size():
		var o: Vector3 = items[i][1].origin
		var key := [items[i][0], roundi(o.x / CELL), roundi(o.z / CELL)]
		if not heaps.has(key):
			heaps[key] = []
		heaps[key].append(i)
	for key in heaps:
		var kind: Dictionary = KINDS[key[0]]
		var list: Array = heaps[key]
		# Everything's measured from the middle of its heap, so far-off heaps are far off.
		var mid := Vector3.ZERO
		for i in list:
			mid += items[i][1].origin
		mid /= list.size()
		for part in kind.parts:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = Toon.model(part[0])
			mm.instance_count = list.size()
			for n in list.size():
				var xf: Transform3D = items[list[n]][1]
				xf.origin -= mid
				mm.set_instance_transform(n, xf)
				var c: Color = leaf
				if part[1] == "bell":
					c = bells[absi(hash(key) + n / 4) % bells.size()]
				elif hues.has(part[1]):
					c = hues[part[1]]
				if part[1] in ["leaf", "dark", "reed"]:
					c = c.lerp([Color(0.52, 0.68, 0.24), Color(0.20, 0.46, 0.30), Color(0.64, 0.62, 0.26)][g.randi() % 3], g.randf() * 0.36).lightened(0.13)
				mm.set_instance_color(n, Color(c.r, c.g, c.b, 1.0))
				items[list[n]].append([mm, n, xf])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.position = mid
			mi.material_override = _paint(kind)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if kind.shade and part[0] == "ug_bush" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = FAR if part[1] != "berry" else FAR * 0.5
			mi.visibility_range_end_margin = 10.0
			add_child(mi)


# ---------------------------------------------------------------- being walked through, and cut

func cut(at: Vector3, facing: Vector3, reach: float, arc: float) -> bool:
	## True if there was anything there to cut.
	var any := false
	for isl in isles:
		if Vector2(at.x - isl.pos.x, at.z - isl.pos.z).length() > isl.r:
			continue
		for i in isl.items.size():
			var it: Array = isl.items[i]
			if it[2] != 0:
				continue
			var d: Vector3 = it[1].origin - at
			if absf(d.y) > 1.4 or it[0] == "ivy":
				continue
			d.y = 0.0
			var far := d.length()
			if far > reach + KINDS[it[0]].wide * 0.5 or far > 0.6 and facing.dot(d / far) < arc:
				continue
			it[2] = 1
			any = true
			isl.cut.append(i)
			for q in range(3, it.size()):
				it[q][0].set_instance_transform(it[q][1], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), it[q][2].origin - Vector3.UP * 3.0))
			var c: Color = it[3][0].get_instance_color(it[3][1])
			main.spawn_burst(it[1].origin + Vector3.UP * 0.35, c.lightened(0.12), 9, 0.10)
			var r := randf()
			if r < 0.04 and main.player.health < main.player.max_health:
				main.spawn_pickup("heart", 1, it[1].origin + Vector3.UP * 0.5, true)
			elif r < 0.12:
				main.spawn_pickup("glass", 1, it[1].origin + Vector3.UP * 0.5, true)
	return any


func stand_aside(where: Array) -> void:
	## There's somebody trying to film. where: [a place, how much room it wants] and so on. come_back() when they've done.
	for isl in isles:
		var near: Array = where.filter(func(q): return Vector2(q[0].x - isl.pos.x, q[0].z - isl.pos.z).length() < isl.r)
		if near.is_empty():
			continue
		var box := AABB(near[0][0], Vector3.ZERO)
		for q in near:
			box = box.expand(q[0])
		box = box.grow(3.0)
		for it in isl.items:
			var o: Vector3 = it[1].origin
			if it[2] != 0 or it[0] == "ivy" or not box.has_point(o):
				continue
			for q in near:
				var d: Vector3 = q[0] - o
				if d.y < 1.7 and d.y > -1.5 and d.x * d.x + d.z * d.z < pow(q[1] + KINDS[it[0]].wide * 0.5, 2.0):
					it[2] = 2
					aside.append(it)
					for k in range(3, it.size()):
						it[k][0].set_instance_transform(it[k][1], Transform3D(Basis.from_scale(Vector3.ONE * 0.001), it[k][2].origin - Vector3.UP * 3.0))
					break


func come_back() -> void:
	for it in aside:
		it[2] = 0
		for k in range(3, it.size()):
			it[k][0].set_instance_transform(it[k][1], it[k][2])
	aside.clear()


func _heed() -> void:
	shown = int(main.settings.get("gfx", 1.0)) > 0
	visible = shown


func _process(delta: float) -> void:
	tick -= delta
	if tick > 0.0:
		return
	tick = 1.5
	_heed()
	var p: Vector3 = main.player.global_position
	for isl in isles:
		if isl.cut.is_empty() or Vector2(p.x - isl.pos.x, p.z - isl.pos.z).length() < isl.r + REGROW:
			continue
		for i in isl.cut:
			var it: Array = isl.items[i]
			it[2] = 0
			for q in range(3, it.size()):
				it[q][0].set_instance_transform(it[q][1], it[q][2])
		isl.cut = []
