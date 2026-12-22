extends Node3D
## One firework: a whistling climb, then a ball of falling light.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")

const HUES := [Color(1.0, 0.36, 0.30), Color(1.0, 0.76, 0.28), Color(0.38, 0.86, 1.0), Color(0.55, 1.0, 0.50), Color(1.0, 0.50, 0.86), Color(0.72, 0.58, 1.0)]

var main: Node
var up := Vector3.ZERO
var t := 0.0
var climb := 1.1
var from := Vector3.ZERO
var trail: CPUParticles3D


static func launch(root: Node, at: Vector3, height := 24.0) -> void:
	var f := new()
	f.main = root
	f.from = at
	f.up = Vector3(randf_range(-5, 5), height * randf_range(0.8, 1.15), randf_range(-5, 5))
	root.add_child(f)
	f.global_position = at
	root.play_sfx("whirr")


func _ready() -> void:
	trail = CPUParticles3D.new()
	trail.amount = 26
	trail.lifetime = 0.6
	trail.local_coords = false
	trail.gravity = Vector3(0, -3, 0)
	trail.initial_velocity_max = 0.6
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	q.material = Toon.soft(Color(1.0, 0.80, 0.45, 0.9))
	trail.mesh = q
	add_child(trail)


func _process(delta: float) -> void:
	t += delta / climb
	var k := 1.0 - pow(1.0 - minf(t, 1.0), 2.0)
	global_position = from + up * k
	if t >= 1.0:
		burst(main, global_position, 1.0)
		queue_free()


static func burst(root: Node, at: Vector3, s: float) -> void:
	## Two colours: a full ball, and a ring or a smaller ball inside it.
	var a: Color = HUES[randi() % HUES.size()]
	var b: Color = HUES[randi() % HUES.size()]
	var k := lerpf(0.75, 1.0, s)
	_ball(root, at, a, int(80 * clampf(s, 0.4, 1.0)), 17.0 * s, 1.5 * k, 1.05 * s + 0.12, true)
	_ball(root, at, b, int(46 * clampf(s, 0.4, 1.0)), 9.0 * s, 1.2 * k, 0.95 * s + 0.12, false)
	FX.flash(root, at, a, 7.0 * s)
	var l := OmniLight3D.new()
	l.light_color = a.lerp(b, 0.4)
	l.omni_range = 34.0 * s
	l.light_energy = 3.0
	root.add_child(l)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.8)
	tw.tween_callback(l.queue_free)
	root.play_sfx("boom")


static func _ball(root: Node, at: Vector3, c: Color, n: int, speed: float, life: float, size: float, streak: bool) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 1.0
	p.amount = maxi(n, 8)
	p.lifetime = life
	p.lifetime_randomness = 0.2
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.82
	p.initial_velocity_max = speed
	p.damping_min = speed * 0.55
	p.damping_max = speed * 0.7
	p.gravity = Vector3(0, -2.6, 0)
	if streak:
		# Sparks drawn out along the way they fly.
		var c3 := CylinderMesh.new()
		c3.top_radius = size * 0.13
		c3.bottom_radius = 0.0
		c3.height = size * 2.2
		c3.radial_segments = 5
		c3.rings = 1
		c3.material = _streak_mat()
		p.mesh = c3
		p.particle_flag_align_y = true
	else:
		var q := QuadMesh.new()
		q.size = Vector2(size, size)
		q.material = _glow_mat()
		p.mesh = q
	var cv := Curve.new()
	cv.add_point(Vector2(0, 1.0))
	cv.add_point(Vector2(0.6, 0.8))
	cv.add_point(Vector2(1, 0))
	p.scale_amount_curve = cv
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 0.92))
	g.set_color(1, Color(c.r, c.g, c.b, 0.0))
	g.add_point(0.10, c.lightened(0.15))
	g.add_point(0.35, c)
	g.add_point(0.75, c.darkened(0.1))
	p.color_ramp = g
	root.add_child(p)
	p.global_position = at
	p.emitting = true
	root.get_tree().create_timer(life + 0.6).timeout.connect(p.queue_free)


static var _glow: StandardMaterial3D
static var _streak: StandardMaterial3D


static func _streak_mat() -> StandardMaterial3D:
	if _streak == null:
		_streak = StandardMaterial3D.new()
		_streak.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_streak.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_streak.vertex_color_use_as_albedo = true
		_streak.disable_fog = true
	return _streak


static func _glow_mat() -> StandardMaterial3D:
	if _glow == null:
		_glow = Toon.soft(Color(1, 1, 1, 1)).duplicate()
		_glow.vertex_color_use_as_albedo = true
		_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_glow.disable_fog = true
	return _glow
