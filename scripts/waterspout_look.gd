extends Node3D
## What a waterspout looks like: a swaying column of spinning water hung from its
## own black cloud, with spray boiling at its foot and things it has picked up
## going round. The owner sets grow, and calls bite() and burst().

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const Beasts = preload("res://scripts/beasts.gd")
const WhirlpoolLook = preload("res://scripts/whirlpool_look.gd")
const SHADER = preload("res://shaders/spout.gdshader")
const BASE_SHADER = preload("res://shaders/spout_base.gdshader")
const CLOUD_SHADER = preload("res://shaders/spout_cloud.gdshader")
const RAINBOW_SHADER = preload("res://shaders/rainbow.gdshader")

const TALL := 34.0

static var _tube: ArrayMesh

var main: Node
var grow := 0.0
var t := randf() * 50.0
var mats: Array[ShaderMaterial] = []
var base_mat: ShaderMaterial
var base: MeshInstance3D
var crowns: Array[MeshInstance3D] = []
var spray: Array[CPUParticles3D] = []
var cloud: Node3D
var cloud_mat: ShaderMaterial
var under_mat: ShaderMaterial
var glow: OmniLight3D
var junk: Array = []
var bite_t := 0.0
var fall := -1.0
var spark := 0.0
var next_spark := 2.0
var rainbow: MeshInstance3D


func _ready() -> void:
	for i in 2:
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("shell", float(i))
		m.set_shader_parameter("tall", TALL)
		mats.append(m)
		var mi := MeshInstance3D.new()
		mi.mesh = _tube_mesh()
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-16, -2, -16), Vector3(32, TALL + 6, 32))
		add_child(mi)
	base_mat = ShaderMaterial.new()
	base_mat.shader = BASE_SHADER
	base = MeshInstance3D.new()
	base.mesh = WhirlpoolLook._funnel_mesh()
	base.material_override = base_mat
	base.scale = Vector3(8.5, 1, 8.5)
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(base)
	for i in 3:
		var c := MeshInstance3D.new()
		c.mesh = FX._crown_mesh()
		c.material_override = FX._water_material()
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c)
		crowns.append(c)
	_build_spray()
	_build_cloud()
	_build_junk()


static func _tube_mesh() -> ArrayMesh:
	## Only UVs matter: the shader puts every point where it belongs.
	if _tube == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings := 48
		var sides := 36
		for i in rings + 1:
			var y := pow(float(i) / rings, 1.25)
			for j in sides + 1:
				st.set_uv(Vector2(float(j) / sides, y))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(cos(TAU * j / sides), y, sin(TAU * j / sides)))
		var w := sides + 1
		for i in rings:
			for j in sides:
				for v in [i * w + j, i * w + j + 1, (i + 1) * w + j + 1, i * w + j, (i + 1) * w + j + 1, (i + 1) * w + j]:
					st.add_index(v)
		_tube = st.commit()
	return _tube


func sway(y: float) -> Vector2:
	## Must match sway() in shaders/spout.gdshader. y runs 0 to 1.
	var k := y * y * (3.0 - 2.0 * y)
	return Vector2(sin(t * 0.9 + y * 4.2) * 1.9 + sin(t * 0.37 + y * 2.0) * 1.6, cos(t * 0.75 + y * 3.7) * 1.9 + sin(t * 0.43 + 2.0 + y * 1.7) * 1.6) * k


func _build_spray() -> void:
	# Drops whirled round the foot, and a bank of white mist.
	for q in [[44, 1.1, 3.2, 1.6, 5.5, -9.0, 0.34, 0.95, 0.5], [16, 2.4, 3.6, 1.8, 1.6, -0.4, 5.0, 0.55, 0.10]]:
		var p := CPUParticles3D.new()
		p.amount = q[0]
		p.lifetime = q[1]
		p.preprocess = q[1]
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = q[2]
		p.emission_ring_inner_radius = q[3]
		p.emission_ring_height = 0.3
		p.direction = Vector3.UP
		p.spread = 30.0
		p.initial_velocity_min = float(q[4]) * 0.5
		p.initial_velocity_max = q[4]
		p.gravity = Vector3(0, q[5], 0)
		p.orbit_velocity_min = q[8]
		p.orbit_velocity_max = float(q[8]) * 1.8
		p.scale_amount_min = 0.35
		p.scale_amount_max = 1.0
		var c := Curve.new()
		c.add_point(Vector2(0, 0.3))
		c.add_point(Vector2(0.35, 1.0))
		c.add_point(Vector2(1, 0.0))
		p.scale_amount_curve = c
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * float(q[6])
		quad.material = Toon.soft(Color(0.9, 0.96, 1.0, q[7])) if q[1] < 2.0 else WhirlpoolLook.mist(Color(0.86, 0.93, 0.98, q[7]))
		p.mesh = quad
		add_child(p)
		spray.append(p)


