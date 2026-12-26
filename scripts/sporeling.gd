extends CharacterBody3D
## A toadstool that isn't. Sits still until you come close, then runs at you,
## swells up and bursts. One good hit pops it early.

const Beasts = preload("res://scripts/beasts.gd")
const Toon = preload("res://scripts/toon.gd")

var main: Node
var player: Node3D
var home := Vector3.ZERO
var home_radius := 9.0
var size := 0.7
var health := 1
var dead := false
var mode := "asleep"
var timer := 0.0
var hurt := 0.0
var t := 0.0
var visual: Node3D
var rig: Node3D
var stride := 0.0
var face := Vector3(0, 0, 1)
var pull := Vector3.ZERO


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	add_to_group("sporelings")
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.32
	cs.shape = sh
	cs.position.y = 0.32
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.make(visual, "sporeling")
	rig.scale = Vector3.ONE * randf_range(1.25, 1.55)
	visual.rotation.y = randf() * TAU
	t = randf() * 9.0


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	velocity.y -= 24.0 * delta
	var to: Vector3 = player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var aware: bool = not player.in_boat and player.health > 0 and main.state == "play" and not main.let_be(self)
	var off: Vector3 = player.global_position - home
	off.y = 0.0
	var move := Vector3.ZERO
	match mode:
		"asleep":
			if aware and dist < 4.4:
				wake()
		"wake":
			if timer <= 0.0:
				mode = "run"
		"run":
			if not aware or off.length() > home_radius + 4.0:
				var back := home - global_position
				back.y = 0.0
				move = back.normalized() * 2.5
				if back.length() < 1.0:
					mode = "asleep"
			else:
				move = to.normalized() * 4.7
				if dist < 1.35:
					mode = "swell"
					timer = 0.55
					main.play_sfx("tick")
		"swell":
			if timer <= 0.0:
				burst()
				return
	if move.length() > 0.1:
		face = move.normalized()
	velocity.x = move_toward(velocity.x, move.x + pull.x, 30.0 * delta)
	velocity.z = move_toward(velocity.z, move.z + pull.z, 30.0 * delta)
	pull = pull.move_toward(Vector3.ZERO, 40.0 * delta)
	main.might.step(self)
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(10.0 * delta, 0.0, 1.0)) if mode != "asleep" else visual.rotation.y
	_pose(delta)
	if global_position.y < -3.0:
		_die(false)


func wake() -> void:
	mode = "wake"
	timer = 0.35
	velocity.y = 5.0
	face = (player.global_position - global_position) * Vector3(1, 0, 1)
	face = face.normalized() if face.length() > 0.1 else Vector3.BACK
	main.play_sfx("pop")


func _pose(delta: float) -> void:
	var pace := Vector2(velocity.x, velocity.z).length()
	var go := clampf(pace / 4.0, 0.0, 1.0)
	stride += delta * (6.0 + pace * 2.6) * (1.0 if go > 0.05 else 0.0)
	var s := sin(stride)
	var hide := mode == "asleep"
	var sink := -0.30 if hide else 0.0
	visual.position.y = lerpf(visual.position.y, sink, clampf(16.0 * delta, 0.0, 1.0))
	rig.joint("leg_l").rotation.x = s * 0.95 * go
	rig.joint("leg_r").rotation.x = -s * 0.95 * go
	rig.joint("arm_l").rotation = Vector3(-s * 1.1 * go, 0, -0.25 - 0.9 * go)
	rig.joint("arm_r").rotation = Vector3(s * 1.1 * go, 0, 0.25 + 0.9 * go)
	rig.joint("body").rotation = Vector3(-0.18 * go, 0, 0.10 * s * go)
	rig.joint("body").position.y = 0.26 + 0.05 * absf(s) * go
	rig.joint("cap").rotation = Vector3(0.10 * sin(t * 1.4) + 0.18 * absf(s) * go, 0, 0.07 * sin(t * 1.1))
	var puff := 0.0
	if mode == "swell":
		puff = clampf(1.0 - timer / 0.55, 0.0, 1.0)
	var wob := 1.0 + puff * 0.55 + (0.05 * sin(t * 40.0) if puff > 0.0 else 0.0)
	rig.joint("cap").scale = Vector3.ONE * wob
	rig.mat.set_shader_parameter("flash", Color(1.0, 0.9, 0.5, puff * 0.7) if puff > 0.0 else Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)))
	rig.pose()


func burst() -> void:
	## Spore cloud: hurts whoever is close, then hangs in the air.
	if dead:
		return
	var at := global_position + Vector3.UP * 0.6
	puff_cloud(main, at)
	var d: Vector3 = player.global_position + Vector3.UP * 0.8 - at
	if d.length() < 2.3:
		player.take_damage(1, Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.05 else Vector3.FORWARD)
	_die(false)


static func puff_cloud(root: Node, at: Vector3) -> void:
	root.play_sfx("pop")
	root.spawn_burst(at, Color(0.98, 0.80, 0.42), 14, 0.12)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.9
	p.amount = 16
	p.lifetime = 1.5
	p.spread = 180.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.8
	p.damping_min = 2.5
	p.damping_max = 4.0
	p.gravity = Vector3(0, 0.3, 0)
	var q := QuadMesh.new()
	q.size = Vector2(1.1, 1.1)
	q.material = Toon.soft(Color(0.93, 0.74, 0.36, 0.42))
	p.mesh = q
	var c := Curve.new()
	c.add_point(Vector2(0, 0.4))
	c.add_point(Vector2(0.3, 1.0))
	c.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = c
	root.add_child(p)
	p.global_position = at
	p.emitting = true
	root.get_tree().create_timer(2.5).timeout.connect(p.queue_free)


func tripped() -> void:
	hit(Vector3.ZERO, 1)


func hit(_dir: Vector3, _dmg: int) -> void:
	if dead:
		return
	puff_cloud(main, global_position + Vector3.UP * 0.5)
	_die(true)


func _die(drop: bool) -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	remove_from_group("sporelings")
	if drop and randf() < 0.6:
		main.enemy_drop(global_position + Vector3.UP * 0.5, 0.6)
	queue_free()
