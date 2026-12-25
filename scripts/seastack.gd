extends StaticBody3D
## A cracked sea stack. Only a cannonball can break it, spilling the treasure inside.
## Models come from tools/blender/make_hazards.py, one unit to four metres.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DivebirdScript = preload("res://scripts/divebird.gd")
const RING_SHADER = preload("res://shaders/foam_ring.gdshader")

const UNIT := 4.0
const PIECES := 6
# 0 limestone, 1 wet foot, 2 grass, 3 weed, 4 fresh rock, 9 glow, 12 barnacle, 15 white.
const PAINT := {0: Color(0.70, 0.67, 0.60), 1: Color(0.36, 0.36, 0.36), 2: Color(0.47, 0.62, 0.30), 3: Color(0.19, 0.31, 0.17), 4: Color(0.82, 0.78, 0.70),
	9: Color(1.0, 0.58, 0.16, 2.0), 12: Color(0.80, 0.77, 0.70), 15: Color(0.93, 0.93, 0.90)}
const NESTS := {"stack_a": Vector3(0.22, 2.355, -0.10), "stack_b": Vector3(0.0, 1.90, 0.06)}

var main: Node
var stack_id := ""
var size := 2.6
var hp := 2
var hinted := false
var visual: Node3D
var mat: ShaderMaterial
var foam: ShaderMaterial
var shape: CylinderShape3D
var hurt := 0.0
var kind := "stack_a"
var broken := false
var gull: Node3D
var gull_away := -1.0
var t := randf() * 9.0


func _ready() -> void:
	collision_layer = 1 | 2
	collision_mask = 0
	var cs := CollisionShape3D.new()
	shape = CylinderShape3D.new()
	shape.radius = 2.4
	shape.height = 12.0
	cs.shape = shape
	cs.position.y = 2.0
	add_child(cs)
	var n := int(stack_id.get_slice("_", 1))
	kind = "stack_b" if n % 2 == 1 else "stack_a"
	visual = Node3D.new()
	visual.rotation.y = 0.6 + n * 1.9
	add_child(visual)
	mat = _paint(2.0)
	_surf()
	if broken:
		_leave_stump()
		return
	add_to_group("hittable")
	_rock(kind, Vector3.ZERO)
	_nest(NESTS[kind] * UNIT)


static func _paint(glow: float) -> ShaderMaterial:
	var m := Toon.mat_pal(_colors(glow))
	m.set_shader_parameter("surface", 3)
	m.set_shader_parameter("grain", 0.10)
	return m


static func _colors(glow: float) -> Array:
	var cols: Array = []
	for i in 16:
		var c: Color = PAINT.get(i, PAINT[0])
		cols.append(Color(c.r, c.g, c.b, glow) if i == 9 else c)
	return cols


func _rock(model_name: String, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.model(model_name)
	mi.material_override = mat
	mi.scale = Vector3.ONE * UNIT
	mi.position = pos
	visual.add_child(mi)
	return mi


func _surf() -> void:
	foam = ShaderMaterial.new()
	foam.shader = RING_SHADER
	foam.set_shader_parameter("noise_tex", preload("res://shaders/sea_noise.png"))
	foam.set_shader_parameter("inner", 0.50)
	foam.set_shader_parameter("shore_seed", float(stack_id.hash() % 100))
	foam.set_shader_parameter("shore_jit", 0.05)
	var pm := PlaneMesh.new()
	pm.size = Vector2(11.0, 11.0)
	pm.subdivide_width = 10
	pm.subdivide_depth = 10
	var ring := MeshInstance3D.new()
	ring.mesh = pm
	ring.material_override = foam
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visibility_range_end = 220.0
	add_child(ring)


func _nest(at: Vector3) -> void:
	var nest := Beasts._scenery(visual, "stack_nest", Beasts.BASE, "gull_nest", at, 0.7, 1.5, {13: Color(0.80, 0.66, 0.40), 12: Color(0.86, 0.90, 0.92)})
	nest.visibility_range_end = 120.0
	gull = Node3D.new()
	gull.position = at + Vector3(0, 0.42, 0)
	gull.rotation.y = 2.4
	visual.add_child(gull)
	var g := Beasts.make(gull, "divebird", {0: Color(0.93, 0.95, 0.97), 1: Color(0.97, 0.97, 0.96), 2: Color(0.62, 0.68, 0.76), 8: Color(1.0, 0.72, 0.22)})
	g.scale = Vector3.ONE * 1.1
	g.name = "Rig"
	DivebirdScript.pose_bird(g, -0.35, 1.0, 0.8, 0.0, 0.0)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_squared_to(global_position) > 60000.0:
		return
	t += delta
	foam.set_shader_parameter("t", main.time)
	foam.set_shader_parameter("squall", main.squall_vec)
	if broken:
		return
	# The cracks breathe; once hit, the light inside is trying to get out.
	var beat := 0.5 + 0.5 * sin(t * (1.6 if hp > 1 else 5.0))
	mat.set_shader_parameter("pal", PackedColorArray(_colors(lerpf(1.25, 1.75, beat) if hp > 1 else lerpf(1.9, 3.2, beat))))
	if hurt > 0.0:
		hurt = maxf(hurt - delta, 0.0)
		mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 2.0, 0.0, 0.7)))
		visual.position.x = sin(hurt * 80.0) * hurt * 0.4
	if gull_away >= 0.0:
		_fly_off(delta)


