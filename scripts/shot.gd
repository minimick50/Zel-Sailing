extends Node3D
## A fired round: pistol ball, crossbow bolt, blunderbuss pellet or gale bolt.
## Moves in steps, checks hittables along each step, stops on the world.

const Toon = preload("res://scripts/toon.gd")
const Chill = preload("res://scripts/chill.gd")
const FloeScript = preload("res://scripts/floe.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Fireworks = preload("res://scripts/fireworks.gd")

var born := Vector3.INF
var main: Node
var kind := "ball"
var velocity := Vector3.ZERO
var damage := 2
var gravity := 0.0
var life := 1.5
var pierce := 0
var aflame := false
var chill := 0.0
var spread := 0.0
var blast := 0.0
var finale := 0
var hit_list: Array = []
var model: Node3D
var trail: CPUParticles3D
var flame: CPUParticles3D


func _ready() -> void:
	add_to_group("shots")
	model = Node3D.new()
	add_child(model)
	match kind:
		"bolt":
			Toon.add(model, Toon.cyl(0.025, 0.025, 0.7, 5), Color(0.45, 0.32, 0.2), Vector3.ZERO, Vector3(90, 0, 0))
			Toon.add(model, Toon.cyl(0.0, 0.05, 0.14, 4), Color(0.6, 0.62, 0.66), Vector3(0, 0, -0.4), Vector3(-90, 0, 0))
			for k in 2:
				Toon.add(model, Toon.box(Vector3(0.12, 0.01, 0.14)), Color(0.8, 0.25, 0.2), Vector3(0, 0, 0.3), Vector3(0, 0, k * 90))
		"gale":
			var core := Toon.add(model, Toon.sphere(0.18, 10, 5), Color(0.6, 0.95, 1.0), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 2.2))
			core.material_override = Toon.unshaded(Color(0.75, 0.97, 1.0))
			var halo := Toon.add(model, Toon.sphere(0.32, 10, 5), Color(0.5, 0.85, 1.0), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 1.6))
			halo.material_override = Toon.unshaded(Color(0.45, 0.8, 1.0, 0.35), true)
		"rime":
			var shard := Beasts.frost(model, "ice_spikes", Vector3(0, 0, 0.25), 0.0, 0.42)
			shard.rotation.x = -PI * 0.5
			var haze := Toon.add(model, Toon.sphere(0.26, 10, 5), Color(0.6, 0.9, 1.0), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 1.8))
			haze.material_override = Toon.unshaded(Color(0.6, 0.92, 1.0, 0.3), true)
		"rocket":
			Toon.add(model, Toon.cyl(0.075, 0.075, 0.34, 10), Color(0.86, 0.22, 0.24), Vector3.ZERO, Vector3(90, 0, 0))
			Toon.add(model, Toon.cyl(0.0, 0.11, 0.18, 10), Color(0.98, 0.78, 0.30), Vector3(0, 0, -0.26), Vector3(-90, 0, 0))
			Toon.add(model, Toon.cyl(0.012, 0.012, 0.7, 4), Color(0.70, 0.55, 0.36), Vector3(0, -0.08, 0.35), Vector3(90, 0, 0))
		_:
			var ball := Toon.add(model, Toon.sphere(0.06 if kind == "pellet" else 0.08, 6, 3), Color(0.25, 0.25, 0.28))
			ball.material_override = Toon.unshaded(Color(1.0, 0.85, 0.5))
	trail = CPUParticles3D.new()
	trail.amount = 24 if kind != "pellet" else 8
	trail.lifetime = 0.45 if kind in ["gale", "rime", "rocket"] else 0.3
	trail.local_coords = false
	trail.gravity = Vector3.ZERO
	trail.initial_velocity_min = 0.0
	trail.initial_velocity_max = 0.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.4, 0.4) if kind in ["gale", "rime", "rocket"] else Vector2(0.14, 0.14)
	var col := Color(0.85, 0.85, 0.82, 0.5)
	if kind == "gale":
		col = Color(0.55, 0.9, 1.0, 0.7)
	elif kind == "rime":
		col = Color(0.85, 0.96, 1.0, 0.7)
	elif kind == "rocket":
		col = Color(1.0, 0.80, 0.42, 0.85)
	qm.material = Toon.soft(col)
	trail.mesh = qm
	add_child(trail)
	flame = CPUParticles3D.new()
	flame.amount = 20
	flame.lifetime = 0.35
	flame.local_coords = false
	flame.gravity = Vector3(0, 3, 0)
	var fq := QuadMesh.new()
	fq.size = Vector2(0.25, 0.25)
	fq.material = Toon.soft(Color(1.0, 0.55, 0.15, 0.9))
	flame.mesh = fq
	flame.emitting = aflame
	add_child(flame)
	_face()


