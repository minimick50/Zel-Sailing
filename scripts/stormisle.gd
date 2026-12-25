extends Node3D
## How Storm Isle looks: a ring of leaning basalt bound in chain, with lightning
## rods, burnt ground, rain pools and the wreck of the last ship to try it.
## Everything here is scenery; main keeps the collision.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const Bolt = preload("res://scripts/bolt.gd")
const StormSkyScript = preload("res://scripts/stormsky.gd")
const FLOOR_SHADER = preload("res://shaders/storm_floor.gdshader")
const PUDDLE_SHADER = preload("res://shaders/puddle.gdshader")

const LOOK := {"sand": Color(0.25, 0.25, 0.30), "earth": Color(0.20, 0.19, 0.24), "grass": Color(0.37, 0.34, 0.42), "rock": Color(0.21, 0.21, 0.26), "snow": false}
const STONE := {1: Color(0.27, 0.27, 0.34), 3: Color(0.36, 0.29, 0.25), 4: Color(0.22, 0.17, 0.16), 5: Color(0.60, 0.92, 1.0, 1.9), 7: Color(0.44, 0.24, 0.16), 11: Color(0.33, 0.34, 0.40), 12: Color(0.62, 0.57, 0.54), 13: Color(0.42, 0.36, 0.30)}
const KINDS := ["a", "b", "stub", "a", "b", "a", "stub", "b", "a", "stub"]

var main: Node
var stormy := true
var sky: Node3D
var rods: Array[Vector3] = []
var pool_mat: ShaderMaterial
var floor_mat: ShaderMaterial
var live := 0.0                # lightning in the floor
var raging := false
var arc_timer := 0.0


func _ready() -> void:
	add_to_group("storm_isle")
	var g := RandomNumberGenerator.new()
	g.seed = 41
	# Over the ten boulders main lays round the arena.
	for i in 10:
		var a := i * TAU / 10.0
		var out := Vector3(cos(a), 0, sin(a))
		var p := out * 11.7 + Vector3(0, 1.75, 0)
		var kind: String = KINDS[i]
		var s := g.randf_range(2.25, 2.95) if kind != "stub" else g.randf_range(2.1, 2.5)
		var mi := _put("storm_stub" if kind == "stub" else "storm_spire_" + kind, p, g.randf() * TAU, s)
		var lean := deg_to_rad(g.randf_range(7.0, 15.0)) * (1.0 if i % 3 else -0.5)
		var tip := Vector3(-out.z, 0, out.x).rotated(Vector3.UP, g.randf_range(-0.7, 0.7))
		mi.basis = Basis(tip, -lean) * mi.basis
		if kind != "stub":
			rods.append(mi.transform * Vector3(0.02, 3.17, 0))
	for k in 5:
		var a := 0.35 + k * TAU / 5.0
		var p := Vector3(cos(a) * 14.2, 0.68, sin(a) * 14.2)
		_put("char_tree", p, g.randf() * TAU, g.randf_range(0.9, 1.5))
	var w := deg_to_rad(52.0)
	var wreck := _put("storm_wreck", Vector3(cos(w) * 17.6, 0.35, sin(w) * 17.6), PI - w, 4.0)
	wreck.rotation.z = 0.10
	_ground()
	_pools(g)
	if stormy:
		sky = StormSkyScript.new()
		sky.main = main
		sky.position = global_position + Vector3(0, StormSkyScript.HEIGHT, 0)
		main.add_child(sky)
		main.storm_clouds.append(sky)


func _put(model_name: String, pos: Vector3, yaw: float, s: float) -> MeshInstance3D:
	return Beasts._scenery(self, "storm", DressScript.BASE, model_name, pos, yaw, s, STONE)


func _ground() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(28.0, 28.0)
	floor_mat = ShaderMaterial.new()
	floor_mat.shader = FLOOR_SHADER
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = floor_mat
	mi.position.y = 1.90
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 160.0
	add_child(mi)


func _pools(g: RandomNumberGenerator) -> void:
	pool_mat = ShaderMaterial.new()
	pool_mat.shader = PUDDLE_SHADER
	var pm := PlaneMesh.new()
	pm.size = Vector2(2, 2)
	for q in [Vector2(4.2, 3.4), Vector2(-5.6, 1.2), Vector2(-1.5, -6.4), Vector2(6.4, -4.4), Vector2(-3.8, 6.6), Vector2(1.6, 8.3), Vector2(-8.2, -4.0)]:
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = pool_mat
		mi.position = Vector3(q.x, 1.925, q.y)
		mi.rotation.y = g.randf() * TAU
		mi.scale = Vector3(g.randf_range(1.0, 1.9), 1, g.randf_range(0.8, 1.4))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 90.0
		add_child(mi)


func rage(on: bool) -> void:
	## Phase two: the rods start talking to each other.
	raging = on


func _process(delta: float) -> void:
	var f := 0.0
	if is_instance_valid(sky):
		f = sky.flash
	pool_mat.set_shader_parameter("flash", f * 0.55)
	live = move_toward(live, 1.0 if raging and not main.boss_defeated else 0.0, delta * 0.6)
	floor_mat.set_shader_parameter("flash", f)
	floor_mat.set_shader_parameter("live", live)
	pool_mat.set_shader_parameter("sheen", Color(0.42, 0.48, 0.58) * lerpf(1.0, 0.4, main.night))
	if not raging:
		return
	if main.boss_defeated:
		raging = false
		return
	arc_timer -= delta
	if arc_timer <= 0.0:
		arc_timer = randf_range(0.35, 1.0)
		var i := randi() % rods.size()
		var a := to_global(rods[i])
		var b := to_global(rods[(i + 1) % rods.size()])
		if randf() < 0.55:
			Bolt.arc(main, a, b, {"width": 0.8, "forks": 3, "wild": 0.10, "light": 0.0})
		else:
			Bolt.arc(main, a + Vector3(randf_range(-6, 6), 24.0, randf_range(-6, 6)), a, {"width": 1.2, "forks": 4, "light": 2.5})
