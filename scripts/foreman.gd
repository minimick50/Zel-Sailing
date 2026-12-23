extends CharacterBody3D
## The Foreman: a boiler in a bowler hat that has kept the Underforge running since
## the Windsmiths left. It works to a pattern: a few jobs, then it has to stop and let
## off steam, and then its firebox is open and everything hurts. Cold water does the
## same thing sooner: lure it under a quench tank and turn the wheel.

const Beasts = preload("res://scripts/beasts.gd")
const FX = preload("res://scripts/fx.gd")
const Bolt = preload("res://scripts/bolt.gd")
const Toon = preload("res://scripts/toon.gd")
const GuardScript = preload("res://scripts/guard.gd")
const MAX_HP := 56
const TITLE := "The Foreman"
const SCALE := 1.18
const SAY := {
	"start": "\"YOU ARE LATE.\"", "slam": "\"MIND YOUR HEAD.\"", "sweep": "\"TIDY UP.\"", "toss": "\"CATCH.\"", "charge": "\"NO RUNNING.\"", "vent": "\"TEA BREAK.\"",
	"half": "\"RIGHT. OVERTIME.\"", "wet": "\"WHO LEFT THAT ON?\"", "hurt": "\"THAT IS GOING IN THE BOOK.\"",
}

var main: Node
var hall: Node3D                 # the dungeon, for calling apprentices and knowing the walls
var player: CharacterBody3D
var home := Vector3.ZERO
var home_radius := 11.0
var health := MAX_HP
var size := 2.2
var dead := false
var mode := "wake"               # wake, walk, slam, sweep, toss, charge, vent
var timer := 2.4
var jobs := 0
var face := Vector3(0, 0, 1)
var hurt := 0.0
var dazed := 0.0
var t := 0.0
var step := 0.0
var struck := false
var run_dir := Vector3.ZERO
var second := false
var fire_t := 6.0
var last := ""
var since := 0
var visual: Node3D
var rig: Node3D
var glow: OmniLight3D
var steam: CPUParticles3D
var marks: Array = []
var guard: Node


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	set_meta("danger", 5)
	set_meta("hit_offset", 1.9)
	set_meta("looked", true)
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 1.0
	cap.height = 3.5
	cs.shape = cap
	cs.position.y = 1.75
	add_child(cs)
	visual = Node3D.new()
	visual.scale = Vector3.ONE * SCALE
	add_child(visual)
	rig = Beasts.make(visual, "foreman")
	rig.set_process(false)
	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.50, 0.18)
	glow.omni_range = 7.0
	glow.light_energy = 1.4
	glow.position = Vector3(0, 1.6, -1.3)
	visual.add_child(glow)
	steam = CPUParticles3D.new()
	steam.amount = 26
	steam.lifetime = 1.3
	steam.local_coords = false
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	steam.emission_sphere_radius = 0.35
	steam.position = Vector3(0, 3.2, 0.5)
	steam.direction = Vector3.UP
	steam.spread = 24.0
	steam.gravity = Vector3(0, 0.8, 0)
	steam.initial_velocity_min = 1.2
	steam.initial_velocity_max = 2.6
	steam.scale_amount_min = 0.6
	steam.scale_amount_max = 1.8
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 0.8)
	q.material = Toon.soft(Color(0.88, 0.90, 0.94, 0.42))
	steam.mesh = q
	visual.add_child(steam)
	guard = GuardScript.put(main, self, TITLE, 22.0, 6.0)


