extends Node3D
## Something heavy on its way down. The ring on the water is where, and how soon.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const Bolt = preload("res://scripts/bolt.gd")
const R := 4.6

var main: Node
var from := Vector3.ZERO
var to := Vector3.ZERO
var air := 2.4
var t := 0.0
var ball: Node3D
var mark: MeshInstance3D


func _ready() -> void:
	ball = Toon.add(self, Toon.sphere(0.55, 14, 8), Color(0.15, 0.15, 0.20))
	mark = Bolt.mark(main, Vector3(to.x, main.wave_height(to.x, to.z) + 0.35, to.z), R, "fire")
	global_position = from


func _physics_process(delta: float) -> void:
	if main.state == "dialog":
		return
	t += delta
	var k := clampf(t / air, 0.0, 1.0)
	var sea: float = main.wave_height(to.x, to.z)
	if is_instance_valid(mark):
		mark.global_position.y = sea + 0.35
		mark.material_override.set_shader_parameter("fill", k)
	global_position = from.lerp(Vector3(to.x, sea, to.z), k) + Vector3.UP * sin(k * PI) * 26.0
	ball.rotation.x += delta * 5.0
	if k < 1.0:
		return
	FX.fireball(main, global_position + Vector3.UP * 0.4, 2.6)
	FX.splash(main, global_position, 2.2, 22)
	main.play_sfx("boom")
	var d: Vector3 = main.boat.global_position - global_position
	d.y = 0.0
	if d.length() < R and main.player.in_boat:
		main.sea_bite(d.normalized() if d.length() > 0.1 else Vector3.FORWARD)
	elif d.length() < 30.0:
		main.shake_camera(0.25)
	queue_free()


func _exit_tree() -> void:
	if is_instance_valid(mark):
		mark.queue_free()
