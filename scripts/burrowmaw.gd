extends "res://scripts/stray.gd"
## You see a hump in the ground first, and it's coming your way. When it stops, so
## should you not. It comes up jaws first, looks about for what it missed, and goes down
## again: that's when you can hit it.

const GROUND := {
	"sand": [{}, {}, Color(0.88, 0.76, 0.52)],
	"snow": [{0: Color(0.62, 0.70, 0.80), 1: Color(0.90, 0.94, 0.98), 2: Color(0.34, 0.44, 0.58), 5: Color(0.50, 0.95, 1.0, 1.8)}, {0: Color(0.90, 0.94, 1.0), 2: Color(0.74, 0.82, 0.93), 3: Color(0.34, 0.44, 0.58)}, Color(0.92, 0.96, 1.0)],
	"ash": [{0: Color(0.42, 0.34, 0.34), 1: Color(0.80, 0.52, 0.36), 2: Color(0.22, 0.18, 0.20), 4: Color(1.0, 0.42, 0.14, 1.6), 5: Color(1.0, 0.60, 0.16, 2.0)}, {0: Color(0.44, 0.38, 0.37), 2: Color(0.32, 0.27, 0.27), 3: Color(0.22, 0.18, 0.20)}, Color(0.48, 0.42, 0.40)],
}
const DEEP := -2.3

var ground := "sand"
var mound: Node3D
var up := DEEP              # how far out of the ground it is
var mark: MeshInstance3D
var bit := false
var lunge := 0.0
var gape := 0.0
var puff := 0.0
var under := 0.0


func _ready() -> void:
	health = 6
	size = 1.6
	debris = GROUND[ground][2]
	_embody(0.42, 0.9)
	set_meta("hit_offset", 1.0)
	rig = Beasts.make(visual, "burrowmaw", GROUND[ground][0])
	rig.set_process(false)
	visual.scale = Vector3.ONE * 1.12
	mound = Node3D.new()
	add_child(mound)
	Beasts.make(mound, "burrow_mound", GROUND[ground][1])
	mound.scale = Vector3.ONE * 0.01
	mode = "under"
	remove_from_group("hittable")
	timer = randf_range(0.5, 1.5)


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	var to := to_player()
	var dist := to.length()
	var move := Vector3.ZERO
	var humped := 0.0
	match mode:
		"under":
			under += delta
			var on := keen(16.0)
			if on:
				turn(to, 3.2, delta)
				move = face * (4.3 if dist > 1.2 else 1.0)
				humped = 1.0
				if timer <= 0.0 and (dist < 1.3 or under > 5.0 and dist < 4.0):
					_rumble()
			else:
				move = amble(2.5)
				turn(move, 4.0, delta)
				humped = 0.8 if move.length() > 0.1 else 0.0
				under = 0.0
		"rumble":
			humped = 1.15 + 0.12 * sin(t * 44.0)
			if is_instance_valid(mark):
				mark.material_override.set_shader_parameter("fill", clampf(1.0 - timer / 0.85, 0.0, 1.0))
			if timer <= 0.0:
				_burst(to, dist)
		"up":
			# Have a look round, have a bite, have a rest.
			turn(to, 4.0, delta)
			var since := 3.1 - timer
			if keen(16.0) and not bit and since > 0.75:
				lunge = move_toward(lunge, 1.0, delta * (3.0 if since < 1.05 else 9.0))
				if since > 1.12:
					bit = true
					main.play_sfx("snarl")
					var high := player.global_position.y - global_position.y
					if dist < 2.7 and face.dot(to.normalized()) > 0.4 and high < 2.0:
						if player.take_damage(1, face):
							hurt = 0.0
							timer = maxf(timer, 2.4)
							main.hud.show_message("It's bitten your shield. Now!", 1.8)
			elif bit:
				lunge = move_toward(lunge, 0.0, delta * 2.2)
			if timer <= 0.0:
				mode = "down"
				remove_from_group("hittable")
				timer = 0.5
				main.play_sfx("whirr")
				_dirt(14)
		"down":
			humped = 0.6
			lunge = 0.0
			if timer <= 0.0:
				mode = "under"
				under = 0.0
				timer = randf_range(0.7, 1.4)
	var want := 0.0 if mode == "up" else DEEP
	up = move_toward(up, want, delta * (17.0 if mode == "up" else 5.5))
	tread(move, 26.0, delta)
	look_along(delta, 8.0)
	var m := mound.scale.x
	m = lerpf(m, clampf(humped, 0.01, 1.4), clampf(delta * 9.0, 0.0, 1.0))
	mound.scale = Vector3(m, maxf(m, 0.01), m)
	mound.visible = m > 0.04
	mound.rotation.y = visual.rotation.y
	puff -= delta
	if puff <= 0.0 and mode == "under" and move.length() > 1.0 and humped > 0.5:
		puff = 0.16
		main.spawn_burst(global_position + Vector3.UP * 0.15 + face * 0.6, debris, 3, 0.12)
	_pose(delta)
	glint()


func _rumble() -> void:
	mode = "rumble"
	timer = 0.85
	mark = Bolt.mark(main, global_position + Vector3(0, 0.08, 0), 1.7, "weight")
	main.play_sfx("snarl")
	main.shake_camera(0.12)


func _burst(to: Vector3, dist: float) -> void:
	mode = "up"
	timer = 3.1
	bit = false
	lunge = 0.0
	gape = 1.0
	add_to_group("hittable")
	_unmark()
	_dirt(30)
	main.play_sfx("boom")
	main.shake_camera(0.35)
	var high := player.global_position.y - global_position.y
	if dist < 1.7 and high < 1.6:
		player.take_damage(2, to.normalized() if dist > 0.1 else face, true)
		if player.health > 0:
			player.velocity.y = 9.5


func _dirt(n: int) -> void:
	main.spawn_burst(global_position + Vector3.UP * 0.4, debris, n, 0.24)


func _unmark() -> void:
	if is_instance_valid(mark):
		mark.queue_free()
	mark = null


func _pose(delta: float) -> void:
	visual.visible = up > DEEP + 0.05
	visual.position.y = up
	if not visual.visible:
		return
	gape = lerpf(gape, (0.75 if lunge > 0.1 and not bit else 0.0) + 0.12 + 0.10 * sin(t * 3.0), clampf(delta * (16.0 if bit else 6.0), 0.0, 1.0))
	var sway := 0.13 * sin(t * 2.1)
	var flop := 0.45 if hurt > 0.0 else 0.0
	rig.joint("base").rotation = Vector3(0.16 - 0.55 * lunge - 0.2 * flop, 0, sway * 0.5)
	rig.joint("mid").rotation = Vector3(0.14 - 0.50 * lunge + flop, 0, sway)
	rig.joint("head").rotation = Vector3(-0.10 + 0.55 * lunge - flop, 0.2 * sin(t * 1.3), sway)
	for q in [["a", 90.0], ["b", 210.0], ["c", 330.0]]:
		var a := deg_to_rad(q[1])
		# Each swings outward about the line across its own root.
		rig.joint("jaw_" + q[0]).basis = Basis(Vector3(sin(a), -cos(a), 0), gape)
	for s in [["r", 1.0], ["l", -1.0]]:
		rig.joint("claw_" + s[0]).rotation = Vector3(0.10 * sin(t * 4.0 + s[1]), 0, 0)
	rig.pose()


func _die(drop: bool) -> void:
	_unmark()
	if not dead:
		mound.visible = false
	super._die(drop)


func _exit_tree() -> void:
	_unmark()
