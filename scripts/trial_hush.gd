extends "res://scripts/trial.gd"
## Grandmother Stone is having five minutes. She's dropped her wool. There's a basket for it, and you
## can carry three. If you're moving when she looks up, whatever's in your arms goes back where it was.

const TINTS := [Color(0.82, 0.28, 0.24), Color(0.20, 0.50, 0.56), Color(0.92, 0.72, 0.28), Color(0.52, 0.36, 0.60)]
const TUNE := [1.0, 1.122, 1.26, 1.0, 1.26, 1.335, 1.498, 1.26, 1.122, 1.0]

var gran: Node3D
const ARMS := 3

var wool: Array = []           # {"at", "node", "got", "home"}
var basket: Node3D
var mood := "hum"              # hum, stir, look
var left := 3.4
var note := 0
var note_t := 0.4
var grace := 0.0
var caught := 0
var looks := 0
var eyes: OmniLight3D


func set_up() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	main._collider(body, Vector3(0, 2.0, 0), main._cyl_shape(1.0, 4.0))
	gran = Node3D.new()
	add_child(gran)
	prop("sw_watcher", Vector3.ZERO, 0.0, 1.0, {5: Color(0.10, 0.10, 0.10)}, gran).name = "shut"
	prop("sw_watcher", Vector3.ZERO, 0.0, 1.0, {5: Color(1.0, 0.85, 0.36, 2.2)}, gran).name = "open"
	gran.get_node("open").visible = false
	eyes = OmniLight3D.new()
	eyes.light_color = Color(1.0, 0.82, 0.40)
	eyes.omni_range = 9.0
	eyes.light_energy = 0.0
	eyes.position = Vector3(0, 3.2, -1.0)
	gran.add_child(eyes)
	for i in int(q.n):
		var a := i * 2.399963 + 0.7
		var r := lerpf(2.2, 6.9, fposmod(i * 0.381966 + 0.2, 1.0))
		var n := Node3D.new()
		add_child(n)
		n.position = Vector3(cos(a) * r, 0.24, sin(a) * r)
		var c: Color = TINTS[i % TINTS.size()]
		Toon.add(n, Toon.sphere(0.23, 14, 9), c)
		for k in 3:
			Toon.add(n, Toon.torus(0.20, 0.25, 18, 5), c.lightened(0.18), Vector3.ZERO, Vector3(40 * k, 70 * k, 20 * k))
		# The end of it, going off towards her. She'll know.
		Toon.add(n, Toon.box(Vector3(0.025, 0.02, maxf(r - 1.4, 0.3))), c.lightened(0.1), Vector3(-cos(a), 0, -sin(a)) * (r - 1.4) * 0.5 + Vector3(0, -0.22, 0), Vector3(0, rad_to_deg(atan2(cos(a), sin(a))), 0))
		wool.append({"at": n.position, "node": n, "got": false, "home": false})
	basket = Node3D.new()
	add_child(basket)
	basket.position = Vector3(0, 0, EDGE - 0.5)
	Toon.add(basket, Toon.cyl(0.62, 0.46, 0.46, 18), Color(0.70, 0.52, 0.30), Vector3(0, 0.23, 0))
	Toon.add(basket, Toon.torus(0.55, 0.67, 24, 6), Color(0.56, 0.40, 0.22), Vector3(0, 0.46, 0))
	Toon.add(basket, Toon.torus(0.52, 0.58, 24, 5), Color(0.56, 0.40, 0.22), Vector3(0, 0.46, 0), Vector3(90, 0, 0))
	beam(basket.global_position, Color(1.0, 0.82, 0.45), 4.0)


func from() -> Vector3:
	return global_position + Vector3(1.3, 0.05, EDGE - 0.6)


func start() -> void:
	mood = "hum"
	left = 2.2


func have() -> int:
	return wool.filter(func(w): return w.home).size()


func held() -> Array:
	return wool.filter(func(w): return w.got and not w.home)


