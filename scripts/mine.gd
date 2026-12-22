extends Node3D
## A barrel with horns on. It doesn't care whose boat it is.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const BLAST := 5.0

var main: Node
var size := 1.4
var life := 55.0
var wake := 1.1                # it can't go off under whoever dropped it
var gone := false
var body: Node3D
var lamp: MeshInstance3D
var hot: StandardMaterial3D


static func dress(parent: Node3D, at: Vector3, s: float) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.scale = Vector3.ONE * s
	parent.add_child(n)
	Toon.add(n, Toon.model("barrel_body"), Color(0.30, 0.26, 0.30), Vector3(0, 0.55, 0), Vector3.ZERO, Vector3(1.2, 1.25, 1.2))
	Toon.add(n, Toon.model("barrel_hoops"), Color(0.80, 0.24, 0.18), Vector3(0, 0.55, 0), Vector3.ZERO, Vector3(1.2, 1.25, 1.2))
	for i in 5:
		var a := i * TAU / 5.0
		Toon.add(n, Toon.cyl(0.0, 0.11, 0.42, 7), Color(0.62, 0.64, 0.70), Vector3(cos(a) * 0.62, 0.85, sin(a) * 0.62), Vector3(0, -rad_to_deg(a), -62))
	return n


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("mines")
	set_meta("hit_offset", 0.5)
	body = dress(self, Vector3.ZERO, 1.25)
	hot = StandardMaterial3D.new()
	hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp = Toon.add(body, Toon.sphere(0.15, 10, 6), Color.WHITE, Vector3(0, 1.32, 0))
	lamp.material_override = hot


func _physics_process(delta: float) -> void:
	var at := global_position
	global_position.y = main.wave_height(at.x, at.z) - 0.35
	rotation.z = 0.16 * sin(main.time * 1.3 + at.x)
	rotation.x = 0.14 * cos(main.time * 1.1 + at.z)
	if main.state == "dialog":
		return
	life -= delta
	wake -= delta
	var d: Vector3 = main.boat.global_position - at
	d.y = 0.0
	var close: bool = d.length() < 12.0
	hot.albedo_color = Color(1.0, 0.22, 0.12) if fmod(main.time, 0.28 if close else 1.1) < (0.14 if close else 0.3) else Color(0.28, 0.06, 0.05)
	if life <= 0.0 or (wake <= 0.0 and main.player.in_boat and d.length() < 3.4):
		burst()


func hit(_dir: Vector3, _dmg: int) -> void:
	burst()


func burst() -> void:
	if gone:
		return
	gone = true
	remove_from_group("hittable")
	remove_from_group("mines")
	var at := global_position
	FX.fireball(main, at + Vector3.UP * 0.8, 3.0)
	FX.splash(main, at, 2.0, 18)
	main.play_sfx("boom")
	var d: Vector3 = main.boat.global_position - at
	d.y = 0.0
	if d.length() < BLAST and main.player.in_boat:
		main.sea_bite(d.normalized() if d.length() > 0.1 else Vector3.FORWARD)
	for m in get_tree().get_nodes_in_group("mines"):
		if is_instance_valid(m) and m.global_position.distance_to(at) < BLAST + 1.5:
			m.life = minf(m.life, 0.18)
	for s in get_tree().get_nodes_in_group("sloops"):
		if is_instance_valid(s) and not s.dead and s.global_position.distance_to(at) < BLAST + 1.0:
			main.might.strike(s, (s.global_position - at).normalized() * Vector3(1, 0, 1), 5.0, "cannon")
	queue_free()
