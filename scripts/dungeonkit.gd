extends Node3D
## Builds what you see in the three dungeons. dungeon.gd, vault.gd and hold.gd own the
## walls you bump into; this lays stone, planks, lamps and water over them and adds no
## colliders of its own. dungeondress.gd says what goes where.
##
## Everything repeated is gathered into MultiMeshes, one set per room and per stretch of
## wall, so far rooms can be switched off and no piece is reached by too many lamps.
##
## Wall space: x runs along the wall, y is height, -z is out into the room, z = 0 is the
## face of the collider.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const CHUNK := 9.0
const SMALL := 1600          # triangles; a batch smaller than this is laid in with its neighbours
const SIGHT := 40.0          # rooms further from the hero than this are switched off
const SPRING := 6.0          # where the vault's ceiling starts to curve

# Slots: 0 stone, 1 dark stone, 2 moss, 3 wood, 4 dark wood, 5 glow, 6 rope, 7 red paint,
# 8 brass, 9 blue paint, 10 ink, 11 iron, 12 pale, 13 copper, 14 coral, 15 white.
const PALS := {
	"cave": {
		0: Color(0.60, 0.56, 0.55), 1: Color(0.36, 0.38, 0.47), 2: Color(0.30, 0.50, 0.34), 3: Color(0.62, 0.42, 0.25), 4: Color(0.36, 0.25, 0.20),
		5: Color(1.0, 0.56, 0.20, 2.4), 6: Color(0.80, 0.68, 0.44), 7: Color(0.78, 0.27, 0.20), 8: Color(0.95, 0.72, 0.30), 9: Color(0.20, 0.46, 0.66),
		10: Color(0.10, 0.09, 0.12), 11: Color(0.27, 0.28, 0.34), 12: Color(0.86, 0.72, 0.50), 13: Color(0.78, 0.42, 0.26), 14: Color(0.92, 0.50, 0.36), 15: Color(0.93, 0.91, 0.85),
	},
	"mine": {
		0: Color(0.52, 0.47, 0.50), 1: Color(0.34, 0.31, 0.40), 2: Color(0.34, 0.44, 0.34), 3: Color(0.56, 0.40, 0.25), 4: Color(0.35, 0.25, 0.19),
		5: Color(1.0, 0.72, 0.32, 2.4), 6: Color(0.80, 0.68, 0.44), 7: Color(0.80, 0.26, 0.18), 8: Color(0.95, 0.72, 0.30), 9: Color(0.24, 0.42, 0.46),
		10: Color(0.09, 0.08, 0.11), 11: Color(0.27, 0.27, 0.32), 12: Color(0.86, 0.72, 0.50), 13: Color(0.62, 0.36, 0.28), 14: Color(0.92, 0.50, 0.36), 15: Color(0.93, 0.91, 0.85),
	},
	"stair": {
		0: Color(0.58, 0.52, 0.46), 1: Color(0.32, 0.31, 0.38), 2: Color(0.34, 0.44, 0.30), 3: Color(0.58, 0.40, 0.25), 4: Color(0.34, 0.24, 0.20),
		5: Color(0.52, 0.86, 1.0, 2.2), 6: Color(0.80, 0.68, 0.44), 7: Color(0.74, 0.22, 0.18), 8: Color(0.95, 0.72, 0.30), 9: Color(0.24, 0.40, 0.58),
		10: Color(0.10, 0.09, 0.12), 11: Color(0.27, 0.28, 0.34), 12: Color(0.86, 0.72, 0.50), 13: Color(0.78, 0.42, 0.26), 14: Color(0.92, 0.50, 0.36), 15: Color(0.93, 0.91, 0.85),
	},
	"forge": {
		0: Color(0.46, 0.38, 0.36), 1: Color(0.28, 0.24, 0.27), 2: Color(0.22, 0.22, 0.26), 3: Color(0.48, 0.33, 0.22), 4: Color(0.30, 0.21, 0.17),
		5: Color(1.0, 0.50, 0.14, 2.6), 6: Color(0.60, 0.50, 0.36), 7: Color(0.80, 0.26, 0.17), 8: Color(0.90, 0.64, 0.28), 9: Color(0.40, 0.74, 0.90, 1.4),
		10: Color(0.10, 0.09, 0.11), 11: Color(0.30, 0.30, 0.35), 12: Color(0.80, 0.66, 0.48), 13: Color(0.80, 0.42, 0.24), 14: Color(0.94, 0.50, 0.30), 15: Color(0.93, 0.90, 0.84),
	},
	"vault": {
		0: Color(0.44, 0.60, 0.62), 1: Color(0.24, 0.36, 0.42), 2: Color(0.20, 0.44, 0.34), 3: Color(0.56, 0.38, 0.24), 4: Color(0.32, 0.23, 0.20),
		5: Color(1.0, 0.80, 0.42, 2.6), 6: Color(0.76, 0.68, 0.48), 7: Color(0.84, 0.28, 0.22), 8: Color(0.80, 0.66, 0.36), 9: Color(0.28, 0.44, 0.72),
		10: Color(0.07, 0.09, 0.12), 11: Color(0.24, 0.30, 0.34), 12: Color(0.74, 0.80, 0.74), 13: Color(0.40, 0.62, 0.55), 14: Color(0.96, 0.52, 0.42), 15: Color(0.93, 0.95, 0.90),
	},
	"hold": {
		0: Color(0.50, 0.46, 0.44), 1: Color(0.30, 0.28, 0.30), 2: Color(0.30, 0.44, 0.24), 3: Color(0.62, 0.42, 0.26), 4: Color(0.40, 0.27, 0.19),
		5: Color(1.0, 0.76, 0.36, 2.6), 6: Color(0.82, 0.70, 0.46), 7: Color(0.70, 0.24, 0.19), 8: Color(0.94, 0.72, 0.30), 9: Color(0.20, 0.38, 0.50),
		10: Color(0.09, 0.08, 0.10), 11: Color(0.24, 0.24, 0.29), 12: Color(0.86, 0.78, 0.62), 13: Color(0.74, 0.42, 0.28), 14: Color(0.94, 0.52, 0.30), 15: Color(0.92, 0.90, 0.82),
	},
}
# Air: ambient light, the colour that distance and mist fade to, and the lamp that keeps
# the hero readable and gives him a shadow.
const AIR := {
	"stair": {"amb": Color(0.56, 0.54, 0.74), "amb_e": 0.32, "fog": Color(0.09, 0.09, 0.14), "fog_d": 0.012, "hero": Color(1.0, 0.95, 0.88), "hero_e": 0.75, "sat": 1.08},
	"mine": {"amb": Color(0.62, 0.58, 0.78), "amb_e": 0.52, "fog": Color(0.06, 0.09, 0.15), "fog_d": 0.011, "hero": Color(1.0, 0.92, 0.80), "hero_e": 0.72, "sat": 1.08},
	"cave": {"amb": Color(0.46, 0.54, 0.82), "amb_e": 0.30, "fog": Color(0.07, 0.10, 0.17), "fog_d": 0.013, "hero": Color(0.86, 0.90, 1.0), "hero_e": 0.70, "sat": 1.10},
	"forge": {"amb": Color(0.62, 0.46, 0.52), "amb_e": 0.34, "fog": Color(0.15, 0.06, 0.05), "fog_d": 0.013, "hero": Color(1.0, 0.92, 0.84), "hero_e": 0.72, "sat": 1.06},
	"vault": {"amb": Color(0.30, 0.66, 0.74), "amb_e": 0.32, "fog": Color(0.03, 0.15, 0.19), "fog_d": 0.013, "hero": Color(0.86, 1.0, 0.98), "hero_e": 0.70, "sat": 1.12},
	"hold": {"amb": Color(0.66, 0.50, 0.56), "amb_e": 0.32, "fog": Color(0.10, 0.06, 0.06), "fog_d": 0.012, "hero": Color(1.0, 0.92, 0.82), "hero_e": 0.70, "sat": 1.08},
}

