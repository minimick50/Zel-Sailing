extends CharacterBody3D
## The Rime Jarl, a drowned warlord. Wide axe sweeps you can block, and an
## overhead slam that sends a line of ice through the ground: step aside or jump,
## then strike while the axe is stuck. Fire bites deep.

const Fighter = preload("res://scripts/fighter.gd")
const Beasts = preload("res://scripts/beasts.gd")

const MAX_HP := 52

var main: Node
var player: Node3D
var home := Vector3.ZERO
var swept := 0               # sweeps since he last brought the axe down
var lair: Node               # who to tell: Rimehold, or Marlo's ring
var home_radius := 11.0
var size := 2.3
var health := MAX_HP
var dead := false
var mode := "rise"
var timer := 2.2
var face := Vector3(0, 0, 1)
var hurt := 0.0
var t := 0.0
var visual: Node3D
var body: Node3D
var slams := 0
var howled := false
var spikes: Array = []
var hints := {}
var parry_t := 0.0


func _ready() -> void:
	if lair == null:
		lair = main.rimehold
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	set_meta("hit_offset", 1.8)
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.95
	cap.height = 3.6
	cs.shape = cap
	cs.position.y = 1.8
	add_child(cs)
	visual = Node3D.new()
	visual.scale = Vector3.ONE * 1.75
	visual.position.y = -4.4
	add_child(visual)
	body = Fighter.make(visual, "jarl", "jarl_axe")
	main.play_sfx("thunder")
	main.shake_camera(0.6)


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	parry_t = maxf(parry_t - delta, 0.0)
	velocity.y -= 24.0 * delta
	var to_p: Vector3 = player.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	var dirp := to_p / maxf(dist, 0.01)
	var from_home: Vector3 = player.global_position - home
	from_home.y = 0.0
	var fury := health <= MAX_HP / 2
	var move := Vector3.ZERO
	var act := "idle"
	if mode != "rise" and (player.health <= 0 or player.in_boat or from_home.length() > home_radius + 14.0):
		main.hud.set_boss("", 0.0)
		lair.jarl_rest()
		queue_free()
		return
	match mode:
		"rise":
			act = "roar"
			visual.position.y = lerpf(visual.position.y, 0.0, clampf(3.5 * delta, 0.0, 1.0))
			if int(t * 12.0) != int((t - delta) * 12.0):
				main.spawn_burst(global_position + Vector3(randf_range(-1.5, 1.5), 0.3, randf_range(-1.5, 1.5)), Color(0.85, 0.95, 1.0), 6, 0.25)
			if timer <= 0.0:
				visual.position.y = 0.0
				mode = "approach"
				timer = 0.8
		"approach":
			face = _turn(face, dirp, clampf(4.5 * delta, 0.0, 1.0))
			if dist > 3.0:
				move = face * (3.7 if fury else 3.1)
			if timer <= 0.0:
				if dist < 3.9 and swept < 2:
					swept += 1
					mode = "windup"
					timer = 0.62 if fury else 0.78
				elif dist < 13.0:
					swept = 0
					mode = "slam_wind"
					timer = 0.95
				else:
					timer = 0.4
		"windup":
			act = "windup"
			face = _turn(face, dirp, clampf(3.5 * delta, 0.0, 1.0))
			if timer <= 0.0:
				_sweep(dirp, dist)
		"sweep":
			act = "slash"
			move = face * 1.5
			if timer <= 0.0:
				mode = "approach"
				slams += 1
				timer = randf_range(0.7, 1.3) if not fury else randf_range(0.4, 0.9)
				if fury and not howled:
					howled = true
					mode = "howl"
					timer = 1.6
					main.play_sfx("howl")
					main.hud.show_message("The Jarl calls his wolves!", 2.0)
					lair.call_wolves(2)
		"slam_wind":
			act = "slam_wind"
			if timer > 0.3:
				face = _turn(face, dirp, clampf(5.0 * delta, 0.0, 1.0))
			if timer <= 0.0:
				_slam(fury)
		"stuck":
			act = "slam"
			if timer <= 0.0:
				mode = "approach"
				timer = 0.7
		"howl":
			act = "roar"
			if timer <= 0.0:
				mode = "approach"
				timer = 0.5
		"staggered":
			act = "stagger"
			if timer <= 0.0:
				mode = "approach"
				timer = 0.5
	velocity.x = move_toward(velocity.x, move.x, 20.0 * delta)
	velocity.z = move_toward(velocity.z, move.z, 20.0 * delta)
	move_and_slide()
	var off := global_position - home
	off.y = 0.0
	if off.length() > home_radius:
		global_position -= off.normalized() * (off.length() - home_radius)
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(9.0 * delta, 0.0, 1.0))
	if parry_t > 0.0:
		act = "parry"
	body.animate(delta * 0.82, act, Vector2(velocity.x, velocity.z).length() * 0.75)
	var col := Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0))
	if mode in ["windup", "slam_wind"] and hurt <= 0.0:
		col = Color(1, 0.35, 0.25, 0.25 + 0.25 * sin(t * 28.0))
	body.flash(col)
	main.hud.set_boss("The Rime Jarl", float(health) / MAX_HP)
	_update_spikes(delta)


func open_guard() -> bool:
	return mode in ["stuck", "staggered"]


