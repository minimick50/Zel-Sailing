extends Node3D
## A drifting storm cell out on open water. Inside it the swells rise, the wind
## blows hard, and lightning strikes the sea: a glowing patch on the water warns
## where it will land.

const Land = preload("res://scripts/land.gd")
const Toon = preload("res://scripts/toon.gd")
const Bolt = preload("res://scripts/skybolt.gd")
const SEA_NOISE = preload("res://shaders/sea_noise.png")

var main: Node
var radius := 45.0
var life := 140.0
var age := 0.0
var strength := 0.0
var vel := Vector3.ZERO
var dying := false
var strike_timer := 3.0
var ambient_timer := 2.0
var warn: Node3D
var warn_mat: ShaderMaterial
var warn_t := -1.0
var warn_pos := Vector3.ZERO
var warn_sparks: CPUParticles3D
var mass: Node3D
var cloud_mat: ShaderMaterial
var curtain: MeshInstance3D
var curtain_mat: ShaderMaterial
var flash := 0.0
var glower_timer := 1.0


func _ready() -> void:
	add_to_group("squalls")
	vel = main.wind_dir * 2.5
	_build_cloud()
	_build_curtain()
	_build_warning()
	# Storm-tossed flotsam bobbing inside the squall.
	for k in 4:
		var a2 := randf() * TAU
		var p := global_position + Vector3(cos(a2), 0, sin(a2)) * randf_range(8.0, radius * 0.6) + Vector3.UP * 0.5
		if k == 0:
			main.spawn_pickup("plank", 2, p, false, true)
		else:
			main.spawn_pickup("glass", 5, p, false, true)


func _build_cloud() -> void:
	## A thunderhead: a flat ragged shelf below, towers above it, and an anvil
	## of high cloud smeared out downwind.
	cloud_mat = ShaderMaterial.new()
	cloud_mat.shader = main.CLOUD_SHADER
	cloud_mat.set_shader_parameter("noise_tex", SEA_NOISE)
	cloud_mat.set_shader_parameter("have", 0.0)
	mass = Node3D.new()
	add_child(mass)
	var lean: Vector3 = main.wind_dir
	# [how many, ring radius, height, width, tallness, how far downwind]
	for tier in [[8, 0.60, 27.0, 18.0, 0.42, 0.0], [5, 0.30, 32.0, 21.0, 0.95, 2.0], [3, 0.15, 44.0, 20.0, 1.1, 5.0], [5, 0.30, 55.0, 27.0, 0.44, 11.0]]:
		var turn := randf() * TAU
		for k in tier[0]:
			var a: float = turn + k * TAU / tier[0] + randf_range(-0.25, 0.25)
			var mi := MeshInstance3D.new()
			mi.mesh = Toon.model(["cloud_a", "cloud_b", "cloud_c"][k % 3])
			mi.material_override = cloud_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var w: float = tier[3] * randf_range(0.85, 1.2)
			mi.scale = Vector3(w, w * tier[4], w * 0.95)
			mi.rotation.y = randf() * TAU
			mi.position = Vector3(cos(a), 0, sin(a)) * radius * tier[1] + Vector3.UP * (tier[2] + randf_range(-1.5, 1.5)) + lean * tier[5]
			mass.add_child(mi)


func _build_curtain() -> void:
	curtain_mat = ShaderMaterial.new()
	curtain_mat.shader = preload("res://shaders/rain_sheet.gdshader")
	curtain_mat.set_shader_parameter("noise_tex", SEA_NOISE)
	curtain_mat.set_shader_parameter("body", 1.0)
	curtain_mat.set_shader_parameter("tiles", Vector2(16.0, 0.5))
	curtain_mat.set_shader_parameter("fall", 1.1)
	curtain_mat.set_shader_parameter("near_fade", 10.0)
	curtain_mat.set_shader_parameter("blown", Vector2(main.wind_dir.x, main.wind_dir.z) * 9.0)
	var tube := Toon.cyl(radius * 0.70, radius * 0.62, 30.0, 40)
	tube.cap_top = false
	tube.cap_bottom = false
	curtain = MeshInstance3D.new()
	curtain.mesh = tube
	curtain.material_override = curtain_mat
	curtain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	curtain.position.y = 14.0
	curtain.extra_cull_margin = 10.0
	add_child(curtain)