static var _pal_mats := {}

var main: Node
var style := "cave"
var rng := RandomNumberGenerator.new()
var zones: Array = []        # {"rect": Rect2, "node": Node3D}
var zone: Node3D
var batches := {}
var spinners: Array = []     # [node, axis, speed]
var swingers: Array = []     # [node, phase, reach]
var flickers: Array = []     # [light, energy, phase, flame]
var hero_lamp: SpotLight3D
var bounds := AABB()
var inside := false
var kept := {}
var tick := 0.0
var fires: Array = []      # torches: [flame, halo, light]
var dim := 1.0             # how lit the place is, and a wash over the air
var tint := Color(1, 1, 1)
var clock := 0.0


static func make(dungeon: Node3D, kind: String) -> Node3D:
	var k: Node3D = load("res://scripts/dungeondress.gd").new()
	k.main = dungeon.main
	k.style = kind
	k.rng.seed = hash(kind)
	dungeon.add_child(k)
	return k


# ---------------------------------------------------------------- materials
static func pal_mat(kind: String, over := {}) -> ShaderMaterial:
	var key := kind + str(over)
	if not _pal_mats.has(key):
		var cols: Array = []
		for i in 16:
			cols.append(over.get(i, PALS[kind][i]))
		var m := Toon.mat_pal(cols)
		m.set_shader_parameter("grain", 0.16)
		_pal_mats[key] = m
	return _pal_mats[key]


