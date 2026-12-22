extends "res://scripts/sloop.gd"
## The Redsails' nastier ideas, for when you've begun to worry them.
## fire: nobody aboard and alight. It points itself at you. Sink it before it gets there.
## mortar: keeps its distance and drops things on where you're going to be. Run it down.
## mines: turns tail, and leaves barrels with horns on in its wake.

const ShellScript = preload("res://scripts/shell.gd")
const MineScript = preload("res://scripts/mine.gd")

const KINDS := {
	"fire": {"name": "Fireship", "health": 6, "size": 2.6, "scale": 1.0, "sail": Color(0.17, 0.13, 0.13), "trim": Color(1.0, 0.45, 0.14), "sight": 62.0,
		"hail": "A fireship! Nobody aboard, and it's coming straight for you.\nSink it before it arrives, or turn out of its way!"},
	"mortar": {"name": "Mortar boat", "health": 9, "size": 3.0, "scale": 1.12, "sail": Color(0.42, 0.44, 0.50), "trim": Color(0.86, 0.20, 0.16), "sight": 78.0,
		"hail": "A mortar boat! Rings on the water mean something's on its way down.\nIt's slow. Get in close, where it can't drop anything on you."},
	"mines": {"name": "Minelayer", "health": 6, "size": 2.6, "scale": 0.95, "sail": Color(0.90, 0.56, 0.18), "trim": Color(0.16, 0.14, 0.17), "sight": 66.0,
		"hail": "A minelayer! It's running, and it's leaving something behind it.\nShoot the barrels, or go round them."},
}
const NEAR := 24.0             # inside this the mortar can't tip its barrel up far enough

var kind := "fire"
var fuse := 34.0
var laid: Array = []
var weave := 0.0
var flames: Array = []
var gone_off := false
var gap := 30.0


func _ready() -> void:
	super._ready()
	var k: Dictionary = KINDS[kind]
	health = k.health
	size = k.size
	sight = k.sight
	hail_text = k.hail
	visual.scale = Vector3.ONE * float(k.scale)
	set_meta("raider", kind)
	var cloth: ShaderMaterial = (sail.get_child(0) as MeshInstance3D).material_override
	cloth.set_shader_parameter("albedo", k.sail)
	cloth.set_shader_parameter("emblem_color", k.trim)
	weave = randf() * 6.0
	match kind:
		"fire":
			mate.queue_free()
			for q in [[Vector3(0, 1.25, -2.2), 1.0], [Vector3(0.4, 1.35, -0.4), 1.2], [Vector3(-0.3, 1.5, 1.4), 1.1], [Vector3(0, 4.6, -0.2), 0.9]]:
				flames.append(_flame(q[0], q[1]))
			for i in 5:
				_barrel(Vector3(-0.6 + 0.3 * i, 1.25, -1.2 + 0.7 * (i % 3)), 0.55, Color(0.24, 0.17, 0.14))
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.55, 0.2)
			l.omni_range = 14.0
			l.light_energy = 1.8
			l.position = Vector3(0, 2.6, 0)
			visual.add_child(l)
		"mortar":
			var iron := Color(0.20, 0.21, 0.25)
			_part(Toon.cyl(0.62, 0.52, 1.0, 14), iron, Vector3(0, 1.75, -1.9), Vector3(-24, 0, 0))
			_part(Toon.torus(0.50, 0.70), Color(0.86, 0.66, 0.30), Vector3(0, 2.21, -2.10), Vector3(-24, 0, 0))
			_part(Toon.box(Vector3(1.5, 0.5, 1.4)), Color(0.36, 0.24, 0.16), Vector3(0, 1.15, -1.8), Vector3.ZERO)
			for i in 4:
				_part(Toon.sphere(0.26, 12, 7), iron.darkened(0.3), Vector3(-0.55 + 0.37 * i, 1.35, -0.5 - 0.1 * (i % 2)), Vector3.ZERO)
		"mines":
			for i in 4:
				MineScript.dress(visual, Vector3(-0.45 + 0.9 * (i % 2), 1.35, 1.0 + 0.8 * (i / 2)), 0.6)


func _barrel(at: Vector3, s: float, c: Color) -> void:
	for q in [["barrel_body", c], ["barrel_hoops", c.darkened(0.4)]]:
		Toon.add(visual, Toon.model(q[0]), q[1], at, Vector3.ZERO, Vector3(0.9, 1.1, 0.9) * s)


func _flame(at: Vector3, s: float) -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.amount = 34
	f.lifetime = 0.7
	f.local_coords = true
	f.position = at
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.5 * s
	f.direction = Vector3.UP
	f.spread = 16.0
	f.gravity = Vector3(0, 2.4, 0)
	f.initial_velocity_min = 1.0
	f.initial_velocity_max = 2.2
	f.scale_amount_min = 0.7 * s
	f.scale_amount_max = 1.5 * s
	var q := QuadMesh.new()
	q.size = Vector2(0.95, 0.95)
	f.mesh = q
	f.material_override = Toon.soft(Color(1.0, 0.55, 0.12, 0.85))
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.9, 0.4, 1.0))
	ramp.set_color(1, Color(0.8, 0.16, 0.05, 0.0))
	f.color_ramp = ramp
	visual.add_child(f)
	return f


