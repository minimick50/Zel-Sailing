extends "res://scripts/stray.gd"
## The Late Shift. They went down with something a good while back, and nobody told them they could stop.
## Up the beach at dusk, back in at dawn. Knock one down and he'll pull himself together, unless you see to it.

const Fighter = preload("res://scripts/fighter.gd")
const ARRIVE := ["EVENING.", "RIGHT THEN.", "IS IT TIME?", "WHO'S GOT THE KEYS?", "NOT AGAIN."]
const KNOCK := ["THAT'S COMING OUT OF YOUR WAGES", "I'M TELLING THE FOREMAN", "MY LUNCH WAS IN THERE"]
const DONE := ["THAT'S ME DONE.", "SAME AGAIN TOMORROW.", "LAST ONE OUT."]

var body: Node3D
var heaped := false            # been down once already
var up := 0.0                  # how far out of the sand he's come
var swipe := false
var drip := 0.0


func _ready() -> void:
	health = 5
	size = 1.05
	debris = Color(0.40, 0.56, 0.48)
	_embody(0.42, 1.7)
	var g := randi() % 3
	var look := Fighter.raider(randi())
	look.merge({0: [Color(0.52, 0.66, 0.58), Color(0.44, 0.60, 0.62), Color(0.60, 0.66, 0.52)][g], 1: Color(0.24, 0.32, 0.26), 2: Color(0.20, 0.28, 0.30), 4: Color(0.62, 0.66, 0.58), 5: Color(0.18, 0.24, 0.28),
		9: Color(0.32, 0.36, 0.28), 12: Color(0.46, 0.44, 0.26), 14: Color(0.36, 0.46, 0.34)}, true)
	body = Fighter.make(visual, "redsail", "", look)
	body.rig.mat.set_shader_parameter("iris_color", Color(0.95, 0.90, 0.45))
	body.rig.mat.set_shader_parameter("eye_glow", 0.8)
	rig = body.rig
	# Things have moved in.
	for q in [["chest", Vector3(0.18, 0.16, -0.16), 0.55], ["chest", Vector3(-0.14, 0.30, 0.14), 0.7], ["head", Vector3(0.14, 0.42, 0.10), 0.5]]:
		if rig.joints.has(q[0]):
			var s := Toon.add(rig.joint(q[0]), Toon.model(["rf_star", "rf_shell", "rf_tubes"][(g + int(q[2] * 10)) % 3]), [Color(0.96, 0.52, 0.34), Color(0.94, 0.88, 0.80), Color(0.72, 0.60, 0.90)][(g + int(q[2] * 20)) % 3], q[1], Vector3(randf() * 60 - 30, randf() * 360, 0), Vector3.ONE * 0.22 * q[2])
			s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mode = "under"
	_hide(true)


