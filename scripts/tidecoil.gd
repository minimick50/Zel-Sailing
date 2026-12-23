extends Node3D
## The Tidecoil: a great sea serpent lurking in the Coilwater, a ring of rocks
## north-west of Stone Isle. Fought from the boat: it surfaces, lobs water bombs,
## and (once hurt) lunges up from below. Only the cannon can hurt it.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const TidebombScript = preload("res://scripts/tidebomb.gd")

const LAIR := Vector3(-150, 0, -165)
const LAIR_R := 42.0
const MAX_HP := 27

var main: Node
var size := 2.0
var full := MAX_HP
var health := MAX_HP
var bell: Node                 # who called it up, if it's a rematch
var anger := 0                 # how many of those it's lost
var dead := false
var engaged := false
var mode := "lurk"
var timer := 0.0
var rise := 0.0
var rise_goal := 0.0
var hurt := 0.0
var hits_this_rise := 0
var shots_left := 0
var shot_timer := 0.0
var goal := Vector3.ZERO
var facing := 0.0
var warn: MeshInstance3D
var warn_mat: StandardMaterial3D
var head: Node3D
var rig: Node3D
var jaw: Node3D
var neck: Array = []
var humps: Array = []
var mats: Array = []
var bubble_t := 0.0
var lunge_next := false


func _ready() -> void:
	add_to_group("hittable")
	global_position = LAIR
	head = Node3D.new()
	head.scale = Vector3.ONE * 1.5
	add_child(head)
	rig = Beasts.make(head, "tidecoil_head")
	rig.scale = Vector3.ONE * 2.15
	jaw = rig.joint("jaw")
	mats.append(rig.mat)
	for i in 6:
		var s := Beasts.piece(self, "tidecoil_neck")
		s.top_level = true
		s.set_meta("fat", 2.95 - i * 0.05)
		mats.append(s.material_override)
		neck.append(s)
	for h in 3:
		var hump := Beasts.piece(self, "tidecoil_hump")
		hump.top_level = true
		hump.scale = Vector3.ONE * (3.0 - h * 0.35)
		mats.append(hump.material_override)
		humps.append(hump)
	warn = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 3.6
	tm.outer_radius = 4.6
	warn.mesh = tm
	warn_mat = Toon.unshaded(Color(1, 1, 1, 0.0), true)
	warn.material_override = warn_mat
	warn.top_level = true
	warn.visible = false
	add_child(warn)
	_apply_rise()


func _physics_process(delta: float) -> void:
	if dead:
		return
	if engaged and main.state == "dialog":
		# The fight waits while you read or talk.
		global_position.y = main.wave_height(global_position.x, global_position.z) + 1.5
		_apply_rise()
		return
	hurt = maxf(hurt - delta, 0.0)
	timer -= delta
	var boat: Node3D = main.boat
	var to_lair: Vector3 = boat.global_position - LAIR
	to_lair.y = 0.0
	var inside: bool = to_lair.length() < LAIR_R - 4.0 and main.player.in_boat and main.state == "play" and main.player.health > 0
	if not engaged and inside:
		_engage(true)
	elif engaged and (to_lair.length() > LAIR_R + 18.0 or not main.player.in_boat or main.state != "play" or main.player.health <= 0):
		_engage(false)
	var to_boat: Vector3 = boat.global_position - global_position
	to_boat.y = 0.0
	match mode:
		"lurk":
			rise_goal = 0.0
			global_position = global_position.move_toward(Vector3(LAIR.x, global_position.y, LAIR.z), delta * 10.0)
		"submerged":
			rise_goal = 0.0
			var flat_goal := Vector3(goal.x, global_position.y, goal.z)
			global_position = global_position.move_toward(flat_goal, delta * 22.0)
			bubble_t -= delta
			if bubble_t <= 0.0:
				bubble_t = 0.25
				main.spawn_burst(Vector3(global_position.x, main.wave_height(global_position.x, global_position.z), global_position.z), Color(0.85, 0.95, 1.0), 4, 0.18)
			if timer <= 0.0 and Vector2(global_position.x - goal.x, global_position.z - goal.z).length() < 1.0:
				_set_mode("rising")
		"rising":
			rise_goal = 1.0
			if rise > 0.95:
				_set_mode("surfaced")
		"surfaced":
			rise_goal = 1.0
			shot_timer -= delta
			if shot_timer <= 0.0 and shots_left > 0:
				shots_left -= 1
				shot_timer = 0.9 if _phase2() else 1.3
				_spit()
			if timer <= 0.0 or hits_this_rise >= 2:
				_set_mode("diving")
		"diving":
			rise_goal = 0.0
			if rise < 0.05:
				_set_mode("submerged")
		"lunge_warn":
			rise_goal = 0.0
			global_position = global_position.move_toward(Vector3(goal.x, global_position.y, goal.z), delta * 30.0)
			warn.visible = true
			warn.global_position = Vector3(goal.x, main.wave_height(goal.x, goal.z) + 0.15, goal.z)
			var blink := 0.35 + 0.35 * absf(sin(timer * 14.0))
			warn_mat.albedo_color = Color(1.0, 0.95, 0.8, blink)
			if timer <= 0.0:
				_erupt()
		"lunged":
			rise_goal = 1.0
			if timer <= 0.0 or hits_this_rise >= 2:
				_set_mode("diving")
	if mode in ["surfaced", "lunged", "rising"] and to_boat.length() > 0.5:
		facing = lerp_angle(facing, atan2(-to_boat.x, -to_boat.z), clampf(delta * 3.0, 0.0, 1.0))
	rise = move_toward(rise, rise_goal, delta * (3.0 if mode == "lunged" else 1.4))
	global_position.y = main.wave_height(global_position.x, global_position.z) + 1.5
	_apply_rise()
	var flash := clampf(hurt * 3.0, 0.0, 1.0)
	for m in mats:
		m.set_shader_parameter("flash", Color(1, 1, 1, flash))
	if engaged:
		if bell != null:
			bell.bar()
		else:
			main.hud.set_boss("The Tidecoil", float(health) / full)


