extends CharacterBody3D
## Rimewolf: circles with its pack, crouches, then springs. Only one leaps at a
## time. Side-step it, block it, or strike as it crouches.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")

var main: Node
var player: Node3D
var home := Vector3.ZERO
var home_radius := 9.0
var size := 1.0
var health := 3
var dead := false
var mode := "prowl"
var timer := 1.0
var face := Vector3(0, 0, -1)
var hurt := 0.0
var t := 0.0
var turn_side := 1.0
var leap_dir := Vector3.ZERO
var bitten := false
var visual: Node3D
var rig: Node3D
var stride := 0.0
var crouch := 0.0
var on_down := Callable()

static var leaper: Node3D = null


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.5
	cs.shape = sh
	cs.position.y = 0.5
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.make(visual, "rimewolf")
	rig.scale = Vector3.ONE * 1.15
	turn_side = 1.0 if randf() < 0.5 else -1.0
	timer = randf_range(1.0, 2.6)
	t = randf() * 9.0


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
	var dirp := to_p / maxf(dist, 0.01)
	var p_home: Vector3 = player.global_position - home
	p_home.y = 0.0
	var aware: bool = p_home.length() < home_radius + 3.0 and not player.in_boat and player.health > 0 and main.state == "play"
	var move := Vector3.ZERO
	match mode:
		"prowl":
			if aware:
				var side := Vector3(-dirp.z, 0, dirp.x) * turn_side
				move = side * 3.4 + dirp * clampf((dist - 5.0) * 1.2, -3.0, 4.5)
				face = _turn(face, (dirp + side * 0.5).normalized(), clampf(8.0 * delta, 0.0, 1.0))
				if timer <= 0.0:
					if dist < 8.0 and (leaper == null or not is_instance_valid(leaper) or leaper.dead):
						leaper = self
						mode = "crouch"
						timer = 0.6
						main.play_sfx("squawk")
					else:
						timer = randf_range(0.5, 1.2)
						if randf() < 0.4:
							turn_side = -turn_side
			else:
				var back := home - global_position
				back.y = 0.0
				if back.length() > 4.0:
					move = back.normalized() * 2.2
					face = _turn(face, back.normalized(), clampf(5.0 * delta, 0.0, 1.0))
				timer = maxf(timer, 0.8)
		"crouch":
			face = _turn(face, dirp, clampf(10.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				mode = "leap"
				timer = 0.55
				bitten = false
				leap_dir = face
				velocity = leap_dir * clampf(dist * 2.3, 8.0, 15.0) + Vector3.UP * 5.2
				main.play_sfx("swing")
		"leap":
			move = Vector3(velocity.x, 0, velocity.z)
			if not bitten and dist < 1.35 and absf(player.global_position.y - global_position.y) < 1.4:
				bitten = true
				if player.take_damage(1, leap_dir):
					# Blocked: it tumbles off the shield.
					velocity = -leap_dir * 6.0 + Vector3.UP * 4.0
					_recover(1.7)
			if mode == "leap" and timer <= 0.0 and is_on_floor():
				_recover(0.9)
		"recover":
			if timer <= 0.0:
				mode = "prowl"
				timer = randf_range(1.0, 2.2)
	if mode == "prowl" and hurt <= 0.0:
		velocity.x = move_toward(velocity.x, move.x, 26.0 * delta)
		velocity.z = move_toward(velocity.z, move.z, 26.0 * delta)
	elif mode != "leap":
		velocity.x = move_toward(velocity.x, 0.0, 16.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 16.0 * delta)
	move_and_slide()
	var off := global_position - home
	off.y = 0.0
	if off.length() > home_radius:
		global_position -= off.normalized() * (off.length() - home_radius)
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(12.0 * delta, 0.0, 1.0))
	_pose(delta)
	var col := Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0))
	if mode == "crouch" and hurt <= 0.0:
		col = Color(1, 0.35, 0.25, 0.25 + 0.25 * sin(t * 30.0))
	rig.mat.set_shader_parameter("flash", col)
	if global_position.y < -4.0:
		_die(false)


