extends CharacterBody3D
## Redsail pirate: walks up, raises a cutlass, then slashes. Parries plain
## sword hits from the front half the time. Block the slash with the shield
## and the pirate staggers, wide open.

const Toon = preload("res://scripts/toon.gd")
const Fighter = preload("res://scripts/fighter.gd")

var main: Node
var player: Node3D
var home := Vector3.ZERO
var home_radius := 10.0
var size := 1.0
var health := 4
var dead := false

var mode := "idle"
var timer := 1.0
var face := Vector3(0, 0, -1)
var hurt := 0.0
var t := 0.0
var visual: Node3D
var body: Node3D
var parry_t := 0.0
var stars: Node3D
var parry_hinted := false
var frozen_crew := false


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	var look := Fighter.raider(randi())
	var steel := {9: Color(0.5, 0.12, 0.12), 11: Color(0.66, 0.68, 0.72)}
	if frozen_crew:
		# The Jarl's drowned oarsmen: blue skin, rimed beards, lit eyes.
		look = {0: Color(0.47, 0.60, 0.68), 1: Color(0.80, 0.88, 0.93), 2: Color(0.22, 0.28, 0.36), 4: Color(0.60, 0.66, 0.70), 5: Color(0.20, 0.22, 0.28),
			9: Color(0.24, 0.36, 0.46), 12: Color(0.30, 0.40, 0.50), 13: Color(0.10, 0.10, 0.14, look[13].a), 14: Color(0.84, 0.93, 0.98), 15: Color(0.75, 0.92, 1.0)}
		steel = {9: Color(0.20, 0.30, 0.40), 11: Color(0.55, 0.78, 0.90)}
	body = Fighter.make(visual, "redsail", "cutlass", look, steel)
	if frozen_crew:
		body.rig.mat.set_shader_parameter("iris_color", Color(0.4, 0.95, 1.0))
		body.rig.mat.set_shader_parameter("eye_glow", 1.0)
		body.rig.mat.set_shader_parameter("blush_color", Color(0.3, 0.45, 0.6, 0.4))
	stars = Node3D.new()
	stars.position = Vector3(0, 2.15, 0)
	stars.visible = false
	visual.add_child(stars)
	for i in 3:
		var a := i * TAU / 3.0
		Toon.add(stars, Toon.sphere(0.1, 8, 4), Color(1.0, 0.95, 0.4), Vector3(cos(a) * 0.35, 0, sin(a) * 0.35), Vector3.ZERO, Vector3.ONE, false)
	timer = randf_range(0.5, 1.5)


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	velocity.y -= 24.0 * delta
	var to_p: Vector3 = player.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	var p_home: Vector3 = player.global_position - home
	p_home.y = 0.0
	var aware: bool = p_home.length() < home_radius + 2.0 and dist < 15.0 and not player.in_boat \
		and player.health > 0 and main.state == "play"
	var move := Vector3.ZERO
	match mode:
		"idle":
			if aware:
				mode = "approach"
				main.play_sfx("squawk")
			else:
				var from_home := home - global_position
				from_home.y = 0.0
				if from_home.length() > 3.0:
					move = from_home.normalized() * 2.0
					face = move.normalized()
		"approach":
			if not aware:
				mode = "idle"
			elif dist > 2.1:
				move = to_p.normalized() * 3.4
				face = _turn(face, to_p.normalized(), clampf(8.0 * delta, 0.0, 1.0))
			elif timer <= 0.0:
				mode = "windup"
				timer = 0.55
			else:
				face = _turn(face, to_p.normalized(), clampf(8.0 * delta, 0.0, 1.0))
		"windup":
			face = _turn(face, to_p.normalized() if dist > 0.1 else face, clampf(5.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				_slash(to_p, dist)
		"slash":
			if timer <= 0.0:
				mode = "approach"
				timer = randf_range(0.6, 1.2)
		"staggered":
			stars.rotation.y += delta * 6.0
			if timer <= 0.0:
				mode = "approach"
				timer = 0.8
				stars.visible = false
	if hurt <= 0.0:
		velocity.x = move_toward(velocity.x, move.x, 30.0 * delta)
		velocity.z = move_toward(velocity.z, move.z, 30.0 * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
	move_and_slide()
	var off := global_position - home
	off.y = 0.0
	if off.length() > home_radius:
		global_position -= off.normalized() * (off.length() - home_radius)
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(12.0 * delta, 0.0, 1.0))
	parry_t = maxf(parry_t - delta, 0.0)
	var act := "parry" if parry_t > 0.0 else str({"windup": "windup", "slash": "slash", "staggered": "stagger"}.get(mode, "idle"))
	body.animate(delta, act, Vector2(velocity.x, velocity.z).length() if hurt <= 0.0 else 0.0)
	var glow := clampf(hurt * 3.0, 0.0, 1.0)
	var col := Color(1, 1, 1, glow)
	if mode == "windup" and hurt <= 0.0:
		col = Color(1, 0.35, 0.25, 0.3 + 0.3 * sin(t * 30.0))
	body.flash(col)
	if global_position.y < -4.0:
		_die(false)


func _slash(to_p: Vector3, dist: float) -> void:
	mode = "slash"
	timer = 0.4
	main.play_sfx("swing")
	if dist < 2.7 and face.dot(to_p.normalized()) > 0.4 and absf(player.global_position.y - global_position.y) < 1.5:
		var blocked: bool = player.take_damage(1, to_p.normalized())
		if blocked:
			mode = "staggered"
			timer = 1.6
			stars.visible = true
			velocity = -to_p.normalized() * 6.0 + Vector3.UP * 3.0
			hurt = 0.2


func counter_window() -> bool:
	return not dead and mode == "windup"


func counter_hit(dir: Vector3, dmg: int) -> void:
	hurt = 0.0
	mode = "staggered"
	health -= dmg
	main.spawn_burst(global_position + Vector3.UP * 1.0, Color(1, 0.95, 0.5), 12, 0.12)
	if health <= 0:
		_die(true)
		return
	timer = 1.4
	stars.visible = true
	hurt = 0.35
	velocity = dir * 5.0 + Vector3.UP * 3.0


func grapple_stun() -> void:
	if dead:
		return
	mode = "staggered"
	timer = 1.4
	stars.visible = true
	hurt = 0.3


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	var from_front: bool = face.dot(-dir) > 0.3
	if dmg == 1 and from_front and mode in ["approach", "idle", "slash"] and randf() < 0.5 \
			and not (main.boomerang_node != null and is_instance_valid(main.boomerang_node)):
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 1.1 + face * 0.6, Color(1.0, 0.95, 0.6), 8, 0.1)
		parry_t = 0.28
		hurt = 0.15
		velocity = dir * 2.5
		if not parry_hinted and not main.get_meta("pirate_hint", false):
			parry_hinted = true
			main.set_meta("pirate_hint", true)
			main.hud.show_message("Parried! Block its slash with your shield (F) to knock it off balance.", 3.0)
		return
	if dmg == 1 and main.boomerang_node != null and is_instance_valid(main.boomerang_node) and mode != "staggered":
		mode = "staggered"
		timer = 1.4
		stars.visible = true
		hurt = 0.3
		return
	health -= dmg
	hurt = 0.35
	velocity = dir * 7.0 + Vector3.UP * 3.5
	main.spawn_burst(global_position + Vector3.UP * 1.0, Color(1, 0.95, 0.5), 10, 0.12)
	if health <= 0:
		_die(true)


func _die(drop: bool) -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	main.spawn_burst(global_position + Vector3.UP * 0.9, Color(0.75, 0.93, 1.0) if frozen_crew else Color(0.95, 0.4, 0.35), 26, 0.22)
	if drop:
		main.enemy_drop(global_position + Vector3.UP * 0.6, 1.3)
	main.play_sfx("pop")
	var tw := create_tween()
	tw.tween_property(visual, "rotation:x", -1.4, 0.25)
	tw.parallel().tween_property(visual, "scale", Vector3(1.1, 0.2, 1.1), 0.3)
	tw.tween_callback(queue_free)


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	if from.length_squared() < 0.0001 or to.length_squared() < 0.0001:
		return to.normalized() if to.length_squared() > 0.0001 else from
	if from.dot(to) > 0.9995:
		return to.normalized()
	if from.dot(to) < -0.999:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, w).normalized()