func _phase2() -> bool:
	# A rematch starts where the last one left off: in a temper.
	return bell != null or health <= full / 2


func _apply_rise() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var base := global_position - Vector3.UP * 1.5
	var fwd := Vector3(-sin(facing), 0, -cos(facing))
	var right := Vector3(-fwd.z, 0, fwd.x)
	var sway := sin(t * 1.6) * 0.5
	var h := lerpf(-8.0, 7.0, rise)
	var head_pos := base + Vector3.UP * h + right * sway + fwd * 0.6
	head.global_position = head_pos
	head.global_rotation = Vector3(-0.15 + sin(t * 2.0) * 0.05, facing, sway * 0.15)
	var open := 0.0
	if mode == "surfaced" and shot_timer < 0.35 and shots_left >= 0:
		open = 0.5
	if mode == "lunged":
		open = 0.7
	jaw.rotation.x = lerpf(jaw.rotation.x, -0.06 - open, 0.2)
	var spread := 0.35 if mode == "lunged" or open > 0.0 else 0.0
	for side in ["l", "r"]:
		var out := 1.0 if side == "r" else -1.0
		rig.joint("frill_" + side).rotation.y = lerpf(rig.joint("frill_" + side).rotation.y, (spread + 0.12 * sin(t * 2.6)) * out, 0.2)
	rig.pose()
	# Neck: curve from below the water up to the back of the head.
	for i in neck.size():
		var f := float(i + 1) / (neck.size() + 1)
		var p := base + Vector3.UP * lerpf(-3.0, h - 0.4, f) - fwd * sin(f * PI) * 1.2 + right * sway * f
		neck[i].global_transform = Transform3D(Basis(Vector3.UP, facing).scaled(Vector3.ONE * float(neck[i].get_meta("fat"))), p)
		neck[i].visible = p.y > base.y - 1.5
	# Humps trail away behind the head.
	for k in humps.size():
		var hp: Vector3 = base - fwd * (8.0 + k * 6.5) + right * sin(t * 1.2 + k * 1.7) * 1.5
		hp.y = main.wave_height(hp.x, hp.z) + lerpf(-5.0, 0.0, clampf(rise * 1.3 - k * 0.15, 0.0, 1.0)) + sin(t * 2.0 + k) * 0.2
		humps[k].global_position = hp
		humps[k].global_transform = Transform3D(Basis(Vector3.UP, facing + sin(t * 0.8 + k) * 0.3).scaled(Vector3.ONE * (3.0 - k * 0.35)), hp)
		humps[k].visible = rise > 0.05
	head.visible = rise > 0.02
	if is_in_group("hittable") != (rise > 0.7):
		if rise > 0.7:
			add_to_group("hittable")
		else:
			remove_from_group("hittable")


func _engage(on: bool) -> void:
	engaged = on
	if on:
		if bell == null:
			main.hud.show_message("The Tidecoil rises from the deep!\nShoot its head with your cannon (click)!", 3.5)
		else:
			main.hud.show_message("It remembers you.", 2.5)
		main.play_sfx("roar")
		goal = _spot_near_boat(20.0, 26.0)
		_set_mode("submerged")
		timer = 1.0
	else:
		main.hud.set_boss("", 0.0)
		warn.visible = false
		health = full
		_set_mode("lurk")