func _sweep(dirp: Vector3, dist: float) -> void:
	mode = "sweep"
	timer = 0.45
	main.play_sfx("swing")
	if dist < 4.3 and face.dot(dirp) > 0.25 and absf(player.global_position.y - global_position.y) < 2.4:
		if player.take_damage(2, dirp):
			mode = "staggered"
			timer = 1.5
			main.play_sfx("clang")
			main.shake_camera(0.3)
			_hint("block", "His axe rings off your shield! Hit him while he reels!")


func _slam(fury: bool) -> void:
	mode = "stuck"
	timer = 1.9 if not fury else 1.5
	main.play_sfx("boom")
	main.play_sfx("ice")
	main.shake_camera(0.5)
	_hint("slam", "His axe is stuck in the ice. Now's your chance!")
	for off in ([-0.42, 0.0, 0.42] if fury else [0.0]):
		var d: Vector3 = face.rotated(Vector3.UP, off)
		for k in 8:
			spikes.append({"at": global_position + d * (2.4 + k * 1.45), "wait": 0.05 + k * 0.085, "node": null, "left": 1.3, "hit": false})


func _update_spikes(delta: float) -> void:
	for s in spikes:
		s.wait -= delta
		if s.wait > 0.0:
			continue
		if s.node == null:
			var c: Vector3 = s.at - home
			c.y = 0.0
			if c.length() > home_radius + 2.0:
				s.left = 0.0
				continue
			var n := Beasts.frost(main, "ice_spikes", s.at, randf() * TAU, 1.0)
			n.scale = Vector3(1.0, 0.05, 1.0)
			s.node = n
			var tw := n.create_tween()
			tw.tween_property(n, "scale", Vector3.ONE * randf_range(1.2, 1.55), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			main.spawn_burst(s.at + Vector3.UP * 0.3, Color(0.8, 0.95, 1.0), 8, 0.18)
		s.left -= delta
		if not s.hit and s.left > 0.8:
			var d: Vector3 = player.global_position - s.at
			if Vector2(d.x, d.z).length() < 1.05 and d.y < 1.1:
				s.hit = true
				player.take_damage(2, face, true)
		if s.left < 0.3 and is_instance_valid(s.node):
			s.node.scale.y = maxf(s.left / 0.3, 0.02) * 1.3
		if s.left <= 0.0 and is_instance_valid(s.node):
			s.node.queue_free()
	spikes = spikes.filter(func(s): return s.left > 0.0)


func counter_window() -> bool:
	return not dead and mode == "windup"


func counter_hit(dir: Vector3, dmg: int) -> void:
	mode = "staggered"
	timer = 1.8
	hurt = 0.0
	hit(dir, dmg)


func grapple_stun() -> void:
	pass


func hit(dir: Vector3, dmg: int) -> void:
	if dead or mode == "rise" or hurt > 0.2:
		return
	var shot = main.hitting_shot
	var burning: bool = shot != null and "aflame" in shot and shot.aflame
	var hurt_by := dmg
	if burning:
		hurt_by = dmg + 4
		_hint("fire", "Fire! It cracks him to the core!")
		main.spawn_burst(global_position + Vector3.UP * 2.0, Color(1.0, 0.6, 0.2), 24, 0.25)
	elif not open_guard():
		if dmg <= 2 and face.dot(-dir) > 0.3 and randf() < 0.6:
			main.play_sfx("clang")
			main.spawn_burst(global_position + Vector3.UP * 1.9 + face * 1.0, Color(0.8, 0.95, 1.0), 8, 0.12)
			parry_t = 0.25
			hurt = 0.25
			_hint("armour", "Frozen mail turns the blade. Bait his slam, or bring fire.")
			return
		hurt_by = maxi(1, dmg / 2)
	else:
		hurt_by = dmg + 1
	health -= hurt_by
	hurt = 0.32
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3.UP * 1.9, Color(0.75, 0.93, 1.0), 12, 0.15)
	if health <= 0:
		_die()


func _hint(key: String, text: String) -> void:
	if not hints.has(key):
		hints[key] = true
		main.hud.show_message(text, 2.6)


func _die() -> void:
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	main.hud.set_boss("", 0.0)
	for s in spikes:
		if is_instance_valid(s.node):
			s.node.queue_free()
	spikes.clear()
	body.flash(Color(0.75, 0.95, 1.0, 0.85))
	main.play_sfx("thunder")
	main.shake_camera(0.6)
	Beasts.frost(self, "seal_ice", Vector3.ZERO, 0.4, 2.2)
	var at := global_position
	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_callback(func():
		for k in 5:
			main.spawn_burst(at + Vector3(randf_range(-0.8, 0.8), 0.6 + k * 0.7, randf_range(-0.8, 0.8)), Color(0.75, 0.94, 1.0), 22, 0.3)
		main.play_sfx("ice")
		main.play_sfx("boom")
		main.shake_camera(0.7)
		lair.on_jarl_beaten(at)
		queue_free())


func _exit_tree() -> void:
	for s in spikes:
		if is_instance_valid(s.node):
			s.node.queue_free()


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	if to.length_squared() < 0.0001:
		return from
	if from.dot(to) > 0.9995:
		return to.normalized()
	if from.dot(to) < -0.999:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, w).normalized()
