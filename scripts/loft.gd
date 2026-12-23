extends CharacterBody3D
## Air Commodore Loft of the Overhang. A blunderbuss, a large umbrella, and an absolute horror of
## edges. He keeps to the middle of the deck. Get him to the rail, any way you can, and he'll look
## over it, and then he's no use to anybody for a bit.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const Bolt = preload("res://scripts/bolt.gd")
const Fighter = preload("res://scripts/fighter.gd")
const Gear = preload("res://scripts/gear.gd")
const GuardScript = preload("res://scripts/guard.gd")
const TITLE := "Air Commodore Loft"
const MAX_HP := 112
const REACH := 7.6             # how far that thing throws
const WIDE := 0.86             # and how wide: the cosine of it
const EDGE := 0.95             # this near the rail, he's looked
const LINES := {
	"shot": ["\"Stand still, you'll have somebody OFF!\"", "\"It's not personal! It's very LOUD!\""],
	"brolly": ["\"I've an UMBRELLA and I'm not AFRAID! Of you!\"", "\"Coming THROUGH! Down the MIDDLE!\""],
	"flares": ["\"Flares! Mind the BAGS! The bags are full of FIRE!\"", "\"Incoming! Outgoing! One of them!\""],
	"panic": ["\"I looked. I LOOKED. Why did I LOOK?\"", "\"It's so far. It's ALL so far.\"", "\"Mother.\""],
	"heel": ["\"She's GOING! Hold my HAND! Somebody!\"", "\"Not to PORT! Not to ANYWHERE!\""],
	"half": ["\"That's IT! Everybody up here! Everybody but ME!\""],
}

var main: Node
var ship: Node3D
var player: Node3D
var size := 1.15
var health := MAX_HP
var dead := false
var dazed := 0.0
var mode := "come"             # come, walk, aim, reload, brolly_wind, brolly, flares, panic, cling
var timer := 1.2
var face := Vector3(0, 0, -1)
var hurt := 0.0
var t := 0.0
var second := false
var shove := Vector3.ZERO
var shots := 0
var landed := false
var said := 0.0
var last := ""
var since_heel := 0.0
var pestered := 0             # blows in a row he's stood there and taken
var wary := 0.0               # just been, and not going again
var marks: Array = []
var guard: Node
var visual: Node3D
var body: Node3D
var brolly: Node3D
var stars: Node3D
var line: MeshInstance3D       # he's tied to the wheelhouse. Of course he is.


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	add_to_group("boarders")
	add_to_group("always_awake")
	set_meta("danger", 6)
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.5
	cap.height = 1.9
	cs.shape = cap
	cs.position.y = 0.95
	add_child(cs)
	visual = Node3D.new()
	visual.scale = Vector3.ONE * 1.18
	add_child(visual)
	body = Fighter.make(visual, "loft", "musket")
	body.gun.visible = false
	var bus := Gear.make(body.gun.get_parent(), "blunderbuss")
	bus.scale = Vector3.ONE * 1.35
	body.gun = bus
	_make_brolly()
	stars = Node3D.new()
	stars.position = Vector3(0, 2.35, 0)
	stars.visible = false
	visual.add_child(stars)
	for i in 3:
		var a := i * TAU / 3.0
		Toon.add(stars, Toon.sphere(0.1, 8, 4), Color(1.0, 0.95, 0.4), Vector3(cos(a) * 0.38, 0, sin(a) * 0.38))
	line = Toon.add(ship, Toon.cyl(0.035, 0.035, 1.0, 6), Color(0.86, 0.72, 0.46))
	line.visibility_range_end = 0.0
	guard = GuardScript.put(main, self, TITLE, 18.0, 3.8)