func _hide(on: bool) -> void:
	visible = not on
	if on:
		remove_from_group("hittable")
		remove_from_group("enemies")
	elif not is_in_group("hittable"):
		add_to_group("hittable")
		add_to_group("enemies")


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	var on_shift: bool = main.night > 0.55
	var to := to_player()
	var dist := to.length()
	var move := Vector3.ZERO
	var act := "idle"
	match mode:
		"under":
			up = 0.0
			if on_shift and timer <= 0.0 and player.global_position.distance_to(home) < 34.0:
				mode = "rise"
				timer = 1.6
				global_position = home + Vector3.UP * 0.1
				_hide(false)
				main.sounds.at("groan", global_position, 3.0)
				if dist < 20.0:
					main.hitmarks.shout(ARRIVE[randi() % ARRIVE.size()], global_position + Vector3.UP * 2.3)
			return
		"rise":
			up = clampf(1.0 - timer / 1.6, 0.0, 1.0)
			if fmod(t, 0.16) < delta:
				main.spawn_burst(global_position + Vector3(randf_range(-0.4, 0.4), 0.1, randf_range(-0.4, 0.4)), Color(0.80, 0.72, 0.52), 4, 0.10)
			act = "stagger"
			if timer <= 0.0:
				up = 1.0
				mode = "plod"
				timer = 1.0
		"plod":
			if not on_shift:
				mode = "clock_off"
				timer = 1.6
				if dist < 24.0:
					main.hitmarks.shout(DONE[randi() % DONE.size()], global_position + Vector3.UP * 2.3)
			elif keen(16.0):
				turn(to, 4.0, delta)
				move = face * 2.0 if dist > 1.7 else Vector3.ZERO
				if dist < 2.0 and timer <= 0.0:
					mode = "reach"
					timer = 0.75
					main.sounds.at("groan", global_position, 2.0)
			else:
				move = amble(1.1)
				if move == Vector3.ZERO:
					# Up and down, up and down.
					move = Vector3(sin(t * 0.35 + home.x), 0, cos(t * 0.27)) * 0.9
				turn(move, 2.5, delta)
				if fmod(t, 17.0) < delta and dist < 30.0:
					main.sounds.at("groan", global_position, 0.0)
		"reach":
			act = "slam_wind"
			turn(to, 3.0, delta)
			if timer <= 0.0:
				mode = "slap"
				timer = 0.9
				main.play_sfx("swing")
				main.sounds.at("slap", global_position, 4.0)
				if dist < 2.3 and face.dot(to.normalized()) > 0.3 and absf(player.global_position.y - global_position.y) < 1.6:
					if player.take_damage(1, to.normalized()):
						velocity = -to.normalized() * 5.0 + Vector3.UP * 2.0
						timer = 2.0
		"slap":
			act = "slam"
			if timer <= 0.0:
				mode = "plod"
				timer = randf_range(0.7, 1.4)
		"heap":
			up = move_toward(up, 0.22, delta * 5.0)
			visual.rotation.z = 0.05 * sin(t * (9.0 + 16.0 * maxf(1.0 - timer, 0.0)))
			if timer <= 0.0:
				mode = "rise"
				timer = 0.9
				health = 3
				visual.rotation.z = 0.0
				main.hitmarks.shout("WHERE WAS I", global_position + Vector3.UP * 1.8)
		"clock_off":
			up = clampf(timer / 1.6, 0.0, 1.0)
			if timer <= 0.0:
				mode = "under"
				timer = 4.0
				_hide(true)
				return
	tread(move if hurt <= 0.0 else Vector3.ZERO, 24.0, delta)
	look_along(delta, 7.0)
	visual.position.y = lerpf(-1.75, 0.0, up)
	body.animate(delta, act, Vector2(velocity.x, velocity.z).length() if hurt <= 0.0 else 0.0)
	body.flash(Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 0.9)) if hurt > 0.0 else Color(1, 0.35, 0.25, 0.3 + 0.3 * sin(t * 30.0)) if mode == "reach" else Color(0, 0, 0, 0))
	drip -= delta
	if drip <= 0.0 and up > 0.9:
		drip = randf_range(1.5, 4.0)
		main.spawn_burst(global_position + Vector3.UP * 0.9, Color(0.70, 0.88, 0.96), 4, 0.06)


func counter_window() -> bool:
	return not dead and mode == "reach"


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2 or mode in ["under", "clock_off"]:
		return
	if mode == "heap":
		main.play_sfx("pop")
		_die(true)
		return
	if health - dmg <= 0 and not heaped:
		heaped = true
		health = 1
		hurt = 0.35
		mode = "heap"
		timer = 3.6
		main.play_sfx("hit")
		main.spawn_burst(global_position + Vector3.UP * 0.8, debris, 26, 0.18)
		main.hitmarks.shout(KNOCK[randi() % KNOCK.size()], global_position + Vector3.UP * 1.5)
		if main.might.told("lateshift"):
			main.hud.toast("He's only in bits. Hit the bits, or he'll put himself back together.", "quest", 5.0)
		return
	super.hit(dir, dmg)
