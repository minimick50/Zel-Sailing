extends Node3D
## Things in a mine you can shoot from a cart. A keg goes up and takes any bats with it; boards
## across the line come down, or you come through them.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")

var main: Node
var mine: Node3D
var kind := "keg"
var size := 1.1
var health := 1
var dead := false
var at := 0.0                  # boards: how far along the line
var body: Node3D
var t := 0.0


func _ready() -> void:
	add_to_group("hittable")
	t = randf() * 6.0
	body = Node3D.new()
	add_child(body)
	if kind == "keg":
		set_meta("hit_offset", 0.0)
		Toon.add(body, Toon.model("barrel_body"), Color(0.74, 0.22, 0.17), Vector3(0, -0.55, 0))
		Toon.add(body, Toon.model("barrel_hoops"), Color(0.25, 0.25, 0.29), Vector3(0, -0.55, 0))
		Toon.add(body, Toon.cyl(0.03, 0.03, 9.0, 5), Color(0.55, 0.45, 0.30), Vector3(0, 5.0, 0))
	else:
		size = 1.5
		health = 2
		set_meta("hit_offset", 0.9)
		var wood := Color(0.52, 0.37, 0.24)
		for q in [[0.35, -4.0], [0.95, 6.0], [1.55, -3.0]]:
			Toon.add(body, Toon.box(Vector3(2.5, 0.30, 0.09)), wood, Vector3(0, q[0], 0), Vector3(0, 0, q[1])).material_override = Toon.mat_surface(wood, 4)
		for s in [-1.0, 1.0]:
			Toon.add(body, Toon.box(Vector3(0.16, 2.0, 0.12)), wood.darkened(0.25), Vector3(s * 0.95, 0.95, 0.08))
		var warn := Toon.add(body, Toon.box(Vector3(0.7, 0.5, 0.05)), Color(0.95, 0.78, 0.22), Vector3(0, 1.0, 0.12), Vector3(0, 0, 8))
		warn.material_override = Toon.unshaded(Color(0.95, 0.78, 0.22))
		Toon.add(body, Toon.box(Vector3(0.09, 0.26, 0.06)), Color(0.12, 0.10, 0.11), Vector3(0, 1.05, 0.14), Vector3(0, 0, 8))
		Toon.add(body, Toon.box(Vector3(0.09, 0.07, 0.06)), Color(0.12, 0.10, 0.11), Vector3(0.02, 0.84, 0.14), Vector3(0, 0, 8))


func _process(delta: float) -> void:
	t += delta
	if kind == "keg":
		body.rotation = Vector3(0.10 * sin(t * 1.3), 0, 0.12 * sin(t * 1.7))


func hit(_dir: Vector3, dmg: int) -> void:
	if dead:
		return
	health -= dmg
	if health <= 0:
		burst()


func burst(rammed := false) -> void:
	dead = true
	remove_from_group("hittable")
	if kind == "keg":
		FX.fireball(main, global_position, 1.8)
		main.play_sfx("boom")
		main.shake_camera(0.3)
		mine.keg_shot(global_position)
	else:
		main.play_sfx("boom" if rammed else "clang")
		main.spawn_burst(global_position + Vector3.UP, Color(0.60, 0.44, 0.28), 26, 0.22)
	queue_free()