func _face() -> void:
	if velocity.length() > 0.1:
		look_at(global_position + velocity, Vector3.UP if absf(velocity.normalized().y) < 0.98 else Vector3.FORWARD)


func set_aflame() -> void:
	if aflame:
		return
	aflame = true
	flame.emitting = true
	main.play_sfx("wind")


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		if kind == "rocket":
			_boom(global_position)
			return
		_end(global_position, false)
		return
	velocity.y -= gravity * delta
	var from := global_position
	var to := from + velocity * delta
	# Hittables along this step.
	var seg := to - from
	var seg_len := seg.length()
	var seg_dir := seg / maxf(seg_len, 0.0001)
	var hits: Array = []
	for e in get_tree().get_nodes_in_group("hittable"):
		if e in hit_list or not is_instance_valid(e):
			continue
		var size: float = e.size if "size" in e else 1.0
		var centre: Vector3 = e.global_position + Vector3.UP * float(e.get_meta("hit_offset", 0.6 * size))
		var along := clampf((centre - from).dot(seg_dir), 0.0, seg_len)
		var closest := from + seg_dir * along
		if closest.distance_to(centre) < 0.35 + size * 0.6:
			hits.append([along, e])
	# The world stops everything, but a solid that is itself a target counts as a hit.
	var exclude: Array[RID] = []
	for e in hit_list:
		if is_instance_valid(e) and e is CollisionObject3D and e.is_in_group("pass_through"):
			exclude.append(e.get_rid())
	var q := PhysicsRayQueryParameters3D.create(from, to, 1, exclude)
	var res := get_world_3d().direct_space_state.intersect_ray(q)
	var wall_at := seg_len + 1.0
	if not res.is_empty():
		wall_at = from.distance_to(res.position)
		var body = res.collider
		if body != null and body.is_in_group("hittable") and not body in hit_list:
			var already := false
			for h in hits:
				if h[1] == body:
					already = true
					h[0] = minf(h[0], wall_at - 0.01)
			if not already:
				hits.append([wall_at - 0.01, body])
	hits.sort_custom(func(a, b): return a[0] < b[0])
	for h in hits:
		var e: Node = h[1]
		if not is_instance_valid(e) or h[0] > wall_at:
			continue
		if kind == "rocket":
			_boom(from + seg_dir * h[0])
			return
		hit_list.append(e)
		var dir := Vector3(seg_dir.x, 0, seg_dir.z).normalized()
		main.hitting_shot = self
		var far: bool = born != Vector3.INF and damage > 0 and main.renown.has("eye") and born.distance_to(e.global_position) > 12.0
		_deal(e, dir if dir.length() > 0.01 else Vector3.FORWARD, damage + (1 if far else 0))
		main.hitting_shot = null
		main.play_sfx("hit")
		if e.is_in_group("pass_through"):
			if e is CollisionObject3D and not res.is_empty() and res.collider == e:
				# Carry on past it next step.
				global_position = to
				_face()
				return
			continue
		if kind == "gale":
			_end(from + seg_dir * h[0], true)
			return
		if kind == "rime":
			_freeze(e, from + seg_dir * h[0])
			return
		main.spawn_burst(from + seg_dir * h[0], Color(1.0, 0.85, 0.55), 6, 0.08)
		if pierce > 0 and e.is_in_group("enemies"):
			pierce -= 1
			continue
		_end(from + seg_dir * h[0], false)
		return
	if not res.is_empty():
		if kind == "rocket":
			_boom(res.position)
			return
		if kind == "rime":
			_freeze(null, res.position)
			return
		_end(res.position, kind == "gale")
		return
	if to.y < main.wave_height(to.x, to.z) - 0.2:
		main.spawn_burst(to, Color(0.9, 0.97, 1.0), 8, 0.12)
		if kind == "rocket":
			_boom(to + Vector3.UP * 0.3)
			return
		if kind == "rime":
			_freeze_sea(to)
		_end(to, false)
		return
	global_position = to
	_face()


