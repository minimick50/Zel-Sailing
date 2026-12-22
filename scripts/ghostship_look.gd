extends Node3D
## The Phantom Ship's body: a black wreck with green fire in the hold showing
## through every hole, rotten sails, a see-through crew and a skirt of mist.
## Models come from tools/blender/make_hazards.py, one unit to 3.3 metres.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const Fighter = preload("res://scripts/fighter.gd")
const WakeTrail = preload("res://scripts/wake_trail.gd")
const WhirlpoolLook = preload("res://scripts/whirlpool_look.gd")
const GHOST = preload("res://shaders/ghost.gdshader")
const VEIL = preload("res://shaders/ghost_veil.gdshader")
const SAIL = preload("res://shaders/ghost_sail.gdshader")
const GLOW = preload("res://shaders/ghost_glow.gdshader")
const FIRE = preload("res://shaders/ghost_fire.gdshader")

const UNIT := 3.3
const GREEN := Color(0.30, 1.0, 0.62)
# 0 planks, 1 timbers, 2 rope, 3 iron, 4 weed, 5 glow, 6 bone, 7 barnacle.
const PAINT := [Color(0.170, 0.245, 0.270), Color(0.085, 0.130, 0.145), Color(0.15, 0.20, 0.19), Color(0.07, 0.09, 0.11), Color(0.07, 0.20, 0.13), Color(0.45, 1.0, 0.70, 2.2), Color(0.33, 0.45, 0.39), Color(0.20, 0.28, 0.26)]

var main: Node
var ship: Node3D
var mats: Array = []
var sails: Array = []
var light: OmniLight3D
var hold: OmniLight3D
var body_mat: ShaderMaterial
var fire_mat: ShaderMaterial
var pool_mat: ShaderMaterial
var pool: MeshInstance3D
var lamps: Array[Node3D] = []
var crew: Array = []
var helm: Node3D
var fog: CPUParticles3D
var embers: CPUParticles3D
var pours: Array[CPUParticles3D] = []
var dry := 0.0
var boil := 0.0
var last_rise := 0.0
var glow_k := 1.0
var t := 0.0


func _ready() -> void:
	scale = Vector3.ONE * UNIT
	body_mat = ShaderMaterial.new()
	body_mat.shader = GHOST
	body_mat.set_shader_parameter("pal", _pal(PAINT))
	mats.append(body_mat)
	for n in ["ghost_hull", "ghost_rig"]:
		_piece(n, body_mat)
	var fig := _piece("ghost_figure", body_mat)
	fig.scale = Vector3.ONE * 0.40
	fig.position = Vector3(0, 0.28, -1.63)
	fig.rotation.x = 0.12
	fire_mat = ShaderMaterial.new()
	fire_mat.shader = FIRE
	_piece("ghost_fire", fire_mat)
	pool_mat = ShaderMaterial.new()
	pool_mat.shader = GLOW
	pool = MeshInstance3D.new()
	pool.top_level = true
	pool.mesh = WhirlpoolLook._funnel_mesh()
	pool.material_override = pool_mat
	pool.scale = Vector3(17, 1, 17)
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.extra_cull_margin = 3.0
	add_child(pool)
	_rig_sails()
	_hang_lamps()
	_man_her()
	_mists()
	light = _lamp(Vector3(0, 1.1, 0.1), 1.6, 26.0)
	hold = _lamp(Vector3(0, 0.45, -0.3), 1.2, 9.0)
	var tr = WakeTrail.attach(main, ship, 6.0, 1.7, WakeTrail.ship_outline(6.9, 2.0, -0.3, 0.42), 1.15)
	for m in [tr.mat, tr.collar_mat]:
		m.set_shader_parameter("tint", Color(0.10, 0.80, 0.52))
		m.set_shader_parameter("foam_col", Color(0.40, 0.90, 0.66))


static func _pal(list: Array) -> PackedColorArray:
	var out := PackedColorArray(list)
	while out.size() < 16:
		out.append(Color(0.1, 0.14, 0.16))
	return out


