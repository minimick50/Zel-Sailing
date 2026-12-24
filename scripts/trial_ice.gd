extends "res://scripts/trial.gd"
## It'll hold you for about as long as you'd stand on it if you didn't know. It cracks where you stand,
## and it doesn't mend. There are fish.

const STEP := 2.75
const HOLD := 1.1
const LONG := 50.0

var floes: Array = []          # {"body", "look", "at", "weight", "down"}
var fish: Array = []
var next := 0.5
var got := 0


func set_up() -> void:
	for i in range(-3, 4):
		for k in range(-3, 4):
			if absi(i + k) > 3:
				continue
			var at := Vector3((i + k * 0.5) * STEP, 0, k * STEP * 0.866)
			var b := StaticBody3D.new()
			b.collision_layer = 1
			b.collision_mask = 0
			add_child(b)
			b.position = at
			main._collider(b, Vector3(0, -0.28, 0), main._cyl_shape(1.28, 0.56))
			var look := Node3D.new()
			b.add_child(look)
			var ice := Toon.add(look, Toon.cyl(1.30, 1.12, 0.55, 7), Color(0.80, 0.91, 0.97), Vector3(0, -0.28, 0), Vector3(0, g.randf() * 360, 0))
			ice.material_override = Toon.mat_unique(Color(0.80, 0.91, 0.97))
			var snow := Toon.add(look, Toon.cyl(1.16, 1.24, 0.06, 7), Color(0.80, 0.86, 0.95), Vector3(0, 0.0, 0), ice.rotation_degrees)
			floes.append({"body": b, "look": look, "ice": ice, "snow": snow, "at": at, "weight": 0.0, "down": 0.0})


func from() -> Vector3:
	return global_position + Vector3(0, 0.05, 0)


func play(delta: float) -> void:
	var p: CharacterBody3D = main.player
	var here := to_local(p.global_position)
	for f in floes:
		var on: bool = p.is_on_floor() and f.down <= 0.0 and Vector2(here.x - f.at.x, here.z - f.at.z).length() < 1.45
		if f.down > 0.0:
			f.down -= delta
			var u := clampf(1.0 - f.down / 0.6, 0.0, 1.0) if f.down < 0.6 else 0.0
			f.body.position.y = lerpf(-3.0, 0.0, u) if f.down < 0.6 else maxf(f.body.position.y - delta * 5.0, -3.0)
			if f.down <= 0.0:
				f.body.position.y = 0.0
				f.weight = 0.0
			continue
		var was: float = f.weight
		if on:
			f.weight += delta * (1.0 + t * 0.016)
			f.look.position = Vector3(0.03 * sin(t * 50.0), -0.05 * f.weight / HOLD, 0.03 * cos(t * 43.0)) * minf(f.weight * 2.0, 1.0)
		else:
			f.look.position = Vector3.ZERO
		if was == 0.0 and f.weight > 0.0:
			main.sounds.at("snow%d" % (g.randi() % 3), f.body.global_position, 2.0)
		if was < HOLD * 0.5 and f.weight >= HOLD * 0.5:
			main.sounds.at("icegroan", f.body.global_position, -4.0)
		f.ice.material_override.set_shader_parameter("albedo", Color(0.80, 0.91, 0.97).lerp(Color(0.34, 0.60, 0.78), clampf(f.weight / HOLD, 0.0, 1.0)))
		f.snow.visible = f.weight < HOLD * 0.45
		if f.weight >= HOLD:
			f.down = 4.2 + 0.6
			main.play_sfx("ice")
			main.spawn_burst(f.body.global_position, Color(0.86, 0.96, 1.0), 14, 0.2)
	next -= delta
	if next <= 0.0 and fish.size() < 3:
		next = g.randf_range(0.9, 1.6)
		_fish()
	for f in fish.duplicate():
		f.t += delta
		var n: Node3D = f.node
		if f.t < 0.7:
			var u: float = f.t / 0.7
			n.position = f.a.lerp(f.b, u) + Vector3.UP * 2.6 * 4.0 * u * (1.0 - u)
			n.rotation.x = 1.2 - 2.4 * u
		else:
			n.position = f.b + Vector3.UP * 0.22 * absf(sin(f.t * 9.0))
			n.rotation = Vector3(0, f.t * 3.0, 1.4 * sin(f.t * 14.0))
		var gone: bool = f.t > 5.5 or f.on.down > 0.0
		if f.t > 0.5 and flat(n.global_position).length() < 1.2:
			got += 1
			gone = true
			main.sounds.note("plop", n.global_position, 1.0 + 0.02 * got, 4.0)
			main.spawn_burst(n.global_position + Vector3.UP * 0.4, Color(0.70, 0.90, 1.0), 10, 0.1)
			say("%d" % got)
		if gone:
			fish.erase(f)
			n.queue_free()
	score = got
	over = t >= LONG


func _fish() -> void:
	var can: Array = floes.filter(func(f): return f.down <= 0.0 and f.weight == 0.0 and flat(f.body.global_position).length() > 3.0 and fish.all(func(o): return o.on != f))
	if can.is_empty():
		return
	var f: Dictionary = can[g.randi() % can.size()]
	var n := Node3D.new()
	add_child(n)
	var c: Color = [Color(0.95, 0.52, 0.30), Color(0.40, 0.66, 0.86), Color(0.96, 0.80, 0.36)][g.randi() % 3]
	Toon.add(n, Toon.sphere(0.20, 14, 9), c, Vector3(0, 0.16, 0), Vector3.ZERO, Vector3(0.6, 0.9, 1.7))
	Toon.add(n, Toon.cyl(0.0, 0.20, 0.26, 3), c.darkened(0.15), Vector3(0, 0.16, 0.42), Vector3(-90, 0, 0), Vector3(0.35, 1, 1))
	for s in [-1.0, 1.0]:
		Toon.add(n, Toon.sphere(0.035, 8, 5), Color(0.08, 0.07, 0.10), Vector3(0.10 * s, 0.21, -0.20))
	var out_ := Vector3(cos(g.randf() * TAU), 0, sin(g.randf() * TAU)).normalized() * 1.6
	fish.append({"node": n, "on": f, "a": f.at + out_ + Vector3.DOWN * 0.8, "b": f.at + Vector3(0, 0.02, 0), "t": 0.0})
	main.sounds.at("plop", to_global(f.at), 2.0)


func wet() -> void:
	## Out you come. It's six seconds before you can feel your feet.
	t += 6.0
	var can: Array = floes.filter(func(f): return f.down <= 0.0 and f.weight < 0.3)
	can.sort_custom(func(a, b): return a.at.length() < b.at.length())
	var f: Dictionary = can[0] if not can.is_empty() else floes[floes.size() / 2]
	f.down = 0.0
	f.weight = 0.0
	f.body.position.y = 0.0
	main.play_sfx("splash")
	main._teleport(to_global(f.at) + Vector3.UP * 0.1, main.cam_rig.yaw)
	say("BRRR")
	score = got
	over = t >= LONG


func line() -> String:
	return "Fish  %d      %s" % [got, clock(LONG - t)]
