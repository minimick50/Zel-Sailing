extends Node3D
## One of the Isles' residents. It has a name, a patch, and its own opinion about how close you
## ought to be. Stand still and it'll very likely come and tell you.

const Beasts = preload("res://scripts/beasts.gd")
const FX = preload("res://scripts/fx.gd")

var main: Node
var fauna: Node3D
var kind := "sheep"
var id := ""
var title := ""
var k: Dictionary = {}         # what sort of thing it is, out of fauna.gd
var home := Vector3.ZERO
var isl: Dictionary = {}
var goes := 0                  # how many times it's had to go round something
var route: Array = []          # the way round, a stride at a time
var shun: Array = []            # and where it turned out it couldn't
var seen_at := Vector3.ZERO     # where you were when it worked that out
var look_again := 0.0               # not worth another look till then
var state := "loaf"            # loaf, walk, flee, nosy, follow, sleep, away, up
var timer := 0.0
var t := 0.0
var stride := 0.0
var face := Vector3(0, 0, -1)
var goal := Vector3.ZERO
var pace := 0.0
var speed := 0.0
var call_t := 0.0
var bump_t := 0.0
var pleased := 0.0
var head_down := 0.0
var lie := 0.0
var tilt := Vector3.UP
var rise := 0.0
var place := 0                 # where it is in the queue behind you
var stuck := 0.0
var rig: Node3D
var look: Node3D
var frame := 0


func _ready() -> void:
	look = Node3D.new()
	add_child(look)
	var h := absi(id.hash())
	var coats: Array = k.get("coats", [{}])
	rig = Beasts.make(look, kind, coats[h % coats.size()])
	rig.scale = Vector3.ONE * float(k.get("size", 1.0)) * (0.90 + 0.20 * float(h % 17) / 16.0)
	rig.mesh.visibility_range_end = 48.0 + 70.0 * float(k.stand)
	t = float(h % 100) * 0.7
	call_t = randf_range(2.0, float(k.every))
	timer = randf_range(1.0, 6.0)
	face = Vector3(sin(t), 0, cos(t))
	look.rotation.y = atan2(-face.x, -face.z)
	global_position = home


func flat(to: Vector3) -> Vector3:
	return (to - global_position) * Vector3(1, 0, 1)


