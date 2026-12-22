extends StaticBody3D
## Training dummy for practising sword combos. Never breaks.

const Beasts = preload("res://scripts/beasts.gd")

var main: Node
var size := 0.8
var wobble := 0.0
var wobble_dir := Vector3.ZERO
var body: Node3D
var hits := 0


func _ready() -> void:
	add_to_group("hittable")
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.4
	sh.height = 1.8
	cs.shape = sh
	cs.position.y = 0.9
	add_child(cs)
	body = Node3D.new()
	body.position.y = 0.5
	add_child(body)
	Beasts.piece(body, "dummy")


func hit(dir: Vector3, dmg: int) -> void:
	wobble = 1.0
	wobble_dir = dir
	hits += 1
	main.spawn_burst(global_position + Vector3.UP * 1.2, Color(1, 0.95, 0.5), 8, 0.1)
	if dmg >= 2:
		main.hud.show_message("Spin slash! Nice combo!", 1.5)


func _process(delta: float) -> void:
	wobble = move_toward(wobble, 0.0, delta * 1.5)
	var w := sin(wobble * 18.0) * wobble * 0.5
	body.rotation = Vector3(wobble_dir.z * w, 0, -wobble_dir.x * w)
