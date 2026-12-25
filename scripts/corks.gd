extends Node3D
## A ring of corks on a rope, on the sea: this is the place. Every one of them rides its own bit of the swell, and so does
## anything that's been tied on.

const Toon = preload("res://scripts/toon.gd")
const APART := 0.86
const NEAR := 220.0

var main: Node
var wide := 6.0
var paints: Array = [Color(1.0, 0.76, 0.28), Color(0.90, 0.84, 0.72)]
var tied: Array = []           # buoys: {node, at}
var lines: Array = []
var many := 0
var t := 0.0


static func lay(m: Node, at: Vector3, across: float, colours := []) -> Node3D:
	var c: Node3D = load("res://scripts/corks.gd").new()
	c.main = m
	c.wide = across
	if not colours.is_empty():
		c.paints = colours
	m.add_child(c)
	c.global_position = at
	c.bob()
	return c


func _enter_tree() -> void:
	if many > 0:
		return
	many = int(wide * TAU / APART / 2.0) * 2
	for k in 2:
		var cork := CapsuleMesh.new()
		cork.radius = 0.19
		cork.height = 0.66
		cork.radial_segments = 20
		cork.rings = 8
		var line := MultiMesh.new()
		line.transform_format = MultiMesh.TRANSFORM_3D
		line.mesh = cork
		line.instance_count = many / 2
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = line
		# A bit of their own light, so you can find them after dark.
		mi.material_override = Toon.mat(paints[k], Color(paints[k].r * 0.42, paints[k].g * 0.34, paints[k].b * 0.14) if k == 0 else Color(0.10, 0.08, 0.05))
		mi.custom_aabb = AABB(Vector3(-wide - 1.0, -3.0, -wide - 1.0), Vector3(wide * 2.0 + 2.0, 6.0, wide * 2.0 + 2.0))
		add_child(mi)
		lines.append(line)


func tie(n: Node3D, angle: float) -> void:
	var at := Vector3(cos(angle), 0, sin(angle)) * wide
	n.position = at
	add_child(n)
	tied.append({"node": n, "at": at})


func _process(delta: float) -> void:
	t += delta
	if global_position.distance_squared_to(main.player.global_position) < NEAR * NEAR:
		bob()


func bob() -> void:
	var here := global_position
	for i in many:
		var a := i * TAU / many
		var out := Vector3(cos(a), 0, sin(a))
		var along := Vector3(-out.z, 0, out.x)
		var p := out * wide
		var q := p + along * 0.5
		var h: float = main.wave_height(here.x + p.x, here.z + p.z)
		var up := Vector3(along.x, (main.wave_height(here.x + q.x, here.z + q.z) - h) * 2.0, along.z).normalized()
		lines[i % 2].set_instance_transform(i / 2, Transform3D(Basis(out, up, out.cross(up)), p + Vector3(0, h + 0.05, 0)))
	for b in tied:
		b.node.position.y = main.wave_height(here.x + b.at.x, here.z + b.at.z)
		b.node.rotation = Vector3(0.07 * sin(t * 1.3 + b.at.x), 0, 0.08 * sin(t * 1.0 + b.at.z))
