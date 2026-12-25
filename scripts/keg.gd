extends StaticBody3D
## A keg of Redsail powder. Hit it, set light to it, or shove somebody into it, and then be elsewhere.
## You can shove the keg, too. You can put a rope on it.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const BLAST := 4.0

var main: Node
var size := 0.7
var fuse := -1.0
var gone := false
var skin: ShaderMaterial
var spark: CPUParticles3D
var home := Vector3.ZERO


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("loose")
	add_to_group("kegs")
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = 0.4
	c.height = 0.95
	cs.shape = c
	cs.position.y = 0.48
	add_child(cs)
	rotation.y = randf() * TAU
	var red := Color(0.52, 0.16, 0.13)
	var b := Toon.add(self, Toon.model("barrel_body"), red, Vector3(0, 0.48, 0), Vector3.ZERO, Vector3(0.82, 0.96, 0.82))
	skin = Toon.mat_unique(red)
	b.material_override = skin
	Toon.add(self, Toon.model("barrel_hoops"), Color(0.25, 0.24, 0.26), Vector3(0, 0.48, 0), Vector3.ZERO, Vector3(0.82, 0.96, 0.82))
	Toon.add(self, Toon.cyl(0.018, 0.022, 0.22, 6), Color(0.86, 0.76, 0.52), Vector3(0.05, 1.04, 0), Vector3(0, 0, -18))


func rope_point() -> Vector3:
	return global_position + Vector3.UP * 0.95


func hit(_dir: Vector3, _dmg: int) -> void:
	light_up()


func light_up() -> void:
	if fuse >= 0.0 or gone:
		return
	fuse = 1.0
	main.play_sfx("tick")
	spark = CPUParticles3D.new()
	spark.amount = 18
	spark.lifetime = 0.3
	spark.position = Vector3(0.08, 1.15, 0)
	spark.direction = Vector3.UP
	spark.spread = 60.0
	spark.initial_velocity_min = 1.0
	spark.initial_velocity_max = 2.4
	spark.gravity = Vector3(0, -4, 0)
	var m := SphereMesh.new()
	m.radius = 0.04
	m.height = 0.08
	m.radial_segments = 5
	m.rings = 3
	m.material = Toon.unshaded(Color(1.0, 0.82, 0.35))
	spark.mesh = m
	add_child(spark)


func _process(delta: float) -> void:
	if fuse < 0.0 or gone:
		return
	var before := int(fuse * 7.0)
	fuse -= delta
	if int(fuse * 7.0) != before:
		main.play_sfx("tick")
	skin.set_shader_parameter("flash", Color(1.0, 0.7, 0.3, 0.4 + 0.4 * sin(fuse * 44.0)))
	if fuse <= 0.0:
		go_off()


func go_off() -> void:
	if gone:
		return
	gone = true
	for g in ["hittable", "loose", "kegs"]:
		remove_from_group(g)
	var at := global_position + Vector3.UP * 0.6
	FX.fireball(main, at, 2.8)
	main.play_sfx("boom")
	main.shake_camera(0.6)
	main.loud_bang(at)
	var caught := 0
	for f in get_tree().get_nodes_in_group("hittable"):
		if not is_instance_valid(f) or f == self:
			continue
		var d: Vector3 = f.global_position - at
		if d.length() > BLAST * main.works.bang():
			continue
		if f.is_in_group("kegs"):
			f.light_up()
		elif f is CharacterBody3D and f.get("dead") != true:
			if f.get("truce") == true:
				main.lease.provoke(f)
			if "hurt" in f:
				f.hurt = 0.0
			main.might.strike(f, (d * Vector3(1, 0, 1)).normalized(), 5.0 * main.works.bang(), "bomb")
			caught += 1
		elif f.has_method("blast"):
			f.blast()
	if caught >= 2:
		main.hitmarks.shout("ALL OF YOU", at + Vector3.UP * 2.0)
	main.renown.best("keg", caught)
	var you: Vector3 = main.player.global_position - at
	if you.length() < 3.0 and not main.player.in_boat:
		main.player.take_damage(2, Vector3(you.x, 0, you.z).normalized())
	queue_free()
