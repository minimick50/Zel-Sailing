extends CharacterBody3D
## What the Spinejack, the Burrowmaw, the Hushlight and the Powder Monkey have in common:
## a body, a patch of ground it won't leave, and how it takes a blow and falls down.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const FX = preload("res://scripts/fx.gd")
const Bolt = preload("res://scripts/bolt.gd")

var main: Node
var player: CharacterBody3D
var home := Vector3.ZERO
var home_radius := 9.0
var size := 1.0
var health := 4
var dead := false
var mode := "idle"
var timer := 1.0
var hurt := 0.0
var t := 0.0
var face := Vector3(0, 0, 1)
var visual: Node3D
var rig: Node3D
var debris := Color(0.8, 0.7, 0.6)     # what flies off it


func _embody(radius: float, height: float) -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = radius
	cap.height = maxf(height, radius * 2.0)
	cs.shape = cap
	cs.position.y = cap.height * 0.5
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	t = randf() * 9.0


func keen(reach := 14.0) -> bool:
	## Is there anybody worth bothering?
	if main.let_be(self):
		return false
	var off := player.global_position - home
	return Vector2(off.x, off.z).length() < home_radius + 2.5 and absf(off.y) < 8.0 and global_position.distance_to(player.global_position) < reach and not player.in_boat and player.health > 0 and main.state == "play"


func to_player() -> Vector3:
	var d := player.global_position - global_position
	d.y = 0.0
	return d


func turn(to: Vector3, rate: float, delta: float) -> void:
	to.y = 0.0
	if to.length() < 0.05:
		return
	to = to.normalized()
	if face.dot(to) < -0.98:
		face = face.rotated(Vector3.UP, 0.2)
	face = face.slerp(to, clampf(rate * delta, 0.0, 1.0)).normalized()


func amble(speed: float) -> Vector3:
	## Nobody about: back to where it belongs.
	var back := home - global_position
	back.y = 0.0
	return back.normalized() * speed if back.length() > 2.0 else Vector3.ZERO


func tread(move: Vector3, grip: float, delta: float) -> void:
	velocity.x = move_toward(velocity.x, move.x, grip * delta)
	velocity.z = move_toward(velocity.z, move.z, grip * delta)
	velocity.y -= 24.0 * delta
	main.might.step(self)
	var off := global_position - home
	off.y = 0.0
	if off.length() > home_radius:
		global_position -= off.normalized() * (off.length() - home_radius)
	if global_position.y < -4.0:
		_die(false)


func look_along(delta: float, rate := 10.0) -> void:
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(rate * delta, 0.0, 1.0))


func glint(color := Color(1, 1, 1)) -> void:
	rig.mat.set_shader_parameter("flash", Color(color.r, color.g, color.b, clampf(hurt * 3.0, 0.0, 0.9)))


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	health -= dmg
	hurt = 0.35
	velocity = dir * 6.0 + Vector3.UP * 3.0
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3.UP * 0.6 * size, debris, 10, 0.12)
	if health <= 0:
		_die(true)


func caught(dir: Vector3, dmg: int) -> void:
	hurt = 0.0
	hit(dir, dmg)


func _die(drop: bool) -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	main.spawn_burst(global_position + Vector3.UP * 0.6 * size, debris, 24, 0.2)
	if drop:
		main.enemy_drop(global_position + Vector3.UP * 0.6, 1.2)
	main.play_sfx("pop")
	var tw := create_tween()
	tw.tween_property(visual, "scale", visual.scale * Vector3(1.4, 0.1, 1.4), 0.15)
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
