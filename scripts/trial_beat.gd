extends "res://scripts/trial.gd"
## Iron's only soft for so long, and it's soft in time. When the ring gets to the anvil: hit it.

const ANVIL := 1.35            # how wide the ring is when it's time

var beats: Array = []          # when, and whether it's a real one
var i := 0
var pts := 0
var run := 0
var said := ""
var said_t := 0.0
var rings: Array = []
var glow: ShaderMaterial
var lamp: OmniLight3D
var heat := 1.0


func set_up() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	main._collider(body, Vector3(0, 0.5, 0), main._box_shape(Vector3(0.7, 1.0, 1.1)))
	Beasts._scenery(self, "forge", preload("res://scripts/dungeonkit.gd").PALS.forge, "dg_anvil", Vector3.ZERO, 0.0, 1.35, {})
	glow = Toon.mat_unique(Color(1.0, 0.5, 0.2))
	var bar := Toon.add(self, Toon.box(Vector3(0.12, 0.08, 0.62)), Color.WHITE, Vector3(0, 1.30, 0))
	bar.material_override = glow
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.55, 0.22)
	lamp.omni_range = 6.0
	lamp.position.y = 1.5
	add_child(lamp)
	var aim := Toon.add(self, Toon.torus(ANVIL - 0.07, ANVIL + 0.07, 48, 6), Color(1.0, 0.80, 0.36), Vector3(0, 0.10, 0), Vector3.ZERO, Vector3(1, 0.3, 1))
	aim.material_override = Toon.unshaded(Color(1.0, 0.80, 0.36))
	# It speeds up, and then it starts being clever.
	var at := 2.0
	var gap := 1.05
	for k in 32:
		beats.append(at)
		gap = maxf(gap * 0.975, 0.52)
		at += gap * (0.5 if k in [11, 15, 19, 21, 25, 27, 29] else 1.5 if k in [12, 20, 26] else 1.0)


func from() -> Vector3:
	return global_position + Vector3(1.5, 0.05, 1.5)


func facing() -> Vector3:
	return Vector3(-0.15, 0, -1.0)


func play(delta: float) -> void:
	var lead := 1.1
	for k in range(i, beats.size()):
		if beats[k] - t > lead:
			break
		if rings.all(func(r): return r.k != k):
			var m := Toon.unshaded(Color(1.0, 0.95, 0.85, 0.0), true)
			var n := Toon.add(self, Toon.torus(0.965, 1.035, 48, 5), Color.WHITE, Vector3(0, 0.12, 0))
			n.material_override = m
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			rings.append({"k": k, "n": n, "m": m})
	for r in rings.duplicate():
		var to: float = beats[r.k] - t
		var u := clampf(1.0 - to / lead, 0.0, 1.0)
		var s := lerpf(6.4, ANVIL, u)
		r.n.scale = Vector3(s, 0.6, s)
		r.m.albedo_color.a = u * 0.85
		if to < -0.24 or r.k < i:
			rings.erase(r)
			r.n.queue_free()
	if i < beats.size() and t > beats[i] + 0.24:
		i += 1
		run = 0
		_word("MISSED")
	heat = move_toward(heat, 0.5 + 0.5 * clampf(1.0 - absf((beats[i] if i < beats.size() else t) - t), 0.0, 1.0), delta * 3.0)
	glow.set_shader_parameter("emission_color", Color(1.0, 0.42, 0.12, 0.6 + 2.0 * heat))
	lamp.light_energy = 0.8 + 1.6 * heat
	if Input.is_action_just_pressed("attack") and main.player.controls_enabled:
		_strike()
	said_t -= delta
	score = pts
	over = i >= beats.size()


func _strike() -> void:
	if flat(global_position).length() > 3.4:
		_word("OVER HERE")
		return
	if i >= beats.size():
		return
	var off: float = absf(t - beats[i])
	if t < beats[i] - 0.24:
		run = 0
		pts = maxi(pts - 1, 0)
		main.play_sfx("tick")
		_word("TOO SOON")
		return
	var n := 3 if off < 0.085 else 2 if off < 0.155 else 1
	pts += n
	run += 1
	i += 1
	main.sounds.note("clang", global_position + Vector3.UP, [0.9, 1.0, 1.122, 1.335][run % 4] * (1.0 if n > 1 else 0.8), 2.0)
	main.spawn_burst(global_position + Vector3.UP * 1.1, Color(1.0, 0.72, 0.30), 6 + 8 * n, 0.10)
	main.shake_camera(0.06 * n)
	_word(["", "NEARLY", "GOOD", "RINGING"][n] if run % 10 != 0 else "%d ON THE TROT" % run)


func _word(s: String) -> void:
	say(s, global_position + Vector3.UP * 2.0)


func wet() -> void:
	main._teleport(from(), 0.0)


func line() -> String:
	return "Work done  %d      Blows left  %d" % [pts, beats.size() - i]
