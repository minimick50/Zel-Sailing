extends Node3D
## A bolt of lightning that draws itself, flickers and frees itself.
## Bolt.strike(root, ground_pos) brings one down from the sky; Bolt.arc(root, a, b) joins two points.
## Options: height, width, tint, light (energy, 0 for none), ground (leave a cooling scar), forks, wild.

const FX = preload("res://scripts/fx.gd")
const BOLT_SHADER = preload("res://shaders/bolt.gdshader")
const MARK_SHADER = preload("res://shaders/strike_mark.gdshader")
const TINT := Color(0.42, 0.72, 1.0)
const SCAR_TIME := 1.5

static var _mark_quad: PlaneMesh

var from := Vector3.ZERO
var to := Vector3.ZERO
var width := 1.5
var forks := 5
var wild := 0.13
var flash_time := 0.34
var age := 0.0
var ribbon: MeshInstance3D
var mat: ShaderMaterial
var lamp: OmniLight3D
var lamp_energy := 0.0
var scar_mat: ShaderMaterial
var redraws := 0


static func strike(root: Node3D, pos: Vector3, opts := {}) -> Node3D:
	var h: float = opts.get("height", 38.0)
	var lean := Vector3(randf_range(-0.16, 0.16), 1.0, randf_range(-0.16, 0.16)) * h
	var b := _make(root, pos + lean, pos, opts)
	if opts.get("ground", true):
		b._scar(pos, opts.get("scar", 1.9))
		FX.sparks(root, pos + Vector3.UP * 0.25, Color(0.72, 0.90, 1.0), 16, 0.13)
	return b


static func arc(root: Node3D, a: Vector3, b: Vector3, opts := {}) -> Node3D:
	return _make(root, a, b, opts)


# What a mark on the ground is warning you about: the scratches round the rim, and what creeps in.
const MARK_TINT := {"fire": [Color(1.0, 0.62, 0.20), Color(1.0, 0.40, 0.12)], "weight": [Color(0.96, 0.90, 0.74), Color(0.62, 0.54, 0.46)]}


static func mark(root: Node3D, pos: Vector3, radius: float, kind := "") -> MeshInstance3D:
	## A flat strike mark; drive its "fill" from 0 to 1, or set "spent" and drive "cool".
	if _mark_quad == null:
		_mark_quad = PlaneMesh.new()
		_mark_quad.size = Vector2(2.5, 2.5)
	var mi := MeshInstance3D.new()
	mi.mesh = _mark_quad
	var m := ShaderMaterial.new()
	m.shader = MARK_SHADER
	m.set_shader_parameter("seed", randf() * 20.0)
	if MARK_TINT.has(kind):
		m.set_shader_parameter("gold", MARK_TINT[kind][0])
		m.set_shader_parameter("cold", MARK_TINT[kind][1])
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(radius, 1.0, radius)
	mi.rotation.y = randf() * TAU
	root.add_child(mi)
	mi.global_position = pos
	return mi


static func _make(root: Node3D, a: Vector3, b: Vector3, opts: Dictionary) -> Node3D:
	var n := new()
	n.from = a
	n.to = b
	n.width = opts.get("width", 1.5)
	n.forks = opts.get("forks", 5)
	n.wild = opts.get("wild", 0.13)
	n.lamp_energy = opts.get("light", 5.0)
	n.mat = ShaderMaterial.new()
	n.mat.shader = BOLT_SHADER
	n.mat.set_shader_parameter("tint", opts.get("tint", TINT))
	root.add_child(n)
	return n


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	ribbon = MeshInstance3D.new()
	ribbon.material_override = mat
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ribbon)
	_draw_ribbon()
	if lamp_energy > 0.0:
		lamp = OmniLight3D.new()
		lamp.light_color = Color(0.70, 0.86, 1.0)
		lamp.omni_range = clampf(from.distance_to(to) * 0.6, 4.0, 22.0)
		lamp.light_energy = lamp_energy
		add_child(lamp)
		lamp.global_position = to + Vector3.UP * 2.2


func _scar(pos: Vector3, radius: float) -> void:
	var mi := mark(self, pos + Vector3.UP * 0.06, radius)
	scar_mat = mi.material_override
	scar_mat.set_shader_parameter("spent", true)


func _process(delta: float) -> void:
	age += delta
	# On, off, on again by another path, then an afterglow.
	var life := 0.0
	if age < 0.07:
		life = 1.0
	elif age < 0.10:
		life = 0.15
	elif age < 0.18:
		life = 1.0
		if redraws == 0:
			redraws = 1
			_draw_ribbon()
	elif age < flash_time:
		life = 0.6 * (1.0 - (age - 0.18) / (flash_time - 0.18))
	ribbon.visible = life > 0.0
	mat.set_shader_parameter("life", life)
	if lamp:
		lamp.light_energy = lamp_energy * maxf(life, 0.0)
		lamp.visible = life > 0.0
	if scar_mat:
		scar_mat.set_shader_parameter("cool", clampf(age / SCAR_TIME, 0.0, 1.0))
	if age > (SCAR_TIME if scar_mat else flash_time):
		queue_free()


func _draw_ribbon() -> void:
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else from + Vector3(0, 0, 40)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var main_path := _jagged(from, to, 5)
	_strip(st, main_path, width, 1.0, 1.0, eye)
	var length := from.distance_to(to)
	for i in forks:
		var k := int(randf_range(0.18, 0.85) * (main_path.size() - 1))
		var root: Vector3 = main_path[k]
		var along: Vector3 = (to - root).normalized()
		var side := along.cross(eye - root).normalized() * (1.0 if randf() < 0.5 else -1.0)
		var out: Vector3 = (along * 0.8 + side * randf_range(0.5, 1.1)).normalized()
		var reach := length * randf_range(0.10, 0.26)
		var tip: Vector3 = root + out * reach
		if tip.y < to.y + 0.5 and from.y > to.y + 4.0:
			tip.y = to.y + 0.5
		var twig := _jagged(root, tip, 4)
		_strip(st, twig, width * 0.50, 0.75, 0.0, eye)
		if randf() < 0.6:
			var q: Vector3 = twig[twig.size() / 2]
			_strip(st, _jagged(q, q + (out - side * 0.5).normalized() * reach * 0.5, 3), width * 0.28, 0.5, 0.0, eye)
	ribbon.mesh = st.commit()


func _jagged(a: Vector3, b: Vector3, levels: int) -> PackedVector3Array:
	var pts := PackedVector3Array([a, b])
	var amp := a.distance_to(b) * wild
	for l in levels:
		var next := PackedVector3Array()
		for i in pts.size() - 1:
			next.append(pts[i])
			next.append((pts[i] + pts[i + 1]) * 0.5 + Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * amp)
		next.append(pts[pts.size() - 1])
		pts = next
		amp *= 0.54
	return pts


func _strip(st: SurfaceTool, pts: PackedVector3Array, w: float, a0: float, a1: float, eye: Vector3) -> void:
	var n := pts.size()
	var prev: Array = []
	for i in n:
		var tan := (pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := tan.cross(eye - pts[i]).normalized() * w * 0.5
		var c := Color(1, 1, 1, lerpf(a0, a1, float(i) / (n - 1)))
		var row := [pts[i] - side, pts[i] + side, c]
		if i > 0:
			for q in [[prev, 0], [prev, 1], [row, 1], [prev, 0], [row, 1], [row, 0]]:
				st.set_color(q[0][2])
				st.set_uv(Vector2(q[1] * 2.0 - 1.0, 0))
				st.add_vertex(q[0][q[1]])
		prev = row
