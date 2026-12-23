extends "res://scripts/stray.gd"
## Somebody's made some snowmen. Nobody lives here. They're only snow, and they don't move.
## You looked. They hadn't moved. You looked again.

var steady := 0.0              # how long since it last went anywhere
var arm := 0.0
var slide_t := 0.0
var seen_t := 0.0


func _ready() -> void:
	health = 5
	size = 1.2
	debris = Color(0.94, 0.97, 1.0)
	_embody(0.46, 1.7)
	var g := randi() % 4
	rig = Beasts.make(visual, "snowman", {4: [Color(0.80, 0.18, 0.20), Color(0.20, 0.46, 0.62), Color(0.86, 0.62, 0.18), Color(0.36, 0.52, 0.28)][g]})
	face = Vector3(sin(home.x), 0, cos(home.z))
	visual.rotation.y = atan2(-face.x, -face.z)
	mode = "snow"


func watched() -> bool:
	var c: Camera3D = main.cam_rig.cam
	var mid := global_position + Vector3.UP * 0.9
	if not (c.is_position_in_frustum(mid) or c.is_position_in_frustum(mid + Vector3.UP * 0.7)):
		return false
	# Not if there's a hill in the way.
	var q := PhysicsRayQueryParameters3D.create(c.global_position, mid + Vector3.UP * 0.5, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	var to := to_player()
	var dist := to.length()
	var looked := watched()
	seen_t = seen_t + delta if looked else 0.0
	var move := Vector3.ZERO
	if not looked and keen(24.0) and hurt <= 0.0:
		# Now.
		if dist > 1.75:
			face = to.normalized()
			visual.rotation.y = atan2(-face.x, -face.z)
			move = face * 6.2
			steady = 0.0
			arm = move_toward(arm, 0.5, delta * 2.0)
			slide_t += delta
			if slide_t > 0.55:
				slide_t = 0.0
				main.sounds.at("snow%d" % (randi() % 3), global_position, 2.0)
		elif timer <= 0.0:
			arm = move_toward(arm, 1.0, delta * 3.4)
			if arm >= 1.0:
				arm = -0.4
				timer = 1.5
				main.play_sfx("swing")
				if player.take_damage(1, to.normalized()):
					_soften(to)
				else:
					main.sounds.at("giggle", global_position, 4.0)
	else:
		if steady <= 0.0 and looked:
			# Nothing. Just snow.
			if dist < 9.0 and randf() < 0.35:
				main.sounds.at("giggle", global_position, -4.0)
			if dist < 13.0 and main.might.told("snowman"):
				main.hud.toast("Was that snowman there before?", "quest", 4.5)
		steady += delta
	# Dead stop. That's the whole trick.
	if move == Vector3.ZERO:
		velocity.x = 0.0 if hurt <= 0.0 else velocity.x * 0.9
		velocity.z = 0.0 if hurt <= 0.0 else velocity.z * 0.9
	tread(move if hurt <= 0.0 else Vector3(velocity.x, 0, velocity.z), 90.0, delta)
	if not looked or hurt > 0.0:
		rig.joint("arm_r").rotation = Vector3(1.9 * maxf(arm, 0.0) - 0.6 * maxf(-arm, 0.0), 0, 0.5 * maxf(arm, 0.0))
		rig.joint("arm_l").rotation = Vector3(1.2 * maxf(arm, 0.0), 0, -0.4 * maxf(arm, 0.0))
		rig.joint("head").rotation = Vector3(0.10 * arm, 0.0, 0.14 * sin(home.x * 3.0 + floorf(t * 0.8)))
		rig.joint("mid").rotation.z = 0.05 * sin(floorf(t * 0.8) * 2.0)
	if hurt > 0.0:
		rig.joint("mid").rotation.z = 0.18 * sin(t * 40.0) * hurt
	rig.pose()
	glint(Color(0.8, 0.95, 1.0))


func _soften(to: Vector3) -> void:
	hurt = 0.5
	timer = 2.4
	velocity = -to.normalized() * 5.0
	main.play_sfx("ice")


func _die(drop: bool) -> void:
	if dead:
		return
	if drop:
		# The hat's all that's left, and it's a good hat.
		main.sounds.at("giggle", global_position, 2.0)
		main.spawn_burst(global_position + Vector3.UP * 1.1, Color.WHITE, 40, 0.24)
	super._die(drop)