func _process(delta: float) -> void:
	t += delta
	frame += 1
	var p: Node3D = main.player
	var off := flat(p.global_position)
	var d := off.length()
	timer -= delta
	pleased = maxf(pleased - delta, 0.0)
	if state == "away":
		if timer <= 0.0 and d > 16.0:
			_come_back()
		return
	if state == "up":
		_fly(delta)
		return
	var night: bool = main.night > 0.5 and k.get("sleeps", true)
	var level := absf(p.global_position.y - global_position.y) < 4.0
	var shy: float = fauna.shyness(self)
	var rude: bool = p.attack_timer > 0.0 and d < 4.0 or p.roll_timer > 0.0 and d < 2.2
	if state != "flee" and state != "follow" and level and not p.in_boat and p.health > 0 and (d < shy or rude):
		fauna.alarm(self)
	if state not in ["nosy", "walk"] and not route.is_empty():
		route = []
	match state:
		"sleep":
			speed = 0.0
			lie = move_toward(lie, 1.0, delta * 0.8)
			if not night:
				state = "loaf"
		"loaf":
			speed = 0.0
			lie = move_toward(lie, 0.0, delta * 1.4)
			if night and timer <= 0.0:
				state = "sleep"
			elif not _curious(d, level, delta) and timer <= 0.0:
				_wander()
		"walk":
			while not route.is_empty() and flat(route[0]).length() < 0.45:
				route.pop_front()
			if not route.is_empty():
				goal = route[0]
			speed = k.walk * (2.0 if lost() else 1.0)
			if not _curious(d, level, delta) and (route.is_empty() and flat(goal).length() < 0.4 or timer <= 0.0):
				state = "loaf"
				timer = randf_range(3.0, 9.0)
		"nosy":
			# What's this, then?
			while not route.is_empty() and flat(route[0]).length() < 0.45:
				route.pop_front()
			if not route.is_empty() and seen_at.distance_to(p.global_position) > 2.0:
				route = []          # you've moved
			goal = p.global_position if route.is_empty() else route[0]
			speed = k.walk * (2.4 if d > 6.0 else 0.9) if d > 1.35 else 0.0
			if d < 3.0 and route.is_empty():
				_turn(off, delta, 4.0)
			if fauna.still <= 0.0 and d > shy or timer <= 0.0:
				state = "loaf"
				timer = 2.0
		"follow":
			goal = fauna.behind(place)
			var far := flat(goal).length()
			speed = clampf(far * 1.8, 0.0, k.run) if far > 0.5 else 0.0
			if timer <= 0.0 or p.in_boat or main.in_cave or d > 26.0 or fauna.off_patch(self):
				state = "loaf"
				timer = 3.0
		"flee":
			speed = k.run
			lie = 0.0
			if fmod(t, 0.5) < delta:
				_run_for_it(false)
			if timer <= 0.0:
				_got_away()
	if speed > 0.0:
		_go(delta)
	call_t -= delta
	if call_t <= 0.0:
		call_t = randf_range(0.6, 1.4) * float(k.every) * (3.0 if state == "sleep" else 1.0)
		if state != "sleep" and d < 40.0:
			main.sounds.at(k.voice, global_position, k.get("loud", 0.0))
	look.rotation.y = lerp_angle(look.rotation.y, atan2(-face.x, -face.z), clampf(8.0 * delta, 0.0, 1.0))
	# Further off, less often. Nobody can tell.
	var every := 1 if d < 18.0 else 2 if d < 34.0 else 4
	if frame % 20 == 0:
		# No use a small thing throwing a shadow where nobody'd see it.
		rig.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if d < 13.0 + 22.0 * float(k.stand) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if frame % every == 0:
		_pose(delta * every, d, off)


func _curious(d: float, level: bool, delta: float) -> bool:
	## Somebody's stood over there not doing anything. Sooner or later it'll want to know why.
	if fauna.still < 2.6 or d > 24.0 or d < 2.0 or not level or t < look_again or not k.get("nosy", true) or randf() > delta * 0.8:
		return false
	state = "nosy"
	timer = 22.0
	goes = 0
	route = []
	shun = []
	return true


func _turn(to: Vector3, delta: float, rate: float) -> void:
	to.y = 0.0
	if to.length() < 0.05:
		return
	to = to.normalized()
	face = face.rotated(Vector3.UP, 0.15) if face.dot(to) < -0.97 else face.slerp(to, clampf(rate * delta, 0.0, 1.0)).normalized()


func lost() -> bool:
	## It bolted, and home's over there somewhere.
	return flat(home).length() > float(k.room) + 3.0


func _wander() -> void:
	state = "walk"
	timer = 30.0 if lost() else 7.0
	goes = 0
	route = []
	shun = []
	var a := randf() * TAU
	goal = home + Vector3(cos(a), 0, sin(a)) * sqrt(randf()) * float(k.room)