static func _laid(m: ShaderMaterial) -> ShaderMaterial:
	## The same paint for stones laid as one piece (see _lay).
	var key := m.get_instance_id()
	if not _pal_mats.has(key):
		var d: ShaderMaterial = m.duplicate()
		d.set_shader_parameter("laid", true)
		_pal_mats[key] = d
	return _pal_mats[key]


static func fx_mat(shader: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


func mat(over := {}) -> ShaderMaterial:
	return pal_mat(style, over)


# ---------------------------------------------------------------- rooms and batches
func open_zone(rect: Rect2) -> void:
	## Everything built from here on belongs to this patch of floor.
	zone = Node3D.new()
	add_child(zone)
	zones.append({"rect": rect, "node": zone})
	var box := AABB(Vector3(rect.position.x, -16.0, rect.position.y), Vector3(rect.size.x, 32.0, rect.size.y))
	bounds = box if zones.size() == 1 else bounds.merge(box)


func put(model: String, xf: Transform3D, m: ShaderMaterial = null, tone := 1.0, ao := 1.0, shadow := false) -> void:
	var o := xf.origin
	var key := [zone.get_instance_id(), model, (m if m else mat()).get_instance_id(), int(floor(o.x / CHUNK)), int(floor(o.z / CHUNK)), shadow]
	if not batches.has(key):
		batches[key] = {"zone": zone, "mat": m if m else mat(), "xf": [], "col": []}
	batches[key].xf.append(xf)
	batches[key].col.append(Color(1.0, clampf(ao, 0.0, 1.0), tone))


func finish() -> void:
	var lots := {}
	for key in batches:
		var b: Dictionary = batches[key]
		var mesh := Toon.model(key[1])
		if mesh.surface_get_array_index_len(0) / 3 * b.xf.size() < SMALL:
			var lot := [key[0], key[2], key[3], key[4], key[5]]
			if not lots.has(lot):
				lots[lot] = []
			lots[lot].append(b.merged({"mesh": mesh}))
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = b.xf.size()
		for i in b.xf.size():
			mm.set_instance_transform(i, b.xf[i])
			mm.set_instance_color(i, b.col[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = b.mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if key[5] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(b.zone as Node3D).add_child(mi)
	for lot in lots:
		_lay(lots[lot], lot[4])
	if OS.has_environment("DG_STATS"):
		_stats()
	batches.clear()
	hero_lamp = SpotLight3D.new()
	hero_lamp.light_color = AIR[style].hero
	hero_lamp.light_energy = AIR[style].hero_e
	hero_lamp.spot_range = 11.0
	hero_lamp.spot_angle = 34.0
	hero_lamp.spot_angle_attenuation = 0.6
	hero_lamp.spot_attenuation = 0.35
	hero_lamp.shadow_enabled = true
	hero_lamp.shadow_blur = 1.4
	hero_lamp.rotation_degrees = Vector3(-90, 0, 0)
	hero_lamp.visible = false
	add_child(hero_lamp)


func _lay(list: Array, shadow: bool) -> void:
	## Small stones of one paint on one patch of floor, made into a single piece.
	## Each keeps its own tone and soft shade in UV2, which the paint multiplies in.
	var pts := PackedVector3Array()
	var nrm := PackedVector3Array()
	var col := PackedColorArray()
	var tone := PackedVector2Array()
	var idx := PackedInt32Array()
	for b in list:
		var a: Array = b.mesh.surface_get_arrays(0)
		var count: int = a[Mesh.ARRAY_VERTEX].size()
		for i in b.xf.size():
			var xf: Transform3D = b.xf[i]
			var base := pts.size()
			pts.append_array(xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
			nrm.append_array(Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
			col.append_array(a[Mesh.ARRAY_COLOR])
			var t := PackedVector2Array()
			t.resize(count)
			t.fill(Vector2(b.col[i].g, b.col[i].b))
			tone.append_array(t)
			var turned: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var from := idx.size()
			idx.append_array(turned)
			for k in range(from, idx.size()):
				idx[k] += base
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_NORMAL] = nrm
	arrays[Mesh.ARRAY_COLOR] = col
	arrays[Mesh.ARRAY_TEX_UV2] = tone
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _laid(list[0].mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(list[0].zone as Node3D).add_child(mi)


func _stats() -> void:
	var t := {}
	for key in batches:
		var n: int = Toon.model(key[1]).get_faces().size() / 3 * batches[key].xf.size()
		t[key[1]] = t.get(key[1], 0) + n
	var names := t.keys()
	names.sort_custom(func(a, b): return t[a] > t[b])
	var all := 0
	for n in names:
		all += t[n]
	print(style, " batches ", batches.size(), " tris ", all)
	print("   ", names.slice(0, 14).map(func(n): return "%s %d" % [n, t[n]]))


func solo(model: String, xf: Transform3D, over := {}, shadow := false) -> MeshInstance3D:
	## A single piece that needs its own node, or that arrives after finish().
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.model(model)
	mi.material_override = mat(over)
	mi.transform = xf
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zone.add_child(mi)
	return mi


func prop(model: String, pos: Vector3, yaw := 0.0, s := 1.0, over := {}, shadow := false) -> MeshInstance3D:
	return solo(model, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * s), pos), over, shadow)


func at(model: String, pos: Vector3, yaw := 0.0, s := Vector3.ONE, m: ShaderMaterial = null, tone := 1.0, ao := 1.0) -> void:
	put(model, Transform3D(Basis.from_euler(Vector3(0, yaw, 0)) * Basis.from_scale(s), pos), m, tone, ao)


# ---------------------------------------------------------------- walls
class Wall:
	## A stretch of wall face with holes in it.
	var frame: Transform3D
	var length: float
	var holes: Array = []

	func hole(kind: String, x: float, y := 0.0, s := 1.0) -> Wall:
		holes.append([kind, x, y, s])
		return self

	func place(x: float, y: float, z := 0.0) -> Vector3:
		return frame * Vector3(x, y, z)

	func gap(h: Array, y0: float, y1: float) -> float:
		## Half the width a hole takes out of the band y0..y1, or -1.
		match h[0]:
			"door":     # sculpted doorway, square below and round above
				if y0 < 3.0:
					return 2.45
				return _disc(2.80, y0 - 1.845, y1 - 1.845)
			"portal":
				return 2.45 if y0 < 4.3 else -1.0
			"niche":
				if y0 < 1.75:
					return 1.34
				return _disc(1.50, y0 - 1.75, y1 - 1.75)
			"round":
				return _disc(1.72 * h[3], y0 - h[2], y1 - h[2])
			"square":   # y is the top, scale the half width
				return h[3] if (y0 + y1) * 0.5 < h[2] else -1.0
			"pane":     # a square hole round (x, y)
				return h[3] if y1 > h[2] - h[3] and y0 < h[2] + h[3] else -1.0
		return -1.0

	func _disc(r: float, a: float, b: float) -> float:
		var d := 0.0 if a < 0.0 and b > 0.0 else minf(absf(a), absf(b))
		return sqrt(r * r - d * d) if d < r else -1.0

	func spans(y0: float, y1: float, x0: float, x1: float) -> Array:
		## What is left of x0..x1 in that band once the holes are out.
		var out: Array = [[x0, x1]]
		for h in holes:
			var g := gap(h, y0, y1)
			if g <= 0.0:
				continue
			var next: Array = []
			for s in out:
				if h[1] + g <= s[0] or h[1] - g >= s[1]:
					next.append(s)
					continue
				if h[1] - g > s[0]:
					next.append([s[0], h[1] - g])
				if h[1] + g < s[1]:
					next.append([h[1] + g, s[1]])
			out = next
		return out


func wall(side: String, rect: Rect2) -> Wall:
	## The inner face of one side of a room whose colliders are centred on rect's edges.
	var w := Wall.new()
	var c := rect.get_center()
	match side:
		"n":
			w.frame = Transform3D(Basis(Vector3.UP, PI), Vector3(c.x, 0, rect.position.y + 0.5))
			w.length = rect.size.x - 1.0
		"s":
			w.frame = Transform3D(Basis(), Vector3(c.x, 0, rect.end.y - 0.5))
			w.length = rect.size.x - 1.0
		"w":
			w.frame = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(rect.position.x + 0.5, 0, c.y))
			w.length = rect.size.y - 1.0
		"e":
			w.frame = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(rect.end.x - 0.5, 0, c.y))
			w.length = rect.size.y - 1.0
	return w


func on_wall(w: Wall, model: String, x: float, y: float, z := 0.0, s := Vector3.ONE, m: ShaderMaterial = null, tone := 1.0, ao := 1.0, roll := 0.0) -> void:
	put(model, w.frame * Transform3D(Basis(Vector3.BACK, roll) * Basis.from_scale(s), Vector3(x, y, z)), m, tone, ao)


func _corner_ao(w: Wall, x: float, y: float, top: float) -> float:
	var edge := w.length * 0.5 - absf(x)
	var low := lerpf(0.50, 1.0, smoothstep(-0.2, 1.5, y))
	return low * lerpf(0.55, 1.0, smoothstep(0.0, 1.8, edge)) * lerpf(1.0, 0.55, smoothstep(top - 3.0, top, y))


func courses(w: Wall, kinds: Array, unit: Vector2, y0: float, y1: float, top: float, m: ShaderMaterial = null, ragged := 0.0, curve := 0.0) -> void:
	## Lays blocks in running bond. ragged > 0 breaks up the last courses; curve > 0
	## follows a half ellipse of that rise above SPRING.
	var y := y0
	var row := 0
	var half := w.length * 0.5
	while y < y1 - 0.05:
		var h := unit.y
		var x0 := -half - 0.05
		var x1 := half + 0.05
		if curve > 0.0 and y + h * 0.5 > SPRING:
			var k := (y + h * 0.3 - SPRING) / curve
			if k >= 1.0:
				break
			x1 = half * sqrt(1.0 - k * k) + 0.2
			x0 = -x1
		for s in w.spans(y + 0.04, y + h - 0.04, x0, x1):
			var x: float = s[0] - unit.x * (0.5 if row % 2 else 0.0) * rng.randf_range(0.7, 1.0)
			while x < s[1] - 0.02:
				var wide := unit.x * rng.randf_range(0.78, 1.22)
				var a := maxf(x, s[0])
				var b := minf(x + wide, s[1])
				if s[1] - b < unit.x * 0.28:
					b = s[1]
				x = b if b > x + wide else x + wide
				if b == s[1]:
					x = b
				if b - a < 0.10:
					continue
				if ragged > 0.0 and rng.randf() < smoothstep(y1 - ragged, y1 + 0.3, y + h):
					continue
				var c := (a + b) * 0.5
				on_wall(w, kinds[rng.randi() % kinds.size()], c, y + h * 0.5, rng.randf_range(-0.035, 0.05), Vector3((b - a) / unit.x, 1.0, 1.0), m,
						rng.randf_range(0.86, 1.10), _corner_ao(w, c, y + h * 0.5, top))
		_pack(w, kinds[0], unit, y, top, m)
		y += h
		row += 1


func _pack(w: Wall, kind: String, unit: Vector2, y: float, top: float, m: ShaderMaterial) -> void:
	## Whole blocks stop short of an arch, so small stones fill in round its curve.
	var h := unit.y / 3.0
	for hole in w.holes:
		if not hole[0] in ["door", "niche", "round"]:
			continue
		var wide := w.gap(hole, y + 0.04, y + unit.y - 0.04)
		if wide <= 0.0:
			continue
		for k in 3:
			var y0 := y + k * h
			var near := maxf(w.gap(hole, y0, y0 + h) - 0.24, 0.0)
			if wide - near < 0.30:
				continue
			for side in [-1.0, 1.0]:
				var x: float = hole[1] + side * (near + wide) * 0.5
				var tone := 0.96 + 0.07 * sin(x * 7.3 + y0 * 13.1)
				on_wall(w, kind, x, y0 + h * 0.5, 0.05, Vector3((wide - near) / unit.x, 0.34, 1.0), m, tone, _corner_ao(w, x, y0, top) * 0.9)


func rock(w: Wall, y: float, lean := 0.0) -> void:
	## Living rock over the masonry, its panels overlapping like scales.
	var n := maxi(int(round(w.length / 3.6)), 1)
	for i in n:
		var x := -w.length * 0.5 + (i + 0.5) * w.length / n
		var tone := rng.randf_range(0.90, 1.08)
		on_wall(w, "dg_rock_" + ["a", "b", "c"][rng.randi() % 3], x, y + rng.randf_range(-0.12, 0.12), 0.10 - lean, Vector3(1.08, 1, 1), null, tone, lerpf(0.72, 0.95, smoothstep(0.0, 3.0, w.length * 0.5 - absf(x))))


func floor_tiles(rect: Rect2, kinds: Array, unit: Vector2, m: ShaderMaterial = null, turn := true, y := 0.0) -> void:
	## Floor pieces of unit size over the inside of a room, darker toward the walls.
	var nx := maxi(int(round(rect.size.x / unit.x)), 1)
	var nz := maxi(int(round(rect.size.y / unit.y)), 1)
	var s := Vector3(rect.size.x / nx / unit.x, 1.0, rect.size.y / nz / unit.y)
	for i in nx:
		for k in nz:
			var p := Vector2(rect.position.x + (i + 0.5) * rect.size.x / nx, rect.position.y + (k + 0.5) * rect.size.y / nz)
			var edge := minf(minf(p.x - rect.position.x, rect.end.x - p.x), minf(p.y - rect.position.y, rect.end.y - p.y))
			var b := Basis()
			if turn:
				b = Basis(Vector3.UP, (rng.randi() % 4) * PI * 0.5)
				if absf(b.x.x) < 0.5:
					b = b.scaled(Vector3(s.x, 1, s.z))
				else:
					b = b.scaled(s)
			else:
				b = b.scaled(s)
				if rng.randf() < 0.5:
					b = b.rotated(Vector3.UP, PI)
			put(kinds[rng.randi() % kinds.size()], Transform3D(b, Vector3(p.x, y, p.y)), m, rng.randf_range(0.90, 1.08), lerpf(0.62, 1.0, smoothstep(0.4, 3.4, edge)))


# ---------------------------------------------------------------- light and air
func lamp(pos: Vector3, color: Color, energy: float, reach: float, flame: Node3D = null, waver := 0.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.0
	l.position = pos
	zone.add_child(l)
	if flame != null or waver > 0.0:
		flickers.append([l, energy, rng.randf() * 20.0, flame, waver])
	return l


func halo(parent: Node3D, pos: Vector3, color: Color, size: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _halo_mat(color)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _halo_mat(color: Color) -> StandardMaterial3D:
	var key := "halo%s" % color
	if not _pal_mats.has(key):
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.25, Color(1, 1, 1, 0.42))
		g.add_point(0.6, Color(1, 1, 1, 0.10))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 64
		t.height = 64
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.disable_fog = true
		m.albedo_color = color
		m.albedo_texture = t
		_pal_mats[key] = m
	return _pal_mats[key]


func shaft(top: Vector3, foot: Vector3, r0: float, r1: float, color: Color, strength: float, blades := 0.0, spin := 0.0) -> MeshInstance3D:
	## An open cone of light from top to foot.
	var length := top.distance_to(foot)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var q := [Vector3(cos(a) * r0, length * 0.5, sin(a) * r0), Vector3(cos(b) * r0, length * 0.5, sin(b) * r0),
				Vector3(cos(b) * r1, -length * 0.5, sin(b) * r1), Vector3(cos(a) * r1, -length * 0.5, sin(a) * r1)]
		for j in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3(q[j].x, 0, q[j].z).normalized())
			st.add_vertex(q[j])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = fx_mat("dg_shaft", {"tint": color, "strength": strength, "half_len": length * 0.5, "blades": blades, "blade_spin": spin})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var up := (top - foot).normalized()
	var side := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(side, up, side.cross(up)), (top + foot) * 0.5)
	zone.add_child(mi)
	return mi


