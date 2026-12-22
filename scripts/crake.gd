extends CharacterBody3D
## Admiral Isaura Crake. A patient fencer: swing at her guard and she turns it and
## stabs you for your trouble. Wait. Block or step round her thrust, and while
## she's recovering, that's your moment.

const Toon = preload("res://scripts/toon.gd")
const Fighter = preload("res://scripts/fighter.gd")

const MAX_HP := 26
const QUIPS := ["\"You're in such a hurry.\"", "\"Again? Do vary it.\"", "\"No.\"", "\"I can see it in your shoulders, dear.\"", "\"One simply waits.\""]

var main: Node
var ship: Node3D
var player: Node3D
var area_center := Vector3.ZERO
var area_half := Vector2(3.0, 7.0)
var size := 1.05
var health := MAX_HP
var dead := false
var mode := "bow"          # bow, guard, thrust_wind, thrust, riposte, open
var timer := 1.4
var face := Vector3(0, 0, 1)
var hurt := 0.0
var t := 0.0
var circle := 1.0
var chain := 0
var feint := false
var landed := false
var quip_t := 0.0
var second := false
var parry_t := 0.0
var visual: Node3D
var body: Node3D
var stars: Node3D


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	add_to_group("boarders")
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.9
	cs.shape = cap
	cs.position.y = 0.95
	add_child(cs)
	visual = Node3D.new()
	visual.scale = Vector3.ONE * 1.06
	add_child(visual)
	body = Fighter.make(visual, "crake", "rapier")
	stars = Node3D.new()
	stars.position = Vector3(0, 2.45, 0)
	stars.visible = false
	visual.add_child(stars)
	for i in 3:
		var a := i * TAU / 3.0
		Toon.add(stars, Toon.sphere(0.1, 8, 4), Color(1.0, 0.95, 0.4), Vector3(cos(a) * 0.35, 0, sin(a) * 0.35), Vector3.ZERO, Vector3.ONE, false)


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	quip_t = maxf(quip_t - delta, 0.0)
	parry_t = maxf(parry_t - delta, 0.0)
	velocity.y -= 24.0 * delta
	var to: Vector3 = player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to / maxf(dist, 0.01)
	var move := Vector3.ZERO
	var side := Vector3(-dir.z, 0, dir.x) * circle
	match mode:
		"bow":
			face = _turn(face, dir, clampf(4.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				_guard(1.2)
		"guard":
			# Circles just out of reach, point always on you.
			face = _turn(face, dir, clampf(9.0 * delta, 0.0, 1.0))
			move = side * 1.7 + dir * clampf((dist - 3.1) * 1.6, -2.4, 3.2)
			if timer <= 0.0:
				if dist < 5.6:
					chain = (randi_range(2, 3) if second and randf() < 0.55 else 1)
					_wind(0.62)
				else:
					timer = 0.3
		"thrust_wind":
			face = _turn(face, dir, clampf((7.0 if timer > 0.15 else 0.0) * delta, 0.0, 1.0))
			if timer <= 0.0:
				if feint:
					# The first twitch was a lie.
					feint = false
					timer = 0.42
					main.play_sfx("tick")
				else:
					mode = "thrust"
					timer = 0.26
					landed = false
					main.play_sfx("swing")
		"thrust", "riposte":
			move = face * (13.0 if mode == "thrust" else 9.0)
			if not landed and dist < 1.75 and face.dot(dir) > 0.55 and absf(player.global_position.y - global_position.y) < 1.4:
				landed = true
				var blocked: bool = player.take_damage(1 if mode == "riposte" else 2, face)
				if blocked and mode == "thrust":
					_open(1.7)
			if timer <= 0.0 and mode in ["thrust", "riposte"]:
				chain -= 1
				if mode == "riposte":
					_guard(randf_range(0.9, 1.5))
				elif landed:
					_guard(randf_range(0.8, 1.3))
				elif chain > 0:
					_wind(0.30)
				else:
					_open(1.15)
		"open":
			stars.rotation.y += delta * 6.0
			if timer <= 0.0:
				stars.visible = false
				_guard(randf_range(0.7, 1.2))
	if mode in ["thrust", "riposte"]:
		velocity.x = move.x
		velocity.z = move.z
	else:
		velocity.x = move_toward(velocity.x, move.x, 34.0 * delta)
		velocity.z = move_toward(velocity.z, move.z, 34.0 * delta)
	var was := global_position
	move_and_slide()
	if mode == "guard" and Vector2(global_position.x - was.x, global_position.z - was.z).length() < 0.4 * delta:
		circle = -circle
	var local := global_position - area_center
	global_position = area_center + Vector3(clampf(local.x, -area_half.x, area_half.x), local.y, clampf(local.z, -area_half.y, area_half.y))
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(16.0 * delta, 0.0, 1.0))
	var act := "parry" if parry_t > 0.0 else str({"thrust_wind": "lunge_wind", "thrust": "lunge", "riposte": "lunge", "open": "stagger"}.get(mode, "idle"))
	body.animate(delta, act, Vector2(velocity.x, velocity.z).length() if mode == "guard" else 0.0)
	var col := Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0))
	if mode == "thrust_wind" and hurt <= 0.0:
		col = Color(1, 0.35, 0.25, 0.3 + 0.3 * sin(t * 30.0))
	body.flash(col)
	main.hud.set_boss("Admiral Crake", float(health) / MAX_HP)