func _go(delta: float) -> void:
	var to := flat(goal)
	if state != "flee":
		_turn(to, delta, 5.0)
	else:
		_turn(to, delta, 11.0)
	var step := face * speed * delta
	# (On its way round, the far side of a steep bit's been looked at, and it can hop.)
	var at: Vector3 = fauna.footing(self, global_position + step, INF, 0.66 if route.is_empty() else 0.1)
	bump_t -= delta
	if at != Vector3.INF and bump_t <= 0.0:
		bump_t = 0.22
		if fauna.blocked(global_position, face, 0.5 + float(k.stand) if route.is_empty() else 0.3 + float(k.stand) * 0.5):
			at = Vector3.INF
	if at == Vector3.INF and state != "flee" and face.dot(to.normalized()) < 0.94:
		speed = 0.0          # it's not facing the way it's going yet, that's all
		return
	if at == Vector3.INF:
		stuck += delta
		speed = 0.0
		if state == "flee":
			if stuck > 0.5 and k.get("bolt", "") != "":
				_got_away()
				return
			goal = global_position + face.rotated(Vector3.UP, randf_range(0.8, 2.2) * (1.0 if randf() < 0.5 else -1.0)) * 6.0
			face = flat(goal).normalized()
		elif state == "nosy" and stuck > 0.08 and goes < 14:
			_go_round()
		elif state == "walk" and stuck > 0.25 and goes < 8 and lost():
			stuck = 0.0
			goes += 1
			if not route.is_empty():
				shun.append(route[0])
			route = fauna.way_to(self, home, 2.1, shun)
			if route.is_empty():
				timer = 0.0
		elif stuck > 0.25:
			state = "loaf"
			timer = randf_range(0.6, 2.5)
			stuck = 0.0
		return
	stuck = maxf(stuck - delta, 0.0)
	global_position = global_position.lerp(at, 1.0) if absf(at.y - global_position.y) < 0.12 else Vector3(at.x, lerpf(global_position.y, at.y, clampf(12.0 * delta, 0.0, 1.0)), at.z)


func _go_round() -> void:
	## Something's in the way. If there's a way round it, that's the way; if this is as near as it gets, it can see you from here.
	stuck = 0.0
	if flat(main.player.global_position).length() < 2.0:
		return          # near enough
	goes += 1
	if not route.is_empty():
		shun.append(route[0])          # not that way, then
	seen_at = main.player.global_position
	route = fauna.way_to(self, seen_at, 2.1, shun)
	if route.is_empty():
		state = "loaf"
		timer = randf_range(4.0, 8.0)
		look_again = t + 15.0


func scare() -> void:
	if state in ["flee", "away", "up"]:
		return
	state = "flee"
	timer = float(k.get("bolts_for", 2.6)) * randf_range(0.85, 1.2)
	call_t = randf_range(4.0, 9.0)
	stuck = 0.0
	if randf() < 0.6:
		main.sounds.at(k.voice, global_position, 2.0)
	_run_for_it(true)
	if k.get("bolt", "") == "fly":
		state = "up"
		rise = 0.0
		face = (-flat(main.player.global_position)).normalized().rotated(Vector3.UP, randf_range(-0.7, 0.7))


func _run_for_it(first: bool) -> void:
	var away := -flat(main.player.global_position)
	away = away.normalized() if away.length() > 0.1 else face
	if k.get("bolt", "") in ["sea"]:
		# Downhill, and in.
		away = (away * 0.4 + ((global_position - isl.pos) * Vector3(1, 0, 1)).normalized()).normalized()
	goal = global_position + away.rotated(Vector3.UP, randf_range(-0.5, 0.5) * (0.6 if first else 1.4)) * 7.0


func _got_away() -> void:
	match k.get("bolt", ""):
		"hole":
			main.spawn_burst(global_position + Vector3.UP * 0.1, Color(0.52, 0.38, 0.24), 12, 0.10)
			_gone(22.0)
		"sea":
			if global_position.y < 0.5:
				main.spawn_burst(Vector3(global_position.x, 0.1, global_position.z), Color(0.9, 0.97, 1.0), 14, 0.14)
				main.sounds.at("plop", global_position, 0.0)
				_gone(26.0)
			else:
				timer = 1.0
				if stuck > 2.0:
					state = "loaf"
		_:
			state = "loaf"
			timer = randf_range(2.0, 4.0)


func _gone(secs: float) -> void:
	state = "away"
	timer = secs
	visible = false


func _come_back() -> void:
	state = "loaf"
	timer = 3.0
	stuck = 0.0
	rise = 0.0
	visible = true
	look.position = Vector3.ZERO
	look.rotation.x = 0.0
	global_position = home


