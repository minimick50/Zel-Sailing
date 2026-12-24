extends CharacterBody3D
## The Laird: a ram the size of a cart, who has the tor, the moor and the opinion that you're on
## them. He charges in a straight line and he can't stop, so stand in front of something he'd
## rather not hit. He stamps (jump it), he brings bits of the hill down, and when he's had
## half of it knocked out of him he whistles up the flock.

const Beasts = preload("res://scripts/beasts.gd")
const FX = preload("res://scripts/fx.gd")
const Bolt = preload("res://scripts/bolt.gd")
const Toon = preload("res://scripts/toon.gd")
const GuardScript = preload("res://scripts/guard.gd")
const ShockScript = preload("res://scripts/shockwave.gd")
const GoatScript = preload("res://scripts/goat.gd")
const MAX_HP := 66
const TITLE := "The Laird"
const SCALE := 1.55

var main: Node
var den: Node3D
var player: CharacterBody3D
var home := Vector3.ZERO
var home_radius := 12.5
var health := MAX_HP
var size := 2.0
var dead := false
var mode := "wake"             # wake, walk, paw, charge, skid, rear, sweep, call, daze
var timer := 2.0
var face := Vector3(0, 0, 1)
var hurt := 0.0
var t := 0.0
var stride := 0.0
var struck := false
var dazed := 0.0               # the guard sets this when it goes
var run_dir := Vector3.ZERO
var runs := 0
var second := false
var call_t := 3.0
var last := ""
var bow := 0.0
var up := 0.0
var visual: Node3D
var rig: Node3D
var guard: Node
var marks: Array = []
var herd: Array = []
var dust: CPUParticles3D


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	set_meta("danger", 5)
	set_meta("hit_offset", 1.5)
	set_meta("looked", true)
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.95
	cs.shape = sh
	cs.position.y = 0.98
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.make(visual, "laird")
	rig.scale = Vector3.ONE * SCALE
	guard = GuardScript.put(main, self, TITLE, 13.0, 4.0)
	dust = CPUParticles3D.new()
	dust.amount = 26
	dust.lifetime = 0.7
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.7
	dust.direction = Vector3.UP
	dust.spread = 60.0
	dust.gravity = Vector3(0, -2.0, 0)
	dust.initial_velocity_min = 1.0
	dust.initial_velocity_max = 2.6
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	q.material = Toon.soft(Color(0.72, 0.66, 0.52, 0.55))
	dust.mesh = q
	dust.emitting = false
	add_child(dust)
	main.play_sfx("bellow")