func motes(pos: Vector3, size: Vector3, color: Color, count: int) -> void:
	## Dust hanging in a shaft of light.
	var p := CPUParticles3D.new()
	p.amount = count
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = size * 0.5
	p.direction = Vector3(0.3, -1, 0.2)
	p.spread = 60.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.22
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var c := Curve.new()
	c.add_point(Vector2(0, 0))
	c.add_point(Vector2(0.25, 1))
	c.add_point(Vector2(0.75, 1))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.05
	q.material = _halo_mat(color)
	p.mesh = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	zone.add_child(p)


func mist(w: Wall, color: Color, strength := 0.4, high := 1.5) -> void:
	for h in 2:
		var q := QuadMesh.new()
		q.size = Vector2(w.length - 0.4 - h, high * (1.0 - 0.35 * h))
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = fx_mat("dg_mist", {"tint": color, "strength": strength})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = w.frame * Transform3D(Basis(Vector3.UP, PI), Vector3(0, q.size.y * 0.5, -0.55 - h * 0.75))
		zone.add_child(mi)


func pool(rect: Rect2, y: float, shader: String, params: Dictionary) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = rect.size
	pm.subdivide_width = 12
	pm.subdivide_depth = 8
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	params["half_size"] = rect.size * 0.5
	mi.material_override = fx_mat(shader, params)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(rect.get_center().x, y, rect.get_center().y)
	zone.add_child(mi)
	return mi


