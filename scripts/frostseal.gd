extends StaticBody3D
## A rune stone gripped by ice. Break the ice away to wake its rune.

const Beasts = preload("res://scripts/beasts.gd")

var main: Node
var seal_id := ""
var size := 1.2
var hp := 5
var hurt := 0.0
var ice: Node3D
var stone: MeshInstance3D
var lamp: OmniLight3D
var broken := false


func _ready() -> void:
	add_to_group("hittable")
	set_meta("hit_offset", 1.0)
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.75
	sh.height = 2.4
	cs.shape = sh
	cs.position.y = 1.2
	add_child(cs)
	stone = Beasts.frost(self, "rune_stone", Vector3.ZERO, 0.0, 1.2, {5: Color(0.20, 0.30, 0.36)})
	ice = Beasts.frost(self, "seal_ice", Vector3.ZERO, 0.0, 1.35)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(0.5, 0.9, 1.0)
	lamp.omni_range = 7.0
	lamp.light_energy = 0.0
	lamp.position = Vector3(0, 1.4, -0.8)
	add_child(lamp)
	if broken:
		_wake(false)


func _process(delta: float) -> void:
	hurt = maxf(hurt - delta, 0.0)
	if ice:
		ice.position.x = sin(hurt * 80.0) * hurt * 0.2


func hit(_dir: Vector3, dmg: int) -> void:
	if broken or hurt > 0.15:
		return
	var shot = main.hitting_shot
	hp -= dmg + (4 if shot != null and "aflame" in shot and shot.aflame else 0)
	hurt = 0.3
	main.play_sfx("clang")
	main.spawn_burst(global_position + Vector3.UP * 1.2, Color(0.75, 0.94, 1.0), 12, 0.16)
	if hp <= 0:
		_wake(true)
		main.rimehold.on_seal(seal_id)
	else:
		ice.scale = Vector3(1.35, 1.35 * (0.55 + 0.09 * hp), 1.35)


func _wake(fresh: bool) -> void:
	broken = true
	remove_from_group("hittable")
	if ice:
		ice.queue_free()
		ice = null
	(stone.material_override as ShaderMaterial).set_shader_parameter("pal", _lit())
	lamp.light_energy = 1.3
	if fresh:
		main.spawn_burst(global_position + Vector3.UP * 1.0, Color(0.7, 0.95, 1.0), 40, 0.25)
		main.play_sfx("pearl")


func _lit() -> PackedColorArray:
	var c := PackedColorArray()
	for i in 16:
		c.append(Beasts.FROST[i])
	return c
