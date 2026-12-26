extends CharacterBody3D
## One of the Foreman's Apprentices: the same machine a third the size, and just as
## sure it's in charge. Waddles up, winds back, brings the hammer down. Block it or step
## aside: the hammer sticks for a moment, and that's your chance.

const Beasts = preload("res://scripts/beasts.gd")
const Foreman = preload("res://scripts/foreman.gd")
const FX = preload("res://scripts/fx.gd")

var main: Node
var player: CharacterBody3D
var home := Vector3.ZERO
var home_radius := 8.0
var health := 5
var size := 0.95
var dead := false
var mode := "idle"               # idle, walk, slam, stuck
var timer := 1.0
var face := Vector3(0, 0, 1)
var hurt := 0.0
var t := 0.0
var step := 0.0
var struck := false
var visual: Node3D
var rig: Node3D


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	set_meta("hit_offset", 0.75)
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.35
	cs.shape = cap
	cs.position.y = 0.68
	add_child(cs)
	visual = Node3D.new()
	visual.scale = Vector3.ONE * 0.47
	add_child(visual)
	var tint: Color = [Color(0.34, 0.50, 0.46), Color(0.52, 0.44, 0.30), Color(0.40, 0.36, 0.50)][randi() % 3]
	rig = Beasts.make(visual, "foreman", {0: tint, 5: Color(1.0, 0.70, 0.26, 2.2)})
	rig.set_process(false)
	t = randf() * 9.0


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	velocity.y -= 24.0 * delta
	var to_p: Vector3 = player.global_position - global_position
	var high := to_p.y
	to_p.y = 0.0
	var dist := to_p.length()
	var dirp := to_p / maxf(dist, 0.01)
	var from_home: Vector3 = player.global_position - home
	from_home.y = 0.0
	var keen: bool = from_home.length() < home_radius + 3.0 and absf(high) < 4.0 and not player.in_boat and player.health > 0 and main.state == "play"
	var move := Vector3.ZERO
	match mode:
		"idle", "walk":
			mode = "walk" if keen else "idle"
			if keen:
				face = face.slerp(dirp, clampf(delta * 6.0, 0.0, 1.0)).normalized() if face.dot(dirp) > -0.97 else dirp
				if dist > 1.7:
					move = face * 3.6
				elif timer <= 0.0:
					mode = "slam"
					timer = 0.95
					struck = false
					main.play_sfx("tick")
			else:
				var back := home - global_position
				back.y = 0.0
				if back.length() > 1.5:
					face = back.normalized()
					move = face * 1.8
		"slam":
			if timer > 0.42:
				face = face.slerp(dirp, clampf(delta * 3.0, 0.0, 1.0)).normalized()
			elif not struck and timer <= 0.20:
				struck = true
				var at := global_position + face * 1.15
				main.play_sfx("clang")
				main.spawn_burst(at + Vector3.UP * 0.2, Color(1.0, 0.75, 0.4), 9, 0.12)
				var d: Vector3 = player.global_position - at
				if Vector2(d.x, d.z).length() < 1.15 and absf(d.y) < 1.2:
					player.take_damage(1, face)
			if timer <= 0.0:
				mode = "stuck"
				timer = 0.75
		"stuck":
			if timer <= 0.0:
				mode = "walk"
				timer = randf_range(0.3, 0.9)
	velocity.x = move_toward(velocity.x, move.x, 40.0 * delta)
	velocity.z = move_toward(velocity.z, move.z, 40.0 * delta)
	main.might.step(self)
	if move.length() > 0.2:
		step += delta * 11.0
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(10.0 * delta, 0.0, 1.0))
	Foreman.stance(rig, {"walk": step, "speed": clampf(move.length() / 3.0, 0.0, 1.0), "open": false, "t": t * 1.6, "arm": smoothstep(0.95, 0.45, timer) if mode == "slam" and timer > 0.20 else (-1.0 if mode in ["slam", "stuck"] else 0.0),
		"swing": 0.0, "spin": 0.0, "slump": 0.6 if mode == "stuck" else 0.0}, delta)
	rig.mat.set_shader_parameter("flash", Color(1.0, 0.95, 0.8, clampf(hurt * 3.0, 0.0, 0.9)))


func caught(dir: Vector3, dmg: int) -> void:
	hurt = 0.0
	hit(dir, dmg)


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	health -= dmg
	hurt = 0.35
	velocity = dir * 6.0 + Vector3.UP * 3.0
	if mode == "slam" and not struck:
		mode = "walk"
		timer = 0.7
	main.play_sfx("clang")
	main.spawn_burst(global_position + Vector3.UP * 0.9, Color(1.0, 0.84, 0.5), 9, 0.1)
	if health <= 0:
		_die()


func _die() -> void:
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	main.enemy_drop(global_position + Vector3.UP * 0.6, size)
	FX.fireball(main, global_position + Vector3.UP * 0.7, 0.9)
	main.play_sfx("boom")
	var tw := create_tween()
	tw.tween_property(visual, "rotation:x", -1.5, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.5)
	tw.tween_property(visual, "scale", Vector3.ONE * 0.02, 0.3)
	tw.tween_callback(queue_free)


func tripped() -> void:
	## Flat on its face, for a moment.
	if dead:
		return
	set_physics_process(false)
	velocity = Vector3.ZERO
	var tw := create_tween()
	tw.tween_property(visual, "rotation:x", 0.85, 0.12)
	tw.tween_interval(1.0)
	tw.tween_property(visual, "rotation:x", 0.0, 0.18)
	tw.tween_callback(func():
		if not dead:
			set_physics_process(true))