func _fly(delta: float) -> void:
	rise = minf(rise + delta, 9.0)
	global_position += (face * lerpf(2.0, 8.5, minf(rise, 1.0)) + Vector3.UP * (1.2 + 2.2 * minf(rise, 1.6))) * delta
	look.rotation.y = lerp_angle(look.rotation.y, atan2(-face.x, -face.z), clampf(8.0 * delta, 0.0, 1.0))
	var beat := sin(t * (9.0 if kind == "heron" else 24.0))
	for s in ["r", "l"]:
		var out := 1.0 if s == "r" else -1.0
		rig.joint("wing_" + s).rotation = Vector3(0, 0, (1.35 + beat * 0.75) * out)
		rig.joint("leg_" + s).rotation.x = -1.3
	rig.joint("body").rotation.x = -0.35 if kind != "heron" else -0.1
	rig.joint("tail").rotation.x = 0.0
	rig.pose()
	if rise > 5.0:
		_gone(30.0)


func pat() -> void:
	pleased = 3.0
	call_t = 6.0
	main.sounds.at(k.get("purr", k.voice), global_position, 1.0)
	main.spawn_burst(global_position + Vector3.UP * (float(k.stand) + 0.5), Color(1.0, 0.62, 0.72), 9, 0.09)
	lie = 0.0
	if k.get("follows", false):
		state = "follow"
		timer = 60.0
		fauna.join_queue(self)
	elif state == "sleep":
		state = "loaf"
		timer = 5.0


# ---------------------------------------------------------------- how they hold themselves

func _pose(delta: float, d: float, off: Vector3) -> void:
	pace = lerpf(pace, speed, clampf(10.0 * delta, 0.0, 1.0))
	var watching: bool = d < 5.5 and state in ["loaf", "nosy"] and lie < 0.3
	# Which way your head goes from here, if you're to look at somebody.
	var yaw := clampf(wrapf(atan2(-off.x, -off.z) - look.rotation.y, -PI, PI), -1.0, 1.0) if watching else 0.35 * sin(t * 0.6) * (1.0 - minf(pace, 1.0))
	match k.form:
		"quad": _quad(delta, yaw, watching)
		"hop": _hop(delta, yaw)
		"bird": _bird(delta, yaw, watching)
		"seal": _seal(delta, yaw)
		"newt": _newt(yaw)
	rig.pose()


func _quad(delta: float, yaw: float, watching: bool) -> void:
	var stand: float = k.stand
	var go := clampf(pace / maxf(k.run * 0.55, 0.1), 0.0, 1.0)
	if pace > 0.05:
		stride += delta * (3.4 + pace * (0.95 / maxf(stand, 0.12)))
	var ease := clampf(14.0 * delta, 0.0, 1.0)
	var gallop := smoothstep(0.55, 1.0, pace / maxf(k.run, 0.1))
	for s in ["l", "r"]:
		var ph := stride + (0.0 if s == "l" else PI * (1.0 - 0.8 * gallop))
		var f := sin(ph) * lerpf(0.42, 0.85, gallop) * go
		var fk := -maxf(cos(ph), 0.0) * 0.8 * go
		var h := sin(ph + PI * lerpf(0.95, 0.72, gallop)) * lerpf(0.42, 0.85, gallop) * go
		var hk := maxf(cos(ph + PI * 0.9), 0.0) * 0.6 * go
		# Folded up underneath, for the night.
		f = lerpf(f, 1.25, lie)
		fk = lerpf(fk, -2.2, lie)
		h = lerpf(h, -1.15, lie)
		hk = lerpf(hk, 2.1, lie)
		for q in [["fore_", f], ["paw_", fk], ["hind_", h], ["hock_", hk]]:
			rig.joint(q[0] + s).rotation.x = lerpf(rig.joint(q[0] + s).rotation.x, q[1], ease)
	var body: Node3D = rig.joint("body")
	body.position.y = stand * lerpf(1.0, 0.42, lie) + (0.05 + 0.10 * gallop) * stand * absf(sin(stride)) * go
	body.rotation = Vector3(0.10 * sin(stride) * gallop, 0, 0.03 * sin(stride) * go)
	var graze: float = 0.0 if watching or go > 0.1 or lie > 0.2 else k.get("graze", 0.9) * smoothstep(0.1, 0.5, sin(t * 0.31))
	head_down = lerpf(head_down, graze, clampf(3.0 * delta, 0.0, 1.0))
	rig.joint("head").rotation = Vector3(-head_down + 0.05 * sin(t * 1.7) - 0.45 * lie + (0.22 if pleased > 0.0 else 0.0), yaw * (1.0 - head_down * 0.6), 0.10 * sin(t * 3.0) if pleased > 0.0 else 0.0)
	rig.joint("jaw").rotation.x = -(0.05 + 0.10 * absf(sin(t * 5.0))) if head_down > 0.4 else 0.0
	rig.joint("tail").rotation = Vector3(0, 0.45 * sin(t * (9.0 if pleased > 0.0 else 2.2)), 0.45 * sin(t * 11.0) * maxf(sin(t * 0.9), 0.0))


