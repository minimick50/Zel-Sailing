extends "res://scripts/trial.gd"
## It plays you something. You play it back. Then it plays you a bit more of it, because it's started
## now. You can hit them with anything you like, including from over there.

const NOTES := [0.75, 0.891, 1.0, 1.122, 1.335, 1.498]
const MOST := 10

var bells: Array = []
var tune: Array = []
var on := "wait"               # wait, show, hear
var at_ := 0
var beat := 0.0
var best := 0
var wrong := 0
var idle := 0.0


class Bell:
	extends Node3D
	## Something to hit.
	var game: Node3D
	var i := 0
	var size := 1.0
	var tint := Color.WHITE
	var mat: ShaderMaterial
	var orb: Node3D
	var lamp: OmniLight3D
	var lit := 0.0
	var deaf := 0.0

	func hit(_dir: Vector3, _dmg: int) -> void:
		if deaf <= 0.0:
			deaf = 0.28
			game.struck(i)

	func ring(loud := 0.0) -> void:
		lit = 1.0
		game.main.sounds.note("chime", global_position + Vector3.UP * 2.0, game.NOTES[(i * (6 / game.bells.size())) % 6], loud)

	func _process(delta: float) -> void:
		deaf -= delta
		lit = maxf(lit - delta * 1.9, 0.0)
		mat.set_shader_parameter("emission_color", Color(tint, 0.35 + 2.4 * lit))
		orb.scale = Vector3.ONE * (1.0 + 0.45 * lit)
		orb.rotation.z = 0.35 * sin(lit * 22.0) * lit
		lamp.light_energy = 2.6 * lit


func set_up() -> void:
	var n := int(q.n)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for i in n:
		var a := i * TAU / n + (PI / 4.0 if n == 4 else 0.0)
		var b := Bell.new()
		b.game = self
		b.i = i
		b.tint = q.tints[i]
		add_child(b)
		b.position = Vector3(sin(a), 0, -cos(a)) * 5.4
		b.rotation.y = -a + PI
		b.add_to_group("hittable")
		b.set_meta("hit_offset", 2.0)
		prop("sw_post", Vector3.ZERO, 0.0, 1.0, {5: Color(b.tint, 1.6)}, b)
		b.orb = Node3D.new()
		b.orb.position.y = 2.22
		b.add_child(b.orb)
		b.mat = Toon.mat_unique(b.tint)
		if q.look == "star":
			for k in 3:
				Toon.add(b.orb, Toon.box(Vector3.ONE * 0.34), b.tint, Vector3.ZERO, Vector3(45 * k, 30 * k, 45 - 20 * k)).material_override = b.mat
		else:
			# Hung up properly, between two sticks, where the wind can get at it.
			b.orb.position.y = 2.75
			for q_ in [[0.13, 0.10, 0.16, 0.0], [0.24, 0.13, 0.22, -0.18], [0.33, 0.24, 0.20, -0.38]]:
				Toon.add(b.orb, Toon.cyl(q_[1], q_[0], q_[2], 18), b.tint, Vector3(0, q_[3], 0)).material_override = b.mat
			Toon.add(b.orb, Toon.torus(0.29, 0.39, 22, 6), b.tint, Vector3(0, -0.49, 0)).material_override = b.mat
			Toon.add(b.orb, Toon.sphere(0.09, 10, 6), Color(0.30, 0.26, 0.20), Vector3(0, -0.60, 0))
			for s_ in [-1.0, 1.0]:
				Toon.add(b, Toon.cyl(0.05, 0.06, 1.7, 8), Color(0.42, 0.30, 0.20), Vector3(0.52 * s_, 2.05, 0), Vector3(0, 0, 4 * s_))
			Toon.add(b, Toon.cyl(0.06, 0.06, 1.36, 8), Color(0.42, 0.30, 0.20), Vector3(0, 2.90, 0), Vector3(0, 0, 90))
		b.lamp = OmniLight3D.new()
		b.lamp.light_color = b.tint
		b.lamp.omni_range = 5.0
		b.lamp.light_energy = 0.0
		b.lamp.position.y = 2.4
		b.add_child(b.lamp)
		main._collider(body, b.position + Vector3(0, 0.9, 0), main._cyl_shape(0.32, 1.8))
		bells.append(b)


func from() -> Vector3:
	return global_position + Vector3(0, 0.05, 0.0)


func start() -> void:
	for i in 3:
		_more()
	on = "show"
	at_ = 0
	beat = 0.5


func _more() -> void:
	var n := g.randi() % bells.size()
	if tune.size() > 1 and tune[-1] == n and tune[-2] == n:
		n = (n + 1) % bells.size()
	tune.append(n)


func play(delta: float) -> void:
	match on:
		"show":
			beat -= delta
			if beat <= 0.0:
				if at_ < tune.size():
					bells[tune[at_]].ring(2.0)
					at_ += 1
					beat = maxf(0.66 - 0.035 * tune.size(), 0.36)
				else:
					on = "hear"
					at_ = 0
					idle = 0.0
		"hear":
			idle += delta
			if idle > 7.0:
				_miss("STILL THERE?")
	score = best


func struck(i: int) -> void:
	if on != "hear":
		if on == "show":
			bells[i].lit = 0.3
			main.play_sfx("tick")
		return
	idle = 0.0
	bells[i].ring()
	if tune[at_] != i:
		_miss("NOT THAT ONE")
		return
	at_ += 1
	main.spawn_burst(bells[i].global_position + Vector3.UP * 2.3, bells[i].tint, 8, 0.10)
	if at_ < tune.size():
		return
	best = tune.size()
	score = best
	say("%d" % best)
	main.play_sfx("pop")
	if best >= MOST:
		over = true
		return
	_more()
	on = "show"
	at_ = 0
	beat = 1.0


func _miss(why: String) -> void:
	wrong += 1
	say(why)
	main.play_sfx("clang")
	main.shake_camera(0.2)
	if wrong >= 2:
		over = true
		return
	on = "show"
	at_ = 0
	beat = 1.4


func wet() -> void:
	main._teleport(from(), main.cam_rig.yaw)


func line() -> String:
	return "%s  %d right      %s" % [q.unit, best, "Listen..." if on == "show" else "Your turn  %d of %d%s" % [at_, tune.size(), "" if wrong == 0 else "      last chance"]]
