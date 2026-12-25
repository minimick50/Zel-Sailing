extends RefCounted
## Cartoon hit and blast effects: a star flash, chunky sparks, puffy smoke,
## fireballs and shock rings.

const RING := preload("res://shaders/ring.gdshader")
const PUFF := preload("res://shaders/puff.gdshader")
const Toon = preload("res://scripts/toon.gd")

const WATER := Color(0.9, 0.97, 1.0)

static var _star: ArrayMesh
static var _crown: ArrayMesh
static var _flame: ArrayMesh
static var _water_mat: StandardMaterial3D
static var _flame_mats := {}
static var _ball: Mesh
static var _bead: Mesh
static var _ember: Mesh
static var _ring: Mesh
static var _spark_mat: StandardMaterial3D
static var _flash_mats := {}


static func burst(root: Node3D, pos: Vector3, color: Color, count: int, size: float) -> void:
	if color.is_equal_approx(WATER):
		splash(root, pos, clampf(size * 4.5, 0.35, 2.4) * (0.7 + count * 0.018), count)
		return
	var smoky := color.s < 0.18 and color.v < 0.6
	var fiery := not smoky and color.s > 0.4 and (color.h < 0.17 or color.h > 0.95) and count >= 24
	if smoky and count >= 12:
		smoke(root, pos, size * 2.2, clampi(count / 4, 3, 8), color)
		return
	flash(root, pos, color, clampf(size * 7.0, 0.5, 3.2))
	sparks(root, pos, color, count, size)
	if fiery:
		fireball(root, pos, size * 4.2)
		shock_ring(root, pos, size * 16.0)


static func splash(root: Node3D, pos: Vector3, s: float, count: int) -> void:
	## A crown of water thrown up off the sea, drops, and a widening ring of foam.
	for k in 2:
		var mi := MeshInstance3D.new()
		mi.mesh = _crown_mesh()
		mi.material_override = _water_material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		mi.global_position = pos - Vector3.UP * 0.12
		mi.rotation.y = randf() * TAU
		var wide := s * (0.62 if k == 0 else 0.30)
		var tall := s * (0.55 if k == 0 else 1.0)
		mi.scale = Vector3(wide * 0.35, 0.05, wide * 0.35)
		var tw := mi.create_tween()
		tw.tween_property(mi, "scale", Vector3(wide * 0.8, tall, wide * 0.8), 0.13 + k * 0.05).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(mi, "scale", Vector3(wide * 1.35, tall * 0.08, wide * 1.35), 0.30 + k * 0.08).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(mi, "transparency", 0.85, 0.30 + k * 0.08).set_ease(Tween.EASE_IN)
		tw.tween_callback(mi.queue_free)
	var ring := MeshInstance3D.new()
	ring.mesh = _ring_mesh()
	ring.material_override = _ring_material(Color(0.93, 0.98, 1.0, 0.80))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale = Vector3(s * 0.3, 0.25, s * 0.3)
	root.add_child(ring)
	ring.global_position = pos + Vector3.UP * 0.05
	var rt := ring.create_tween()
	rt.tween_property(ring, "scale", Vector3(s * 1.15, 0.12, s * 1.15), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	rt.parallel().tween_property(ring, "transparency", 1.0, 0.9)
	rt.tween_callback(ring.queue_free)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.92
	p.amount = maxi(count, 6)
	p.lifetime = 0.75
	p.lifetime_randomness = 0.4
	p.mesh = _bead_mesh()
	p.material_override = _spark_material()
	p.direction = Vector3.UP
	p.spread = 34.0
	p.initial_velocity_min = 2.2 * sqrt(s)
	p.initial_velocity_max = 6.4 * sqrt(s)
	p.gravity = Vector3(0, -13, 0)
	p.scale_amount_min = 0.026 * (1.0 + s)
	p.scale_amount_max = 0.062 * (1.0 + s)
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(0.7, 0.8))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	p.color = Color(0.93, 0.98, 1.0)
	root.add_child(p)
	p.global_position = pos
	p.emitting = true
	root.get_tree().create_timer(1.6).timeout.connect(p.queue_free)


