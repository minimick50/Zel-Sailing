extends Node3D
## A giant clam with something in it. Be quick.

const Toon = preload("res://scripts/toon.gd")

var main: Node
var level: Node3D
var id := 0
var t := 0.0
var lid: Node3D
var pearl: MeshInstance3D
var gape := 0.0
var bitten := 0.0


func _ready() -> void:
	t = id * 1.7
	level._piece(self, "clam", Vector3.ZERO, 0.0, 1.25)
	lid = Node3D.new()
	lid.position = Vector3(0, 0.02, 0.55 * 1.25)
	add_child(lid)
	level._piece(lid, "clam_lid", Vector3.ZERO, 0.0, 1.25)
	pearl = Toon.add(self, Toon.sphere(0.22, 16, 8), Color(1.0, 0.96, 0.92), Vector3(0, 0.12, -0.05), Vector3.ZERO, Vector3.ONE, false)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.95, 0.94)
	m.emission_enabled = true
	m.emission = Color(0.65, 0.55, 0.60)
	m.roughness = 0.2
	pearl.material_override = m
	pearl.visible = not main.quiet_pearls.has(id)
	var b := StaticBody3D.new()
	add_child(b)
	level._solid(b, Vector3(2.0, 0.5, 1.4), Vector3(0, -0.1, 0))


func _process(delta: float) -> void:
	if not level.inside:
		return
	t += delta
	bitten = maxf(bitten - delta, 0.0)
	var k := fmod(t, 5.2)
	var want := 1.0 if k < 2.6 else 0.0
	var was := gape
	gape = move_toward(gape, want, delta * (1.6 if want > gape else 6.0))
	lid.rotation.x = -gape * 0.95
	var d: float = main.player.global_position.distance_to(global_position + Vector3(0, 0.3, 0))
	if d > 1.75:
		return
	if pearl.visible and gape > 0.55:
		pearl.visible = false
		main.quiet_pearls.append(id)
		main.glass += 70
		main.play_sfx("pearl")
		main.spawn_burst(pearl.global_position, Color(1.0, 0.95, 0.95), 16, 0.12)
		main.hud.show_message("A pearl the size of a fist! +70 doubloons", 2.4)
		main.save_game()
	elif was > 0.4 and gape < 0.4 and want == 0.0 and bitten <= 0.0 and d < 1.35:
		bitten = 1.5
		main.play_sfx("clang")
		main.player.take_damage(1, (main.player.global_position - global_position) * Vector3(1, 0, 1), true)
