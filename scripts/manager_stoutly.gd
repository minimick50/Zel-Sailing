extends "res://scripts/manager.gd"
## Mr Stoutly, Regional Manager (South). He doesn't get up. He's got a chair with wheels on, and a
## brake, and when the brake's off he's a very heavy man on five castors with nobody holding him.

const FAST := 12.5

var way := Vector3.ZERO
var rolls := 0                 # how many he's got left in him this time
var spin := 0.0
var tilt := 0.0
var struck := false            # had you already, this go
var lunch := false             # had his
var eat := 0.0
var skid := 0.0


func build() -> void:
	size = 1.7
	most = 78
	capsule(0.85, 2.3)
	rig = Rig.make(visual, "mg_stoutly", COAT)
	rig.set_process(false)
	visual.scale = Vector3.ONE * 1.12


func advice() -> String:
	return "\"It's a very well-stuffed chair.\"\nSwords won't do it while he's sat up. Shove him (Q) when he's ROLLING, into something solid."


func begin() -> void:
	mode = "sit"
	timer = 1.0


func act(delta: float, to: Vector3, dist: float) -> void:
	velocity = Vector3.ZERO
	match mode:
		"sit":
			turn_to(to, 3.0 * delta)
			if timer <= 0.0:
				if stage() >= 1 and not lunch and health < most * 0.62:
					mode = "lunch"
					timer = 5.0
					eat = 0.0
					main.hud.show_message("\"One moment. It's gone one o'clock.\"\nHe's having his lunch. Don't let him finish it.", 3.6)
				elif dist < 3.0 and randf() < 0.6:
					mode = "stamp"
					timer = 0.75
					mark(global_position + face * 1.6, 2.1, 0.75, _stamped)
					main.play_sfx("whirr")
				else:
					rolls = 1 + stage()
					_wind()
		"stamp":
			if timer <= 0.0:
				mode = "sit"
				timer = 0.9
		"wind":
			turn_to(to, 5.0 * delta)
			if timer <= 0.0:
				mode = "roll"
				timer = 1.9
				way = face
				struck = false
				main.play_sfx("swing")
				main.play_sfx("whirr")
		"roll":
			_roll(delta, to, dist)
		"skid":
			# Somebody's helped him along.
			skid = maxf(skid - 9.0 * delta, 0.0)
			spin += delta * skid * 1.6
			velocity = way * skid
			var hit_ := move_and_collide(velocity * delta)
			if hit_ != null and absf(hit_.get_normal().dot(way)) > 0.35 and skid > 3.0:
				_crash(hit_)
			elif skid <= 1.0:
				mode = "sit"
				timer = 0.5
				main.hitmarks.shout("MISSED", global_position + Vector3.UP * 3.0)
			_edge()
		"lunch":
			eat += delta
			if fmod(eat, 1.0) < delta:
				health = mini(health + 2, most)
				main.play_sfx("pop")
				main.hitmarks.shout(["MM", "HAM", "IS THAT MUSTARD?"][randi() % 3], global_position + Vector3.UP * 3.2)
			if timer <= 0.0:
				lunch = true
				mode = "sit"
				timer = 0.4
		"tipped":
			tilt = lerpf(tilt, 1.0, clampf(delta * 9.0, 0.0, 1.0))


func _wind() -> void:
	mode = "wind"
	timer = 0.85 - 0.12 * stage()
	main.play_sfx("tick")


func _roll(delta: float, to: Vector3, dist: float) -> void:
	velocity = way * FAST
	var hit_ := move_and_collide(velocity * delta)
	if fmod(t, 0.12) < delta:
		main.spawn_burst(global_position + Vector3.UP * 0.1, Color(0.86, 0.82, 0.72), 4, 0.10)
	if not struck and dist < 1.75:
		struck = true
		if hurt_you(2, way):
			# A shield's a wall, if you mean it.
			way = -way
			timer = minf(timer, 0.4)
	if hit_ != null:
		# He's sprung. He just goes off somewhere else.
		var n := hit_.get_normal() * Vector3(1, 0, 1)
		way = way.bounce(n.normalized()) if n.length() > 0.1 else -way
		main.play_sfx("hit")
		main.hitmarks.shout(["BOING", "PARDON", "WHEE"][randi() % 3], global_position + Vector3.UP * 2.8)
		var o: Object = hit_.get_collider()
		if o is Node and o.has_method("rattle"):
			o.rattle()
		timer -= 0.3
	_edge()
	if timer <= 0.0:
		rolls -= 1
		if rolls > 0:
			_wind()
			timer *= 0.7
		else:
			mode = "sit"
			timer = 1.3
	turn_to(way if to.length() < 0.1 else way, 8.0 * delta)


