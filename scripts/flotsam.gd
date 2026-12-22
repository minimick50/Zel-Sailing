extends Node3D
## Something drifting that a harpoon can bring in: a crate of goods, or a fallen star.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const FX = preload("res://scripts/fx.gd")

var main: Node
var kind := "crate"
var harpoon_kind := "reel"
var life := 150.0
var t := 0.0
var fall := 0.0
var fall_from := Vector3.ZERO
var spot := Vector3.ZERO
var body: Node3D
var light: OmniLight3D
var trail: CPUParticles3D
var beam: MeshInstance3D
var hooked := false


func _ready() -> void:
	add_to_group("harpoonable")
	add_to_group("flotsam")
	set_meta("hook_r", 1.7)
	t = randf() * 9.0
	body = Node3D.new()
	add_child(body)
	if kind == "star":
		life = 85.0
		add_to_group("fallen_stars")
		var s := Beasts.piece(body, "fallen_star")
		s.scale = Vector3.ONE * 1.7
		light = OmniLight3D.new()
		light.light_color = Color(1.0, 0.86, 0.48)
		light.omni_range = 13.0
		light.light_energy = 1.8
		add_child(light)
		trail = CPUParticles3D.new()
		trail.amount = 60
		trail.lifetime = 1.0
		trail.local_coords = false
		trail.gravity = Vector3(0, 0.4, 0)
		trail.spread = 180.0
		trail.initial_velocity_max = 1.0
		trail.scale_amount_min = 0.4
		trail.scale_amount_max = 1.4
		var q := QuadMesh.new()
		q.size = Vector2(0.42, 0.42)
		q.material = Toon.soft(Color(1.0, 0.88, 0.52, 0.85))
		trail.mesh = q
		add_child(trail)
		beam = MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.10
		c.bottom_radius = 0.34
		c.height = 26.0
		c.cap_top = false
		c.cap_bottom = false
		beam.mesh = c
		beam.material_override = _beam_mat()
		beam.position.y = 13.0
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.visible = false
		add_child(beam)
		fall = 1.7
		fall_from = Vector3(randf_range(-40, 40), 75.0, randf_range(-40, 40))
		spot = global_position if is_inside_tree() else position
		global_position = spot + fall_from
	else:
		Toon.add(body, Toon.model("crate_frame"), Color(0.62, 0.46, 0.30), Vector3(0, 0.15, 0), Vector3(8, 0, 12), Vector3.ONE * 1.05)
		Toon.add(body, Toon.model("barrel_body"), Color(0.5, 0.35, 0.22), Vector3(1.15, 0.05, 0.35), Vector3(80, 20, 0), Vector3.ONE * 0.8)
		Toon.add(body, Toon.model("barrel_hoops"), Color(0.3, 0.28, 0.28), Vector3(1.15, 0.05, 0.35), Vector3(80, 20, 0), Vector3.ONE * 0.8, false)
		Toon.add(body, Toon.cyl(0.03, 0.03, 1.5, 5), Color(0.4, 0.28, 0.18), Vector3(0, 1.3, 0), Vector3(6, 0, -8), Vector3.ONE, false)
		Toon.flag(body, Vector2(0.7, 0.45), Color(0.93, 0.72, 0.25), Vector3(0.1, 1.85, 0.0))


static var _beam: StandardMaterial3D


static func _beam_mat() -> StandardMaterial3D:
	if _beam == null:
		_beam = StandardMaterial3D.new()
		_beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_beam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_beam.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_beam.cull_mode = BaseMaterial3D.CULL_DISABLED
		var g := GradientTexture2D.new()
		var gr := Gradient.new()
		gr.set_color(0, Color(1.0, 0.84, 0.45, 0.0))
		gr.set_color(1, Color(1.0, 0.84, 0.45, 0.26))
		g.gradient = gr
		g.fill_from = Vector2(0, 0)
		g.fill_to = Vector2(0, 0.5)
		_beam.albedo_texture = g
	return _beam


func can_harpoon() -> bool:
	return fall <= 0.0


func harpoon_point() -> Vector3:
	return global_position + Vector3.UP * 0.5


func _process(delta: float) -> void:
	t += delta
	if fall > 0.0:
		fall -= delta
		var k := clampf(fall / 1.7, 0.0, 1.0)
		global_position = spot + fall_from * k
		body.rotation.z += delta * 9.0
		if fall <= 0.0:
			beam.visible = true
			trail.amount = 24
			main.spawn_burst(spot, Color(0.9, 0.97, 1.0), 24, 0.34)
			FX.flash(main, spot + Vector3.UP * 0.6, Color(1.0, 0.9, 0.55), 4.0)
			main.play_sfx("chime")
			main.play_sfx("splash")
		return
	if not hooked:
		life -= delta
	var sea: float = main.wave_height(global_position.x, global_position.z)
	global_position.y = sea + (0.55 + 0.12 * sin(t * 2.0) if kind == "star" else 0.0)
	body.rotation = Vector3(0.10 * sin(t * 1.3), body.rotation.y + delta * (1.2 if kind == "star" else 0.12), 0.10 * sin(t * 1.1))
	var d: Vector3 = main.boat.global_position - global_position
	d.y = 0.0
	if kind == "star":
		var fade := clampf(life / 8.0, 0.0, 1.0)
		light.light_energy = 1.8 * fade
		body.scale = Vector3.ONE * (0.3 + 0.7 * fade)
	if main.player.in_boat and d.length() < 4.4:
		on_landed()
	elif life <= 0.0 or d.length() > 190.0:
		queue_free()


func on_harpooned(_h: Node3D) -> void:
	hooked = true


func on_loosed() -> void:
	hooked = false


func on_landed() -> void:
	if is_queued_for_deletion():
		return
	if kind == "star":
		main.on_star_caught(global_position)
	else:
		main.on_flotsam(global_position)
	queue_free()