func _set_mode(m: String) -> void:
	mode = m
	match m:
		"submerged":
			warn.visible = false
			if not engaged:
				mode = "lurk"
				return
			if _phase2() and lunge_next:
				lunge_next = false
				mode = "lunge_warn"
				var boat: Node3D = main.boat
				goal = boat.global_position + boat.velocity * 1.1
				goal = _clamp_to_lair(goal)
				goal.y = 0.0
				timer = 1.4
				main.hud.show_message("The water churns under you. Move!", 1.4)
				return
			lunge_next = true
			goal = _spot_near_boat(18.0, 26.0)
			timer = (1.6 if _phase2() else 2.4) / (1.0 + 0.08 * anger)
		"rising":
			main.play_sfx("splash")
			main.spawn_burst(Vector3(global_position.x, 0.5, global_position.z), Color(0.85, 0.95, 1.0), 30, 0.3)
		"surfaced":
			main.play_sfx("roar")
			hits_this_rise = 0
			timer = 6.5 if not _phase2() else 5.5
			shots_left = 3 if not _phase2() else 5
			shot_timer = 0.8
		"diving":
			main.spawn_burst(Vector3(global_position.x, 0.5, global_position.z), Color(0.85, 0.95, 1.0), 20, 0.25)


func _clamp_to_lair(p: Vector3) -> Vector3:
	var d := p - LAIR
	d.y = 0.0
	if d.length() > LAIR_R - 8.0:
		d = d.normalized() * (LAIR_R - 8.0)
	return LAIR + d


func _spot_near_boat(rmin: float, rmax: float) -> Vector3:
	var boat: Node3D = main.boat
	var best := LAIR
	for i in 10:
		var a := randf() * TAU
		var p: Vector3 = boat.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(rmin, rmax)
		var d := p - LAIR
		d.y = 0.0
		if d.length() < LAIR_R - 6.0:
			return Vector3(p.x, 0, p.z)
		best = _clamp_to_lair(p)
	return best


func _spit() -> void:
	var boat: Node3D = main.boat
	var b := TidebombScript.new()
	b.main = main
	main.add_child(b)
	var from: Vector3 = head.global_position + Vector3(-sin(facing), 0, -cos(facing)) * 1.6
	b.global_position = from
	var lead: Vector3 = boat.global_position + boat.velocity * randf_range(0.6, 1.4)
	var d := lead - from
	var flat := Vector3(d.x, 0, d.z)
	var flight := clampf(flat.length() / 16.0, 0.9, 2.2)
	b.velocity = flat / flight + Vector3.UP * ((d.y + 0.5 * 11.0 * flight * flight) / flight)
	main.play_sfx("swing")


func _erupt() -> void:
	warn.visible = false
	global_position = Vector3(goal.x, global_position.y, goal.z)
	rise = 0.3
	main.play_sfx("roar")
	main.play_sfx("splash")
	main.shake_camera(0.5)
	main.spawn_burst(Vector3(goal.x, 0.8, goal.z), Color(0.85, 0.95, 1.0), 40, 0.35)
	var boat: Node3D = main.boat
	var d: Vector3 = boat.global_position - goal
	d.y = 0.0
	if d.length() < 5.0:
		main.sea_bite(d.normalized() if d.length() > 0.1 else Vector3.FORWARD)
	mode = "lunged"
	hits_this_rise = 0
	timer = 3.0


func hit(_dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.15 or rise < 0.7:
		return
	if dmg < 3:
		main.hud.show_message("Your blow glances off its scales. Use the cannon!", 2.0)
		return
	health -= dmg
	hurt = 0.4
	hits_this_rise += 1
	main.play_sfx("hit")
	main.shake_camera(0.25)
	main.spawn_burst(head.global_position, Color(1.0, 0.8, 0.4), 24, 0.28)
	if health <= 0:
		_die()
	elif health <= full / 2 and health + dmg > full / 2:
		if bell != null:
			bell.half(self)
		else:
			main.hud.show_message("The Tidecoil thrashes in fury!\nOld wreckage churns up from the deep.", 2.5)
		var bp: Vector3 = main.boat.global_position
		for k in 2:
			var off := Vector3(randf_range(-6, 6), 0.5, randf_range(-6, 6))
			main.spawn_pickup("plank", 2, bp + off, false, true)


func _die() -> void:
	dead = true
	remove_from_group("hittable")
	warn.visible = false
	main.hud.set_boss("", 0.0)
	main.play_sfx("roar")
	(bell if bell != null else main).on_tidecoil_slain(Vector3(global_position.x, 0.5, global_position.z))
	var tw := create_tween()
	tw.tween_method(_set_rise, rise, 1.15, 0.6)
	tw.tween_method(_set_rise, 1.15, 0.0, 2.6).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)


func _set_rise(v: float) -> void:
	rise = v
	_apply_rise()