func _build_cloud() -> void:
	cloud = Node3D.new()
	add_child(cloud)
	cloud_mat = Toon.mat_unique(Color(0.20, 0.23, 0.29), false)
	cloud_mat.set_shader_parameter("shade_tint", Color(0.46, 0.50, 0.66))
	cloud_mat.set_shader_parameter("grain", 0.05)
	cloud_mat.set_shader_parameter("can_fade", false)
	for q in [["cloud_b", Vector3(0, 4.6, 0), Vector3(17, 7.5, 16), 0.0], ["cloud_a", Vector3(-9, 5.0, 5), Vector3(12, 6, 10), 1.9], ["cloud_c", Vector3(9, 4.6, -4), Vector3(12, 5.5, 11), 4.0], ["cloud_a", Vector3(3, 5.2, 9), Vector3(11, 5.5, 9), 2.8], ["cloud_c", Vector3(-4, 5.6, -9), Vector3(12, 6, 10), 5.4]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Toon.model(q[0])
		mi.material_override = cloud_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = q[1]
		mi.scale = q[2]
		mi.rotation.y = q[3]
		cloud.add_child(mi)
	under_mat = ShaderMaterial.new()
	under_mat.shader = CLOUD_SHADER
	var under := MeshInstance3D.new()
	under.mesh = WhirlpoolLook._funnel_mesh()
	under.material_override = under_mat
	under.scale = Vector3(16.0, 1.0, 16.0)
	under.position.y = 0.6
	under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.custom_aabb = AABB(Vector3(-1.4, -7, -1.4), Vector3(2.8, 12, 2.8))
	cloud.add_child(under)
	glow = OmniLight3D.new()
	glow.light_color = Color(0.75, 0.88, 1.0)
	glow.omni_range = 34.0
	glow.light_energy = 0.0
	glow.position.y = -4.0
	cloud.add_child(glow)


func _build_junk() -> void:
	for i in 7:
		var n := Node3D.new()
		add_child(n)
		if i == 3:
			var f := Beasts.make(n, "gildfin")
			f.scale = Vector3.ONE * 0.9
		elif i == 5:
			Toon.part(n, "barrel_body", Color(0.50, 0.34, 0.22), Vector3.ZERO, 4)
		else:
			Beasts.drift(n, "wreck_plank", Vector3.ZERO, 0.0, 1.0 + 0.12 * i)
		junk.append({"n": n, "a": i * 2.3, "y": 0.03 + 0.055 * i, "w": 3.4 - 0.22 * i, "r": 2.9 + 0.30 * i})


func bite() -> void:
	## A cannonball has torn a hole through it.
	bite_t = 0.55
	mats[0].set_shader_parameter("bite_at", randf())
	var at := global_position + Vector3(sway(0.2).x, TALL * 0.2, sway(0.2).y)
	for k in 5:
		FX.splash(main, at + Vector3(randf_range(-2, 2), randf_range(-3, 3), randf_range(-2, 2)), randf_range(0.8, 1.5), 10)


func burst() -> void:
	## The whole column lets go at once and falls back into the sea.
	fall = 0.0
	spark = 1.0
	for k in 14:
		var a := k * 2.4
		var d := 1.0 + k * 0.62
		var tw := create_tween()
		tw.tween_interval(0.35 + k * 0.075)
		tw.tween_callback(_drop.bind(Vector3(cos(a) * d, 0, sin(a) * d), 3.4 - k * 0.14))
	for q in [[70, 0.9, 0.30, 0.9], [26, 1.1, 2.2, 0.35]]:
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.emitting = false
		p.explosiveness = 0.55
		p.amount = q[0]
		p.lifetime = q[1]
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(3.0, TALL * 0.4, 3.0)
		p.direction = Vector3.DOWN
		p.spread = 25.0
		p.initial_velocity_min = 3.0
		p.initial_velocity_max = 9.0
		p.gravity = Vector3(0, -26, 0)
		p.scale_amount_min = 0.5
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * float(q[2])
		quad.material = Toon.soft(Color(0.9, 0.96, 1.0, q[3])) if q[2] < 1.0 else WhirlpoolLook.mist(Color(0.9, 0.96, 1.0, 0.6))
		p.mesh = quad
		add_child(p)
		p.position.y = TALL * 0.45
		p.emitting = true
	# For a moment the light comes through what is left of it.
	rainbow = MeshInstance3D.new()
	var ring := PlaneMesh.new()
	ring.size = Vector2(44, 44)
	ring.orientation = PlaneMesh.FACE_Y
	rainbow.mesh = ring
	var rm := ShaderMaterial.new()
	rm.shader = RAINBOW_SHADER
	rm.set_shader_parameter("inner_r", 15.0)
	rm.set_shader_parameter("outer_r", 19.0)
	rainbow.material_override = rm
	rainbow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	main.add_child(rainbow)
	var cam := get_viewport().get_camera_3d()
	var to := cam.global_position - global_position if cam else Vector3.BACK
	rainbow.global_position = Vector3(global_position.x, -3.0, global_position.z)
	rainbow.rotation = Vector3(PI * 0.5, atan2(to.x, to.z), 0)
	rm.set_shader_parameter("strength", 0.0)
	var rt := rainbow.create_tween()
	rt.tween_interval(0.7)
	rt.tween_method(func(v: float): rm.set_shader_parameter("strength", v), 0.0, 2.2, 0.8)
	rt.tween_interval(3.0)
	rt.tween_method(func(v: float): rm.set_shader_parameter("strength", v), 2.2, 0.0, 2.0)
	rt.tween_callback(rainbow.queue_free)


func _drop(off: Vector3, s: float) -> void:
	var p := global_position + off
	FX.splash(main, Vector3(p.x, main.wave_height(p.x, p.z), p.z), s, 14)


func _process(delta: float) -> void:
	t += delta
	bite_t = maxf(bite_t - delta, 0.0)
	if fall >= 0.0:
		fall = minf(fall + delta * 0.75, 1.0)
	var fell := maxf(fall, 0.0)
	var g := grow if fall < 0.0 else 1.0
	var torn := smoothstep(0.0, 0.25, bite_t)
	for m in mats:
		m.set_shader_parameter("t", t)
		m.set_shader_parameter("grow", g)
		m.set_shader_parameter("fall", fell)
		m.set_shader_parameter("bite", torn)
		m.set_shader_parameter("flash", clampf(torn * 0.6 + spark * 0.5, 0.0, 1.0))
		for k in ["deep", "crest", "foam", "sky", "sun_dir"]:
			m.set_shader_parameter(k, main.ocean_mat.get_shader_parameter(k))
	for k in ["crest", "foam", "squall"]:
		var v = main.ocean_mat.get_shader_parameter(k)
		if v != null:
			base_mat.set_shader_parameter(k, v)
	base_mat.set_shader_parameter("t", main.time)
	base_mat.set_shader_parameter("clock", t)
	base_mat.set_shader_parameter("grow", clampf(g * (1.0 - fell * 0.8), 0.0, 1.0))
	# Crowns of water thrown up in turn round the foot.
	for i in crowns.size():
		var k := fmod(t * 1.15 + i / 3.0, 1.0)
		var up := sin(k * PI)
		var s := (1.7 + 2.6 * k) * g * (1.0 - fell)
		crowns[i].visible = s > 0.05
		crowns[i].scale = Vector3(maxf(s, 0.01), maxf((1.4 + 2.2 * up) * up * g, 0.01), maxf(s, 0.01))
		crowns[i].rotation.y = -t * 2.6 + i * 2.1
	for p in spray:
		p.emitting = g > 0.35 and fall < 0.0
	_hang_cloud(delta, g, fell)
	_whirl_junk(g, fell)


func _hang_cloud(delta: float, g: float, fell: float) -> void:
	var s := sway(1.0)
	cloud.position = Vector3(s.x, TALL - 0.6, s.y)
	cloud.rotation.y -= delta * 0.22
	cloud.scale = Vector3.ONE * maxf(smoothstep(0.0, 0.45, g) * (1.0 - smoothstep(0.45, 1.0, fell)), 0.01)
	# Lightning shifts about inside it.
	next_spark -= delta
	if next_spark <= 0.0:
		next_spark = randf_range(1.2, 4.5)
		spark = 1.0
		glow.position = Vector3(randf_range(-7, 7), -3.0, randf_range(-7, 7))
	spark = maxf(spark - delta * 2.6, 0.0)
	var lit := spark * (0.55 + 0.45 * sin(t * 70.0))
	glow.light_energy = lit * 5.0
	cloud_mat.set_shader_parameter("emission_color", Color(0.62, 0.74, 1.0, lit * 0.35))
	under_mat.set_shader_parameter("t", t)
	under_mat.set_shader_parameter("flash", lit)
	under_mat.set_shader_parameter("flash_at", Vector2(glow.position.x, glow.position.z) / 21.0)


func _whirl_junk(g: float, fell: float) -> void:
	for q in junk:
		var n: Node3D = q.n
		var y: float = q.y + 0.02 * sin(t * 1.1 + q.a)
		var s := sway(y)
		var a: float = q.a - t * q.w
		var h: float = y * TALL * g * (1.0 - fell * fell)
		var r: float = q.r * (1.0 + fell * 1.6)
		n.position = Vector3(s.x + cos(a) * r, h, s.y + sin(a) * r)
		n.rotation = Vector3(t * q.w * 0.8, -a, t * 1.3 + q.a)
		n.scale = Vector3.ONE * maxf(smoothstep(0.35, 0.8, g) * (1.0 - smoothstep(0.7, 1.0, fell)), 0.01)