static func muzzle(root: Node3D, pos: Vector3, dir: Vector3, color: Color, s: float, smoke_n := 5) -> void:
	## A tongue of flame, a blink of light and a roll of smoke pushed out ahead.
	var mi := MeshInstance3D.new()
	mi.mesh = _flame_mesh()
	mi.material_override = _flame_mat(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.FORWARD
	mi.global_transform = Transform3D(Basis.looking_at(dir, up).rotated(dir, randf() * TAU).scaled(Vector3.ONE * s * 0.35), pos)
	var full := Basis.looking_at(dir, up).rotated(dir, randf() * TAU).scaled(Vector3.ONE * s)
	var tw := mi.create_tween()
	tw.tween_property(mi, "global_transform", Transform3D(full, pos), 0.035)
	tw.tween_interval(0.03)
	tw.tween_property(mi, "transparency", 1.0, 0.07)
	tw.tween_callback(mi.queue_free)
	var light := OmniLight3D.new()
	light.light_color = color
	light.omni_range = 5.0 * s
	light.light_energy = 2.4
	root.add_child(light)
	light.global_position = pos + dir * 0.3
	var lt := light.create_tween()
	lt.tween_property(light, "light_energy", 0.0, 0.12)
	lt.tween_callback(light.queue_free)
	if smoke_n <= 0:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.95
	p.amount = smoke_n
	p.lifetime = 0.9
	p.lifetime_randomness = 0.3
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5) * s
	q.material = Toon.soft(Color(0.86, 0.85, 0.83, 0.5))
	p.mesh = q
	p.direction = dir
	p.spread = 16.0
	p.initial_velocity_min = 1.5 * s
	p.initial_velocity_max = 4.5 * s
	p.damping_min = 4.0
	p.damping_max = 7.0
	p.gravity = Vector3(0, 0.7, 0)
	var c := Curve.new()
	c.add_point(Vector2(0, 0.35))
	c.add_point(Vector2(0.4, 1.0))
	c.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = c
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.5
	root.add_child(p)
	p.global_position = pos + dir * 0.15
	p.emitting = true
	root.get_tree().create_timer(1.8).timeout.connect(p.queue_free)


static func _crown_mesh() -> ArrayMesh:
	if _crown == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 26
		var r := RandomNumberGenerator.new()
		r.seed = 5
		var tips: Array = []
		for i in n:
			tips.append(1.0 - 0.45 * r.randf() if i % 2 == 0 else 0.45 + 0.25 * r.randf())
		for i in n:
			var j := (i + 1) % n
			var a := TAU * i / n
			var b := TAU * (i + 1) / n
			var ha: float = tips[i]
			var hb: float = tips[j]
			var lo_a := Vector3(cos(a) * 0.62, 0, sin(a) * 0.62)
			var lo_b := Vector3(cos(b) * 0.62, 0, sin(b) * 0.62)
			var hi_a := Vector3(cos(a) * (0.70 + 0.34 * ha), ha, sin(a) * (0.70 + 0.34 * ha))
			var hi_b := Vector3(cos(b) * (0.70 + 0.34 * hb), hb, sin(b) * (0.70 + 0.34 * hb))
			for v in [lo_a, hi_a, hi_b, lo_a, hi_b, lo_b]:
				st.set_color(Color(0.55, 0.82, 0.92).lerp(Color(1, 1, 1), clampf(v.y * 1.6, 0.0, 1.0)))
				st.add_vertex(v)
		_crown = st.commit()
	return _crown


static func _water_material() -> StandardMaterial3D:
	if _water_mat == null:
		_water_mat = StandardMaterial3D.new()
		_water_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_water_mat.vertex_color_use_as_albedo = true
		_water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_water_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_water_mat.albedo_color = Color(1, 1, 1, 0.92)
	return _water_mat


static func _flame_mesh() -> ArrayMesh:
	if _flame == null:
		# Three crossed tongues along -z, bright at the root.
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prof := [Vector2(0.0, 0.05), Vector2(0.12, 0.22), Vector2(0.34, 0.15), Vector2(0.44, 0.24), Vector2(0.72, 0.09), Vector2(1.05, 0.0)]
		for k in 3:
			var ang := k * PI / 3.0
			var side := Vector3(cos(ang), sin(ang), 0)
			for i in prof.size() - 1:
				var p0: Vector2 = prof[i]
				var p1: Vector2 = prof[i + 1]
				var q := [side * p0.y - Vector3(0, 0, p0.x), side * p1.y - Vector3(0, 0, p1.x), -side * p1.y - Vector3(0, 0, p1.x), -side * p0.y - Vector3(0, 0, p0.x)]
				for v in [q[0], q[1], q[2], q[0], q[2], q[3]]:
					st.set_color(Color(1, 1, 1).lerp(Color(0.62, 0.5, 0.5), clampf(-v.z, 0.0, 1.0)))
					st.add_vertex(v)
		_flame = st.commit()
	return _flame


static func _flame_mat(color: Color) -> StandardMaterial3D:
	if not _flame_mats.has(color):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_fog = true
		m.albedo_color = Color(color.r * 1.35, color.g * 1.35, color.b * 1.35)
		_flame_mats[color] = m
	return _flame_mats[color]