func _piece(model_name: String, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.model(model_name)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _lamp(pos: Vector3, energy: float, reach: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(0.40, 1.0, 0.70)
	l.light_energy = energy
	l.omni_range = reach
	l.position = pos
	add_child(l)
	return l


func _rig_sails() -> void:
	# Corners are top left, top right, bottom left, bottom right, from the mast.
	_sail(Vector3(0.02, 0, -0.26), [Vector3(-0.76, 1.49, 0), Vector3(0.80, 1.34, 0.03), Vector3(-0.66, 0.60, 0.05), Vector3(0.70, 0.52, 0.05)], 0.34, 0.1, 0.42)
	_sail(Vector3(0.08, 0, -0.17), [Vector3(-0.60, 2.22, 0), Vector3(0.30, 2.04, 0.03), Vector3(-0.66, 1.56, 0.02), Vector3(0.52, 1.44, 0.03)], 0.22, 2.3, 0.46)
	_sail(Vector3(0.05, 0, 0), [Vector3(0.02, 2.02, -0.42), Vector3(0.03, 1.74, -0.36), Vector3(-0.02, 0.90, -1.66), Vector3(0.05, 0.72, -0.62)], 0.16, 4.7, 0.50)
	_sail(Vector3(0.10, 0, -0.05), [Vector3(0.0, 2.60, 0.02), Vector3(0.0, 2.40, 0.03), Vector3(0.04, 2.56, 0.74), Vector3(-0.02, 2.34, 0.70)], 0.05, 6.1, 0.60)


func _sail(at: Vector3, c: Array, belly: float, seed_v: float, ragged: float) -> void:
	var holder := Node3D.new()
	holder.position = at
	add_child(holder)
	var o: Vector3 = (c[0] + c[1] + c[2] + c[3]) * 0.25
	var x := ((c[1] - c[0]) + (c[3] - c[2])).normalized() as Vector3
	var y := ((c[0] - c[2]) + (c[1] - c[3])).normalized() as Vector3
	var z := x.cross(y).normalized()
	var b := Basis(x, z.cross(x), z)
	var inv := b.inverse()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 16
	for i in n + 1:
		for j in n + 1:
			var u := float(j) / n
			var v := float(i) / n
			var p: Vector3 = (c[0] as Vector3).lerp(c[1], u).lerp((c[2] as Vector3).lerp(c[3], u), v)
			st.set_uv(Vector2(u, v))
			st.set_normal(Vector3.BACK)
			st.add_vertex(inv * (p - o))
	for i in n:
		for j in n:
			var k := i * (n + 1) + j
			for q in [k, k + 1, k + n + 2, k, k + n + 2, k + n + 1]:
				st.add_index(q)
	var m := ShaderMaterial.new()
	m.shader = SAIL
	m.set_shader_parameter("seed", seed_v)
	m.set_shader_parameter("belly", belly)
	m.set_shader_parameter("ragged", ragged)
	mats.append(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.transform = Transform3D(b, o)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 1.5
	holder.add_child(mi)
	sails.append(holder)


func _hang_lamps() -> void:
	var cols: Array = []
	for i in 16:
		cols.append(Color(0.42, 1.0, 0.66, 2.0) if i == 9 else Color(0, 0, 0, 0))
	var m := Toon.mat_pal(cols)
	m.set_shader_parameter("can_fade", false)
	for q in [[Vector3(-0.32, 1.23, 1.60), 0.42], [Vector3(0.32, 1.23, 1.60), 0.42], [Vector3(0.10, -0.02, -2.18), 0.34], [Vector3(0.05, 1.70, -0.155), 0.30]]:
		var l := _piece("wisp_flame", m)
		l.position = q[0]
		l.scale = Vector3.ONE * float(q[1])
		var halo := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * 1.5
		quad.material = _halo_mat()
		halo.mesh = quad
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.add_child(halo)
		lamps.append(l)


static var _halo: StandardMaterial3D


static func _halo_mat() -> StandardMaterial3D:
	if _halo == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.55))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.3, Color(1, 1, 1, 0.20))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		_halo = StandardMaterial3D.new()
		_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_halo.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_halo.billboard_keep_scale = true
		_halo.albedo_color = Color(0.25, 0.95, 0.55)
		_halo.albedo_texture = tex
		_halo.disable_fog = true
	return _halo