func _physics_process(delta: float) -> void:
	_update_marks(delta)
	_update_herd(delta)
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	velocity.y -= 24.0 * delta
	main.hud.set_boss(TITLE, float(health) / MAX_HP)
	if player.health <= 0 or player.in_boat or Vector2(player.global_position.x - home.x, player.global_position.z - home.z).length() > home_radius + 12.0:
		den.laird_rest()
		return
	if dazed > 0.0:
		if mode != "daze":
			dust.emitting = false
			runs = 0
			_begin("daze", dazed)
		dazed = 0.0
	var to_p := (player.global_position - global_position) * Vector3(1, 0, 1)
	var dist := to_p.length()
	var dirp := to_p / maxf(dist, 0.01)
	var move := Vector3.ZERO
	var level: bool = absf(player.global_position.y - global_position.y) < 1.7
	if not second and health <= MAX_HP / 2 and mode != "charge":
		second = true
		main.play_sfx("bellow")
		main.shake_camera(0.6)
		main.hud.show_message("He puts his head back, and somewhere behind you a great many small feet start running.", 3.4)
		_begin("call", 1.6)
	match mode:
		"wake":
			face = _turn(face, dirp, 3.0 * delta)
			if timer <= 0.0:
				_begin("walk", 0.6)
		"walk":
			face = _turn(face, dirp, 4.0 * delta)
			if dist > 4.5:
				move = face * (3.4 if not second else 4.2)
			if timer <= 0.0:
				_next(dist)
		"paw":
			# Head down, scraping. You've got about as long as it takes to read this.
			bow = move_toward(bow, 1.0, delta * 4.0)
			dust.emitting = true
			if timer > 0.28:
				face = _turn(face, dirp, 5.0 * delta)
				run_dir = face
			if timer <= 0.0:
				_begin("charge", 1.5)
				main.play_sfx("swing")
		"charge":
			bow = 1.0
			move = run_dir * (15.0 if not second else 17.0)
			face = run_dir
			if not struck and dist < 2.0 and level:
				struck = true
				player.take_damage(2, (run_dir + Vector3.UP * 0.4).normalized(), true)
				main.shake_camera(0.5)
			var stone: Dictionary = den.stone_near(global_position + run_dir * 1.2, 1.5)
			if not stone.is_empty():
				den.crack(stone)
				_daze()
			elif timer <= 0.0 or (global_position - home).dot(run_dir) > home_radius - 1.0:
				_begin("skid", 0.55)
		"skid":
			move = run_dir * 7.0 * clampf(timer / 0.55, 0.0, 1.0)
			bow = move_toward(bow, 0.0, delta * 3.0)
			if timer <= 0.0:
				dust.emitting = false
				runs += 1
				if second and runs < 2:
					_begin("paw", 0.62)
				else:
					runs = 0
					_begin("walk", randf_range(0.7, 1.2))
		"rear":
			face = _turn(face, dirp, 2.0 * delta)
			up = move_toward(up, 1.0 if timer > 0.32 else -0.25, delta * (2.6 if timer > 0.32 else 9.0))
			if not struck and timer <= 0.22:
				struck = true
				_stamp()
			if timer <= 0.0:
				_begin("walk", randf_range(0.8, 1.3))
		"sweep":
			if timer < 0.55 and timer > 0.22:
				move = face * 5.0
				if not struck and dist < 3.2 and level:
					struck = true
					player.take_damage(1, dirp)
			bow = 0.7 * sin(clampf(1.0 - timer / 0.95, 0.0, 1.0) * PI)
			if timer <= 0.0:
				_begin("walk", randf_range(0.4, 0.9))
		"call":
			up = move_toward(up, 0.55, delta * 3.0)
			if timer <= 0.0:
				_stampede()
				_begin("walk", 1.6)
		"daze":
			bow = move_toward(bow, 0.35, delta * 3.0)
			if timer <= 0.0:
				guard.open = 0.0
				guard.left = guard.most
				_begin("walk", 0.7)
	if not mode in ["rear", "call"]:
		up = move_toward(up, 0.0, delta * 3.0)
	if mode in ["walk", "rear", "call"]:
		bow = move_toward(bow, 0.0, delta * 3.0)
	if second and mode == "walk":
		call_t -= delta
		if call_t <= 0.0:
			call_t = randf_range(10.0, 13.0)
			_begin("call", 1.1)
			main.play_sfx("bellow")
	velocity.x = move_toward(velocity.x, move.x, (90.0 if mode == "charge" else 34.0) * delta)
	velocity.z = move_toward(velocity.z, move.z, (90.0 if mode == "charge" else 34.0) * delta)
	move_and_slide()
	var off := (global_position - home) * Vector3(1, 0, 1)
	if off.length() > home_radius:
		global_position -= off.normalized() * (off.length() - home_radius)
	_pose(delta)


func _begin(m: String, time: float) -> void:
	mode = m
	timer = time
	struck = false


func _next(dist: float) -> void:
	var can: Array = ["sweep", "rear"] if dist < 3.6 else ["paw", "paw", "rear"]
	can.erase(last)
	last = can[randi() % can.size()]
	match last:
		"paw":
			_begin("paw", 0.95 if not second else 0.80)
			main.play_sfx("snarl")
		"rear":
			_begin("rear", 1.15)
			main.play_sfx("bellow")
		"sweep":
			_begin("sweep", 0.95)
			main.play_sfx("swing")