func _make_brolly() -> void:
	brolly = Node3D.new()
	visual.add_child(brolly)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hues := [Color(0.76, 0.17, 0.15), Color(0.94, 0.88, 0.75)]
	for i in 8:
		var a := i * TAU / 8.0
		var b := (i + 1) * TAU / 8.0
		var m := (a + b) * 0.5
		st.set_color(hues[i % 2])
		var tip := Vector3(0, 0.62, 0)
		var pa := Vector3(cos(a) * 1.15, 0, sin(a) * 1.15)
		var pb := Vector3(cos(b) * 1.15, 0, sin(b) * 1.15)
		var pm := Vector3(cos(m) * 1.02, 0.09, sin(m) * 1.02)
		var qa := Vector3(cos(a) * 0.68, 0.44, sin(a) * 0.68)
		var qb := Vector3(cos(b) * 0.68, 0.44, sin(b) * 0.68)
		for tri in [[tip, qa, qb], [qa, pa, pm], [qa, pm, qb], [qb, pm, pb]]:
			var n: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0]).normalized()
			st.set_normal(n if n.y > 0.0 else -n)
			for v in tri:
				st.add_vertex(v)
	var top := MeshInstance3D.new()
	top.name = "Top"
	top.mesh = st.commit()
	top.material_override = main.balloon._paint()
	brolly.add_child(top)
	Toon.add(brolly, Toon.cyl(0.028, 0.028, 1.5, 6), Color(0.40, 0.27, 0.18), Vector3(0, -0.10, 0))
	Toon.add(brolly, Toon.sphere(0.05, 8, 5), Color(0.95, 0.72, 0.30), Vector3(0, 0.68, 0))
	Toon.add(brolly, Toon.torus(0.05, 0.10, 12, 6), Color(0.62, 0.42, 0.26), Vector3(0.07, -0.84, 0), Vector3(90, 0, 0))
	_brolly_up(0.0)


func _brolly_up(k: float) -> void:
	## Shut, across his back; or open, out in front, with him behind it.
	var top: Node3D = brolly.get_node("Top")
	top.scale = Vector3(lerpf(0.12, 1.0, k), lerpf(1.35, 1.0, k), lerpf(0.12, 1.0, k))
	brolly.position = Vector3(-0.10, 1.20, 0.38).lerp(Vector3(0.0, 1.02, -0.86), k)
	brolly.rotation = Vector3(0, 0, 0.55).lerp(Vector3(-PI * 0.5, 0, 0), k)


# ---------------------------------------------------------------- every frame