func _fly_off(delta: float) -> void:
	gull_away += delta
	if gull_away > 9.0:
		gull.queue_free()
		gull_away = -1.0
		return
	gull.position += gull.basis * Vector3(0.6 * sin(gull_away), 1.6, -5.5) * delta
	gull.rotation.y += delta * 0.35
	DivebirdScript.pose_bird(gull.get_node("Rig"), sin(gull_away * 11.0) * 0.75, 0.0, 0.0, 0.4 if gull_away < 1.0 else 0.0, gull_away)


func hit(_dir: Vector3, dmg: int) -> void:
	if dmg < 3:
		if not hinted:
			hinted = true
			main.hud.show_message("The rock is cracked... a cannonball might break it!", 2.5)
		main.play_sfx("tick")
		return
	hp -= 1
	hurt = 0.4
	if gull_away < 0.0 and is_instance_valid(gull):
		gull_away = 0.0
	main.shake_camera(0.3)
	main.spawn_burst(global_position + Vector3.UP * 2.5, Color(0.7, 0.66, 0.6), 24, 0.3)
	FX.sparks(main, global_position + Vector3.UP * 3.5, Color(1.0, 0.66, 0.25), 26, 0.12)
	_spit_chunks(4 if hp > 0 else 9)
	if hp <= 0:
		_crumble()


func _spit_chunks(n: int) -> void:
	for i in n:
		var a := randf() * TAU
		var from := global_position + Vector3(cos(a) * 2.0, randf_range(1.5, 7.5), sin(a) * 2.0)
		var s := randf_range(0.25, 0.6)
		var mi := MeshInstance3D.new()
		mi.mesh = Toon.model("rock_" + "abcd"[i % 4])
		mi.material_override = Toon.mat(PAINT[0].darkened(0.12 * (i % 3)))
		mi.scale = Vector3.ONE * s
		main.add_child(mi)
		mi.global_position = from
		_arc(mi, from, Vector3(cos(a), 0, sin(a)) * randf_range(2.5, 7.0), randf_range(1.0, 3.0), s * 1.6)


func _arc(mi: Node3D, from: Vector3, out: Vector3, up: float, splash: float, wait := 0.0) -> void:
	## Throw a lump of rock clear; it goes into the sea with a splash.
	var fall := sqrt(2.0 * (from.y + up + 1.0) / 14.0)
	var rise := sqrt(2.0 * up / 14.0)
	var time := rise + fall
	var spin := Vector3(randf_range(-3, 3), randf_range(-2, 2), randf_range(-3, 3))
	var rot0 := mi.rotation
	var wet := [false]
	var tw := mi.create_tween()
	tw.tween_interval(wait + 0.001)
	tw.tween_method(func(s: float):
		var p := from + out * (s / time)
		p.y = from.y + sqrt(2.0 * up * 14.0) * s - 7.0 * s * s
		mi.global_position = p
		mi.rotation = rot0 + spin * s
		if not wet[0] and p.y < main.wave_height(p.x, p.z):
			wet[0] = true
			FX.splash(main, Vector3(p.x, main.wave_height(p.x, p.z), p.z), splash, 14)
		, 0.0, time * 1.25, time * 1.25)
	tw.tween_callback(mi.queue_free)


func _crumble() -> void:
	remove_from_group("hittable")
	broken = true
	main.play_sfx("boom")
	main.play_sfx("win")
	main.on_stack_broken(self)
	for c in visual.get_children():
		if c != gull:
			c.queue_free()
	if is_instance_valid(gull):
		gull.queue_free()
	visual.position.x = 0.0
	mat = _paint(1.0)
	_leave_stump()
	for i in range(1, PIECES):
		var mesh: Mesh = Toon.model("%s_%d" % [kind, i])
		var at: Vector3 = _centres(kind)[i] * UNIT
		var mi := _rock("%s_%d" % [kind, i], at)
		mi.mesh = mesh
		var from := mi.global_position
		var rot := mi.global_rotation
		mi.reparent(main)
		mi.global_rotation = rot
		var out := Vector3(from.x - global_position.x, 0, from.z - global_position.z)
		out = (out.normalized() if out.length() > 0.2 else Vector3.RIGHT.rotated(Vector3.UP, i * 1.3)) * randf_range(3.5, 5.5)
		_arc(mi, from, out, randf_range(0.2, 0.9), 3.2, 0.06 * i)
	for i in 4:
		main.spawn_burst(global_position + Vector3(randf_range(-2, 2), randf_range(0.5, 6), randf_range(-2, 2)), Color(0.6, 0.56, 0.52), 20, 0.42)
	FX.treasure(main, global_position + Vector3.UP * 2.2)
	FX.splash(main, global_position, 5.0, 26)


static func _centres(k: String) -> Array:
	## Where each broken piece sits, as in make_hazards.py.
	if k == "stack_b":
		return [Vector3.ZERO, Vector3(-0.50, 0.84, -0.12), Vector3(0.30, 0.86, -0.14), Vector3(0.0, 1.00, 0.22), Vector3(-0.16, 1.66, -0.06), Vector3(0.32, 1.60, 0.12)]
	return [Vector3.ZERO, Vector3(-0.22, 0.95, 0.10), Vector3(0.30, 0.86, -0.12), Vector3(0.12, 1.50, 0.12), Vector3(0.02, 2.05, -0.22), Vector3(0.44, 2.05, 0.10)]


func _leave_stump() -> void:
	## A jagged tooth is all that is left, now and in later sessions.
	_rock(kind + "_0", Vector3.ZERO)
	shape.height = 6.0
	(get_child(0) as Node3D).position.y = -1.6