func _build_warning() -> void:
	warn = Node3D.new()
	warn.visible = false
	main.add_child(warn)
	warn_mat = ShaderMaterial.new()
	warn_mat.shader = preload("res://shaders/strike_warn.gdshader")
	warn_mat.set_shader_parameter("noise_tex", SEA_NOISE)
	var pm := PlaneMesh.new()
	pm.size = Vector2(9.2, 9.2)
	pm.subdivide_width = 22
	pm.subdivide_depth = 22
	var patch := MeshInstance3D.new()
	patch.mesh = pm
	patch.material_override = warn_mat
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.extra_cull_margin = 4.0
	warn.add_child(patch)
	warn_sparks = CPUParticles3D.new()
	warn_sparks.amount = 22
	warn_sparks.lifetime = 0.7
	warn_sparks.emitting = false
	warn_sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	warn_sparks.emission_ring_axis = Vector3.UP
	warn_sparks.emission_ring_radius = 4.2
	warn_sparks.emission_ring_inner_radius = 2.0
	warn_sparks.emission_ring_height = 0.2
	warn_sparks.direction = Vector3.UP
	warn_sparks.spread = 25.0
	warn_sparks.gravity = Vector3(0, 3.0, 0)
	warn_sparks.radial_accel_min = -9.0
	warn_sparks.radial_accel_max = -5.0
	warn_sparks.initial_velocity_min = 0.6
	warn_sparks.initial_velocity_max = 2.2
	warn_sparks.scale_amount_min = 0.5
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.22)
	q.material = Toon.soft(Color(0.75, 0.9, 1.0, 0.95))
	warn_sparks.mesh = q
	warn.add_child(warn_sparks)


func factor_at(p: Vector3) -> float:
	var d := Vector2(p.x - global_position.x, p.z - global_position.z).length()
	return strength * (1.0 - smoothstep(radius * 0.4, radius, d))


func _process(delta: float) -> void:
	age += delta
	if main.state == "play":
		global_position += vel * delta
	for isl in main.islands:
		var d: Vector3 = global_position - isl.pos
		d.y = 0.0
		if d.length() < radius * 0.85 + Land.reach(isl, global_position) and not dying:
			dying = true
			life = minf(life, age + 14.0)
	if age > life - 14.0:
		dying = true
	var target := 0.0 if dying else 1.0
	strength = move_toward(strength, target, delta / 14.0)
	_colour(delta)
	if age > life and warn_t < 0.0:
		warn.queue_free()
		queue_free()
		return
	_update_lightning(delta)


func _colour(delta: float) -> void:
	# The cloud gathers before it darkens, and takes its tint from the hour.
	mass.scale = Vector3.ONE * (0.75 + 0.25 * strength)
	mass.position.y = 6.0 * (1.0 - strength)
	mass.rotation.y += delta * 0.012
	cloud_mat.set_shader_parameter("have", smoothstep(0.0, 0.7, strength))
	var pal: Dictionary = main.pal_now
	if pal.is_empty():
		return
	var lit: Color = (pal.cloud as Color).lerp(Color(0.34, 0.38, 0.47), 0.82).lerp(pal.belly, 0.25 + main.night * 0.4)
	var shade: Color = (pal.belly as Color).lerp(Color(0.10, 0.12, 0.17), 0.78)
	cloud_mat.set_shader_parameter("lit", lit)
	cloud_mat.set_shader_parameter("shade", shade)
	cloud_mat.set_shader_parameter("rim_col", lit.lightened(0.25))
	cloud_mat.set_shader_parameter("light_dir", main.sun.global_transform.basis.z)
	cloud_mat.set_shader_parameter("haze", main.env.fog_light_color)
	cloud_mat.set_shader_parameter("haze_d", 0.0022)
	curtain_mat.set_shader_parameter("tint", shade.lerp(main.env.fog_light_color, 0.42))
	curtain_mat.set_shader_parameter("strength", strength)
	# Now and then it glowers from inside.
	glower_timer -= delta
	if glower_timer <= 0.0 and strength > 0.4:
		glower_timer = randf_range(1.2, 3.6)
		flash = maxf(flash, randf_range(0.35, 0.8))
		cloud_mat.set_shader_parameter("flash_at", mass.global_position + Vector3(randf_range(-0.5, 0.5) * radius, randf_range(28.0, 46.0), randf_range(-0.5, 0.5) * radius))
	flash = maxf(flash - delta * 2.4, 0.0)
	cloud_mat.set_shader_parameter("flash", flash * (0.7 + 0.3 * sin(age * 55.0)))