func _guard(sec: float) -> void:
	mode = "guard"
	timer = sec
	if randf() < 0.4:
		circle = -circle


func _wind(sec: float) -> void:
	mode = "thrust_wind"
	timer = sec
	feint = second and chain <= 1 and randf() < 0.45


func _open(sec: float) -> void:
	mode = "open"
	timer = sec
	stars.visible = true
	velocity = -face * 3.0


func counter_window() -> bool:
	return not dead and mode == "thrust_wind" and not feint


func counter_hit(dir: Vector3, dmg: int) -> void:
	hurt = 0.0
	_take(dir, dmg)
	if not dead:
		_open(1.5)


func grapple_stun() -> void:
	if not dead and mode != "open":
		_say("\"A HOOK? Were you raised in a net?\"")
		_open(1.0)


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.18 or mode == "bow":
		return
	if mode == "open":
		_take(dir, dmg + 1)
		return
	var front := face.dot(-dir) > 0.0
	if main.hitting_shot != null:
		_say("\"Firearms? At a DUEL?\"")
		_take(dir, 1)
		return
	if front and mode in ["guard", "riposte"]:
		# Turned aside, and here comes the bill.
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 1.2 + face * 0.6, Color(1.0, 0.95, 0.6), 10, 0.1)
		parry_t = 0.2
		hurt = 0.1
		_say(QUIPS[randi() % QUIPS.size()])
		mode = "riposte"
		timer = 0.24
		chain = 0
		landed = false
		face = _turn(face, (player.global_position - global_position).normalized() * Vector3(1, 0, 1), 1.0)
		return
	_take(dir, dmg)


func _say(line: String) -> void:
	if quip_t <= 0.0:
		quip_t = 3.6
		main.crew.subs.line("Crake", line)


func _take(dir: Vector3, dmg: int) -> void:
	health -= dmg
	hurt = 0.3
	velocity = dir * 4.5 + Vector3.UP * 2.0
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3.UP * 1.1, Color(1, 0.95, 0.5), 12, 0.12)
	if not second and health <= MAX_HP / 2:
		second = true
		quip_t = 0.0
		_say("\"Very well. Properly, then.\"")
		main.play_sfx("clang")
		_guard(0.8)
		ship.second_wave()
	if health <= 0:
		_yield()


func _yield() -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	remove_from_group("boarders")
	stars.visible = false
	main.hud.set_boss("", 0.0)
	main.play_sfx("clang")
	body.act = "idle"
	body.auto = true
	body.set_process(true)
	if body.blade:
		body.blade.visible = false
	body.flash(Color(1, 1, 1, 0))
	ship.on_crake_beaten()


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	to.y = 0.0
	if from.length_squared() < 0.0001 or to.length_squared() < 0.0001:
		return from
	to = to.normalized()
	if from.dot(to) > 0.9995:
		return to
	if from.dot(to) < -0.999:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, w).normalized()
