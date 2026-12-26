extends "res://scripts/stray.gd"
## A lamp that walked off with the coat it was hung on. It keeps its distance, gathers a
## light and lets it go, and the light comes looking for you, slowly. Bat it back, block
## it, or outrun it. Get close and it isn't there any more. After three it has to rest.

const OrbScript = preload("res://scripts/hushorb.gd")

var cold := false           # the ones up north carry frost
var lift := 0.0
var floor_y := 0.0
var look_t := 0.0
var shots := 0
var blink_t := 0.0
var around := 1.0
var lamp: OmniLight3D
var glow := 1.0
var tint := Color(0.62, 1.0, 0.86)


func _ready() -> void:
	health = 4
	size = 1.2
	if cold:
		tint = Color(0.60, 0.88, 1.0)
	debris = tint
	_embody(0.4, 1.7)
	set_meta("hit_offset", 1.35)
	rig = Beasts.make(visual, "hushlight", {} if not cold else {0: Color(0.26, 0.36, 0.52), 5: Color(0.60, 0.88, 1.0, 2.6), 8: Color(0.80, 0.84, 0.90), 9: Color(0.70, 0.84, 0.96)})
	rig.set_process(false)
	visual.scale = Vector3.ONE * 1.1
	lamp = OmniLight3D.new()
	lamp.light_color = tint
	lamp.omni_range = 5.0
	lamp.light_energy = 1.2
	lamp.position = Vector3(0, 1.35, -0.5)
	visual.add_child(lamp)
	floor_y = home.y
	timer = randf_range(1.0, 2.5)
	around = 1.0 if randf() < 0.5 else -1.0


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	blink_t = maxf(blink_t - delta, 0.0)
	var to := to_player()
	var dist := to.length()
	var move := Vector3.ZERO
	var on := keen(17.0)
	var want := 1.0
	var high := 0.45
	match mode:
		"idle":
			if on:
				mode = "drift"
				main.play_sfx("chime")
			else:
				move = amble(1.5)
				turn(move if move.length() > 0.1 else Vector3(sin(t * 0.3), 0, cos(t * 0.3)), 3.0, delta)
		"drift":
			if not on:
				mode = "idle"
			turn(to, 5.0, delta)
			var side := face.cross(Vector3.UP) * around
			move = side * 1.7 + face * clampf(dist - 7.0, -1.0, 1.0) * 2.4
			if randf() < delta * 0.25:
				around = -around
			if timer <= 0.0:
				mode = "gather"
				timer = 0.95
				main.play_sfx("whirr")
		"gather":
			turn(to, 6.0, delta)
			want = 1.0 + 3.2 * (1.0 - timer / 0.95)
			if hurt > 0.1:
				mode = "drift"
				timer = 1.2
			elif timer <= 0.0:
				_let_go()
		"spent":
			# Guttering. This is when to get it.
			want = 0.18 + 0.10 * sin(t * 23.0)
			high = 0.0
			if timer <= 0.0:
				mode = "drift"
				timer = 1.0
				shots = 0
	if on and dist < 3.1 and blink_t <= 0.0 and mode in ["drift", "gather"]:
		_blink()
	look_t -= delta
	if look_t <= 0.0:
		look_t = 0.2
		var from := global_position + Vector3.UP * 2.5
		var under := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 9.0, 1))
		if not under.is_empty():
			floor_y = under.position.y
	lift = lerpf(lift, high + 0.12 * sin(t * 2.2), clampf(delta * 3.0, 0.0, 1.0))
	velocity.x = move_toward(velocity.x, move.x, 9.0 * delta)
	velocity.z = move_toward(velocity.z, move.z, 9.0 * delta)
	velocity.y = clampf((floor_y + lift - global_position.y) * 6.0, -6.0, 6.0)
	main.might.step(self)
	var off := global_position - home
	off.y = 0.0
	if off.length() > home_radius:
		global_position -= off.normalized() * (off.length() - home_radius)
		around = -around
	look_along(delta, 7.0)
	glow = lerpf(glow, want, clampf(delta * 9.0, 0.0, 1.0))
	lamp.light_energy = 1.2 * glow
	_pose()
	glint()


func _pose() -> void:
	var beat := sin(t * (7.0 if mode != "spent" else 2.6))
	rig.joint("body").rotation = Vector3(-0.10 - 0.035 * Vector2(velocity.x, velocity.z).length() + (0.35 if mode == "spent" else 0.0), 0, 0.06 * sin(t * 1.4))
	rig.joint("lamp").rotation = Vector3(0, 0, 0.14 * sin(t * 2.7))
	rig.joint("lamp").scale = Vector3.ONE * (1.0 + 0.10 * (glow - 1.0))
	rig.joint("tail").rotation = Vector3(0.22 + 0.10 * sin(t * 3.0), 0, 0.10 * sin(t * 2.2))
	for s in [["r", 1.0], ["l", -1.0]]:
		rig.joint("wing_" + s[0]).rotation = Vector3(0, s[1] * (0.35 + 0.55 * beat), 0)
		rig.joint("hand_" + s[0]).rotation = Vector3(1.1 if mode == "gather" else 0.1 * beat, 0, 0)
	rig.pose()


func _let_go() -> void:
	shots += 1
	var orb := OrbScript.new()
	orb.main = main
	orb.shooter = self
	orb.cold = cold
	orb.tint = tint
	orb.position = global_position + Vector3.UP * 1.4 + face * 0.7
	orb.velocity = face * 4.0 + Vector3.UP * 1.2
	main.add_child(orb)
	main.play_sfx("chime")
	if shots >= 3:
		mode = "spent"
		timer = 3.0
	else:
		mode = "drift"
		timer = randf_range(1.8, 2.8)


func _blink() -> void:
	blink_t = 4.5
	main.play_sfx("ice" if cold else "tick")
	main.spawn_burst(global_position + Vector3.UP * 1.3, tint, 20, 0.14)
	var best := global_position
	var far := 0.0
	for i in 7:
		var a := randf() * TAU
		var p := player.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(6.0, 8.0)
		var off := p - home
		off.y = 0.0
		if off.length() > home_radius:
			p = home + off.normalized() * home_radius
		var d := Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()
		if d > far:
			far = d
			best = Vector3(p.x, floor_y + 1.2, p.z)
	global_position = best
	velocity = Vector3.ZERO
	mode = "drift"
	timer = 0.9
	main.spawn_burst(best + Vector3.UP * 0.8, tint, 20, 0.14)