func _man_her() -> void:
	# One at the wheel, one on watch in the bow, and one who is pleased to see you.
	for q in [["redsail", "tiller", Vector3(0.02, 0.665, 1.02), 0.0], ["ollie", "lookout", Vector3(0.17, 0.385, -1.08), 0.2], ["ollie", "wave", Vector3(-0.24, 0.335, -0.22), 1.2], ["redsail", "lookout", Vector3(0.24, 0.335, 0.36), -1.5]]:
		var f = Fighter.crew(self, q[0], q[1], q[2], q[3], 0.96 / UNIT)
		var m := ShaderMaterial.new()
		m.shader = VEIL
		var cols: PackedColorArray = f.rig.mat.get_shader_parameter("pal")
		for i in cols.size():
			var c := cols[i]
			var g := c.get_luminance() * 0.30
			cols[i] = Color(0.03 + g * 0.8, 0.09 + g, 0.10 + g, c.a)
		m.set_shader_parameter("pal", cols)
		f.rig.mesh.material_override = m
		f.rig.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.rig.mat = m
		mats.append(m)
		crew.append({"f": f, "m": m, "yaw": q[3]})
	helm = crew[0].f


func _soft(size: float, color: Color) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = Toon.soft(color)
	return q


func _swell(a: float, b: float) -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, a))
	c.add_point(Vector2(0.35, 1.0))
	c.add_point(Vector2(1, b))
	return c


func _mists() -> void:
	# Mist left lying on the water: it does not follow her, so it trails off astern.
	fog = CPUParticles3D.new()
	fog.top_level = true
	fog.local_coords = false
	fog.amount = 34
	fog.lifetime = 5.5
	fog.mesh = _soft(6.5, Color.WHITE)
	fog.mesh.material = WhirlpoolLook.mist(Color(0.34, 0.90, 0.66, 0.24))
	fog.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fog.emission_box_extents = Vector3(3.6, 0.15, 8.0)
	fog.direction = Vector3.UP
	fog.spread = 80.0
	fog.initial_velocity_min = 0.2
	fog.initial_velocity_max = 0.7
	fog.gravity = Vector3.ZERO
	fog.scale_amount_min = 0.6
	fog.scale_amount_max = 1.3
	fog.scale_amount_curve = _swell(0.3, 0.5)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.3, Color(1, 1, 1, 1))
	ramp.add_point(0.6, Color(1, 1, 1, 0.8))
	fog.color_ramp = ramp
	add_child(fog)
	# Sparks and tongues of the fire getting out through the deck.
	embers = CPUParticles3D.new()
	embers.amount = 40
	embers.lifetime = 1.5
	embers.mesh = _soft(0.085, Color(0.50, 1.0, 0.70, 0.95))
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(0.24, 0.02, 0.9)
	embers.position = Vector3(0, 0.36, -0.1)
	embers.direction = Vector3.UP
	embers.spread = 14.0
	embers.initial_velocity_min = 1.0
	embers.initial_velocity_max = 3.2
	embers.gravity = Vector3(0, 1.2, 0)
	embers.scale_amount_min = 0.15
	embers.scale_amount_max = 0.8
	embers.scale_amount_curve = _swell(0.5, 0.0)
	add_child(embers)
	# The sea running off her as she comes up.
	for side in [-1.0, 1.0]:
		var p := CPUParticles3D.new()
		p.local_coords = false
		p.amount = 110
		p.lifetime = 0.9
		p.mesh = _soft(1.0, Color(0.70, 1.0, 0.88, 0.75))
		p.mesh.size = Vector2(0.035, 0.26)
		p.particle_flag_align_y = true
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.02, 0.06, 1.35)
		p.position = Vector3(0.44 * side, 0.36, -0.05)
		p.direction = Vector3(side, 0.15, 0)
		p.spread = 16.0
		p.initial_velocity_min = 0.6
		p.initial_velocity_max = 2.2
		p.gravity = Vector3(0, -9.5, 0)
		p.scale_amount_min = 0.35
		p.scale_amount_max = 1.1
		p.scale_amount_curve = _swell(0.6, 0.5)
		p.emitting = false
		add_child(p)
		pours.append(p)


