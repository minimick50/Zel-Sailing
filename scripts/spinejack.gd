extends "res://scripts/stray.gd"
## An urchin that got up. While its spines are out a fist or a short blade costs you as
## much as it does it: shoot it, use something long, or make it roll. After a roll the
## spines go soft for a couple of seconds and it's just a cross little ball.

var spread := 1.0           # how far out the spines are
var roll := 0.0
var roll_dir := Vector3.ZERO
var stride := 0.0


func _ready() -> void:
	health = 4
	size = 1.1
	debris = Color(0.62, 0.40, 0.66)
	_embody(0.42, 0.9)
	rig = Beasts.make(visual, "spinejack")
	rig.set_process(false)
	visual.scale = Vector3.ONE * 1.25
	timer = randf_range(1.0, 2.2)


func sharp() -> bool:
	return mode != "soft" and not dead


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	var to := to_player()
	var dist := to.length()
	var move := Vector3.ZERO
	var want := 1.0
	match mode:
		"idle":
			if keen():
				mode = "walk"
				timer = randf_range(0.8, 1.6)
				main.play_sfx("squawk")
			else:
				move = amble(1.4)
				turn(move, 5.0, delta)
				want = 0.8
		"walk":
			if not keen(18.0):
				mode = "idle"
			turn(to, 6.0, delta)
			if dist > 1.6:
				move = face * 2.1
			if timer <= 0.0 and dist < 9.0:
				mode = "bristle"
				timer = 0.8
				main.play_sfx("whirr")
		"bristle":
			# Every spine up, and a shiver. Then it comes.
			turn(to, 5.0, delta)
			want = 1.35
			visual.position.x = sin(t * 60.0) * 0.03
			if timer <= 0.0:
				visual.position.x = 0.0
				mode = "roll"
				timer = 1.35
				roll_dir = face
		"roll":
			move = roll_dir * 9.5
			face = roll_dir
			want = 1.2
			roll -= delta * 15.0
			var high := player.global_position.y - global_position.y
			if dist < 1.15 and high > -0.6 and high < 1.1:
				if player.take_damage(1, roll_dir):
					velocity = -roll_dir * 6.0 + Vector3.UP * 4.0
					main.hud.show_message("Bounced it! It's gone soft.", 1.8)
					_soften(3.0)
				else:
					_soften(2.0)
			elif is_on_wall():
				main.play_sfx("tick")
				velocity = -roll_dir * 4.0 + Vector3.UP * 3.0
				_soften(2.6)
			elif timer <= 0.0:
				_soften(2.2)
		"soft":
			want = 0.42
			if timer <= 0.0:
				mode = "walk"
				timer = randf_range(1.2, 2.4)
	spread = lerpf(spread, want, clampf(delta * 11.0, 0.0, 1.0))
	tread(move if hurt <= 0.0 or mode == "roll" else Vector3.ZERO, 40.0, delta)
	look_along(delta, 14.0)
	stride += delta * move.length() * 4.5
	if mode != "roll":
		roll = lerp_angle(roll, 0.0, clampf(delta * 9.0, 0.0, 1.0))
	rig.joint("body").rotation = Vector3(roll, 0, (0.10 * sin(stride) if mode == "walk" else 0.0) + (0.16 * sin(t * 5.0) if mode == "soft" else 0.0))
	rig.joint("spines").scale = Vector3.ONE * spread
	for s in ["r", "l"]:
		var k := sin(stride + (0.0 if s == "r" else PI))
		rig.joint("foot_" + s).rotation.x = 0.7 * k if mode != "roll" else 1.2
		rig.joint("lid_" + s).rotation.x = -0.35 if mode == "soft" else (0.35 if mode == "bristle" else 0.0)
	rig.pose()
	glint()


func _soften(secs: float) -> void:
	mode = "soft"
	timer = secs


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	var how: String = main.might.landing
	if sharp() and how in ["cut", "spin", "charged"] and main.might.arm != "Whale Lance" and global_position.distance_to(player.global_position) < 4.0:
		player.take_damage(1, -dir, true)
		if main.might.told("spines"):
			main.hud.show_message("OW. Don't punch it while it's bristling!\nShoot it, use something long, or let it roll and hit it when it goes soft.", 4.0)
	super.hit(dir, dmg)
