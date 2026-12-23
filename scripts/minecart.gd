extends Node3D
## One mine cart, one careful owner. You're in it; the rails see to the steering. Forward pumps,
## back brakes, jump hops the breaks in the line, roll ducks, and your guns work as they always do.

const Toon = preload("res://scripts/toon.gd")
const SEAT := 0.34

var main: Node
var track: Node3D
var s := 0.0                   # metres along
var v := 0.0
var up := 0.0                  # off the rails, in metres
var vy := 0.0
var duck := 0.0
var going := false
var lost := 0.0                # tipping into the dark
var back_to := 0.0
var cruise := 0.0              # on the round: what it settles to
var top := 16.5
var shut := -1.0               # something's in the way at this many metres (on the round)
var shaken := 0.0
var spin := 0.0
var wheels: Array = []
var tub: Node3D
var sparks: CPUParticles3D
var clack := 0.0
var focus := Vector3.INF       # on the round: who you're going round
var bearing := 0.0
var hint := Callable()         # on the round, he knows what's coming
var hopped := false
var on_event := Callable()     # told "hop", "land", "lost", "beam", "end"


func _ready() -> void:
	tub = Node3D.new()
	add_child(tub)
	var wood := Color(0.50, 0.34, 0.21)
	var iron := Color(0.30, 0.30, 0.34)
	Toon.add(tub, Toon.box(Vector3(1.0, 0.10, 1.66)), wood.darkened(0.3), Vector3(0, 0.30, 0))
	for side in [-1.0, 1.0]:
		for k in 3:
			Toon.add(tub, Toon.box(Vector3(0.08, 0.27, 1.78 + 0.08 * k)), wood.darkened(0.06 * ((k + int(side)) % 2)), Vector3(side * (0.55 + 0.055 * k), 0.44 + 0.265 * k, 0), Vector3(0, 0, side * -11.0)).material_override = Toon.mat_surface(wood.darkened(0.06 * (k % 2)), 4)
			Toon.add(tub, Toon.box(Vector3(1.10 + 0.11 * k, 0.27, 0.08)), wood, Vector3(0, 0.44 + 0.265 * k, side * (0.88 + 0.045 * k)), Vector3(side * 9.0, 0, 0)).material_override = Toon.mat_surface(wood.darkened(0.05 * ((k + 1) % 2)), 4)
		for z in [-0.62, 0.62]:
			Toon.add(tub, Toon.box(Vector3(0.05, 0.90, 0.13)), iron, Vector3(side * 0.665, 0.68, z), Vector3(0, 0, side * -11.0))
	for q in [[Vector3(1.50, 0.07, 0.09), Vector3(0, 1.12, -1.03)], [Vector3(1.50, 0.07, 0.09), Vector3(0, 1.12, 1.03)], [Vector3(0.09, 0.07, 2.1), Vector3(-0.73, 1.12, 0)], [Vector3(0.09, 0.07, 2.1), Vector3(0.73, 1.12, 0)]]:
		Toon.add(tub, Toon.box(q[0]), iron, q[1])
	for side in [-1.0, 1.0]:
		for z in [-0.55, 0.55]:
			var w := Node3D.new()
			w.position = Vector3(side * 0.46, 0.22, z)
			add_child(w)
			Toon.add(w, Toon.cyl(0.22, 0.22, 0.09, 14), iron.darkened(0.1), Vector3.ZERO, Vector3(0, 0, 90))
			Toon.add(w, Toon.box(Vector3(0.10, 0.34, 0.06)), iron.lightened(0.15))
			Toon.add(w, Toon.box(Vector3(0.10, 0.06, 0.34)), iron.lightened(0.15))
			wheels.append(w)
	# Its own lamp, so you can see what's about to happen to you.
	Toon.add(tub, Toon.model("lantern_frame"), Color(0.2, 0.2, 0.22), Vector3(0, 1.32, -1.12), Vector3.ZERO, Vector3.ONE * 1.25)
	Toon.add(tub, Toon.model("lantern_glass"), Color(1.0, 0.8, 0.45), Vector3(0, 1.32, -1.12), Vector3.ZERO, Vector3.ONE * 1.25).material_override = Toon.unshaded(Color(1.0, 0.86, 0.55))
	var l := SpotLight3D.new()
	l.light_color = Color(1.0, 0.84, 0.58)
	l.light_energy = 3.0
	l.spot_range = 30.0
	l.spot_angle = 40.0
	l.position = Vector3(0, 1.6, -1.3)
	l.rotation.x = -0.10
	tub.add_child(l)
	sparks = CPUParticles3D.new()
	sparks.amount = 26
	sparks.lifetime = 0.4
	sparks.local_coords = false
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(0.5, 0.03, 0.6)
	sparks.direction = Vector3(0, 0.6, 1)
	sparks.spread = 30.0
	sparks.initial_velocity_min = 2.0
	sparks.initial_velocity_max = 5.0
	sparks.gravity = Vector3(0, -9, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	q.material = Toon.unshaded(Color(1.0, 0.72, 0.30))
	sparks.mesh = q
	sparks.position.y = 0.05
	sparks.emitting = false
	add_child(sparks)


func put_on(t: Node3D, at := 0.0) -> void:
	track = t
	s = at
	v = 0.0
	up = 0.0
	vy = 0.0
	lost = 0.0
	back_to = at
	shut = -1.0
	focus = Vector3.INF
	hint = Callable()
	_place(0.016)


func board() -> void:
	var p: Node3D = main.player
	going = true
	p.cart = self
	p.velocity = Vector3.ZERO
	p.get_down()
	main.cam_rig.distance = 7.6
	main.cam_rig.height = 2.3
	face_on()


func _ahead() -> float:
	## The way to look: down the line, or half at the line and half at him.
	var f: Vector3 = track.way(s + 3.0)
	var on := atan2(-f.x, -f.z)
	return on if focus == Vector3.INF else lerp_angle(on, _to_focus(), 0.62)


func _to_focus() -> float:
	return atan2(global_position.x - focus.x, global_position.z - focus.z)


func face_on() -> void:
	bearing = _to_focus() if focus != Vector3.INF else 0.0
	main.cam_rig.distance = 7.6 if focus == Vector3.INF else 10.5
	main.cam_rig.pitch = -0.32 if focus == Vector3.INF else -0.17
	main.cam_rig.yaw = _ahead()
	main.cam_rig.snap()


func prompt() -> String:
	## What's coming, in time to do something about it.
	if not going or lost > 0.0:
		return ""
	if hint.is_valid():
		return hint.call()
	for g in track.gaps:
		if g.x - s > -0.5 and g.x - s < 6.0 + v * 0.7 and up <= 0.0:
			return "Space  Hop!"
	for b in track.beams:
		if b - s > -1.0 and b - s < 6.0 + v * 0.8:
			return "Shift  Duck!"
	return ""


func alight(to: Vector3) -> void:
	going = false
	v = 0.0
	sparks.emitting = false
	var p: Node3D = main.player
	p.cart = null
	p.global_position = to
	p.velocity = Vector3.ZERO
	main.cam_rig.distance = 9.0
	main.cam_rig.height = 1.6


func _physics_process(delta: float) -> void:
	if not going or track == null:
		return
	var p: CharacterBody3D = main.player
	if p.health <= 0:
		return
	if main.state != "play":
		_place(delta)
		return
	shaken = maxf(shaken - delta, 0.0)
	if lost > 0.0:
		_go_over(delta)
		return
	var free: bool = p.controls_enabled
	var push: float = Input.get_axis("move_back", "move_forward") if free else 0.0
	var f: Vector3 = track.way(s)
	var hauled := false
	for c in track.chains:
		hauled = hauled or (s > c.x and s < c.y)
	if cruise > 0.0:
		v = move_toward(v, cruise + (push * 4.5 if push > 0.0 else push * cruise), 7.0 * delta)
	elif hauled:
		v = move_toward(v, 6.5, 12.0 * delta)
		clack -= v * delta
		if clack <= 0.0:
			clack = 1.6
			main.play_sfx("tick")
	else:
		v += (-f.y * 13.0 + (3.4 * push if push > 0.0 else 8.0 * push) - 0.055 * v) * delta
		v = clampf(v, 4.0, top)
	# Off the rails, on purpose.
	if free and p.buf_jump > 0.0 and up <= 0.0:
		p.buf_jump = 0.0
		vy = 7.2
		up = 0.01
		hopped = true
		main.play_sfx("swing")
	if up > 0.0:
		vy -= 20.0 * delta
		up += vy * delta
		if up <= 0.0:
			up = 0.0
			vy = 0.0
			if track.broken_at(s):
				_fall()
				return
			hopped = false
			main.play_sfx("clang")
			main.shake_camera(0.12)
			shaken = 0.25
	elif track.broken_at(s):
		_fall()
		return
	duck = move_toward(duck, 1.0 if free and (Input.is_action_pressed("roll") or Input.is_action_pressed("shield")) else 0.0, delta * 7.0)
	var was := s
	s = track.round_to(s + v * delta)
	for b in track.beams:
		if was < b and s >= b and duck < 0.55:
			p.invuln = 0.0
			p.take_damage(1, -f, true)
			p.knock = Vector3.ZERO
			main.play_sfx("boom")
			main.shake_camera(0.5)
			main.hitmarks.shout("DUCK!", p.global_position + Vector3.UP * 2.4)
	if not track.loop and s >= track.length - 0.05:
		if on_event.is_valid():
			on_event.call("end")
		return
	_place(delta)
	sparks.emitting = up <= 0.0 and (shaken > 0.0 or push < -0.2 or v > 14.5 or absf(track.lean(s)) > 0.30)
	if focus != Vector3.INF:
		# Going round him doesn't spoil your aim.
		var now := _to_focus()
		main.cam_rig.yaw += wrapf(now - bearing, -PI, PI)
		bearing = now
	if not p.aiming and main.cam_rig.idle_look > 0.5:
		main.cam_rig.yaw = lerp_angle(main.cam_rig.yaw, _ahead(), clampf(2.2 * delta, 0.0, 1.0))
		main.cam_rig.pitch = lerpf(main.cam_rig.pitch, -0.30 if focus == Vector3.INF else -0.17, clampf(1.5 * delta, 0.0, 1.0))


func _place(delta: float) -> void:
	var fr: Transform3D = track.frame(s)
	var g: Transform3D = track.global_transform * fr
	g.origin += Vector3.UP * up
	global_transform = g
	tub.rotation = Vector3(-vy * 0.03 if up > 0.0 else 0.0, 0, 0.02 * sin(s * 2.1) * clampf(v / 10.0, 0.0, 1.0))
	tub.position.y = 0.02 * absf(sin(s * 3.6)) * clampf(v / 8.0, 0.0, 1.0)
	spin += v * delta / 0.22
	for w in wheels:
		(w as Node3D).rotation.x = -spin
	if going:
		var p: Node3D = main.player
		p.global_position = global_transform * Vector3(0, SEAT + tub.position.y, 0.22)
		p.velocity = Vector3.ZERO


func _fall() -> void:
	if v < 8.5:
		main.hud.show_message("Not fast enough! Pump (forward) on the way in, then hop.", 3.0)
	elif up <= 0.0 and vy == 0.0 and not hopped:
		main.hud.show_message("Hop just before the break, not on it.", 2.4)
	lost = 0.001
	main.play_sfx("boom")
	main.play_sfx("clang")
	main.shake_camera(0.6)
	for g in track.gaps:
		if s >= g.x - 1.0 and s <= g.y + 1.0:
			back_to = maxf(g.x - 24.0, 0.0)
	if on_event.is_valid():
		on_event.call("lost")


func _go_over(delta: float) -> void:
	lost += delta
	var fr: Transform3D = track.global_transform * track.frame(s)
	fr.origin += fr.basis * Vector3(0, 0, -v * 0.7 * lost) + Vector3.DOWN * 11.0 * lost * lost
	fr.basis = fr.basis * Basis(Vector3.RIGHT, -lost * 2.0)
	global_transform = fr
	main.player.global_position = global_transform * Vector3(0, SEAT, 0.22)
	if lost > 0.95:
		lost = 0.0
		up = 0.0
		vy = 0.0
		hopped = false
		s = back_to
		v = 8.0
		main.hud.flash(Color(0, 0, 0, 1), 0.7)
		main.player.invuln = 0.0
		main.player.take_damage(2, Vector3.ZERO, true)
		main.player.knock = Vector3.ZERO
		main.player.invuln = 2.0
		_place(delta)
		main.cam_rig.snap()


func knock_back() -> void:
	## Into something that wasn't going to move.
	v = -4.0
	shaken = 0.5
	main.shake_camera(0.6)
	main.play_sfx("clang")
