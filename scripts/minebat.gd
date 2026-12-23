extends Node3D
## A bat with somewhere to be, and it's your head. It keeps up with the cart for a bit, making up
## its mind, and then it comes in. Shoot it, or duck.

const Beasts = preload("res://scripts/beasts.gd")

var main: Node
var cart: Node3D
var size := 0.8
var health := 2
var dead := false
var side := 1.0
var t := 0.0
var wait := 2.6
var mode := "beside"           # beside, in, off
var from := Vector3.ZERO
var visual: Node3D
var rig: Node3D


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("enemies")
	add_to_group("always_awake")
	set_meta("looked", true)
	set_meta("hit_offset", 0.0)
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.piece(visual, "divebird", {0: Color(0.22, 0.17, 0.27), 1: Color(0.42, 0.32, 0.42), 2: Color(0.15, 0.11, 0.19), 8: Color(0.60, 0.40, 0.46), 5: Color(1.0, 0.50, 0.30, 1.8)})
	visual.scale = Vector3.ONE * 0.9
	global_position = _beside() + Vector3(0, 9, 0)


func _beside() -> Vector3:
	return cart.global_transform * Vector3(side * 4.2, 2.6 + 0.5 * sin(t * 3.0), -4.5 + 1.2 * sin(t * 1.7))


func _physics_process(delta: float) -> void:
	if dead:
		return
	if not is_instance_valid(cart) or not cart.going:
		queue_free()
		return
	t += delta
	wait -= delta
	var head: Vector3 = main.player.global_position + Vector3.UP * 1.35
	var was := global_position
	match mode:
		"beside":
			global_position = global_position.lerp(_beside(), clampf(5.0 * delta, 0.0, 1.0))
			if wait <= 0.0:
				mode = "in"
				from = global_position - cart.global_position
				wait = 0.75
				main.play_sfx("squawk")
		"in":
			var k := 1.0 - maxf(wait, 0.0) / 0.75
			global_position = (cart.global_position + from).lerp(head, k * k)
			if k >= 1.0:
				if cart.duck < 0.5:
					main.player.take_damage(1, cart.global_transform.basis.z, true)
					main.player.knock = Vector3.ZERO
				mode = "off"
				wait = 1.3
		"off":
			global_position = global_position.lerp(cart.global_transform * Vector3(-side * 5.0, 4.5, 2.0), clampf(4.0 * delta, 0.0, 1.0))
			if wait <= 0.0:
				side = -side
				mode = "beside"
				wait = 2.2
	var d := global_position - was
	if d.length() > 0.02:
		visual.look_at(global_position + d, Vector3.UP)
	visual.rotation.z = 0.4 * sin(t * 16.0)


func hit(_dir: Vector3, dmg: int) -> void:
	if dead:
		return
	health -= dmg
	main.spawn_burst(global_position, Color(0.8, 0.6, 0.8), 8, 0.12)
	if health <= 0:
		dead = true
		remove_from_group("hittable")
		remove_from_group("enemies")
		main.play_sfx("pop")
		main.glass += 3
		main.spawn_burst(global_position, Color(0.5, 0.35, 0.55), 18, 0.2)
		queue_free()