func _physics_process(delta: float) -> void:
	_run_marks(delta)
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	said = maxf(said - delta, 0.0)
	since_heel += delta
	wary = maxf(wary - delta, 0.0)
	velocity.y -= 24.0 * delta
	main.hud.set_boss(TITLE, float(health) / MAX_HP)
	var to: Vector3 = player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to / maxf(dist, 0.01)
	var l: Vector3 = ship.to_local(global_position)
	var across: Vector3 = ship.global_transform.basis.x
	var move := Vector3.ZERO
	var speed := 0.0
	var open := 0.0
	var low: bool = ship.heeling()
	if not second and health <= MAX_HP / 2:
		second = true
		_say("half", true)
		main.play_sfx("bell")
		ship.call_hands()
		since_heel = 20.0
	if dazed > 0.0:
		dazed -= delta
		stars.rotation.y += delta * 6.0
		if dazed <= 0.0:
			stars.visible = false
			wary = 4.0
			_begin("walk", 0.8)
			shove = across * -signf(l.x) * 6.0
	elif low and mode != "come":
		# Down the deck he goes, on his heels, with everything else.
		if mode != "cling":
			_begin("cling", 9.0)
			_say("heel")
		move = ship.low_side() * 6.0
	else:
		match mode:
			"come":
				# Out of the door, and down a step.
				move = ship.global_transform.basis.z * -2.6
				face = _turn(face, dir, clampf(5.0 * delta, 0.0, 1.0))
				speed = 2.6
				if l.z < 4.6 and timer <= 0.0:
					_begin("walk", 0.7)
			"cling":
				_begin("walk", 0.6)
			"walk":
				face = _turn(face, dir, clampf(5.0 * delta, 0.0, 1.0))
				# Down the middle. Always down the middle.
				var goal := Vector3(0, 0, clampf(ship.to_local(player.global_position).z + (4.8 if l.z > ship.to_local(player.global_position).z else -4.8), -10.6, 5.6))
				if absf(goal.z - ship.to_local(player.global_position).z) < 2.6:
					goal.z = l.z
				var step: Vector3 = ship.global_transform.basis * Vector3(goal.x - l.x, 0, goal.z - l.z)
				move = step.normalized() * minf(step.length() * 2.0, 3.0 if not second else 3.7) * clampf(1.0 - shove.length() * 0.5, 0.0, 1.0)
				speed = move.length()
				if timer <= 0.0:
					_choose(dist)
			"aim":
				face = _turn(face, dir, clampf((6.0 if timer > 0.20 else 0.0) * delta, 0.0, 1.0))
				if timer <= 0.0:
					_shoot(dir, dist)
			"reload":
				if second and timer > 0.9:
					timer = 0.9
				face = _turn(face, dir, clampf(2.5 * delta, 0.0, 1.0))
				if timer <= 0.0:
					_begin("walk", randf_range(0.4, 0.9))
			"brolly_wind":
				face = _turn(face, dir, clampf((8.0 if timer > 0.12 else 0.0) * delta, 0.0, 1.0))
				open = clampf(1.0 - timer / 0.55, 0.0, 1.0)
				if timer <= 0.0:
					_begin("brolly", 1.05)
					landed = false
					main.play_sfx("whirr")
			"brolly":
				open = 1.0
				move = face * (11.5 if not second else 13.0)
				speed = 9.0
				if not landed and dist < 1.9 and face.dot(dir) > 0.4 and absf(player.global_position.y - global_position.y) < 1.5:
					landed = true
					# It's a good deal wider than a shield.
					player.take_damage(3, face, true)
					if player.invuln > 0.0:
						player.knock = face * 15.0
				if timer <= 0.0 or get_slide_collision_count() > 0 and is_on_wall():
					_begin("reload", 0.9)
			"pop":
				# Up it goes, in your face.
				face = _turn(face, dir, clampf(9.0 * delta, 0.0, 1.0))
				open = 0.0 if timer > 0.0 else 1.0
				if timer <= 0.0 and not landed:
					landed = true
					main.play_sfx("whirr")
					main.play_sfx("pop")
					FX.shock_ring(main, global_position + Vector3.UP * 0.3, 3.0)
					if dist < 3.3:
						var blocked: bool = player.take_damage(1, dir)
						player.knock = dir * (15.0 if not blocked else 11.0)
				if timer <= -0.35:
					shots = 2 if second else 1
					_begin("aim", 0.7)
					main.play_sfx("tick")
			"flares":
				face = _turn(face, dir, clampf(3.0 * delta, 0.0, 1.0))
				if timer <= 0.0:
					_begin("walk", 1.0)
	if mode == "brolly" or mode == "cling":
		velocity.x = move.x
		velocity.z = move.z
	else:
		velocity.x = move_toward(velocity.x, move.x + shove.x, 60.0 * delta)
		velocity.z = move_toward(velocity.z, move.z + shove.z, 60.0 * delta)
	if wary > 0.0:
		shove *= 0.6              # heels dug in
	var pushed := shove.length() > 1.2
	shove = shove.move_toward(Vector3.ZERO, 16.0 * delta)
	move_and_slide()
	l = ship.to_local(global_position)
	l.x = clampf(l.x, -ship.HALF.x + 0.4, ship.HALF.x - 0.4)
	l.z = clampf(l.z, ship.FORE + 0.5, ship.AFT - 0.4 if mode != "come" else 11.0)
	global_position = ship.to_global(l)
	# An edge. There it is. That's the edge.
	if dazed <= 0.0 and mode != "come" and (pushed or mode in ["brolly", "cling", "reload"]):
		if absf(l.x) > ship.HALF.x - EDGE or l.z < ship.FORE + EDGE + 0.2:
			_panic()
	_pose(delta, open, speed)


