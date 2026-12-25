extends RigidBody3D
## It's iron, it's the size of a pig, and it's got one idea. Give it a shove.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var alley: Node3D
var size := 1.0


func _ready() -> void:
	add_to_group("loose")
	mass = 15.0
	collision_layer = 1
	collision_mask = 1
	continuous_cd = true
	linear_damp = 0.05
	angular_damp = 0.2
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.52
	cs.shape = sh
	add_child(cs)
	Toon.add(self, Toon.sphere(0.52, 22, 14), Color(0.20, 0.21, 0.25), Vector3.ZERO)
	for i in 5:
		var d := Vector3(sin(i * 2.4), cos(i * 1.7), sin(i * 4.1 + 1.0)).normalized()
		Toon.add(self, Toon.sphere(0.10, 8, 5), Color(0.12, 0.12, 0.15), d * 0.47, Vector3.ZERO, Vector3.ONE)


func shoved(dir: Vector3, hard: float) -> void:
	alley.bowled(self, dir, hard)