func _pace() -> float:
	if not engaged:
		return 11.0
	if kind == "mines":
		# Always just out in front. It slows down for you.
		return lerpf(14.0, 4.5, clampf((gap - 22.0) / 24.0, 0.0, 1.0))
	return {"fire": 11.5, "mortar": 6.5}[kind]


func _handy() -> float:
	## How quickly the bow comes round. A burning boat with nobody steering is no dancer.
	return {"fire": 0.85, "mortar": 1.1, "mines": 1.6}[kind]


func _engage(to_b: Vector3, dist: float, delta: float, holding: bool) -> Vector3:
	var radial := to_b / maxf(dist, 0.01)
	gap = dist
	match kind:
		"fire":
			if holding:
				return radial
			fuse -= delta
			if dist < 4.4:
				_go_off(true)
			elif fuse <= 0.0:
				_go_off(false)
			# Aimed at where you'll be, not where you are.
			var ahead: Vector3 = main.boat.velocity * clampf(dist / 24.0, 0.0, 1.6)
			ahead.y = 0.0
			return (to_b + ahead).normalized()
		"mortar":
			var tangent := Vector3(-radial.z, 0, radial.x)
			fire_timer -= delta
			if fire_timer <= 0.0 and not holding and dist > NEAR and dist < 74.0:
				fire_timer = randf_range(4.4, 5.6)
				_lob()
			return (tangent * 0.6 + radial * clampf((dist - 48.0) / 8.0, -1.0, 1.0)).normalized()
		_:
			weave += delta
			fire_timer -= delta
			laid = laid.filter(func(m): return is_instance_valid(m))
			if fire_timer <= 0.0 and not holding and laid.size() < 9 and dist < 52.0:
				fire_timer = randf_range(1.7, 2.6)
				_lay()
			# Away, but never quite straight, and never so far that you give up.
			var off := -radial if dist < 40.0 else Vector3(-radial.z, 0, radial.x)
			return off.rotated(Vector3.UP, 0.65 * sin(weave * 0.9))


func _lob() -> void:
	## Three: where you are, where you're going, and where you'd turn.
	var b: Node3D = main.boat
	var v: Vector3 = b.velocity * Vector3(1, 0, 1)
	var side := v.normalized().cross(Vector3.UP) if v.length() > 1.0 else Vector3(cos(t * 3.0), 0, sin(t * 3.0))
	var spots := [b.global_position + v * 1.1, b.global_position + v * 2.3, b.global_position + v * 1.7 + side * (9.0 if randf() < 0.5 else -9.0)]
	for i in spots.size():
		var s := ShellScript.new()
		s.main = main
		s.from = global_position + Vector3.UP * 2.6
		s.to = spots[i] + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
		s.air = 2.3 + 0.35 * i
		main.add_child(s)
	main.play_sfx("boom")
	FX.muzzle(main, global_position + Vector3.UP * 2.6, Vector3(0, 1, 0), Color(1.0, 0.68, 0.28), 1.8, 10)


func _lay() -> void:
	var m := MineScript.new()
	m.main = main
	var back := Vector3(sin(heading), 0, cos(heading))
	m.position = global_position + back * 4.6
	main.add_child(m)
	laid.append(m)
	main.play_sfx("splash")


func _go_off(at_you: bool) -> void:
	if gone_off:
		return
	gone_off = true
	dead = true
	for g in ["hittable", "sloops"]:
		remove_from_group(g)
	_blaze_up()
	if at_you:
		main.sea_bite((main.boat.global_position - global_position).normalized() * Vector3(1, 0, 1))
		main.boat.punch_hole((main.boat.global_position - global_position).normalized())
	else:
		main.hud.show_message("The fireship burns itself out.", 2.0)
	queue_free()


func _blaze_up() -> void:
	FX.fireball(main, global_position + Vector3.UP * 1.2, 5.0)
	main.play_sfx("boom")
	main.shake_camera(0.7)
	for s in get_tree().get_nodes_in_group("sloops"):
		if s != self and is_instance_valid(s) and s.global_position.distance_to(global_position) < 11.0:
			main.might.strike(s, (s.global_position - global_position).normalized() * Vector3(1, 0, 1), 6.0, "cannon")


func _sink() -> void:
	if kind == "fire":
		gone_off = true
		_blaze_up()
		if main.boat.global_position.distance_to(global_position) < 6.0:
			main.sea_bite((main.boat.global_position - global_position).normalized() * Vector3(1, 0, 1))
	elif kind == "mortar":
		main.spawn_pickup("glass", 10, global_position + Vector3(2.0, 0.5, 0), false, true)
		main.spawn_pickup("glass", 10, global_position + Vector3(-2.0, 0.5, 0), false, true)
	else:
		for m in laid:
			if is_instance_valid(m):
				m.life = minf(m.life, randf_range(0.4, 2.5))
		main.spawn_pickup("plank", 2, global_position + Vector3(2.0, 0.5, 1.0), false, true)
	super._sink()


func called() -> String:
	return KINDS[kind].name
