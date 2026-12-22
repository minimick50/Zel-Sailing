extends Node3D
## What makes one foe worse than its cousins. Hung on a foe as "Traits". Each trait
## changes how you have to fight it, and shows: a coloured ring underfoot and motes.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const Bolt = preload("res://scripts/bolt.gd")

const TINT := {
	"iron": Color(0.72, 0.78, 0.88), "swift": Color(0.70, 1.0, 0.62), "burning": Color(1.0, 0.50, 0.16), "frost": Color(0.50, 0.88, 1.0),
	"volatile": Color(1.0, 0.32, 0.24), "brood": Color(0.80, 0.62, 1.0), "storm": Color(0.56, 1.0, 0.94), "warded": Color(1.0, 0.86, 0.44), "leech": Color(0.92, 0.28, 0.46), "giant": Color(0.90, 0.84, 0.70),
}
const SAY := {
	"iron": "Iron-hided: plain swings glance off. Spin, shoot or counter.", "swift": "Quick on its feet. Let it come to you.", "burning": "Leaves fire where it walks.",
	"frost": "The air round it slows you down.", "volatile": "Goes off when it dies. Step back.", "brood": "Calls its little ones when it's hurt.",
	"storm": "Brings lightning down on you. Keep moving.", "warded": "A ward soaks up the first few blows, and grows back.", "leech": "Mends itself whenever it hurts you.", "giant": "Bigger than it has any right to be.",
}

var main: Node
var foe: Node3D
var kinds: Array = []
var reach := 1.0
var top := 1
var ward := 0
var ward_t := 0.0
var bubble: MeshInstance3D
var ring: MeshInstance3D
var act_t := 3.0
var brooded := false
var was_hp := 0
var marks: Array = []
var ended := false


static func put(game: Node, target: Node3D, list: Array) -> Node3D:
	var t := new()
	t.name = "Traits"
	t.main = game
	t.foe = target
	t.kinds = list
	target.add_child(t)
	return t


func _ready() -> void:
	var sz: float = foe.size if "size" in foe else 1.0
	if kinds.has("giant") and not foe.has_meta("grown"):
		foe.set_meta("grown", true)
		# Toads and shellbacks are drawn from their size; the rest have to be stretched.
		if not main.might._kind(foe) in ["enemy", "shellback"]:
			foe.scale *= 1.45
		if "size" in foe:
			foe.size *= 1.45
	reach = clampf(sz, 0.7, 3.0)
	top = maxi(int(foe.get("health") if foe.get("health") != null else 1), 1)
	was_hp = main.player.health
	var tint: Color = TINT[kinds[0]]
	ring = MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.72 * reach
	tor.outer_radius = 0.86 * reach
	tor.rings = 28
	tor.ring_segments = 5
	ring.mesh = tor
	ring.material_override = Toon.unshaded(Color(tint, 0.75), true)
	ring.scale.y = 0.12
	ring.position.y = 0.06
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	for k in kinds.size():
		var p := CPUParticles3D.new()
		p.amount = 8
		p.lifetime = 1.4
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = 0.7 * reach
		p.direction = Vector3.UP
		p.spread = 25.0
		p.gravity = Vector3(0, 0.6, 0)
		p.initial_velocity_min = 0.2
		p.initial_velocity_max = 0.9
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.2
		var q := QuadMesh.new()
		q.size = Vector2(0.16, 0.16)
		q.material = Toon.soft(Color(TINT[kinds[k]], 0.9))
		p.mesh = q
		p.position.y = 0.7 * reach
		add_child(p)
	if kinds.has("warded"):
		bubble = MeshInstance3D.new()
		bubble.mesh = Toon.sphere(1.15 * reach, 18, 9)
		bubble.material_override = Toon.unshaded(Color(1.0, 0.88, 0.50, 0.22), true).duplicate()
		bubble.position.y = 0.8 * reach
		bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bubble)
		ward = 3


func take(how: String) -> float:
	## Called for every blow, before it lands. Says how much of it gets through.
	if ward > 0:
		ward -= 2 if how in ["spin", "charged", "counter", "bomb"] else 1
		ward_t = 9.0
		main.play_sfx("chime" if ward > 0 else "ice")
		main.spawn_burst(global_position + Vector3.UP * 0.9 * reach, TINT.warded, 10 if ward > 0 else 26, 0.12)
		if ward <= 0:
			bubble.visible = false
			main.hitmarks.shout("WARD DOWN", global_position + Vector3.UP * 1.8 * reach)
		return 0.0
	if kinds.has("iron") and how in ["cut", "boom", "ally"]:
		return 0.4
	return 1.0