func _edge() -> void:
	var off: Vector3 = global_position - office.global_position
	var h: float = office.HALF - 1.4
	if absf(off.x) > h and off.x * way.x > 0.0:
		if mode == "skid" and skid > 4.0:
			_crash(null)
			return
		way.x = -way.x
	if absf(off.z) > h and off.z * way.z > 0.0:
		if mode == "skid" and skid > 4.0:
			_crash(null)
			return
		way.z = -way.z


func shoved(dir: Vector3, hard: float) -> void:
	if dead or mode == "sat":
		return
	main.renown.count("shoves")
	match mode:
		"tipped":
			main.play_sfx("hit")
		"lunch":
			lunch = true
			_go(dir, hard)
			main.hitmarks.shout("MY SANDWICH", global_position + Vector3.UP * 3.2)
		"roll", "wind", "skid":
			_go(dir, hard)
		_:
			main.play_sfx("clang")
			main.hitmarks.shout("BRAKE'S ON", global_position + Vector3.UP * 3.0)


func _go(dir: Vector3, hard: float) -> void:
	mode = "skid"
	way = (dir * Vector3(1, 0, 1)).normalized()
	skid = 15.0 * hard
	main.play_sfx("boom")
	main.shake_camera(0.3)
	FX.shock_ring(main, global_position + Vector3.UP * 0.4, 1.2)


func _crash(hit_: KinematicCollision3D) -> void:
	mode = "tipped"
	velocity = Vector3.ZERO
	main.play_sfx("boom")
	main.spawn_burst(global_position + way * 1.0 + Vector3.UP, Color(0.96, 0.94, 0.88), 60, 0.28)
	if hit_ != null and hit_.get_collider() is Node and hit_.get_collider().has_method("rattle"):
		hit_.get_collider().rattle(true)
	down(6.0)


func get_up() -> void:
	super.get_up()
	mode = "sit"
	timer = 0.8
	spin = 0.0
	main.hud.show_message(["", "", "\"I shall be writing this up.\"", "\"That chair was a GIFT.\""][clampi(round_, 0, 3)], 2.4)


func _stamped(at: Vector3, r: float) -> void:
	main.play_sfx("boom")
	main.shake_camera(0.4)
	FX.shock_ring(main, at, r)
	if on_you(at, r):
		hurt_you(1, flat_to(main.player.global_position))
		main.hitmarks.shout("DENIED", at + Vector3.UP * 2.0)


func pose(delta: float) -> void:
	if mode != "tipped":
		tilt = lerpf(tilt, 0.0, clampf(delta * 5.0, 0.0, 1.0))
	visual.rotation.y = atan2(-face.x, -face.z) + spin
	var back := 0.20 * sin(t * 34.0) * 0.12 + 0.22 if mode == "wind" else -0.14 if mode == "roll" else 0.0
	visual.rotation.x = lerpf(visual.rotation.x, back + tilt * 1.35, clampf(delta * 10.0, 0.0, 1.0))
	visual.position.y = 0.55 * tilt
	var j: Dictionary = rig.joints
	j.head.rotation = Vector3(0.10 * sin(t * 1.7), 0.22 * sin(t * 0.9), 0)
	var up := 0.0
	if mode == "stamp":
		up = 1.9 * clampf(1.0 - timer / 0.75 * 0.2, 0.0, 1.0) if timer > 0.10 else -0.5
	elif mode == "wind":
		up = 1.2
	j.arm_r.rotation.x = lerpf(j.arm_r.rotation.x, up, clampf(delta * 16.0, 0.0, 1.0))
	j.arm_l.rotation.x = lerpf(j.arm_l.rotation.x, 0.85 + 0.25 * sin(t * 9.0) if mode == "lunch" else 1.3 if mode == "tipped" else 0.0, clampf(delta * 10.0, 0.0, 1.0))
	j.body.rotation.z = 0.04 * sin(t * 2.0) + (0.10 * sin(t * 22.0) if mode == "tipped" else 0.0)
	var col := Color(1, 0.35, 0.25, 0.25 + 0.25 * sin(t * 30.0)) if mode in ["wind", "stamp"] else Color(1, 1, 1, clampf(hurt * 4.0, 0.0, 0.8))
	flash(col)
	rig.pose()