static func flash(root: Node3D, pos: Vector3, color: Color, s: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _star_mesh()
	mi.material_override = _flash_mat(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * s * 0.3
	root.add_child(mi)
	mi.global_position = pos
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE * s, 0.05).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "scale", Vector3.ONE * s * 0.15, 0.13).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(mi, "transparency", 1.0, 0.13)
	tw.tween_callback(mi.queue_free)


static func sparks(root: Node3D, pos: Vector3, color: Color, count: int, size: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 1.0
	p.amount = count
	p.lifetime = 0.6
	p.lifetime_randomness = 0.35
	p.mesh = _ember_mesh()
	p.particle_flag_align_y = true
	p.material_override = _spark_material()
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 8.0
	p.damping_min = 1.0
	p.damping_max = 3.5
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = size * 0.65
	p.scale_amount_max = size * 1.35
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(0.6, 0.8))
	c.add_point(Vector2(1, 0))
	p.scale_amount_curve = c
	var g := Gradient.new()
	g.set_color(0, color.lightened(0.55))
	g.set_color(1, color.darkened(0.25))
	g.add_point(0.25, color)
	p.color_ramp = g
	root.add_child(p)
	p.global_position = pos
	p.emitting = true
	root.get_tree().create_timer(1.5).timeout.connect(p.queue_free)


