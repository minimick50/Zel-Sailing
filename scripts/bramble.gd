extends StaticBody3D
## A thick bush of thorny vines. Swords bounce off; it wants fire, and a rope from the nearest one will do.

const Toon = preload("res://scripts/toon.gd")
const BoatScript = preload("res://scripts/boat.gd")

var main: Node
var bramble_id := ""
var radius := 2.4
var size := 1.6
var burning := false
var warned := false
var bush: MeshInstance3D
var mat: ShaderMaterial


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	add_to_group("hittable")
	add_to_group("cleats")
	add_to_group("brambles")
	set_meta("hit_offset", 1.1)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 3.0
	cs.shape = shape
	cs.position.y = 1.5
	add_child(cs)
	mat = BoatScript.paint({0: Color(0.40, 0.24, 0.22), 1: Color(0.30, 0.43, 0.20), 8: Color(0.88, 0.80, 0.62), 5: Color(0.20, 0.12, 0.26), 10: Color(0.62, 0.12, 0.22)}).duplicate()
	bush = MeshInstance3D.new()
	bush.mesh = Toon.model("bramble")
	bush.material_override = mat
	bush.rotation.y = float(hash(bramble_id) % 628) * 0.01
	bush.scale = Vector3.ONE * radius / 2.4
	add_child(bush)


func hit(_dir: Vector3, _dmg: int) -> void:
	if burning:
		return
	var shot = main.hitting_shot
	if shot != null and "aflame" in shot and shot.aflame:
		burn()
		return
	main.spawn_burst(global_position + Vector3.UP * 1.2, Color(0.4, 0.5, 0.25), 6, 0.08)
	if not warned:
		warned = true
		main.hud.show_message("The thorns are too thick to cut. If only they'd burn. There's a fire over there, and you've got a rope.", 2.5)


func rope_point() -> Vector3:
	return global_position + Vector3.UP * 1.2


func can_rope() -> bool:
	return not burning


func light_up() -> void:
	if not burning:
		burn()


func burn() -> void:
	burning = true
	remove_from_group("hittable")
	remove_from_group("cleats")
	main.play_sfx("wind")
	if not main.brambles_burnt.has(bramble_id):
		main.brambles_burnt.append(bramble_id)
		main.save_game()
	var fire := CPUParticles3D.new()
	fire.amount = 44
	fire.lifetime = 0.8
	fire.position.y = 1.0
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	fire.emission_box_extents = Vector3(radius * 0.8, 1.0, radius * 0.8)
	fire.direction = Vector3.UP
	fire.spread = 20.0
	fire.gravity = Vector3(0, 3.0, 0)
	fire.initial_velocity_min = 0.8
	fire.initial_velocity_max = 2.0
	fire.scale_amount_min = 0.8
	fire.scale_amount_max = 1.6
	fire.mesh = Toon.fire(0.8)
	add_child(fire)
	var tw := create_tween()
	tw.tween_interval(0.9)
	tw.tween_callback(func(): collision_layer = 0)
	# It goes up all at once, blackens, and falls in on itself.
	var glow := create_tween()
	glow.tween_method(func(k: float): mat.set_shader_parameter("emission_color", Color(1.0, 0.42, 0.12, k)), 0.0, 1.1, 0.5)
	glow.tween_method(func(k: float): mat.set_shader_parameter("emission_color", Color(0.75, 0.16, 0.05, k)), 1.1, 0.35, 1.0)
	tw.parallel().tween_property(bush, "scale", Vector3(bush.scale.x * 1.04, 0.03, bush.scale.z * 1.04), 1.2).set_delay(0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func(): fire.emitting = false)
	tw.tween_interval(1.0)
	tw.tween_callback(queue_free)
