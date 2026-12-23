extends "res://scripts/stray.gd"
## A jackdaw. It doesn't want to hurt you. It wants your doubloons, because they're shiny and it isn't.
## What it takes it keeps, and what it's kept you can have back, if you can get hold of it.

const Bird = preload("res://scripts/divebird.gd")
const PAINT := {0: Color(0.11, 0.12, 0.17), 1: Color(0.42, 0.45, 0.52), 2: Color(0.07, 0.08, 0.12), 8: Color(0.24, 0.24, 0.27), 5: Color(0.93, 0.95, 0.98)}

var hoard := 0
var beat := 0.0
var fold := 0.0
var ang := 0.0
var sack: Node3D
var from := Vector3.ZERO
var cool := 3.0
var perch := Vector3.ZERO


func _ready() -> void:
	health = 2
	size = 0.7
	debris = Color(0.12, 0.13, 0.18)
	_embody(0.32, 0.64)
	collision_mask = 0
	rig = Beasts.make(visual, "divebird", PAINT)
	rig.scale = Vector3.ONE * 0.74
	sack = Node3D.new()
	sack.position = Vector3(0, -0.22, 0.02)
	visual.add_child(sack)
	Toon.add(sack, Toon.sphere(0.17, 12, 8), Color(0.62, 0.48, 0.30), Vector3(0, -0.10, 0), Vector3.ZERO, Vector3(1, 1.12, 1))
	Toon.add(sack, Toon.torus(0.035, 0.075, 12, 6), Color(0.84, 0.30, 0.24), Vector3(0, 0.08, 0))
	sack.visible = false
	perch = home + Vector3.UP * 0.32
	mode = "perch"
	timer = randf_range(1.0, 4.0)


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	cool -= delta
	hurt = maxf(hurt - delta, 0.0)
	var was := global_position
	var you := player.global_position + Vector3.UP * 1.1
	var d := global_position.distance_to(you)
	var flying := 1.0
	match mode:
		"perch":
			flying = 0.0
			global_position = global_position.lerp(perch, clampf(delta * 6.0, 0.0, 1.0))
			if fmod(t, 2.2) < delta:
				face = face.rotated(Vector3.UP, randf_range(-1.6, 1.6))
				if randf() < 0.3:
					main.sounds.at("tchack", global_position, 1.0)
			if d < 5.0:
				# It knows what you're here for.
				_up()
			elif hoard == 0 and cool <= 0.0 and keen(19.0) and main.glass > 5:
				mode = "come"
				from = global_position
				timer = 1.5
				main.sounds.at("tchack", global_position, 4.0)
		"come":
			# Round behind you if it can manage it.
			var k := clampf(1.0 - timer / 1.5, 0.0, 1.0)
			var to := from.lerp(you, smoothstep(0.0, 1.0, k))
			to.y += sin(k * PI) * 3.2
			global_position = to
			if global_position.distance_to(you) < 0.9 and player.health > 0:
				if player.blocking and player.facing.dot((global_position - player.global_position).normalized()) > 0.1:
					# Off the shield, and it serves it right.
					main.play_sfx("clang")
					hit((global_position - you).normalized() * Vector3(1, 0, 1), 1)
					_up()
				else:
					_help_itself()
			elif timer <= 0.0:
				_up()
		"round":
			ang += delta * (1.05 if hoard > 0 else 0.8)
			var r := 7.0 if hoard > 0 else 6.0
			var at := home + Vector3(cos(ang) * r, 3.6 + 1.5 * sin(ang * 2.3), sin(ang) * r)
			global_position = global_position.lerp(at, clampf(delta * 2.6, 0.0, 1.0))
			if timer <= 0.0 and d > 7.0:
				mode = "perch"
				cool = randf_range(4.0, 9.0)
	var v := global_position - was
	v.y = 0.0
	if v.length() > 0.004:
		turn(v, 9.0, delta)
	look_along(delta, 12.0)
	beat += delta * 13.0 * flying
	fold = lerpf(fold, 1.0 - flying, clampf(delta * 7.0, 0.0, 1.0))
	Bird.pose_bird(rig, sin(beat) * 0.75 * flying - 0.30 * fold, fold, fold, 0.3 if fmod(t, 2.2) < 0.2 else 0.0, t)
	visual.rotation.x = -0.35 if mode == "come" else 0.0
	sack.rotation.x = 0.35 * sin(t * 7.0) * flying
	glint()


func _up() -> void:
	mode = "round"
	timer = randf_range(6.0, 9.0)
	var off := global_position - home
	ang = atan2(off.z, off.x)


func _help_itself() -> void:
	var n := clampi(int(main.glass * 0.10), 4, 45)
	n = mini(n, main.glass)
	main.glass -= n
	hoard += n
	sack.visible = true
	main.play_sfx("chime")
	main.sounds.at("tchack", global_position, 5.0)
	main.spawn_burst(player.global_position + Vector3.UP * 1.2, Color(1.0, 0.84, 0.30), 12, 0.10)
	main.hud.toast("The jackdaw's had %d doubloons off you!%s" % [n, "  Hit it, or shoot it, and you'll have them back." if main.might.told("jackdaw") else ""], "coin", 5.0)
	_up()
	timer = 12.0


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2:
		return
	if hoard > 0:
		# Drops the lot.
		var left := hoard
		while left > 0:
			var one := 20 if left >= 20 else 5 if left >= 5 else 1
			left -= one
			main.spawn_pickup("glass", one, global_position + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)), true)
		hoard = 0
		sack.visible = false
	super.hit(dir, dmg)
	velocity = Vector3.ZERO
	if not dead and mode != "come":
		_up()
