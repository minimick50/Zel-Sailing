extends Node3D
## The storm that sits on Storm Isle: a slow spiral of slate cloud with an open eye,
## lit from inside, trailing a curtain of rain. main lifts it away when the King falls.

const Toon = preload("res://scripts/toon.gd")
const Bolt = preload("res://scripts/bolt.gd")
const VEIL_SHADER = preload("res://shaders/rain_veil.gdshader")
const HEIGHT := 34.0
const SLATE := Color(0.30, 0.32, 0.41)

var main: Node
var wheel: Node3D
var lamps: Array = []
var glow: Array = [0.0, 0.0]
var veils: Array = []
var pulse := 1.0
var bolt_timer := 4.0
var strength := 1.0
var flash := 0.0
var fair: Color


func _ready() -> void:
	wheel = Node3D.new()
	add_child(wheel)
	var g := RandomNumberGenerator.new()
	g.seed = 77
	var mat := Toon.mat_unique(SLATE, false)
	mat.set_shader_parameter("shade_tint", Color(0.50, 0.50, 0.66))
	mat.set_shader_parameter("rim_strength", 0.10)
	mat.set_shader_parameter("can_fade", false)
	var dark := Toon.mat_unique(SLATE.darkened(0.28), false)
	dark.set_shader_parameter("shade_tint", Color(0.50, 0.50, 0.66))
	dark.set_shader_parameter("rim_strength", 0.0)
	dark.set_shader_parameter("can_fade", false)
	var lots := [[], [], []]
	var upper: Array = []
	# Four arms winding out from the eye.
	for i in 84:
		var t := pow((i + 0.5) / 84.0, 0.72)
		var r := lerpf(12.5, 50.0, t) + g.randf_range(-1.5, 1.5)
		var a := (i % 4) * TAU / 4.0 - t * 3.4 + g.randf_range(-0.10, 0.10)
		var s := lerpf(5.0, 10.5, sin(t * PI * 0.62)) * g.randf_range(0.85, 1.2)
		var y := lerpf(-3.0, 3.5, t) + g.randf_range(-1.2, 1.2)
		var b: Basis = Basis(Vector3.UP, -a + PI * 0.5 + 0.35) * Basis.from_scale(Vector3(s * 1.15, s * 0.80, s))
		lots[i % 3].append(Transform3D(b, Vector3(cos(a) * r, y, sin(a) * r)))
	# A higher, darker deck behind the gaps.
	for i in 30:
		var a := i * 2.39996
		var r := lerpf(17.0, 46.0, sqrt((i + 0.5) / 30.0))
		var s := g.randf_range(10.0, 14.0)
		upper.append(Transform3D(Basis(Vector3.UP, -a + PI * 0.5) * Basis.from_scale(Vector3(s * 1.3, s * 0.65, s)), Vector3(cos(a) * r, 8.0 + g.randf_range(-1.0, 1.0), sin(a) * r)))
	for k in 3:
		_batch(["cloud_a", "cloud_b", "cloud_c"][k], lots[k], mat)
	_batch("cloud_b", upper, dark)
	for k in 2:
		var l := OmniLight3D.new()
		l.light_color = Color(0.66, 0.80, 1.0)
		l.omni_range = 24.0
		l.omni_attenuation = 0.8
		l.light_energy = 0.0
		l.visible = false
		wheel.add_child(l)
		lamps.append(l)
	for k in 2:
		var c := CylinderMesh.new()
		c.top_radius = 34.0 + k * 9.0
		c.bottom_radius = 37.0 + k * 10.0
		c.height = HEIGHT + 2.0
		c.radial_segments = 48
		c.rings = 1
		c.cap_top = false
		c.cap_bottom = false
		var m := ShaderMaterial.new()
		m.shader = VEIL_SHADER
		m.set_shader_parameter("turns", 34.0 + k * 11.0)
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = -HEIGHT * 0.5
		mi.rotation.y = k * 1.3
		add_child(mi)
		veils.append(mi)


func _batch(model_name: String, spots: Array, mat: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Toon.model(model_name)
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wheel.add_child(mi)


func _process(delta: float) -> void:
	wheel.rotation.y += delta * 0.045
	veils[0].rotation.y -= delta * 0.03
	veils[1].rotation.y += delta * 0.02
	if main.boss_defeated:
		strength = maxf(strength - delta * 0.5, 0.0)
	var near: float = clampf(1.0 - (Vector2(main.player.global_position.x - global_position.x, main.player.global_position.z - global_position.z).length() - 60.0) / 110.0, 0.0, 1.0)
	var dim := lerpf(1.0, 0.30, main.night)
	for v in veils:
		v.visible = strength > 0.0
		v.material_override.set_shader_parameter("strength", strength)
		v.material_override.set_shader_parameter("tint", Color(0.44, 0.50, 0.60) * dim)
	_gloom(near * strength)
	pulse -= delta
	if pulse <= 0.0:
		pulse = randf_range(1.0, 2.6)
		var k := 0 if glow[0] <= 0.0 else 1
		var a := randf() * TAU
		var r := randf_range(16.0, 40.0)
		lamps[k].position = Vector3(cos(a) * r, randf_range(-1.0, 4.0), sin(a) * r)
		glow[k] = 1.0
	for k in 2:
		glow[k] = maxf(glow[k] - delta * 2.2, 0.0)
		# A double blink, like sheet lightning.
		var e: float = glow[k] * (0.35 + 0.65 * absf(sin(glow[k] * 9.0)))
		lamps[k].visible = e > 0.01
		lamps[k].light_energy = e * 7.0
	flash = maxf(glow[0], glow[1]) * strength
	bolt_timer -= delta
	if bolt_timer <= 0.0:
		bolt_timer = randf_range(3.5, 8.0)
		if near > 0.0 and strength >= 1.0 and not main.in_cave:
			var a := randf() * TAU
			var at := global_position + Vector3(cos(a), 0, sin(a)) * randf_range(27.0, 40.0)
			at.y = 0.0
			Bolt.strike(main, at, {"height": HEIGHT - 2.0, "width": 2.2, "ground": false, "light": 3.0})
			glow[0] = 1.0
			lamps[0].position = wheel.to_local(Vector3(at.x, global_position.y, at.z))


func _gloom(k: float) -> void:
	## No bright fair-weather clouds behind a storm.
	if k <= 0.0 or main.cloud_mat == null:
		return
	var day: Color = Color(1, 1, 1).lerp(Color(0.32, 0.34, 0.45), main.night * 0.7)
	main.cloud_mat.set_shader_parameter("albedo", day.lerp(SLATE.darkened(0.1), k * 0.95))
	main.cloud_mat.set_shader_parameter("emission_color", Color(0.4, 0.43, 0.46, 0.3 * (1.0 - k)))