func _physics_process(delta: float) -> void:
	_update_marks(delta)
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	velocity.y -= 24.0 * delta
	main.hud.set_boss(TITLE, float(health) / MAX_HP)
	var to_p: Vector3 = player.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	var dirp := to_p / maxf(dist, 0.01)
	var move := Vector3.ZERO
	# Half gone, he pulls himself together, whatever state he was in.
	if not second and health <= MAX_HP / 2:
		second = true
		_say("half")
		main.play_sfx("roar")
		main.shake_camera(0.6)
		hall.call_apprentices(2)
		dazed = 0.0
		_begin("vent", 0.1)
	if dazed > 0.0:
		dazed -= delta
		mode = "walk"
		timer = 0.8
		_settle(move, delta)
		_pose(delta)
		if dazed <= 0.0:
			_say("hurt")
		return
	match mode:
		"wake":
			if timer <= 0.0:
				_say("start")
				_begin("walk", 1.0)
		"walk":
			face = face.slerp(dirp, clampf(delta * 3.2, 0.0, 1.0)).normalized() if face.dot(dirp) > -0.97 else face.rotated(Vector3.UP, 0.2)
			if dist > 2.8:
				move = face * (3.0 if not second else 3.7)
			if timer <= 0.0:
				_next_job(dist)
		"slam":
			# Arm back, a beat, down. Fire runs out from where it lands.
			if timer > 0.55:
				face = face.slerp(dirp, clampf(delta * 2.6, 0.0, 1.0)).normalized()
			elif not struck and timer <= 0.28:
				struck = true
				_hammer_down()
			if timer <= 0.0:
				_done()
		"sweep":
			if timer < 1.35 and timer > 0.35:
				move = face * 1.6
				if dist < 3.7 and player.global_position.y - global_position.y < 1.5:
					player.take_damage(2, dirp, false)
			if timer <= 0.0:
				_done()
		"toss":
			face = face.slerp(dirp, clampf(delta * 2.0, 0.0, 1.0)).normalized()
			if not struck and timer <= 1.0:
				struck = true
				_toss()
			if timer <= 0.0:
				_done()
		"charge":
			if timer > 1.5:
				face = face.slerp(dirp, clampf(delta * 3.0, 0.0, 1.0)).normalized()
				run_dir = face
			else:
				move = run_dir * 11.0
				if dist < 2.1 and player.global_position.y - global_position.y < 1.8:
					player.take_damage(2, run_dir, true)
				if is_on_wall() and timer < 1.35:
					# Straight into the masonry. It serves itself right.
					main.play_sfx("boom")
					main.shake_camera(0.7)
					main.spawn_burst(global_position + face * 1.4 + Vector3.UP, Color(0.7, 0.66, 0.6), 26, 0.25)
					velocity = -run_dir * 5.0
					dazed = 2.8
					guard.left = maxf(guard.left - 8.0, 0.1)
					_done()
			if timer <= 0.0:
				_done()
		"vent":
			if timer <= 0.0:
				guard.open = 0.0
				guard.left = guard.most
				jobs = 0
				_begin("walk", 0.9)
	_settle(move, delta)
	if second:
		fire_t -= delta
		if fire_t <= 0.0 and mode == "walk":
			fire_t = randf_range(8.5, 11.0)
			_fire_lines()
	_pose(delta)


func _settle(move: Vector3, delta: float) -> void:
	velocity.x = move_toward(velocity.x, move.x, 34.0 * delta)
	velocity.z = move_toward(velocity.z, move.z, 34.0 * delta)
	move_and_slide()
	var off := global_position - home
	off.y = 0.0
	if off.length() > home_radius:
		global_position -= off.normalized() * (off.length() - home_radius)
	if move.length() > 0.5 and is_on_floor():
		var was := int(step / PI)
		step += delta * (3.4 + move.length() * 0.55)
		if int(step / PI) != was:
			main.play_sfx("hit")
			main.shake_camera(0.10)


func _begin(m: String, time: float) -> void:
	mode = m
	timer = time
	struck = false


func _done() -> void:
	jobs += 1
	if jobs >= (4 if not second else 5):
		# Pressure's up. Everything stops while it lets off steam.
		_begin("vent", 4.2)
		guard.open = 4.0
		guard.open_for = 4.0
		_say("vent")
		main.play_sfx("wind")
		main.hitmarks.shout("LETTING OFF STEAM", global_position + Vector3.UP * 3.8)
		return
	_begin("walk", randf_range(0.7, 1.3) if not second else randf_range(0.35, 0.8))


func _next_job(dist: float) -> void:
	var can: Array = ["slam", "sweep"] if dist < 4.6 else ["toss", "charge", "slam"] if dist < 8.0 else ["toss", "charge"]
	can.erase(last)
	last = can[randi() % can.size()]
	# It's his hammer. He doesn't go long without using it.
	since = 0 if last == "slam" else since + 1
	if since >= 3 and dist < 8.0:
		last = "slam"
		since = 0
	_begin(last, {"slam": 1.25, "sweep": 1.75, "toss": 1.7, "charge": 2.6}[last])
	if randf() < 0.45:
		_say(last)
	main.play_sfx({"slam": "whirr", "sweep": "whirr", "toss": "tick", "charge": "howl"}[last])


func _say(what: String) -> void:
	main.hud.show_message(SAY[what], 2.2)