static func _puff(root: Node3D, pos: Vector3, heat: float, soot: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _ball_mesh()
	var m := ShaderMaterial.new()
	m.shader = PUFF
	m.set_shader_parameter("heat", heat)
	m.set_shader_parameter("soot", soot)
	m.set_shader_parameter("seed", randf())
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3.ONE * 0.01
	mi.rotation = Vector3(randf(), randf(), randf()) * TAU
	root.add_child(mi)
	mi.global_position = pos
	return mi


static func smoke(root: Node3D, pos: Vector3, spread: float, n: int, color := Color(0.42, 0.41, 0.44)) -> void:
	## Puffs that swell, drift up and come apart.
	for i in n:
		var off := Vector3(randf_range(-1, 1), randf_range(-0.3, 0.8), randf_range(-1, 1)) * spread * 0.5
		var mi := _puff(root, pos + off, 0.0, color.lightened(randf_range(0.05, 0.35)))
		var m: ShaderMaterial = mi.material_override
		var r := spread * randf_range(0.26, 0.42)
		var rise := pos + off + Vector3(randf_range(-0.4, 0.4), spread * randf_range(0.6, 1.1) + 1.0, randf_range(-0.4, 0.4))
		var life := randf_range(0.8, 1.25)
		var tw := mi.create_tween()
		tw.tween_interval(i * 0.025)
		tw.tween_property(mi, "scale", Vector3.ONE * r, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.parallel().tween_property(mi, "global_position", rise, life + 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(mi, "scale", Vector3.ONE * r * 1.35, life).set_delay(0.16).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_method(func(k: float): m.set_shader_parameter("gone", k), 0.0, 1.0, life * 0.8).set_delay(0.16 + life * 0.2)
		tw.tween_callback(mi.queue_free)


static func fireball(root: Node3D, pos: Vector3, r: float) -> void:
	## A blast: it's white, then it's orange, and then it's a lot of black smoke with nobody under it.
	for i in 9:
		var off := Vector3.ZERO if i == 0 else Vector3(randf_range(-1, 1), randf_range(-0.2, 1.0), randf_range(-1, 1)).normalized() * r * randf_range(0.36, 0.52)
		var mi := _puff(root, pos + Vector3.UP * r * 0.2 + off * 0.35, 1.35, Color(0.20, 0.19, 0.22).lightened(randf_range(0.0, 0.16)))
		var m: ShaderMaterial = mi.material_override
		var size := r * (0.52 if i == 0 else randf_range(0.27, 0.42))
		var life := randf_range(0.95, 1.35)
		var tw := mi.create_tween()
		tw.tween_interval(i * 0.010)
		tw.tween_property(mi, "scale", Vector3.ONE * size, 0.08).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.parallel().tween_property(mi, "global_position", pos + Vector3.UP * r * 0.2 + off, 0.12).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_method(func(k: float): m.set_shader_parameter("heat", k), 1.35, 0.0, randf_range(0.42, 0.62)).set_delay(0.05).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(mi, "global_position", pos + off * 1.35 + Vector3.UP * r * randf_range(0.7, 1.15), life).set_delay(0.12).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(mi, "scale", Vector3.ONE * size * 1.3, life).set_delay(0.09).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_method(func(k: float): m.set_shader_parameter("gone", k), 0.0, 1.0, life * 0.62).set_delay(0.12 + life * 0.38)
		tw.tween_callback(mi.queue_free)
	# And everything round about gets lit up by it.
	if root.is_inside_tree() and root.get_tree().get_nodes_in_group("blast_lights").size() < 3:
		var l := OmniLight3D.new()
		l.add_to_group("blast_lights")
		l.light_color = Color(1.0, 0.62, 0.26)
		l.omni_range = clampf(r * 5.0, 4.0, 22.0)
		l.light_energy = 3.2
		root.add_child(l)
		l.global_position = pos + Vector3.UP * r * 0.6
		var lt := l.create_tween()
		lt.tween_property(l, "light_energy", 0.0, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		lt.tween_callback(l.queue_free)


static func treasure(root: Node3D, pos: Vector3) -> void:
	## An opening chest: a warm shaft of light, a glint and coins of light spraying up.
	flash(root, pos + Vector3.UP * 0.3, Color(1.0, 0.85, 0.4), 1.6)
	sparks(root, pos, Color(1.0, 0.82, 0.32), 22, 0.07)
	var beam := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 1.3
	cone.bottom_radius = 0.35
	cone.height = 2.6
	cone.cap_top = false
	cone.cap_bottom = false
	beam.mesh = cone
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var g := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(1.0, 0.85, 0.45, 0.0))
	gr.set_color(1, Color(1.0, 0.85, 0.45, 0.6))
	g.gradient = gr
	g.fill_from = Vector2(0, 0)
	g.fill_to = Vector2(0, 0.5)
	m.albedo_texture = g
	beam.material_override = m
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(beam)
	beam.global_position = pos + Vector3.UP * 1.2
	beam.scale = Vector3(0.5, 0.2, 0.5)
	var tw := beam.create_tween()
	tw.tween_property(beam, "scale", Vector3.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(0.5)
	tw.tween_property(beam, "transparency", 1.0, 0.7)
	tw.tween_callback(beam.queue_free)


static func shock_ring(root: Node3D, pos: Vector3, r: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _ring_mesh()
	mi.material_override = _ring_material(Color(1.0, 0.94, 0.80, 0.85))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.scale = Vector3(0.3, 1.0, 0.3)
	root.add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.15
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3(r, 1.0, r), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(mi, "transparency", 1.0, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)


static func _star_mesh() -> ArrayMesh:
	if _star == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 16
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var r0 := 1.0 if i % 2 == 0 else 0.34
			var r1 := 0.34 if i % 2 == 0 else 1.0
			if i % 4 == 2:
				r0 = 0.62
			if i % 4 == 1:
				r1 = 0.62
			st.add_vertex(Vector3.ZERO)
			st.add_vertex(Vector3(cos(a0) * r0, sin(a0) * r0, 0))
			st.add_vertex(Vector3(cos(a1) * r1, sin(a1) * r1, 0))
		_star = st.commit()
	return _star


static func _ember_mesh() -> Mesh:
	## A streak, going the way it's going: fat at the front, and a tail.
	if _ember == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var side := [[0.0, 1.0], [0.42, 0.72], [0.55, 0.30], [0.40, -0.45], [0.18, -1.35], [0.0, -2.2]]
		for i in side.size():
			for k in 7:
				var u := TAU * k / 6.0
				st.set_normal(Vector3(cos(u), 0.3, sin(u)).normalized())
				st.add_vertex(Vector3(cos(u) * side[i][0], side[i][1], sin(u) * side[i][0]))
		for i in side.size() - 1:
			for k in 6:
				var q := i * 7 + k
				for v in [q, q + 7, q + 1, q + 1, q + 7, q + 8]:
					st.add_index(v)
		_ember = st.commit()
	return _ember


static func _bead_mesh() -> Mesh:
	## For things by the dozen, the size of a thumbnail.
	if _bead == null:
		_bead = Toon.sphere(1.0, 10, 6)
	return _bead


static func _ball_mesh() -> Mesh:
	if _ball == null:
		_ball = Toon.sphere(1.0, 22, 14)
	return _ball


static func _ring_mesh() -> Mesh:
	if _ring == null:
		var t := PlaneMesh.new()
		t.size = Vector2(2, 2)
		_ring = t
	return _ring


static func _flash_mat(color: Color) -> StandardMaterial3D:
	var c := color.lerp(Color(1, 1, 0.9), 0.65)
	var key := Color(snappedf(c.r, 0.1), snappedf(c.g, 0.1), snappedf(c.b, 0.1))
	if not _flash_mats.has(key):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.no_depth_test = false
		m.albedo_color = key
		m.disable_fog = true
		_flash_mats[key] = m
	return _flash_mats[key]


static func _spark_material() -> StandardMaterial3D:
	if _spark_mat == null:
		_spark_mat = StandardMaterial3D.new()
		_spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_spark_mat.vertex_color_use_as_albedo = true
	return _spark_mat


static func _ring_material(tint: Color) -> ShaderMaterial:
	## A fresh one each time: no two of them are torn the same.
	var m := ShaderMaterial.new()
	m.shader = RING
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("seed", randf())
	return m
