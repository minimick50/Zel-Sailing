extends "res://scripts/animal.gd"
## One that's wanted in the pen. It isn't frightened of you, exactly. It would just rather be over
## there, wherever there is, so long as it's not where you are.

const SCARE := 5.2

var pen := Vector3.ZERO
var gate := Vector3.ZERO
var home_r := 16.0
var pen_r := 2.1
var flock: Array = []
var is_in := false
var stubborn := false
var graze_t := 0.0
var leap := 0.0
var leap_from := Vector3.ZERO
var leap_to := Vector3.ZERO
var bored := 0.0


func _process(delta: float) -> void:
	t += delta
	frame += 1
	if main.state == "play":
		_think(delta)
	look.rotation.y = lerp_angle(look.rotation.y, atan2(-face.x, -face.z), clampf(8.0 * delta, 0.0, 1.0))
	var off := flat(main.player.global_position)
	_pose(delta, off.length(), off)


func _think(delta: float) -> void:
	var off := flat(main.player.global_position)
	var d := off.length()
	call_t -= delta
	if call_t <= 0.0:
		call_t = randf_range(3.0, 8.0)
		main.sounds.at(k.voice, global_position, 0.0)
	if leap > 0.0:
		leap -= delta
		var u := clampf(1.0 - leap / 0.7, 0.0, 1.0)
		global_position = leap_from.lerp(leap_to, u) + Vector3.UP * 5.2 * u * (1.0 - u)
		speed = k.run
		return
	if is_in:
		# Well, it's all right in here, actually.
		graze_t -= delta
		if graze_t <= 0.0:
			graze_t = randf_range(1.5, 4.0)
			goal = pen + Vector3(randf_range(-1.1, 1.1), 0, randf_range(-1.1, 1.1))
		speed = k.walk if flat(goal).length() > 0.4 else 0.0
		state = "walk" if speed > 0.0 else "loaf"
		if speed > 0.0:
			_go(delta)
		return
	var p: CharacterBody3D = main.player
	var near := SCARE * (0.55 if stubborn else 1.0) * (1.6 if p.roll_timer > 0.0 or p.attack_timer > 0.0 else 1.0)
	var way := Vector3.ZERO
	var fast := 0.0
	if d < near and absf(p.global_position.y - global_position.y) < 3.5:
		way -= off / maxf(d, 0.1) * (1.3 - d / near)
		fast = lerpf(k.run, k.run * 0.55, d / near)
	var to_gate := flat(gate)
	if to_gate.length() < 6.5 and fast > 0.0 and way.normalized().dot(to_gate.normalized()) > -0.25:
		# It's seen the gate. That was its idea, by the way.
		way = way.normalized() * 0.45 + to_gate.normalized()
		if to_gate.length() < 1.3:
			way = flat(pen)
	elif fast > 0.0:
		var mid := Vector3.ZERO
		var n := 0
		for b in flock:
			if b != self and not b.is_in and b.global_position.distance_to(global_position) < 9.0:
				mid += b.global_position
				n += 1
		if n > 0:
			way += flat(mid / n).limit_length(1.0) * 0.5
	var out_ := (global_position - pen) * Vector3(1, 0, 1)
	if out_.length() > home_r:
		way -= out_.normalized() * 1.4
		fast = maxf(fast, k.walk * 1.6)
	if fast > 0.0:
		goal = global_position + way.normalized() * 3.0
		speed = fast
		state = "flee"
		graze_t = 1.0
	else:
		graze_t -= delta
		if graze_t <= 0.0:
			graze_t = randf_range(2.5, 6.0)
			goal = global_position + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
		state = "walk"
		speed = k.walk * 0.7 if flat(goal).length() > 0.5 else 0.0
	if speed > 0.0:
		_go(delta)
	# Stuck behind something, or up something. It'll sort itself out, in its own way.
	var odd := absf(global_position.y - pen.y) > 3.0
	bored = bored + delta * (2.5 if fast > 0.0 else 1.0) if stuck > 0.3 or odd else maxf(bored - delta, 0.0)
	if bored > 2.6:
		_hop_it()
	if ((global_position - pen) * Vector3(1, 0, 1)).length() < pen_r:
		is_in = true
		graze_t = 0.0
		goal = pen


func _hop_it() -> void:
	bored = 0.0
	stuck = 0.0
	var way := flat(gate)
	for far in [2.4, 3.4, 4.6, 1.6]:
		for a in [0.0, 0.5, -0.5, 1.0, -1.0]:
			var at: Vector3 = global_position + way.normalized().rotated(Vector3.UP, a) * minf(far, way.length())
			at.y = pen.y
			var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 4.0, 1))
			if hit.is_empty() or hit.normal.y < 0.8 or absf(hit.position.y - pen.y) > 1.9 or flat(gate).length() > 4.0 and hit.position.distance_to(gate) < 3.4:
				continue
			leap_from = global_position
			leap_to = hit.position
			leap = 0.7
			face = way.normalized()
			main.sounds.at(k.voice, global_position, 2.0)
			return


func scare() -> void:
	pass