func _hammer_down() -> void:
	var at := global_position + face * 2.6
	main.play_sfx("boom")
	main.shake_camera(0.55)
	main.spawn_burst(at + Vector3.UP * 0.3, Color(1.0, 0.72, 0.36), 28, 0.22)
	FX.shock_ring(main, at, 3.4)
	var d: Vector3 = player.global_position - at
	d.y = 0.0
	if d.length() < 2.3 and player.global_position.y - global_position.y < 1.4:
		player.take_damage(3, d.normalized() if d.length() > 0.1 else face, true)
	var arms := 5 if not second else 8
	for i in arms:
		var a := atan2(face.x, face.z) + i * TAU / arms
		for k in 3:
			_mark(at + Vector3(sin(a), 0, cos(a)) * (1.9 + 1.8 * k), 1.0, 0.30 + 0.20 * k, "jet")


func _toss() -> void:
	main.play_sfx("boom")
	FX.muzzle(main, global_position + face * 1.4 + Vector3.UP * 1.9, face, Color(1.0, 0.6, 0.25), 1.2)
	var n := 3 if not second else 5
	for i in n:
		var p: Vector3 = player.global_position
		if i > 0:
			var a := randf() * TAU
			p += Vector3(cos(a), 0, sin(a)) * randf_range(1.6, 4.4)
		p.y = home.y
		_mark(p, 1.7, 1.0 + 0.16 * i, "slag")


func _fire_lines() -> void:
	## Overtime: the floor grates light in rows, with a gap to stand in.
	main.play_sfx("wind")
	main.hud.show_message("The grates are lighting. Find the gap!", 2.0)
	var across := randf() < 0.5
	var gap := randi_range(-2, 2)
	for k in range(-3, 4):
		for j in range(-2, 3):
			if j == gap:
				continue
			var p := Vector3(k * 3.3, 0, j * 4.2) if across else Vector3(j * 4.2, 0, k * 3.3)
			_mark(home + p, 1.55, 1.1 + 0.12 * (k + 3), "jet")


func _mark(p: Vector3, r: float, wait: float, kind: String) -> void:
	if Vector2(p.x - home.x, p.z - home.z).length() > home_radius + 2.4:
		return
	var m := Bolt.mark(main, Vector3(p.x, home.y + 0.07, p.z), r, "fire")
	marks.append({"pos": Vector3(p.x, home.y, p.z), "r": r, "t": wait, "full": wait, "node": m, "kind": kind, "done": false})


func _update_marks(delta: float) -> void:
	for m in marks:
		m.t -= delta
		if m.t > 0.0:
			m.node.material_override.set_shader_parameter("fill", 1.0 - m.t / m.full)
			continue
		m.done = true
		m.node.queue_free()
		var at: Vector3 = m.pos + Vector3.UP * 0.3
		if m.kind == "slag":
			FX.fireball(main, at, m.r)
			main.play_sfx("boom")
			main.shake_camera(0.25)
		else:
			FX.muzzle(main, at - Vector3.UP * 0.3, Vector3.UP, Color(1.0, 0.56, 0.2), 1.1, 0)
			main.play_sfx("pop")
		var d: Vector3 = player.global_position - m.pos
		if not dead and Vector2(d.x, d.z).length() < m.r and d.y < 1.7:
			player.take_damage(2 if m.kind == "slag" else 1, Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.1 else Vector3.BACK, true)
	marks = marks.filter(func(m): return not m.done)


func quench() -> void:
	## Cold water on hot plate.
	if dead or dazed > 0.0 and guard.open > 0.0:
		return
	_say("wet")
	main.play_sfx("splash")
	main.play_sfx("ice")
	main.spawn_burst(global_position + Vector3.UP * 2.2, Color(0.90, 0.95, 1.0), 40, 0.4)
	guard.open_for = 6.0
	guard._break()
	health = maxi(health - 3, 1)


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2 or mode == "wake":
		return
	health -= dmg
	hurt = 0.3
	main.play_sfx("clang" if guard.open <= 0.0 else "hit")
	main.spawn_burst(global_position + Vector3.UP * 1.9 - dir * 0.9, Color(1.0, 0.80, 0.42), 9, 0.12)
	if health <= 0:
		_die()


func _die() -> void:
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	for m in marks:
		m.node.queue_free()
	marks.clear()
	main.hud.set_boss("", 0.0)
	main.hud.show_message("\"...IS THAT... THE WHISTLE?\"", 4.0)
	main.play_sfx("howl")
	steam.amount = 60
	var tw := create_tween()
	for i in 5:
		tw.tween_callback(func():
			FX.fireball(main, global_position + Vector3(randf_range(-0.9, 0.9), randf_range(0.8, 2.8), randf_range(-0.9, 0.9)), 1.1)
			main.play_sfx("boom")
			main.shake_camera(0.4))
		tw.tween_interval(0.42)
	tw.tween_property(visual, "rotation:x", -1.35, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)
	tw.parallel().tween_property(glow, "light_energy", 0.0, 0.9)
	tw.tween_callback(func(): main.shake_camera(0.8); main.play_sfx("boom"))
	tw.tween_interval(1.4)
	tw.tween_property(visual, "position:y", -2.6, 1.6).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