func _physics_process(delta: float) -> void:
	if ended:
		return
	if foe.get("dead") == true or foe.is_queued_for_deletion():
		_end()
		return
	ring.rotation.y += delta * 1.6
	var p: Node3D = main.player
	var to: Vector3 = p.global_position - global_position
	var far := Vector2(to.x, to.z).length()
	if kinds.has("warded") and ward <= 0:
		ward_t -= delta
		if ward_t <= 0.0:
			ward = 3
			bubble.visible = true
			main.play_sfx("chime")
	_update_marks(delta)
	if p.in_boat or far > 22.0 or main.state != "play" or not foe.is_physics_processing():
		was_hp = p.health
		return
	if kinds.has("swift") and randf() < 0.33:
		foe._physics_process(delta)
	if kinds.has("frost") and far < 2.4 + 1.2 * reach:
		p.slowed = 0.0 if main.galley.gives("proof", 0.0) > 0.0 else 0.25
	if kinds.has("leech"):
		if p.health < was_hp and far < 3.0 + reach and int(foe.health) < top:
			foe.health = mini(int(foe.health) + maxi(top / 8, 1), top)
			main.spawn_burst(global_position + Vector3.UP * reach, TINT.leech, 16, 0.14)
			main.hitmarks.shout("it drinks", global_position + Vector3.UP * 1.6 * reach)
		was_hp = p.health
	if kinds.has("brood") and not brooded and int(foe.health) * 2 <= top:
		brooded = true
		main.play_sfx("roar")
		for i in 3:
			var a := i * TAU / 3.0 + randf()
			var home: Vector3 = foe.home if "home" in foe else global_position
			var k: Node3D = main.spawn_enemy(global_position + Vector3(cos(a) * 1.8, 1.4, sin(a) * 1.8), home, foe.home_radius if "home_radius" in foe else 9.0, Color(0.62, 0.50, 0.86), 0.75)
			k.set_meta("danger", maxi(main.might.danger_of(foe) - main.might.raised - 1, 1))
			k.set_meta("looked", true)
	act_t -= delta
	if act_t > 0.0 or far > 15.0:
		return
	act_t = 1.5 if kinds.has("burning") else 4.8
	if kinds.has("burning") and foe.is_on_floor() and marks.size() < 7:
		_burn(global_position)
	if kinds.has("storm"):
		act_t = randf_range(3.6, 5.2)
		var at := Vector3(p.global_position.x, global_position.y + 0.08, p.global_position.z)
		var m := Bolt.mark(main, at, 1.7)
		marks.append({"kind": "bolt", "pos": at, "t": 1.15, "node": m, "done": false})


func _burn(at: Vector3) -> void:
	var n := Node3D.new()
	main.add_child(n)
	n.global_position = at + Vector3(0, 0.05, 0)
	var disc := MeshInstance3D.new()
	disc.mesh = Toon.cyl(0.85, 0.95, 0.03, 16)
	disc.material_override = Toon.unshaded(Color(1.0, 0.42, 0.12, 0.45), true)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(disc)
	for i in 3:
		var f := MeshInstance3D.new()
		f.mesh = FX._flame_mesh()
		f.material_override = FX._flame_mat(Color(1.0, 0.56, 0.16))
		f.rotation_degrees.x = 90
		f.position = Vector3(cos(i * 2.1) * 0.42, 0.0, sin(i * 2.1) * 0.42)
		f.scale = Vector3.ONE * randf_range(0.45, 0.7)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(f)
	marks.append({"kind": "fire", "pos": at, "t": 4.0, "node": n, "done": false})


func _update_marks(delta: float) -> void:
	var p: Node3D = main.player
	for m in marks:
		m.t -= delta
		var d: Vector3 = p.global_position - m.pos
		var flat := Vector2(d.x, d.z).length()
		if m.kind == "fire":
			if m.t < 0.4:
				m.node.scale = Vector3.ONE * clampf(m.t / 0.4, 0.01, 1.0)
			if flat < 0.9 and absf(d.y) < 0.7 and m.t > 0.3 and main.galley.gives("proof", 0.0) < 1.0:
				p.take_damage(1, Vector3(d.x, 0, d.z).normalized() if flat > 0.05 else Vector3.BACK, true)
			if m.t <= 0.0:
				m.node.queue_free()
				m.done = true
		else:
			if m.t > 0.0:
				m.node.material_override.set_shader_parameter("fill", 1.0 - m.t / 1.15)
				continue
			Bolt.strike(main, m.pos, {"width": 2.0})
			main.play_sfx("thunder")
			main.shake_camera(0.2)
			if flat < 1.7 and absf(d.y) < 3.0:
				p.take_damage(1, Vector3(d.x, 0, d.z).normalized() if flat > 0.05 else Vector3.BACK, true)
			m.node.queue_free()
			m.done = true
	marks = marks.filter(func(m): return not m.done)


func _end() -> void:
	ended = true
	main.hunts.on_foe_down(foe)
	for m in marks:
		if is_instance_valid(m.node):
			m.node.queue_free()
	marks.clear()
	if kinds.has("volatile"):
		var at := global_position + Vector3.UP * 0.4
		var root := main
		var r := 2.3 + 0.5 * reach
		var warn := Bolt.mark(root, Vector3(at.x, global_position.y + 0.07, at.z), r, "fire")
		var tw := warn.create_tween()
		tw.tween_method(func(k: float): warn.material_override.set_shader_parameter("fill", k), 0.0, 1.0, 0.95)
		tw.tween_callback(func():
			FX.fireball(root, at, r)
			root.play_sfx("boom")
			root.shake_camera(0.5)
			var d: Vector3 = root.player.global_position - at
			if Vector2(d.x, d.z).length() < r and absf(d.y) < 2.5:
				root.player.take_damage(2, Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.05 else Vector3.BACK, true)
			warn.queue_free())


func _exit_tree() -> void:
	for m in marks:
		if is_instance_valid(m.node):
			m.node.queue_free()