func _recover(time: float) -> void:
	mode = "recover"
	timer = time
	if leaper == self:
		leaper = null


func _pose(delta: float) -> void:
	var pace := Vector2(velocity.x, velocity.z).length()
	var go := clampf(pace / 5.0, 0.0, 1.0)
	stride += delta * (4.0 + pace * 1.9) if go > 0.05 else 0.0
	var ease := clampf(14.0 * delta, 0.0, 1.0)
	crouch = lerpf(crouch, 1.0 if mode == "crouch" else (0.35 if mode == "recover" else 0.0), ease)
	var air := mode == "leap"
	for side in ["l", "r"]:
		var ph := stride + (0.0 if side == "l" else PI)
		var f := sin(ph) * 0.62 * go + 0.55 * crouch
		var fk := -maxf(cos(ph), 0.0) * 0.9 * go - 0.95 * crouch
		var h := sin(ph + PI * 0.9) * 0.62 * go - 0.55 * crouch
		var hk := maxf(cos(ph + PI * 0.9), 0.0) * 0.7 * go + 0.85 * crouch
		if air:
			f = 1.15; fk = -0.25; h = -0.95; hk = 0.15
		rig.joint("fore_" + side).rotation.x = lerpf(rig.joint("fore_" + side).rotation.x, f, ease)
		rig.joint("paw_" + side).rotation.x = lerpf(rig.joint("paw_" + side).rotation.x, fk, ease)
		rig.joint("hind_" + side).rotation.x = lerpf(rig.joint("hind_" + side).rotation.x, h, ease)
		rig.joint("hock_" + side).rotation.x = lerpf(rig.joint("hock_" + side).rotation.x, hk, ease)
	rig.joint("body").position.y = 0.62 + 0.04 * absf(sin(stride)) * go - 0.17 * crouch
	rig.joint("body").rotation.x = lerpf(rig.joint("body").rotation.x, 0.22 if air else -0.10 * crouch, ease)
	rig.joint("head").rotation = Vector3(lerpf(rig.joint("head").rotation.x, 0.10 if air else 0.25 * crouch + 0.05 * sin(t * 1.7), ease), 0.15 * sin(t * 0.8) * (1.0 - go), 0)
	rig.joint("jaw").rotation.x = lerpf(rig.joint("jaw").rotation.x, -0.75 if air else (-0.35 if mode == "crouch" else -0.06), ease)
	rig.joint("tail").rotation = Vector3(0.25 * go + 0.4 * crouch, 0.30 * sin(t * 3.0) * (1.0 - go * 0.5), 0)
	rig.joint("tail2").rotation.y = 0.35 * sin(t * 3.0 - 0.8)
	rig.pose()


func counter_window() -> bool:
	return not dead and mode in ["crouch", "leap"]


func counter_hit(dir: Vector3, dmg: int) -> void:
	hurt = 0.0
	hit(dir, dmg)
	if not dead:
		_recover(1.6)


func grapple_stun() -> void:
	_recover(1.5)
	hurt = 0.3


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	health -= dmg
	hurt = 0.35
	velocity = dir * 7.0 + Vector3.UP * 3.5
	main.spawn_burst(global_position + Vector3.UP * 0.7, Color(0.85, 0.95, 1.0), 10, 0.12)
	if mode in ["crouch", "leap"]:
		_recover(0.8)
	if health <= 0:
		_die(true)


func _die(drop: bool) -> void:
	if dead:
		return
	dead = true
	if leaper == self:
		leaper = null
	remove_from_group("hittable")
	remove_from_group("enemies")
	main.spawn_burst(global_position + Vector3.UP * 0.6, Color(0.75, 0.92, 1.0), 26, 0.2)
	if drop:
		main.enemy_drop(global_position + Vector3.UP * 0.6, 1.0)
	main.play_sfx("pop")
	if on_down.is_valid():
		on_down.call()
	var tw := create_tween()
	tw.tween_property(visual, "scale", Vector3(1.4, 0.1, 1.4), 0.15)
	tw.tween_callback(queue_free)


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	if from.dot(to) > 0.9995:
		return to.normalized()
	if from.dot(to) < -0.999:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, w).normalized()