func _exit_tree() -> void:
	for m in marks:
		if is_instance_valid(m.node):
			m.node.queue_free()


# ---------------------------------------------------------------- how it moves

func _pose(delta: float) -> void:
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(8.0 * delta, 0.0, 1.0))
	var open: bool = guard.open > 0.0
	var act := {"walk": step, "speed": clampf(Vector2(velocity.x, velocity.z).length() / 4.0, 0.0, 1.0), "open": open, "t": t, "arm": 0.0, "swing": 0.0, "spin": 0.0, "slump": clampf(dazed, 0.0, 1.0)}
	match mode:
		"slam": act.arm = smoothstep(1.25, 0.75, timer) if timer > 0.28 else -1.0
		"sweep": act.spin = clampf((1.45 - timer) / 1.1, 0.0, 1.0)
		"toss": act.open = true
		"charge": act.swing = 1.0
		"wake": act.slump = clampf(timer - 1.0, 0.0, 1.0)
	stance(rig, act, delta)
	glow.light_energy = lerpf(glow.light_energy, 4.6 if act.open else 1.4 + 0.3 * sin(t * 7.0), clampf(delta * 6.0, 0.0, 1.0))
	steam.initial_velocity_max = 5.5 if act.open or dazed > 0.0 else 2.2
	var f := clampf(hurt * 3.0, 0.0, 0.8)
	rig.mat.set_shader_parameter("flash", Color(1.0, 0.95, 0.8, f) if dazed <= 0.0 else Color(0.7, 0.9, 1.0, 0.18 + f))


static func stance(r: Node3D, a: Dictionary, delta: float) -> void:
	## Shared with the apprentices, who copy everything it does.
	var k := clampf(delta * 11.0, 0.0, 1.0)
	var s: float = sin(a.walk) * a.speed
	var turn := func(joint: String, e: Vector3, q := k):
		var j: Node3D = r.joint(joint)
		j.rotation = j.rotation.lerp(e, q)
	turn.call("leg_r", Vector3(s * 0.55, 0, 0))
	turn.call("leg_l", Vector3(-s * 0.55, 0, 0))
	turn.call("shin_r", Vector3(-maxf(-s, 0.0) * 0.7, 0, 0))
	turn.call("shin_l", Vector3(-maxf(s, 0.0) * 0.7, 0, 0))
	var chest: Node3D = r.joint("chest")
	chest.rotation = chest.rotation.lerp(Vector3(-0.16 * a.swing + 0.34 * a.slump + 0.02 * sin(a.t * 3.0), -TAU * a.spin if a.spin > 0.0 else 0.0, 0.05 * s), 1.0 if a.spin > 0.0 else k)
	turn.call("head", Vector3(-0.30 * a.slump + 0.03 * sin(a.t * 2.3), 0.18 * sin(a.t * 0.9), 0.0))
	var up: float = a.arm
	turn.call("arm_r", Vector3(2.7 * up if up >= 0.0 else 0.85, 0, 0.10 + 1.15 * float(a.spin > 0.0 and a.spin < 1.0)) + Vector3(-s * 0.4, 0, 0) * float(up == 0.0), clampf(delta * (26.0 if up < 0.0 else 9.0), 0.0, 1.0))
	turn.call("fore_r", Vector3(0.5 * maxf(up, 0.0) + 0.12, 0, 0))
	turn.call("arm_l", Vector3(s * 0.4 + 0.5 * a.swing, 0, -0.10 - 0.95 * float(a.spin > 0.0 and a.spin < 1.0)))
	turn.call("fore_l", Vector3(0.25 + 0.4 * a.swing, 0, 0))
	turn.call("door", Vector3(0, 2.1 if a.open else 0.0, 0), clampf(delta * 14.0, 0.0, 1.0))
	var snap := 0.5 + 0.5 * sin(a.t * (12.0 if a.swing > 0.0 else 2.0))
	turn.call("claw_a", Vector3(0, 0, 0.35 * snap))
	turn.call("claw_b", Vector3(0, 0, -0.35 * snap))
	turn.call("claw_c", Vector3(-0.35 * snap, 0, 0))
	for lid in ["lid_l", "lid_r"]:
		var j: Node3D = r.joint(lid)
		j.rotation.x = absf(sin(a.t * (17.0 if a.open else 6.0) + (1.7 if lid == "lid_l" else 0.0))) * (0.9 if a.open else 0.22)
	r.pose()
