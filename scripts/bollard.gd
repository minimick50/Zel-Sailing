extends StaticBody3D
## Something to tie something to.

const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")

var main: Node


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("cleats")
	var mi := Beasts._scenery(self, "isle", DressScript.BASE, "mg_bollard", Vector3.ZERO, 0.0, 1.0, {})
	mi.visibility_range_end = 160.0
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 0.32
	c.height = 1.05
	cs.shape = c
	cs.position.y = 0.52
	add_child(cs)


func rope_point() -> Vector3:
	return to_global(Vector3(0, 0.66, -0.24))