func _hop(delta: float, yaw: float) -> void:
	var go := clampf(pace / maxf(k.walk, 0.1), 0.0, 1.0)
	if pace > 0.05:
		stride += delta * (1.6 + pace * 0.9)
	var u := fmod(stride, 1.0)
	var air := sin(u * PI) * go
	var body: Node3D = rig.joint("body")
	body.position.y = float(k.stand) + air * (0.10 + 0.05 * pace) * (1.0 - lie) - 0.02 * lie
	body.rotation.x = lerpf(0.30, -0.35, u) * go
	for s in ["r", "l"]:
		rig.joint("hind_" + s).rotation.x = lerpf(-0.9, 0.5, absf(u - 0.5) * 2.0) * go
		rig.joint("hock_" + s).rotation.x = 0.9 * air
		rig.joint("fore_" + s).rotation.x = 0.8 * air
	rig.joint("head").rotation = Vector3(0.06 * sin(t * 2.1) - 0.25 * lie, yaw, 0)
	# The jaw's where its ears are. Nobody's asked.
	rig.joint("jaw").rotation = Vector3(0.9 * lie + 0.55 * go + 0.12 * maxf(sin(t * 1.3) - 0.8, 0.0) * 5.0, 0, 0) if kind == "rabbit" else Vector3.ZERO
	if kind == "frog":
		rig.joint("jaw").scale = Vector3.ONE * (1.0 + 0.55 * maxf(sin(t * 6.0), 0.0) * maxf(sin(t * 0.8), 0.0))


