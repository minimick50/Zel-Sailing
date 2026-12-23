extends CharacterBody3D
## Old Gulper of the lantern pool. Breathes in everything near it: keep your
## distance, and let it swallow its own sporelings (or a bomb). Leaps out to
## belly-flop, and lies there winded. Past half way one flop isn't enough for it, and
## each one sends a wave of mud across the bank.

const Beasts = preload("res://scripts/beasts.gd")
const SporeScript = preload("res://scripts/sporeling.gd")
const FX = preload("res://scripts/fx.gd")
const ShockScript = preload("res://scripts/shockwave.gd")

const MAX_HP := 48

var main: Node
var player: Node3D
var home := Vector3.ZERO
var home_radius := 11.0
var size := 2.4
var health := MAX_HP
var dead := false
var mode := "rise"
var timer := 1.8
var face := Vector3(0, 0, 1)
var hurt := 0.0
var t := 0.0
var visual: Node3D
var rig: Node3D
var gape := 0.0
var cycle := 0
var leap_from := Vector3.ZERO
var leap_to := Vector3.ZERO
var leap_k := 0.0
var winded := false
var pond: Node                 # where it's been moved to, if it isn't in its own pool
var bounces := 0               # flops still to come before it needs a lie down
var hints := {}
var squash := 0.0
var spawnlings: Array = []
var wind_fx: CPUParticles3D


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	set_meta("hit_offset", 1.3)
	collision_layer = 8
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.7
	cs.shape = sh
	cs.position.y = 1.4
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.make(visual, "gulper")
	rig.scale = Vector3.ONE * 3.0
	visual.position.y = -3.6
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.5, 1.0, 0.85)
	glow.omni_range = 9.0
	glow.light_energy = 1.4
	glow.position = Vector3(0, -0.13, -0.12)
	rig.joint("lure2").add_child(glow)
	wind_fx = CPUParticles3D.new()
	wind_fx.amount = 46
	wind_fx.lifetime = 0.7
	wind_fx.local_coords = true
	wind_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wind_fx.emission_box_extents = Vector3(3.6, 1.6, 0.6)
	wind_fx.position = Vector3(0, 1.6, -9.5)
	wind_fx.direction = Vector3(0, 0, 1)
	wind_fx.spread = 4.0
	wind_fx.gravity = Vector3.ZERO
	wind_fx.initial_velocity_min = 9.0
	wind_fx.initial_velocity_max = 13.0
	var q := QuadMesh.new()
	q.size = Vector2(0.18, 0.18)
	q.material = Beasts.Toon.soft(Color(0.9, 1.0, 0.95, 0.75))
	wind_fx.mesh = q
	wind_fx.emitting = false
	visual.add_child(wind_fx)
	main.play_sfx("roar")
	main.shake_camera(0.5)
	main.spawn_burst(home + Vector3.UP * 0.3, Color(0.9, 0.97, 1.0), 40, 0.45)


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	var to: Vector3 = player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to / maxf(dist, 0.01)
	var off: Vector3 = player.global_position - home
	off.y = 0.0
	var fury := health <= MAX_HP / 2
	if pond == null and mode != "rise" and (player.health <= 0 or player.in_boat or off.length() > 24.0):
		main.hud.set_boss("", 0.0)
		_clear_spawn()
		main.lanternmire.gulper_rest()
		queue_free()
		return
	var mouth := 0.08 + 0.05 * sin(t * 2.0)
	wind_fx.emitting = mode == "inhale"
	match mode:
		"rise":
			visual.position.y = lerpf(visual.position.y, 0.0, clampf(3.0 * delta, 0.0, 1.0))
			mouth = 0.5
			if timer <= 0.0:
				visual.position.y = 0.0
				_next()
		"idle":
			face = _turn(face, dir, clampf(3.5 * delta, 0.0, 1.0))
			if timer <= 0.0:
				_next()
		"spit_wind":
			face = _turn(face, dir, clampf(5.0 * delta, 0.0, 1.0))
			mouth = 0.0
			squash = lerpf(squash, 0.22, clampf(8.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				_spit(3 if fury else 2)
				_idle(0.7)
		"inhale_wind":
			face = _turn(face, dir, clampf(5.0 * delta, 0.0, 1.0))
			mouth = 0.25
			if timer <= 0.0:
				mode = "inhale"
				timer = 3.0
				main.play_sfx("wind")
				_hint("inhale", "It's breathing in! Run!")
		"inhale":
			mouth = 0.80
			face = _turn(face, dir, clampf((1.0 if not fury else 1.5) * delta, 0.0, 1.0))
			if int(t * 1.4) != int((t - delta) * 1.4):
				main.play_sfx("wind")
			_breathe(dir, dist, delta)
			if mode == "inhale" and timer <= 0.0:
				_idle(0.9)
		"leap_wind":
			face = _turn(face, dir, clampf(6.0 * delta, 0.0, 1.0))
			squash = lerpf(squash, 0.35, clampf(9.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				mode = "leap"
				leap_k = 0.0
				leap_from = global_position
				var aim: Vector3 = player.global_position - home
				aim.y = 0.0
				leap_to = home + aim.limit_length(home_radius - 2.0)
				leap_to.y = home.y
				main.play_sfx("swing")
		"leap", "leap_back":
			leap_k = minf(leap_k + delta / 0.85, 1.0)
			var at := leap_from.lerp(leap_to, leap_k)
			at.y = lerpf(leap_from.y, leap_to.y, leap_k) + sin(leap_k * PI) * 5.0
			global_position = at
			squash = -0.15
			mouth = 0.3
			if leap_k >= 1.0:
				if mode == "leap":
					_flop()
				else:
					main.spawn_burst(home + Vector3.UP * 0.2, Color(0.9, 0.97, 1.0), 34, 0.4)
					main.play_sfx("splash")
					_idle(1.0)
		"winded":
			mouth = 0.35 + 0.12 * sin(t * 6.0)
			squash = 0.16 + 0.05 * sin(t * 6.0)
			if timer <= 0.0:
				mode = "leap_back"
				leap_k = 0.0
				leap_from = global_position
				leap_to = home
		"choking":
			mouth = 0.55 + 0.25 * sin(t * 13.0)
			squash = 0.10 * sin(t * 17.0)
			if timer <= 0.0:
				_idle(0.6)
	if mode in ["idle", "inhale", "choking", "rise"]:
		squash = lerpf(squash, 0.03 * sin(t * 2.0), clampf(6.0 * delta, 0.0, 1.0)) if mode != "choking" else squash
	winded = mode in ["winded", "choking"]
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(8.0 * delta, 0.0, 1.0))
	visual.scale = Vector3(1.0 + squash * 0.6, 1.0 - squash, 1.0 + squash * 0.6)
	gape = lerpf(gape, mouth, clampf(12.0 * delta, 0.0, 1.0))
	_pose()
	var col := Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0))
	if mode in ["leap_wind", "inhale_wind"] and hurt <= 0.0:
		col = Color(1, 0.4, 0.3, 0.22 + 0.2 * sin(t * 26.0))
	rig.mat.set_shader_parameter("flash", col)
	main.hud.set_boss("Old Gulper", float(health) / MAX_HP)


func _pose() -> void:
	rig.joint("jaw").rotation.x = -gape * 0.75
	rig.joint("body").rotation = Vector3(gape * 0.30, 0, 0.04 * sin(t * 1.3))
	rig.joint("tongue").rotation.x = 0.25 * gape * sin(t * 9.0)
	rig.joint("lure").rotation = Vector3(0.10 * sin(t * 1.7) - gape * 0.35, 0.10 * sin(t * 1.1), 0.12 * sin(t * 1.4))
	rig.joint("lure2").rotation = Vector3(0.25 * sin(t * 1.7 - 0.7), 0, 0.30 * sin(t * 1.4 - 0.7))
	rig.joint("tail").rotation.y = 0.35 * sin(t * 2.4)
	for s in ["l", "r"]:
		var o := 1.0 if s == "r" else -1.0
		rig.joint("fin_" + s).rotation = Vector3(0, 0.35 * sin(t * 2.0 + o) * o, 0.20 * o * sin(t * 3.0))
		rig.joint("leg_" + s).rotation.x = (0.9 if mode.begins_with("leap") and leap_k > 0.0 else 0.0) * -1.0
	rig.pose()


func _next() -> void:
	cycle += 1
	match cycle % 3:
		1:
			mode = "spit_wind"
			timer = 0.7
		2:
			mode = "inhale_wind"
			timer = 0.8
		_:
			mode = "leap_wind"
			timer = 0.8
			bounces = 1 if health <= MAX_HP / 2 else 0


func _idle(time: float) -> void:
	mode = "idle"
	timer = time * (0.7 if health <= MAX_HP / 2 else 1.0)


func _spit(n: int) -> void:
	main.play_sfx("pop")
	spawnlings = spawnlings.filter(func(s): return is_instance_valid(s) and not s.dead)
	for k in n:
		if spawnlings.size() >= 5:
			break
		var s := SporeScript.new()
		s.main = main
		s.home = home
		s.home_radius = 16.0
		var side: Vector3 = face.rotated(Vector3.UP, (k - (n - 1) * 0.5) * 0.7)
		s.position = global_position + side * 3.0 + Vector3.UP * 1.6
		s.velocity = side * 7.0 + Vector3.UP * 5.0
		s.mode = "wake"
		s.timer = 0.7
		main.add_child(s)
		spawnlings.append(s)
	_hint("spit", "Sporelings! Keep them close to that mouth when it breathes in...")


func _breathe(dir: Vector3, dist: float, delta: float) -> void:
	var maw := global_position + face * 1.6 + Vector3.UP * 1.2
	if dist < 13.0 and face.dot(dir) > 0.35:
		var pull := lerpf(8.6, 3.0, clampf(dist / 13.0, 0.0, 1.0))
		player.knock = -dir * pull
		if dist < 2.7:
			player.take_damage(3, dir, true)
			player.knock = dir * 15.0
			main.play_sfx("hurt")
			_idle(1.0)
			return
	for s in get_tree().get_nodes_in_group("sporelings"):
		var d: Vector3 = maw - s.global_position
		if d.length() < 11.0 and face.dot(-Vector3(d.x, 0, d.z).normalized()) > 0.25:
			if s.mode == "asleep":
				s.wake()
			s.mode = "run"
			s.pull = Vector3(d.x, 0, d.z).normalized() * 12.0
			if Vector2(d.x, d.z).length() < 1.9:
				s._die(false)
				_choke(7)
				return
	for b in main.get_children():
		if b.get_script() == main.BombScript:
			var bd: Vector3 = maw - b.global_position
			if bd.length() < 9.0:
				b.global_position += bd.normalized() * 8.0 * delta
				if bd.length() < 1.6:
					b.queue_free()
					_choke(10)
					return


func _choke(dmg: int) -> void:
	mode = "choking"
	timer = 3.6
	health -= dmg
	hurt = 0.35
	main.play_sfx("boom")
	main.shake_camera(0.4)
	SporeScript.puff_cloud(main, global_position + face * 1.8 + Vector3.UP * 1.4)
	_hint("choke", "It swallowed one! Hit it while it chokes!")
	if health <= 0:
		_die()


func _flop() -> void:
	var again := bounces > 0
	bounces -= 1 if again else 0
	if again:
		mode = "leap_wind"
		timer = 0.5
	else:
		mode = "winded"
		timer = 2.4 if health > MAX_HP / 2 else 2.0
	if health <= MAX_HP / 2:
		ShockScript.send(main, Vector3(global_position.x, home.y, global_position.z), 11.0, 10.0, 2, Color(0.24, 0.20, 0.17), Color(0.40, 0.34, 0.27))
	squash = 0.45
	main.play_sfx("boom")
	main.shake_camera(0.6)
	FX.shock_ring(main, global_position, 9.0)
	main.spawn_burst(global_position + Vector3.UP * 0.4, Color(0.55, 0.48, 0.42), 18, 0.3)
	if again:
		_hint("again", "It's going again! Jump the mud!")
	else:
		_hint("flop", "It's winded! Get in there!")
	var d: Vector3 = player.global_position - global_position
	if Vector2(d.x, d.z).length() < 4.6 and d.y < 0.9:
		player.take_damage(2, Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.1 else face)


func hit(_dir: Vector3, dmg: int) -> void:
	if dead or mode == "rise" or hurt > 0.2:
		return
	var by := dmg + 1 if winded else 1
	var shot = main.hitting_shot
	if not winded and mode == "inhale" and shot != null and "kind" in shot and shot.kind != "blaze":
		by = dmg * 2
	elif not winded:
		_hint("tough", "Too blubbery! Wait till it's winded, or feed it something nasty.")
	health -= by
	hurt = 0.3
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3.UP * 1.6, Color(0.6, 1.0, 0.88), 12, 0.15)
	if health <= 0:
		_die()