func _process(delta: float) -> void:
	t += delta
	var rise: float = ship.rise
	var going_up := rise > last_rise + 0.0001
	last_rise = rise
	dry = 3.0 if going_up else maxf(dry - delta, 0.0)
	for p in pours:
		p.emitting = dry > 0.0 and rise > 0.25 and not ship.dead
	# The surface heaves and breaks over her while she is half under.
	if rise > 0.02 and rise < 0.95:
		boil -= delta
		if boil <= 0.0:
			boil = 0.16
			var a := randf() * TAU
			_splash(Vector3(cos(a) * 2.6, 0, sin(a) * 6.5), randf_range(1.2, 2.6))
	var up := smoothstep(0.35, 0.9, rise)
	var flick := 0.86 + 0.10 * sin(t * 7.3) + 0.07 * sin(t * 17.1 + 1.0)
	var fade := 0.0 if ship.dead else 1.0
	glow_k = move_toward(glow_k, fade, delta * 0.4)
	fire_mat.set_shader_parameter("power", lerpf(0.35, 1.05, up) * flick)
	pool.global_position = Vector3(ship.global_position.x, 0, ship.global_position.z)
	pool_mat.set_shader_parameter("t", main.time)
	pool_mat.set_shader_parameter("squall", main.squall_vec)
	pool_mat.set_shader_parameter("power", smoothstep(0.0, 0.7, rise) * flick * glow_k)
	hold.light_energy = 1.4 * flick * up * fade
	embers.emitting = up > 0.5 and not ship.dead
	fog.emitting = rise > 0.3 and not ship.dead
	fog.global_transform = Transform3D(Basis(Vector3.UP, ship.rotation.y), Vector3(ship.global_position.x, main.wave_height(ship.global_position.x, ship.global_position.z) + 0.5, ship.global_position.z))
	for i in lamps.size():
		var s := 1.0 + 0.10 * sin(t * 9.0 + i * 2.1)
		lamps[i].rotation = Vector3(0.12 * sin(t * 1.6 + i), t * 0.4 + i, 0.16 * sin(t * 1.3 + i * 1.7))
		(lamps[i].get_child(0) as Node3D).scale = Vector3.ONE * s
	var tgt: Node3D = main.boat if main.player.in_boat else main.player
	for i in crew.size():
		var f: Node3D = crew[i].f
		(crew[i].m as ShaderMaterial).set_shader_parameter("floor_y", f.global_position.y)
		if i == 1:
			continue
		# They all turn to watch you go by.
		var d := (global_transform.affine_inverse() * tgt.global_position) - f.position
		f.rotation.y = lerp_angle(f.rotation.y, atan2(-d.x, -d.z), clampf(delta * 1.6, 0.0, 1.0))


func _splash(off: Vector3, s: float) -> void:
	var p := ship.global_transform * off
	FX.splash(main, Vector3(p.x, main.wave_height(p.x, p.z), p.z), s, 8)


func go_down() -> void:
	## She breaks her back, the fire flares once, and the sea closes over her.
	FX.flash(main, global_position + Vector3.UP * 3.0, GREEN, 9.0)
	FX.sparks(main, global_position + Vector3.UP * 3.0, GREEN, 60, 0.30)
	for k in 16:
		var tw := create_tween()
		tw.tween_interval(0.4 + k * 0.15)
		tw.tween_callback(_splash.bind(Vector3(randf_range(-3, 3), 0, randf_range(-7, 7)), randf_range(1.4, 3.2)))
