extends Node3D
## A lit bomb somebody threw. Bat it while it's in the air and it goes back where it came
## from. Once it's down there's a moment to get out of the ring.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const Bolt = preload("res://scripts/bolt.gd")
const R := 2.2

var main: Node
var shooter: Node3D
var velocity := Vector3.ZERO
var reflected := false
var landed := false
var fuse := 0.85
var full := 0.85
var life := 5.0
var ball: Node3D
var mark: MeshInstance3D
var fizz := 0.0


func _ready() -> void:
	add_to_group("projectiles")
	full = fuse
	ball = Node3D.new()
	add_child(ball)
	Toon.add(ball, Toon.sphere(0.23, 14, 8), Color(0.15, 0.16, 0.22))
	Toon.add(ball, Toon.cyl(0.07, 0.08, 0.09, 8), Color(0.55, 0.57, 0.62), Vector3(0, 0.24, 0))
	var spark := Toon.add(ball, Toon.sphere(0.075, 8, 5), Color(1.0, 0.8, 0.3), Vector3(0.03, 0.34, 0))
	spark.material_override = Toon.unshaded(Color(1.0, 0.82, 0.35))


func reflect(dir: Vector3) -> void:
	if reflected or landed:
		return
	reflected = true
	main.play_sfx("clang")
	velocity = dir * 15.0 + Vector3.UP * 4.0
	if is_instance_valid(shooter):
		var to := shooter.global_position + Vector3.UP * 0.7 - global_position
		var flight := clampf(to.length() / 16.0, 0.25, 0.9)
		velocity = Vector3(to.x, to.y + 8.0 * flight * flight, to.z) / flight


func _physics_process(delta: float) -> void:
	life -= delta
	fizz -= delta
	if fizz <= 0.0:
		fizz = 0.09
		main.spawn_burst(global_position + Vector3.UP * 0.35, Color(1.0, 0.75, 0.3), 2, 0.05)
	if landed:
		fuse -= delta
		if is_instance_valid(mark):
			mark.material_override.set_shader_parameter("fill", clampf(1.0 - fuse / full, 0.0, 1.0))
		ball.scale = Vector3.ONE * (1.0 + 0.12 * sin(fuse * 38.0))
		if fuse <= 0.0:
			_bang()
		return
	velocity.y -= 16.0 * delta
	var from := global_position
	var to := from + velocity * delta
	ball.rotation.x += delta * 9.0
	if reflected:
		for e in get_tree().get_nodes_in_group("hittable"):
			if e.is_in_group("enemies") and (e.global_position + Vector3.UP * 0.7 - to).length() < 1.0 + 0.5 * e.size:
				global_position = to
				_bang()
				return
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	if not hit.is_empty():
		global_position = hit.position + hit.normal * 0.23
		if hit.normal.y > 0.4:
			landed = true
			mark = Bolt.mark(main, hit.position + Vector3(0, 0.07, 0), R, "fire")
			main.play_sfx("tick")
		else:
			velocity = velocity.bounce(hit.normal) * 0.4
		return
	global_position = to
	if life <= 0.0 or to.y < main.wave_height(to.x, to.z) - 0.2:
		main.spawn_burst(to, Color(0.9, 0.97, 1.0), 10, 0.14)
		queue_free()


func _bang() -> void:
	FX.fireball(main, global_position + Vector3.UP * 0.2, R)
	main.play_sfx("boom")
	main.shake_camera(0.35)
	var p: Node3D = main.player
	var d: Vector3 = p.global_position - global_position
	if Vector2(d.x, d.z).length() < R and absf(d.y) < 2.2 and not p.in_boat:
		p.take_damage(2, Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.1 else Vector3.BACK, true)
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.is_in_group("hittable") and e.global_position.distance_to(global_position) < R + 0.4:
			var away: Vector3 = (e.global_position - global_position) * Vector3(1, 0, 1)
			main.might.strike(e, away.normalized() if away.length() > 0.1 else Vector3.BACK, 4.0, "bomb")
	queue_free()


func _exit_tree() -> void:
	if is_instance_valid(mark):
		mark.queue_free()
