extends AnimatableBody3D
## A pan of ice frozen onto the sea by the Rimelock. Stand on it before it melts.

const Beasts = preload("res://scripts/beasts.gd")

var main: Node
var left := 16.0
var visual: Node3D


func _ready() -> void:
	add_to_group("floes")
	sync_to_physics = false
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 1.7
	sh.height = 0.6
	cs.shape = sh
	cs.position.y = -0.05
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	Beasts.frost(visual, "ice_floe", Vector3(0, 0.10, 0), randf() * TAU, 1.75)
	visual.scale = Vector3(0.1, 0.4, 0.1)
	var tw := create_tween()
	tw.tween_property(visual, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	left -= delta
	global_position.y = main.wave_height(global_position.x, global_position.z) + 0.12
	if left < 2.5:
		visual.scale = Vector3.ONE * maxf(left / 2.5, 0.05)
		visual.position.x = sin(left * 40.0) * 0.04
	if left <= 0.0:
		main.spawn_burst(global_position + Vector3.UP * 0.2, Color(0.8, 0.95, 1.0), 12, 0.15)
		queue_free()