func grapple_stun() -> void:
	pass


func _hint(key: String, text: String) -> void:
	if not hints.has(key):
		hints[key] = true
		main.hud.show_message(text, 2.4)


func _clear_spawn() -> void:
	for s in spawnlings:
		if is_instance_valid(s) and not s.dead:
			s._die(false)
	spawnlings.clear()


func _die() -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	wind_fx.emitting = false
	main.hud.set_boss("", 0.0)
	_clear_spawn()
	main.play_sfx("roar")
	var at := global_position
	var tw := create_tween()
	for k in 5:
		tw.tween_property(visual, "scale", Vector3(1.0 + k * 0.08, 1.0 + k * 0.10, 1.0 + k * 0.08), 0.16)
		tw.tween_property(visual, "scale", Vector3(1.15 + k * 0.08, 0.9 + k * 0.08, 1.15 + k * 0.08), 0.12)
	tw.tween_callback(func():
		for k in 6:
			SporeScript.puff_cloud(main, at + Vector3(randf_range(-2, 2), 1.0 + randf() * 1.5, randf_range(-2, 2)))
		main.spawn_burst(at + Vector3.UP * 1.5, Color(0.6, 1.0, 0.88), 60, 0.35)
		main.play_sfx("boom")
		main.shake_camera(0.7)
		(pond if pond != null else main.lanternmire).on_gulper_beaten(at)
		queue_free())


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	if to.length_squared() < 0.0001 or from.dot(to) > 0.9995:
		return from
	if from.dot(to) < -0.999:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, w).normalized()
