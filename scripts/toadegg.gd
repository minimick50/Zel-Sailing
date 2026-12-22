extends CharacterBody3D
## A bogtoad's egg. Give it a few seconds and it's a bogtoad.

const Toon = preload("res://scripts/toon.gd")
const HATCH := 5.0

var main: Node
var home := Vector3.ZERO
var home_radius := 8.0
var color := Color(0.9, 0.5, 0.7)
var danger := 1
var size := 0.8
var health := 1
var dead := false
var t := 0.0
var visual: Node3D
var jelly: MeshInstance3D


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("enemies")
	set_meta("danger", danger)
	set_meta("looked", true)
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.4
	cs.shape = sh
	cs.position.y = 0.4
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	Toon.add(visual, Toon.sphere(0.24, 12, 7), color.darkened(0.35), Vector3(0.03, 0.42, 0.02), Vector3.ZERO, Vector3(1.0, 1.15, 1.0))
	Toon.add(visual, Toon.sphere(0.07, 8, 5), Color(1.0, 0.92, 0.5), Vector3(0.10, 0.52, -0.20)).material_override = Toon.unshaded(Color(1.0, 0.9, 0.45))
	Toon.add(visual, Toon.sphere(0.07, 8, 5), Color(1.0, 0.92, 0.5), Vector3(-0.10, 0.52, -0.20)).material_override = Toon.unshaded(Color(1.0, 0.9, 0.45))
	jelly = MeshInstance3D.new()
	jelly.mesh = Toon.sphere(0.46, 18, 10)
	var c := color.lightened(0.25)
	jelly.material_override = Toon.unshaded(Color(c.r, c.g, c.b, 0.42), true).duplicate()
	jelly.position.y = 0.42
	jelly.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(jelly)


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	velocity.y -= 24.0 * delta
	if is_on_floor():
		velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 14.0 * delta)
	move_and_slide()
	# Restless, then very restless.
	var k := clampf(t / HATCH, 0.0, 1.0)
	var w := sin(t * lerpf(5.0, 26.0, k * k)) * lerpf(0.04, 0.16, k)
	visual.scale = Vector3(1.0 + w, 1.0 - w, 1.0 + w) * lerpf(0.75, 1.1, k)
	jelly.material_override.albedo_color.a = lerpf(0.42, 0.20, k)
	if t >= HATCH:
		_gone()
		var e: Node3D = main.spawn_enemy(global_position + Vector3.UP * 0.3, home, home_radius, color, 0.8)
		e.set_meta("danger", danger)
		e.set_meta("looked", true)


func hit(_dir: Vector3, _dmg: int) -> void:
	if not dead:
		health = 0
		_gone()


func _gone() -> void:
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	main.play_sfx("splash")
	main.spawn_burst(global_position + Vector3.UP * 0.4, color.lightened(0.3), 18, 0.14)
	queue_free()
