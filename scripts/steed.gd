extends Node3D
## The Laird, with somebody on him.

const Beasts = preload("res://scripts/beasts.gd")
const GoatScript = preload("res://scripts/goat.gd")
const SCALE := 1.32

var stride := 0.0
var t := 0.0
var low := 0.0
var rig: Node3D


func _ready() -> void:
	rig = Beasts.make(self, "laird")
	rig.scale = Vector3.ONE * SCALE


func ride(delta: float, pace: float, down: bool, butting: bool) -> void:
	t += delta
	GoatScript.pose(rig, delta, self, pace * 0.72, down, 0.60)
	low = move_toward(low, 1.0 if butting else 0.0, delta * 8.0)
	if low > 0.0:
		rig.joint("head").rotation.x -= 0.95 * low
		rig.pose()


func go_through(main: Node, way: Vector3) -> void:
	## On his own, at something, and out the other side.
	var hit: Array = []
	var left := 1.7
	while left > 0.0 and is_inside_tree():
		var delta := get_physics_process_delta_time()
		left -= delta
		global_position += way * 21.0 * delta
		var ray := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 3.0, global_position + Vector3.DOWN * 5.0, 1))
		if not ray.is_empty():
			global_position.y = lerpf(global_position.y, ray.position.y, 0.4)
		ride(delta, 15.0, true, true)
		for e in get_tree().get_nodes_in_group("hittable"):
			var d: Vector3 = e.global_position - global_position
			if hit.has(e) or absf(d.y) > 2.5 * e.size or Vector2(d.x, d.z).length() > 1.7 + e.size * 0.6:
				continue
			hit.append(e)
			main.might.strike(e, way, 11.0 * main.renown.blade_mult(), "charged")
			if e.is_in_group("enemies"):
				main.play_sfx("boom")
				main.shake_camera(0.4)
		await get_tree().physics_frame
	if is_inside_tree():
		main.spawn_burst(global_position + Vector3.UP * 0.8, Color(0.86, 0.82, 0.72), 22, 0.2)
		queue_free()


func bob() -> float:
	## How far up he's got you, this instant.
	return 0.07 * absf(sin(stride))