func _daze() -> void:
	main.play_sfx("boom")
	main.shake_camera(0.8)
	main.spawn_burst(global_position + run_dir * 1.4 + Vector3.UP * 1.4, Color(0.62, 0.62, 0.64), 34, 0.28)
	velocity = -run_dir * 6.0
	dust.emitting = false
	runs = 0
	_begin("daze", 4.0)
	guard.open_for = 4.0
	guard._break()
	main.hitmarks.shout("SEEING STARS", global_position + Vector3.UP * 3.2)


func _stamp() -> void:
	main.play_sfx("boom")
	main.shake_camera(0.6)
	ShockScript.send(main, global_position + face * 1.4, 10.5, 10.0, 1, Color(0.42, 0.50, 0.26), Color(0.46, 0.38, 0.28))
	for i in (3 if not second else 5):
		var a := randf() * TAU
		var at: Vector3 = player.global_position + (Vector3.ZERO if i == 0 else Vector3(cos(a), 0, sin(a)) * randf_range(2.6, 6.0))
		var g := _floor(at)
		marks.append({"node": Bolt.mark(main, Vector3(at.x, g + 0.08, at.z), 1.5, "weight"), "at": Vector3(at.x, g, at.z), "t": 0.0, "of": 1.15 + 0.22 * i, "rock": null})


func _floor(at: Vector3) -> float:
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 4.0, at + Vector3.DOWN * 6.0, 1))
	return hit.position.y if not hit.is_empty() else home.y


func _update_marks(delta: float) -> void:
	for m in marks.duplicate():
		m.t += delta
		m.node.material_override.set_shader_parameter("fill", clampf(m.t / m.of, 0.0, 1.0))
		if m.rock == null and m.t > m.of - 0.55:
			m.rock = Toon.add(main, Toon.model("rock_b"), Color(0.45, 0.44, 0.46), m.at + Vector3.UP * 12.0, Vector3(randf() * 90, randf() * 360, 0), Vector3.ONE * 0.95)
		if m.rock != null:
			m.rock.global_position.y = m.at.y + 12.0 * maxf((m.of - m.t) / 0.55, 0.0)
		if m.t < m.of:
			continue
		marks.erase(m)
		m.node.queue_free()
		if m.rock != null:
			m.rock.queue_free()
		main.play_sfx("hit")
		main.spawn_burst(m.at + Vector3.UP * 0.4, Color(0.56, 0.55, 0.56), 14, 0.18)
		var d: Vector3 = player.global_position - m.at
		if not dead and Vector2(d.x, d.z).length() < 1.6 and d.y < 2.0:
			player.take_damage(1, d * Vector3(1, 0, 1) if Vector2(d.x, d.z).length() > 0.1 else Vector3.BACK, true)


func _stampede() -> void:
	## Right across the ring, five abreast, looking pleased with themselves.
	main.play_sfx("bleat")
	var a := randf() * TAU
	var way := Vector3(cos(a), 0, sin(a))
	var side := way.cross(Vector3.UP)
	var gap := randi() % 5
	for i in 6:
		if i == gap or i == gap + 1:
			continue
		var n := Node3D.new()
		main.add_child(n)
		n.global_position = home - way * 15.0 + side * (i - 2.5) * 2.5
		var r := Beasts.make(n, "goat", den.HERD[i % den.HERD.size()].get("over", {}))
		n.rotation.y = atan2(-way.x, -way.z)
		herd.append({"n": n, "r": r, "way": way, "t": randf() * 0.2, "stride": randf() * 6.0, "hit": false})


