extends Node3D
## What a whirlpool looks like: the funnel, its spray and mist, wreckage going
## round and down, and gulls circling over it that can be seen from far off.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DivebirdScript = preload("res://scripts/divebird.gd")
const SHADER = preload("res://shaders/whirlpool.gdshader")

const WATER := ["deep", "crest", "foam", "sky", "sun_dir", "squall"]

static var _funnel: ArrayMesh

var main: Node
var pool: Node3D
var mat: ShaderMaterial
var wreck: Array = []
var gulls: Array = []
var fx: Array[CPUParticles3D] = []
var t := 0.0


func _ready() -> void:
	top_level = true
	global_position = Vector3(pool.global_position.x, 0, pool.global_position.z)
	var r: float = pool.radius
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("centre", Vector2(global_position.x, global_position.z))
	mat.set_shader_parameter("radius", r)
	var mi := MeshInstance3D.new()
	mi.mesh = _funnel_mesh()
	mi.scale = Vector3(r, 1.0, r)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1.4, -9, -1.4), Vector3(2.8, 13, 2.8))
	add_child(mi)
	_spray(r)
	_wreckage()
	_gulls()


static func _funnel_mesh() -> ArrayMesh:
	## A unit disc out to 1.35 radii, with its rings bunched toward the middle.
	if _funnel == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings := 34
		var sides := 72
		for i in rings + 1:
			var r := 1.35 * pow(float(i) / rings, 1.35)
			for j in sides:
				var a := TAU * j / sides
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(cos(a) * r, 0, sin(a) * r))
		for i in rings:
			for j in sides:
				var k := (j + 1) % sides
				for v in [i * sides + j, i * sides + k, (i + 1) * sides + k, i * sides + j, (i + 1) * sides + k, (i + 1) * sides + j]:
					st.add_index(v)
		_funnel = st.commit()
	return _funnel


static var _mist_tex: GradientTexture2D


static func mist(color: Color) -> StandardMaterial3D:
	## Like Toon.soft but with no core, for banks of haze that must not read as balls.
	if _mist_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.55))
		g.add_point(0.7, Color(1, 1, 1, 0.12))
		_mist_tex = GradientTexture2D.new()
		_mist_tex.gradient = g
		_mist_tex.fill = GradientTexture2D.FILL_RADIAL
		_mist_tex.fill_from = Vector2(0.5, 0.5)
		_mist_tex.fill_to = Vector2(1.0, 0.5)
	var m := Toon.soft(color)
	m.albedo_texture = _mist_tex
	return m


func _spray(r: float) -> void:
	# Flecks thrown off the lip, a boil at the throat, and slow mist standing over it all.
	for q in [[46, 1.3, r * 0.9, r * 0.72, -0.6, 0.55, 3.4, 0.9, -6.0], [34, 0.9, 2.6, 0.4, -0.85 * float(pool.depth), 0.42, 4.6, 0.85, -7.0], [18, 7.0, r * 0.7, r * 0.15, -1.0, 11.0, 1.8, 0.34, 0.15]]:
		var p := CPUParticles3D.new()
		p.amount = q[0]
		p.lifetime = q[1]
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = q[2]
		p.emission_ring_inner_radius = q[3]
		p.emission_ring_height = 0.2
		p.position.y = q[4]
		p.direction = Vector3.UP
		p.spread = 28.0
		p.initial_velocity_min = float(q[6]) * 0.5
		p.initial_velocity_max = q[6]
		p.gravity = Vector3(0, q[8], 0)
		p.orbit_velocity_min = -0.16
		p.orbit_velocity_max = -0.08
		p.scale_amount_min = 0.4
		p.scale_amount_max = 1.0
		var c := Curve.new()
		c.add_point(Vector2(0, 0.2))
		c.add_point(Vector2(0.3, 1.0))
		c.add_point(Vector2(1, 0.0))
		p.scale_amount_curve = c
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * float(q[5])
		quad.material = Toon.soft(Color(0.93, 0.97, 1.0, q[7])) if q[1] < 5.0 else mist(Color(0.93, 0.97, 1.0, q[7]))
		p.mesh = quad
		p.preprocess = q[1]
		p.visibility_range_end = 160.0 if q[1] < 5.0 else 420.0
		add_child(p)
		fx.append(p)