func _update_lightning(delta: float) -> void:
	if warn_t >= 0.0:
		warn_t += delta
		warn.global_position = Vector3(warn_pos.x, 0.0, warn_pos.z)
		warn_sparks.position.y = main.wave_height(warn_pos.x, warn_pos.z) + 0.2
		warn_sparks.emitting = warn.visible
		warn_mat.set_shader_parameter("squall", main.squall_vec)
		warn_mat.set_shader_parameter("k", clampf(warn_t / 1.5, 0.0, 1.0))
		if warn_t > 1.5:
			warn_t = -1.0
			warn.visible = false
			_strike(warn_pos, true)
		return
	if strength < 0.6 or main.state != "play":
		return
	var b: Node3D = main.boat
	var inside: bool = main.player.in_boat and factor_at(b.global_position) > 0.25
	if inside:
		strike_timer -= delta
		if strike_timer <= 0.0:
			strike_timer = randf_range(6.0, 10.0)
			var lead: Vector3 = b.forward() * b.speed * 1.1
			warn_pos = b.global_position + lead + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
			warn_pos.y = 0.0
			warn_t = 0.0
			warn.visible = true
	else:
		ambient_timer -= delta
		if ambient_timer <= 0.0:
			ambient_timer = randf_range(3.0, 7.0)
			var a := randf() * TAU
			_strike(global_position + Vector3(cos(a), 0, sin(a)) * randf_range(0.0, radius * 0.8), false)


func _strike(p: Vector3, near: bool) -> void:
	var y: float = main.wave_height(p.x, p.z)
	var from := Vector3(p.x, 0, p.z).lerp(Vector3(global_position.x, 0, global_position.z), 0.3) + Vector3(randf_range(-6, 6), 31.0, randf_range(-6, 6))
	Bolt.strike(main, from, Vector3(p.x, y, p.z))
	flash = 1.6
	cloud_mat.set_shader_parameter("flash_at", from + Vector3.UP * 4.0)
	main.sky_flash = 1.0
	var cam: Camera3D = get_viewport().get_camera_3d()
	var dist := 999.0 if cam == null else cam.global_position.distance_to(p)
	if dist < 160.0:
		main.play_sfx("thunder")
		main.hud.flash(Color(0.9, 0.95, 1.0, clampf(0.45 - dist / 400.0, 0.05, 0.45)), 0.18)
	if near:
		main.spawn_burst(Vector3(p.x, y + 0.5, p.z), Color(0.85, 0.92, 1.0), 26, 0.3)
		var b: Node3D = main.boat
		var d := b.global_position - p
		d.y = 0.0
		if d.length() < 4.6 and main.player.in_boat:
			if main.renown.has("storm"):
				main.hud.show_message("The bolt runs down the rigging and into the sea. Hardly a scorch.", 2.5)
				return
			main.player.invuln = 0.0
			main.sea_bite(-d.normalized() if d.length() > 0.1 else Vector3.FORWARD)
			main.hud.show_message("Lightning strike! Steer away from the glow on the water.", 2.5)


func _exit_tree() -> void:
	if is_instance_valid(warn):
		warn.queue_free()
