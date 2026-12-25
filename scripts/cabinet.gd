extends StaticBody3D
## Somebody else's business, in three drawers. It's full, so it's a very solid thing to run into.

const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")

var main: Node
var mi: MeshInstance3D
var shake := 0.0
var over := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	mi = Beasts._scenery(self, "isle", DressScript.BASE, "mg_cabinet", Vector3.ZERO, 0.0, 1.15, {11: Color(0.36, 0.42, 0.40)})
	mi.visibility_range_end = 160.0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.0, 1.9, 0.85)
	cs.shape = b
	cs.position.y = 0.95
	add_child(cs)


func rattle(hard := false) -> void:
	shake = 1.0
	if hard:
		over = 1.0
	for i in (30 if hard else 8):
		main.spawn_burst(global_position + Vector3(randf_range(-0.6, 0.6), randf_range(1.0, 2.2), randf_range(-0.6, 0.6)), Color(0.97, 0.95, 0.88), 1, 0.22)


func _process(delta: float) -> void:
	if shake > 0.0:
		shake = maxf(shake - delta * 2.0, 0.0)
		mi.rotation.z = 0.10 * shake * sin(shake * 40.0)