func _bird(delta: float, yaw: float, watching: bool) -> void:
	var go := clampf(pace / maxf(k.walk, 0.1), 0.0, 1.0)
	var float_: bool = k.get("where", "") == "water"
	if pace > 0.05:
		stride += delta * (5.0 + pace * 5.5) * (0.5 if kind == "heron" else 1.0)
	var body: Node3D = rig.joint("body")
	var waddle: float = k.get("waddle", 0.0)
	var slide: float = smoothstep(0.75, 1.0, pace / maxf(k.run, 0.1)) if kind == "penguin" else 0.0
	body.rotation = Vector3(-1.35 * slide, 0, waddle * sin(stride) * go * (1.0 - slide))
	body.position.y = float(k.stand) * (1.0 - 0.45 * lie) + 0.012 * absf(sin(stride)) * go - (0.0 if slide < 0.1 else 0.0)
	if float_:
		body.position.y = 0.03 + 0.02 * sin(t * 1.7)
		body.rotation.x = 0.04 * sin(t * 1.3)
	for s in ["r", "l"]:
		var out := 1.0 if s == "r" else -1.0
		var ph := stride + (0.0 if s == "r" else PI)
		rig.joint("leg_" + s).rotation.x = 0.55 * sin(ph) * go * (1.0 - slide) + 1.3 * lie * (0.0 if kind == "heron" else 1.0)
		var flap := 0.0
		if pleased > 1.6:
			flap = 0.9 * absf(sin(t * 16.0))
		elif state == "flee":
			flap = 0.6 + 0.5 * sin(t * 26.0)
		rig.joint("wing_" + s).rotation = Vector3(0, 0, (flap + 0.5 * slide) * out)
	var peck: float = 0.0 if watching or go > 0.1 or lie > 0.2 or float_ else k.get("graze", 1.0) * smoothstep(0.15, 0.4, sin(t * 0.55)) * (0.75 + 0.25 * sin(t * 13.0))
	head_down = lerpf(head_down, peck, clampf(9.0 * delta, 0.0, 1.0))
	if kind == "heron":
		rig.joint("neck").rotation = Vector3(-0.9 * head_down + 0.4 * lie, yaw * 0.4, 0)
		rig.joint("head").rotation = Vector3(-0.5 * head_down, yaw * 0.7, 0)
		body.rotation.x = -0.35 * head_down
	else:
		rig.joint("head").rotation = Vector3(-head_down - 0.35 * lie + 0.9 * slide, yaw * (1.0 - head_down) + (0.0 if watching else 0.0), 0)
		body.rotation.x += -0.55 * head_down if kind in ["hen", "duck"] else 0.0
		if kind == "hen" and go > 0.1:
			rig.joint("head").position.z = -0.08 - 0.02 * sin(stride * 2.0)
	rig.joint("tail").rotation = Vector3(0, 0.5 * sin(t * 14.0) if pleased > 0.0 else 0.0, 0)


func _seal(delta: float, yaw: float) -> void:
	var go := clampf(pace / maxf(k.walk, 0.1), 0.0, 1.0)
	if pace > 0.05:
		stride += delta * (4.0 + pace * 2.4)
	var flop := maxf(sin(stride), 0.0) * go
	var body: Node3D = rig.joint("body")
	body.position.y = float(k.stand) + 0.12 * flop
	body.rotation = Vector3(0.22 * sin(stride) * go, 0, 0.5 * lie)
	rig.joint("head").rotation = Vector3(0.12 * sin(t * 0.8) - 0.40 * lie + 0.25 * flop + (0.35 if pleased > 0.0 else 0.0), yaw * (1.0 - lie), 0)
	rig.joint("tail").rotation.x = -0.35 * sin(stride + 1.2) * go + 0.14 * sin(t * 0.9)
	for s in ["r", "l"]:
		var out := 1.0 if s == "r" else -1.0
		var clap := 0.7 * absf(sin(t * 12.0)) if pleased > 1.0 else 0.0
		rig.joint("flip_" + s).rotation = Vector3(0.5 * sin(stride) * go, 0.4 * clap * out, 0.35 * flop * out)
	rig.joint("jaw").rotation.x = -0.35 if call_t > float(k.every) * 0.5 and pleased > 0.0 else 0.0


func _newt(yaw: float) -> void:
	var go := clampf(pace / maxf(k.walk, 0.1), 0.0, 1.0)
	stride += get_process_delta_time() * (2.0 + pace * 13.0) * (1.0 if pace > 0.05 else 0.0)
	var body: Node3D = rig.joint("body")
	body.rotation.y = 0.20 * sin(stride) * go
	body.position.y = float(k.stand) - 0.02 * lie
	rig.joint("head").rotation.y = yaw * 0.7 - 0.20 * sin(stride) * go
	rig.joint("tail").rotation.y = -0.45 * sin(stride + 0.6) * go + 0.14 * sin(t * 0.7)
	rig.joint("tail2").rotation.y = -0.55 * sin(stride + 1.4) * go + 0.20 * sin(t * 0.7 - 0.6)
	for s in ["r", "l"]:
		var ph := stride + (0.0 if s == "r" else PI)
		rig.joint("fore_" + s).rotation.y = 0.6 * sin(ph) * go
		rig.joint("hind_" + s).rotation.y = -0.6 * sin(ph) * go
