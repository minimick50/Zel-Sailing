extends Node3D
## A bell under the sea. Hit it with anything.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var level: Node3D
var id := 0
var small := false
var size := 0.9
var swing := 0.0
var rest := 0.0
var t := 0.0
var bell: Node3D
var lamp: OmniLight3D


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("quiet_bells")
	set_meta("hit_offset", -0.5)
	bell = level._piece(self, "chapel_bell", Vector3.ZERO, 0.0, 0.62 if small else 1.0)
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.82, 0.46)
	lamp.omni_range = 5.5
	lamp.light_energy = 0.8
	lamp.position = Vector3(0, -0.6, 0)
	add_child(lamp)


func ready_to_ring() -> bool:
	return rest <= 0.0


func hit(_dir: Vector3, _dmg: int) -> void:
	if swing < 0.6:
		ring(true)


func ring(minded: bool) -> void:
	swing = 1.0
	main.play_sfx("bell_small" if small else "bell")
	main.shake_camera(0.12)
	main.FX.shock_ring(main, global_position + Vector3(0, -0.6, 0), 3.0 if small else 6.0)
	if minded and rest <= 0.0:
		if not small:
			rest = 11.0
		level.on_rung(self)


func _process(delta: float) -> void:
	if not level.inside:
		return
	t += delta
	rest = maxf(rest - delta, 0.0)
	swing = maxf(swing - delta * 0.42, 0.0)
	bell.rotation.x = sin(t * 7.0) * 0.55 * swing + sin(t * 0.8 + id) * 0.03
	var lit: bool = small and level.rung.has(id)
	lamp.light_energy = lerpf(lamp.light_energy, (1.9 if lit or swing > 0.0 else 0.8) if rest <= 0.0 or small else 0.1, clampf(delta * 4.0, 0.0, 1.0))