func play(delta: float) -> void:
	left -= delta
	var p: CharacterBody3D = main.player
	var to := flat(global_position)
	match mood:
		"hum":
			gran.rotation.y += delta * 0.25 * sin(t * 0.6)
			note_t -= delta
			if note_t <= 0.0:
				note_t = 0.42
				main.sounds.note("chime", global_position + Vector3.UP * 3.0, 0.5 * TUNE[note % TUNE.size()], -5.0)
				note += 1
			if left <= 0.0:
				mood = "stir"
				left = maxf(0.75 - looks * 0.025, 0.45)
				main.sounds.at("stone0", global_position, 4.0)
		"stir":
			# The humming's stopped. That's your warning. It's quite a good one.
			gran.rotation.y = lerp_angle(gran.rotation.y, atan2(to.x, to.z), clampf(delta * 7.0, 0.0, 1.0))
			gran.position.x = 0.02 * sin(t * 60.0)
			if left <= 0.0:
				mood = "look"
				left = g.randf_range(1.2, 2.1)
				grace = 0.16
				looks += 1
				_eyes(true)
				main.play_sfx("boo")
		"look":
			gran.rotation.y = lerp_angle(gran.rotation.y, atan2(to.x, to.z), clampf(delta * 5.0, 0.0, 1.0))
			grace -= delta
			if grace <= 0.0 and (Vector2(p.velocity.x, p.velocity.z).length() > 0.9 or not p.is_on_floor() or p.attack_timer > 0.0):
				_caught()
			if left <= 0.0:
				_eyes(false)
				mood = "hum"
				note = 0
				left = maxf(g.randf_range(1.3, 2.7) - looks * 0.03, 1.0)
	for w in wool:
		w.node.position.y = w.at.y + (0.0 if w.home else 0.05 * absf(sin(t * 3.0 + w.at.x)))
		if not w.got and mood != "look" and held().size() < ARMS and flat(w.node.global_position).length() < 1.0:
			w.got = true
			w.node.visible = false
			main.sounds.note("pop", you(), 0.9 + 0.10 * held().size())
			main.spawn_burst(you() + Vector3.UP * 0.8, Color(1.0, 0.86, 0.60), 8, 0.09)
			if held().size() == ARMS:
				say("ARMS FULL")
	if mood != "look" and flat(basket.global_position).length() < 1.5 and not held().is_empty():
		for w in held():
			w.home = true
			w.node.visible = true
			w.node.reparent(basket)
			w.at = Vector3(0.22 * cos(have() * 2.4), 0.40 + 0.05 * have(), 0.22 * sin(have() * 2.4))
			w.node.position = w.at
			for c in w.node.get_children().slice(-1):
				c.visible = false
		main.sounds.note("chime", basket.global_position, 0.8 + 0.05 * have())
	score = t
	over = have() >= wool.size()
	if t > float(q.marks[0]) * 1.5:
		over = true
		out = true


func _eyes(open: bool) -> void:
	gran.get_node("open").visible = open
	gran.get_node("shut").visible = not open
	eyes.light_energy = 2.2 if open else 0.0
	gran.position.x = 0.0


func _caught() -> void:
	caught += 1
	for w in held():
		w.got = false
		w.node.visible = true
	say(["I SAW THAT", "AHEM", "PUT IT BACK", "YOUNG PERSON", "I WASN'T ASLEEP"][caught % 5], global_position + Vector3.UP * 4.7)
	main.play_sfx("boom")
	main.shake_camera(0.35)
	var away := -flat(global_position)
	away = away.normalized() if away.length() > 0.2 else Vector3.BACK
	main._teleport(global_position + away * EDGE + Vector3.UP * 0.1, main.cam_rig.yaw)
	main.spawn_burst(you() + Vector3.UP * 0.6, Color(0.80, 0.78, 0.72), 18, 0.2)
	_eyes(false)
	mood = "hum"
	left = 2.2


func wet() -> void:
	main._teleport(from(), 0.0)
	t += 4.0
	say("FOUR SECONDS")


func line() -> String:
	return "In the basket  %d of %d%s      %s      %s" % [have(), wool.size(), "" if held().is_empty() else "      Carrying  %d" % held().size(), clock(t), {"hum": "She's humming", "stir": "She's stopped humming", "look": "DON'T MOVE"}[mood]]