func _deal(e: Node3D, dir: Vector3, dmg: int) -> void:
	# The show pellets of a blunderbuss carry nothing; the blast itself did the work.
	if dmg > 0:
		main.might.strike(e, dir, dmg, "gun")


func _boom(at: Vector3) -> void:
	bang(main, at, blast, damage, self)
	for k in finale:
		var a := TAU * k / finale + randf() * 0.8
		var p := at + Vector3(cos(a) * 2.4, 0.5, sin(a) * 2.4)
		main.get_tree().create_timer(0.18 + 0.13 * k).timeout.connect(func(): bang(main, p, 2.4, 2, null))
	queue_free()


static func bang(root: Node, at: Vector3, r: float, dmg: int, shot: Node) -> void:
	Fireworks.burst(root, at + Vector3.UP * 0.4, 0.42 if r > 3.0 else 0.28)
	root.shake_camera(0.25)
	for e in root.get_tree().get_nodes_in_group("hittable"):
		if not is_instance_valid(e) or e.is_queued_for_deletion():
			continue
		var size: float = e.size if "size" in e else 1.0
		var d: Vector3 = e.global_position + Vector3.UP * float(e.get_meta("hit_offset", 0.6 * size)) - at
		if d.length() < r + size * 0.5:
			var dir := Vector3(d.x, 0, d.z)
			root.hitting_shot = shot
			root.might.strike(e, dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD, dmg, "bomb")
			root.hitting_shot = null


func _freeze(target: Node3D, at: Vector3) -> void:
	main.spawn_burst(at, Color(0.78, 0.95, 1.0), 22, 0.2)
	if target != null:
		Chill.put(main, target, chill)
	if spread > 0.0:
		for e in get_tree().get_nodes_in_group("enemies"):
			if e != target and is_instance_valid(e) and e.global_position.distance_to(at) < spread:
				Chill.put(main, e, chill)
	queue_free()


func _freeze_sea(at: Vector3) -> void:
	var old := get_tree().get_nodes_in_group("floes")
	if old.size() >= 5:
		old[0].left = minf(old[0].left, 0.4)
	for f in old:
		if Vector2(f.global_position.x - at.x, f.global_position.z - at.z).length() < 1.6:
			f.left = 16.0
			return
	var fl := FloeScript.new()
	fl.main = main
	fl.position = Vector3(at.x, main.wave_height(at.x, at.z), at.z)
	main.add_child(fl)
	main.play_sfx("ice")


func _end(at: Vector3, burst: bool) -> void:
	if burst:
		# Gale bolts burst in a gust that shoves everything nearby.
		main.spawn_burst(at, Color(0.7, 0.95, 1.0), 26, 0.25)
		main.play_sfx("wind")
		for e in get_tree().get_nodes_in_group("hittable"):
			if e in hit_list or not is_instance_valid(e):
				continue
			var d: Vector3 = e.global_position - at
			if d.length() < 3.0:
				var dir := Vector3(d.x, 0, d.z)
				main.hitting_shot = self
				_deal(e, dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD, damage)
				main.hitting_shot = null
	else:
		main.spawn_burst(at, Color(0.75, 0.72, 0.68), 5, 0.08)
	queue_free()