func rope(a: Vector3, b: Vector3, r := 0.03, sag := 0.0) -> void:
	## A line between two points, drawn as a few short lengths if it sags.
	var n := 1 if sag <= 0.0 else 6
	var last := a
	for i in range(1, n + 1):
		var k := float(i) / n
		var p := a.lerp(b, k) - Vector3.UP * sag * 4.0 * k * (1.0 - k)
		var mi := MeshInstance3D.new()
		mi.mesh = Toon.cyl(r, r, 1.0, 5)
		mi.material_override = Toon.mat(PALS[style][6].darkened(0.15))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var d := p - last
		var up := d.normalized()
		var side := up.cross(Vector3.BACK if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		mi.transform = Transform3D(Basis(side, up * d.length(), side.cross(up)), (last + p) * 0.5)
		zone.add_child(mi)
		last = p


# ---------------------------------------------------------------- things the dungeons ask for
func _wall_at(p: Vector3) -> Transform3D:
	## The frame of whichever wall a lamp position is nearest to.
	var best := Transform3D(Basis(), p)
	var d := 99.0
	for z in zones:
		var r: Rect2 = z.rect
		if not r.grow(0.1).has_point(Vector2(p.x, p.z)):
			continue
		for side in ["n", "s", "w", "e"]:
			var w := wall(side, r)
			var off := absf((w.frame.affine_inverse() * p).z)
			if off < d:
				d = off
				zone = z.node
				var l: Vector3 = w.frame.affine_inverse() * p
				best = w.frame * Transform3D(Basis(), Vector3(l.x, l.y, 0))
	return best


func torch(p: Vector3) -> void:
	var f := _wall_at(p)
	match style:
		"cave", "stair", "forge":
			solo("dg_sconce", f)
			var flame := Node3D.new()
			flame.transform = f * Transform3D(Basis(), Vector3(0, 0.12, -0.42))
			zone.add_child(flame)
			var mi := MeshInstance3D.new()
			mi.mesh = FX._flame_mesh()
			mi.material_override = FX._flame_mat(Color(1.0, 0.62, 0.20))
			mi.rotation_degrees.x = 90
			mi.scale = Vector3(0.78, 0.78, 0.72)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			flame.add_child(mi)
			var ring := halo(zone, f * Vector3(0, 0.45, -0.5), Color(1.0, 0.52, 0.18, 0.55), 2.6)
			fires.append([mi, ring, lamp(f * Vector3(0, 0.75, -0.95), Color(1.0, 0.66, 0.36), 2.3, 10.0, flame, 0.10)])
		"vault":
			solo("dg_lamp", f)
			halo(zone, f * Vector3(0, 0, -0.46), Color(1.0, 0.72, 0.34, 0.45), 2.0)
			lamp(f * Vector3(0, 0.15, -1.0), Color(1.0, 0.78, 0.46), 2.0, 9.5, null, 0.03)
		"hold":
			solo("dg_knee", f * Transform3D(Basis().scaled(Vector3(0.55, 0.50, 0.42)), Vector3(0, 0.95, 0.05)))
			var hook := Node3D.new()
			hook.transform = f * Transform3D(Basis(), Vector3(0, 0.94, -0.58))
			zone.add_child(hook)
			hang_lantern(hook, 2.0, 9.5)


func hang_lantern(hook: Node3D, energy: float, reach: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.model("dg_lantern")
	mi.material_override = mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hook.add_child(mi)
	halo(hook, Vector3(0, -0.78, 0), Color(1.0, 0.62, 0.24, 0.45), 2.0)
	swingers.append([hook, rng.randf() * 9.0, 0.09, hook.rotation])
	var l := lamp(Vector3.ZERO, Color(1.0, 0.72, 0.40), energy, reach, null, 0.04)
	l.reparent(hook, false)
	l.position = Vector3(0, -0.95, -0.25)


func piece_on(parent: Node3D, model: String, yaw := 0.0) -> void:
	## A piece carried by something the dungeon moves about: a gate, a door, the bridge.
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.model(model)
	mi.material_override = mat()
	mi.rotation.y = yaw
	parent.add_child(mi)


func burn(color: Color) -> void:
	## Every torch in the place burns this colour from now on.
	for f in fires:
		f[0].material_override = FX._flame_mat(color)
		f[1].material_override = _halo_mat(Color(color.r, color.g * 0.86, color.b * 0.9, 0.55))
		f[2].light_color = color.lerp(Color.WHITE, 0.14)


func repaint(over: Dictionary) -> void:
	## Gives the stone, wood and brass of the place other colours.
	var cols := PackedColorArray()
	for i in 16:
		cols.append(over.get(i, PALS[style][i]))
	for m in [mat(), _laid(mat())]:
		m.set_shader_parameter("pal", cols)


func bars(parent: Node3D, yaw := 0.0) -> void:
	piece_on(parent, "dg_portcullis", yaw)


func door_leaf(parent: Node3D) -> void:
	piece_on(parent, {"cave": "dg_door_c", "vault": "dg_door_v", "hold": "dg_door_h", "forge": "dg_door_v"}[style], PI)


func way_out(p: Vector3) -> void:
	## The marked spot that takes you back up: a ring on the floor under a shaft of daylight.
	for z in zones:
		if (z.rect as Rect2).has_point(Vector2(p.x, p.z)):
			zone = z.node
	var glow := Color(0.72, 0.93, 1.0)
	for r in [[0.96, 1.10], [0.70, 0.76]]:
		var ring := TorusMesh.new()
		ring.inner_radius = r[0]
		ring.outer_radius = r[1]
		ring.rings = 40
		ring.ring_segments = 6
		var mi := MeshInstance3D.new()
		mi.mesh = ring
		mi.material_override = Toon.unshaded(glow)
		mi.scale = Vector3(1, 0.3, 1)
		mi.position = p
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zone.add_child(mi)
	shaft(p + Vector3(0, 8.6, 0), p, 0.55, 1.15, glow, 0.34)
	motes(p + Vector3(0, 3.0, 0), Vector3(1.6, 5.0, 1.6), Color(0.8, 0.95, 1.0, 0.8), 14)
	lamp(p + Vector3(0, 1.6, 0), glow, 0.9, 5.5)


# ---------------------------------------------------------------- running it
func _process(delta: float) -> void:
	var here: bool = main.in_cave and main.player != null and bounds.grow(14.0).has_point(to_local(main.player.global_position))
	if here != inside:
		inside = here
		visible = here
		_change_air(here)
	if not here:
		return
	clock += delta
	var air: Dictionary = AIR[style]
	var env: Environment = main.env
	env.ambient_light_color = (air.amb as Color) * tint
	env.ambient_light_energy = air.amb_e * dim
	env.fog_light_color = (air.fog as Color) * tint
	env.fog_density = air.fog_d
	env.adjustment_saturation = air.sat
	var hero := to_local(main.player.global_position)
	hero_lamp.position = hero + Vector3(0, 7.0, 0)
	tick -= delta
	if tick <= 0.0:
		tick = 0.25
		var flat := Vector2(hero.x, hero.z)
		for z in zones:
			var r: Rect2 = z.rect
			(z.node as Node3D).visible = flat.distance_to(flat.clamp(r.position, r.end)) < SIGHT
	for s in spinners:
		(s[0] as Node3D).rotate_object_local(s[1], s[2] * delta)
	for s in swingers:
		(s[0] as Node3D).rotation = s[3] + Vector3(sin(clock * 1.3 + s[1]) * s[2] * 0.6, 0, sin(clock * 1.1 + s[1] * 2.0) * s[2])
	for f in flickers:
		var n := sin(clock * 9.0 + f[2]) * 0.5 + sin(clock * 14.7 + f[2] * 1.7) * 0.3 + sin(clock * 23.0 + f[2] * 2.3) * 0.2
		(f[0] as OmniLight3D).light_energy = f[1] * (1.0 + n * f[4])
		if f[3] != null:
			(f[3] as Node3D).scale = Vector3(1.0 - n * 0.10, 1.0 + n * 0.20, 1.0 - n * 0.10)
			(f[3] as Node3D).rotation.z = n * 0.10


func _ready() -> void:
	visible = false


func _change_air(on: bool) -> void:
	var env: Environment = main.env
	if on:
		kept = {"fog_d": env.fog_density, "bg": env.background_mode, "sun": main.sun.visible}
		env.fog_density = AIR[style].fog_d
		env.background_mode = Environment.BG_COLOR
		# What shows between the stones: shadow, with only a breath of the air's colour.
		env.background_color = (AIR[style].fog as Color).darkened(0.93)
		main.sun.visible = false
	elif not kept.is_empty():
		env.fog_density = kept.fog_d
		env.background_mode = kept.bg
		main.sun.visible = kept.sun
		kept = {}
	hero_lamp.visible = on