func _choose(dist: float) -> void:
	pestered = 0
	if since_heel > (15.0 if second else 22.0) and mode == "walk":
		since_heel = 0.0
		ship.heel()
		_begin("flares", 1.0)      # he's got his hands full
		return
	var pick := "brolly"
	if dist > 6.8:
		pick = "flares" if randf() < 0.55 or last == "brolly" else "brolly"
	else:
		pick = "aim" if last != "aim" and randf() < 0.75 or randf() < 0.35 else "brolly"
	last = pick
	match pick:
		"aim":
			shots = 2 if second else 1
			_begin("aim", 0.85)
			main.play_sfx("tick")
			_say("shot")
		"brolly":
			_begin("brolly_wind", 0.55)
			_say("brolly")
		"flares":
			_begin("flares", 1.3)
			_say("flares")
			_flares()


func _begin(what: String, sec: float) -> void:
	mode = what
	timer = sec


func _say(what: String, now := false) -> void:
	if said > 0.0 and not now:
		return
	said = 5.0
	main.crew.subs.line("Loft", LINES[what][randi() % LINES[what].size()])


func _shoot(dir: Vector3, dist: float) -> void:
	var from := global_position + Vector3.UP * 1.25 + face * 1.1
	FX.muzzle(main, from, face, Color(1.0, 0.74, 0.40), 2.4)
	FX.sparks(main, from + face * 1.6, Color(1.0, 0.82, 0.5), 18, 0.18)
	main.play_sfx("boom")
	main.shake_camera(0.3)
	if dist < REACH and face.dot(dir) > WIDE and absf(player.global_position.y - global_position.y) < 1.9:
		var blocked: bool = player.take_damage(3 if dist < 4.0 else 2, face)
		if player.invuln > 0.0 or blocked:
			player.knock = face * (15.0 if not blocked else 9.0)
	# It goes off at both ends, more or less.
	shove = -face * 6.5
	shots -= 1
	if shots > 0:
		_begin("aim", 0.55)
	else:
		_begin("reload", 1.5)


func _flares() -> void:
	main.play_sfx("whirr")
	var n := 5 if second else 3
	for i in n:
		var l: Vector3 = ship.to_local(player.global_position)
		if i > 0:
			l += Vector3(randf_range(-3.2, 3.2), 0, randf_range(-4.0, 4.0))
		l = Vector3(clampf(l.x, -3.4, 3.4), 0.07, clampf(l.z, ship.FORE + 0.8, 7.2))
		var wait := 1.15 + 0.24 * i
		var at: Vector3 = ship.to_global(l)
		var ball := Toon.add(main, Toon.sphere(0.24, 10, 6), Color.WHITE)
		ball.material_override = Toon.unshaded(Color(1.0, 0.42, 0.26))
		ball.global_position = at + Vector3.UP * 40.0
		marks.append({"at": at, "t": wait, "full": wait, "node": Bolt.mark(main, at, 1.8, "fire"), "ball": ball})


func _run_marks(delta: float) -> void:
	for m in marks:
		m.t -= delta
		var k: float = clampf(1.0 - m.t / m.full, 0.0, 1.0)
		m.node.material_override.set_shader_parameter("fill", k)
		m.ball.global_position = m.at + Vector3.UP * lerpf(34.0, 0.2, k * k)
		if m.t > 0.0:
			continue
		m.node.queue_free()
		m.ball.queue_free()
		FX.fireball(main, m.at + Vector3.UP * 0.3, 1.5)
		main.play_sfx("boom")
		main.shake_camera(0.18)
		var d: Vector3 = player.global_position - m.at
		if not dead and Vector2(d.x, d.z).length() < 1.8 and absf(d.y) < 1.7:
			player.take_damage(2, Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.1 else Vector3.BACK, true)
	marks = marks.filter(func(m): return m.t > 0.0)