func _wreckage() -> void:
	# A broken mast and whatever else the hole has eaten, forever on its way down.
	var kinds := ["wreck_mast", "wreck_plank", "barrel_body", "wreck_plank", "crate_frame"]
	for i in kinds.size():
		var n := Node3D.new()
		add_child(n)
		var mi: MeshInstance3D
		if kinds[i].begins_with("wreck"):
			mi = Beasts.drift(n, kinds[i], Vector3.ZERO, 0.0, 1.9 if i == 0 else 1.0)
		else:
			mi = Toon.part(n, kinds[i], Color(0.50, 0.34, 0.22), Vector3.ZERO, 4)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 260.0
		wreck.append({"n": n, "at": i / float(kinds.size()), "a": i * 2.4, "roll": 0.7 + 0.5 * i})


func _gulls() -> void:
	for i in 5:
		var b := Node3D.new()
		add_child(b)
		var g := Beasts.make(b, "divebird", {0: Color(0.93, 0.95, 0.97), 1: Color(0.97, 0.97, 0.96), 2: Color(0.62, 0.68, 0.76), 8: Color(1.0, 0.72, 0.22)})
		g.scale = Vector3.ONE * 1.9
		gulls.append({"n": b, "rig": g, "r": 7.0 + 2.6 * i, "h": 10.0 + 2.2 * i, "a": i * 1.7})


var match_t := 0.0


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	t += delta
	var away := Vector2(cam.global_position.x - global_position.x, cam.global_position.z - global_position.z).length()
	visible = away < 700.0
	if not visible:
		return
	mat.set_shader_parameter("spin", pool.spin)
	mat.set_shader_parameter("t", main.time)
	match_t -= delta
	if match_t <= 0.0:
		# The sea changes colour slowly, so there is no need to ask every frame.
		match_t = 0.1
		for k in WATER:
			var v = main.ocean_mat.get_shader_parameter(k)
			if v != null:
				mat.set_shader_parameter(k, v)
		for p in fx:
			p.emitting = away < p.visibility_range_end
	if away < 270.0:
		_drag_wreck(delta)
	if away < 420.0:
		_wheel_gulls()
	_look_down(delta)


func _look_down(delta: float) -> void:
	## The walls of the hole stand higher than the camera usually rides, so tip it over the edge.
	if not main.player.in_boat or main.cam_rig.zooming:
		return
	var b: Vector3 = main.boat.global_position
	var k := 1.0 - Vector2(b.x - global_position.x, b.z - global_position.z).length() / float(pool.radius)
	if k > 0.0:
		var steep := lerpf(-0.2, -0.62, smoothstep(0.0, 0.55, k))
		if main.cam_rig.pitch > steep:
			main.cam_rig.pitch = lerpf(main.cam_rig.pitch, steep, clampf(delta * 3.0, 0.0, 1.0))


func _drag_wreck(delta: float) -> void:
	var r: float = pool.radius
	for w in wreck:
		w.at = fmod(w.at + delta * 0.035 * (1.0 + 2.2 * w.at), 1.0)
		var d := r * lerpf(0.94, 0.06, w.at)
		w.a -= delta * 5.2 / (d + 2.5)
		var n: Node3D = w.n
		var x := cos(w.a) * d
		var z := sin(w.a) * d
		var wx := global_position.x + x
		var wz := global_position.z + z
		n.position = Vector3(x, main.wave_height(wx, wz), z)
		# Lie on the slope, pointing along the current.
		var up := Vector3(main.wave_height(wx - 0.8, wz) - main.wave_height(wx + 0.8, wz), 1.6, main.wave_height(wx, wz - 0.8) - main.wave_height(wx, wz + 0.8)).normalized()
		var along := Vector3(sin(w.a), 0, -cos(w.a))
		var side := along.cross(up).normalized()
		n.basis = Basis(side, up, side.cross(up)) * Basis(Vector3(0, 0, 1), sin(t * w.roll * 2.0) * 0.35)
		n.scale = Vector3.ONE * maxf(smoothstep(0.0, 0.06, w.at) * (1.0 - smoothstep(0.93, 1.0, w.at)), 0.01)


func _wheel_gulls() -> void:
	for g in gulls:
		var a: float = -t * 0.42 - g.a
		var n: Node3D = g.n
		n.position = Vector3(cos(a) * g.r, g.h + sin(t * 0.6 + g.a) * 0.8, sin(a) * g.r)
		n.rotation = Vector3(0, -a, 0.35)
		var beat := smoothstep(-0.1, 0.5, sin(t * 0.5 + g.a * 3.0))
		DivebirdScript.pose_bird(g.rig, lerpf(0.16, sin(t * 8.0 + g.a) * 0.6, beat), 0.0, 0.0, 0.0, t + g.a)