func _update_herd(delta: float) -> void:
	for h in herd.duplicate():
		h.t += delta
		var n: Node3D = h.n
		if h.t < 0.9:
			# Lining up. This is the bit where you find the gap.
			n.position.y = _floor(n.global_position) + 0.10 * absf(sin(h.t * 16.0))
		else:
			n.global_position += h.way * 12.5 * delta
			n.global_position.y = _floor(n.global_position) + 0.28 * absf(sin(h.t * 9.0))
		h.stride += delta * 22.0
		for s in ["l", "r"]:
			var ph: float = h.stride + (0.0 if s == "l" else 0.6)
			h.r.joint("fore_" + s).rotation.x = 0.8 * sin(ph)
			h.r.joint("hind_" + s).rotation.x = 0.8 * sin(ph + 2.4)
		h.r.pose()
		var d := player.global_position - n.global_position
		if not h.hit and not dead and h.t > 0.9 and Vector2(d.x, d.z).length() < 1.05 and d.y < 1.1:
			h.hit = true
			main.play_sfx("bleat")
			player.take_damage(1, h.way)
		if h.t > 3.6:
			herd.erase(h)
			main.spawn_burst(n.global_position + Vector3.UP * 0.5, Color(0.86, 0.82, 0.72), 8, 0.14)
			n.queue_free()


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2 or mode == "wake":
		return
	health -= dmg
	hurt = 0.3
	main.play_sfx("clang" if guard.open <= 0.0 else "hit")
	main.spawn_burst(global_position + Vector3.UP * 1.6 - dir, Color(0.92, 0.88, 0.76), 10, 0.14)
	if health <= 0:
		_yield()


func _yield() -> void:
	## He doesn't die. He sits down, which he has never done before.
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	main.hud.set_boss("", 0.0)
	dust.emitting = false
	_tidy()
	main.play_sfx("bellow")
	main.shake_camera(0.5)
	var tw := create_tween()
	tw.tween_property(visual, "position:y", -0.42, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
	tw.parallel().tween_property(rig.joint("head"), "rotation:x", -0.5, 0.7)
	tw.parallel().tween_method(func(v: float):
		for s in ["l", "r"]:
			rig.joint("fore_" + s).rotation.x = 1.35 * v
			rig.joint("paw_" + s).rotation.x = -2.2 * v
			rig.joint("hind_" + s).rotation.x = -1.2 * v
			rig.joint("hock_" + s).rotation.x = 2.0 * v
		rig.pose(), 0.0, 1.0, 0.6)
	tw.tween_interval(1.6)
	tw.tween_callback(func(): den.on_laird_beaten(global_position))


func _tidy() -> void:
	for m in marks:
		m.node.queue_free()
		if m.rock != null:
			m.rock.queue_free()
	marks.clear()
	for h in herd:
		h.n.queue_free()
	herd.clear()


func _exit_tree() -> void:
	for m in marks:
		if is_instance_valid(m.node):
			m.node.queue_free()
		if m.rock != null and is_instance_valid(m.rock):
			m.rock.queue_free()
	for h in herd:
		if is_instance_valid(h.n):
			h.n.queue_free()


func off_guard() -> bool:
	return false


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	if to.length_squared() < 0.0001 or from.dot(to) > 0.9995:
		return from
	if from.dot(to) < -0.995:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, clampf(w, 0.0, 1.0)).normalized()


func _pose(delta: float) -> void:
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(12.0 * delta, 0.0, 1.0))
	visual.rotation.x = 0.62 * maxf(up, 0.0) + 0.10 * minf(up, 0.0) - (0.06 if mode == "charge" else 0.0)
	visual.position.y = 0.55 * maxf(up, 0.0)
	GoatScript.pose(rig, delta, self, Vector2(velocity.x, velocity.z).length(), true, 0.60)
	rig.joint("head").rotation.x = -1.05 * bow + (0.35 * sin(t * 9.0) if mode == "daze" else 0.0)
	rig.joint("head").rotation.y = 0.5 * sin(t * 13.0) * bow if mode == "sweep" else (0.4 * sin(t * 4.0) if mode == "daze" else 0.0)
	if mode == "paw":
		rig.joint("fore_r").rotation.x = 0.7 * sin(t * 15.0)
	rig.pose()
	rig.mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)) if hurt > 0.0 or mode != "paw" else Color(1, 0.35, 0.25, 0.25 + 0.2 * sin(t * 30.0)))


func tripped() -> void:
	## He'd got up a fair speed, too.
	if not dead and mode == "charge":
		_daze()