func _panic() -> void:
	shove = Vector3.ZERO
	_begin("panic", 0.2)
	_say("panic", true)
	stars.visible = true
	if guard.open <= 0.0:
		guard._break()
	else:
		dazed = maxf(dazed, 2.0)


func _pose(delta: float, open: float, speed: float) -> void:
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z) - ship.rotation.y, clampf(14.0 * delta, 0.0, 1.0))
	stars.visible = dazed > 0.0
	var act := "cower" if dazed > 0.0 else str({"aim": "aim", "reload": "reload", "cling": "cower", "flares": "roar"}.get(mode, "idle"))
	body.gun.visible = open < 0.2 and act != "cower"
	_brolly_up(open)
	body.animate(delta, act, speed if act == "idle" else 0.0)
	var col := Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0))
	if hurt <= 0.0 and (mode == "aim" and timer < 0.4 or mode in ["brolly_wind", "pop"]):
		col = Color(1, 0.35, 0.25, 0.3 + 0.3 * sin(t * 30.0))
	body.flash(col)
	if line == null:
		return
	# The safety line. There's a good deal of slack in it, and he's checked it.
	var a := Vector3(0, 1.5, 9.9)
	var b: Vector3 = ship.to_local(global_position + Vector3.UP * 1.25 + face * -0.5)
	line.position = (a + b) * 0.5 + Vector3.DOWN * 0.12
	line.basis = Basis(Quaternion(Vector3.UP, (b - a).normalized())) * Basis.from_scale(Vector3(1, maxf(a.distance_to(b), 0.1), 1))


# ---------------------------------------------------------------- being hit

func counter_window() -> bool:
	return not dead and mode == "brolly_wind"


func counter_hit(dir: Vector3, dmg: int) -> void:
	hurt = 0.0
	_take(dir, dmg, 11.0)
	if not dead:
		_begin("reload", 1.2)


func grapple_stun() -> void:
	if dead or dazed > 0.0:
		return
	# He's got a rope on him already. Another one's no trouble.
	shove = (player.global_position - global_position).normalized() * Vector3(1, 0, 1) * 9.0
	_begin("reload", 1.0)


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.16 or mode == "come":
		return
	if mode == "brolly" and face.dot(-dir) > 0.25:
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 1.1 + face, Color(0.95, 0.88, 0.75), 8, 0.12)
		hurt = 0.1
		return
	_take(dir, dmg, 8.5 if main.might.landing in ["spin", "charged", "counter", "bomb"] else 6.5 if main.might.landing == "gun" else 5.2)


func _take(dir: Vector3, dmg: int, push: float) -> void:
	health -= dmg
	hurt = 0.28
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3.UP * 1.1, Color(1, 0.95, 0.5), 12, 0.12)
	if dazed > 0.0:
		pestered = 0
	else:
		pestered += 1
		if pestered >= 4 and mode in ["walk", "reload"]:
			pestered = 0
			landed = false
			_begin("pop", 0.38)
		shove = dir * Vector3(1, 0, 1) * push
	if health <= 0:
		_yield()


func _yield() -> void:
	if dead:
		return
	clear()
	for g in ["hittable", "enemies", "boarders"]:
		remove_from_group(g)
	stars.visible = false
	main.play_sfx("clang")
	_brolly_up(0.0)
	body.flash(Color(1, 1, 1, 0))
	body.gun.visible = false
	body.act = "sit"
	body.auto = true
	body.set_process(true)
	ship.on_loft_beaten()


func clear() -> void:
	dead = true
	for m in marks:
		m.node.queue_free()
		m.ball.queue_free()
	marks = []
	if is_instance_valid(line):
		line.queue_free()
		line = null


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	to.y = 0.0
	if from.length_squared() < 0.0001 or to.length_squared() < 0.0001:
		return from
	to = to.normalized()
	if from.dot(to) > 0.9995:
		return to
	if from.dot(to) < -0.999:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, w).normalized()
