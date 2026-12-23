extends CharacterBody3D
## The Undermanager. He's a mole. He was good at being a mole, so they promoted him. He sits in the
## pit in the middle and you go round him on the rails: hop what sweeps, brake for what lands,
## shoot whatever's stuck, and if he drops something fizzing in your lap, give it back.

const Beasts = preload("res://scripts/beasts.gd")
const FX = preload("res://scripts/fx.gd")
const Bolt = preload("res://scripts/bolt.gd")
const Toon = preload("res://scripts/toon.gd")
const GuardScript = preload("res://scripts/guard.gd")
const MAX_HP := 78
const TITLE := "The Undermanager"
const SCALE := 4.0
const FUSE := 3.0

var main: Node
var mine: Node3D
var cart: Node3D
var ring := 9.5                # how far out the rails are
var health := MAX_HP
var size := 5.4
var dead := false
var mode := "up"               # up, think, raise, sweep, aim, slam, stuck, toss, daze, count
var timer := 3.0
var dazed := 0.0
var hurt := 0.0
var t := 0.0
var yaw := 0.0                 # which way he's looking, as an angle round the ring
var second := false
var last := ""
var arm := 1.0                 # which arm, 1 the right
var sweep_a := 0.0
var sweep_from := 0.0
var struck := false
var slam_a := 0.0
var tugs := 0
var stick := {}                # what's fizzing: node, t, where ("air", "cart", "back")
var rocks: Array = []
var lunge := 0.0
var bats_t := 8.0
var visual: Node3D
var rig: Node3D
var guard: Node
var lamp: SpotLight3D
var mark: MeshInstance3D


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("enemies")
	add_to_group("always_awake")
	set_meta("danger", 6)
	set_meta("hit_offset", 4.6)
	set_meta("looked", true)
	collision_layer = 8
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 2.5
	cs.shape = sh
	cs.position.y = 4.4
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	visual.position.y = -9.0
	rig = Beasts.make(visual, "undermanager")
	rig.scale = Vector3.ONE * SCALE
	lamp = SpotLight3D.new()
	lamp.light_color = Color(1.0, 0.92, 0.70)
	lamp.light_energy = 5.0
	lamp.spot_range = 26.0
	lamp.spot_angle = 24.0
	lamp.position = Vector3(0, 6.6, -2.2)
	lamp.rotation.x = -0.52
	visual.add_child(lamp)
	# The works lights are on him. He had them put up.
	for k in 3:
		var a := k * TAU / 3.0 + 0.4
		var key := OmniLight3D.new()
		key.light_color = Color(1.0, 0.86, 0.66)
		key.light_energy = 1.5
		key.omni_range = 11.0
		key.position = Vector3(sin(a) * 6.5, 7.6, cos(a) * 6.5)
		add_child(key)
	guard = GuardScript.put(main, self, TITLE, 14.0, 5.0)
	main.play_sfx("roar")


func hint() -> String:
	if not stick.is_empty() and stick.where == "cart":
		return "E  Throw it back!"
	match mode:
		"raise", "sweep":
			return "Space  Hop!"
		"aim":
			return "S  Brake!"
		"stuck", "daze":
			return "Right click, then click  Shoot him!"
	return ""


func angle_of(s: float) -> float:
	## Where on the round that is, as an angle about the pit.
	var p: Vector3 = cart.track.at(s)
	return atan2(p.x - position.x, p.z - position.z)


func _physics_process(delta: float) -> void:
	t += delta
	_run_stick(delta)
	_run_rocks(delta)
	if dead:
		return
	hurt = maxf(hurt - delta, 0.0)
	if main.state != "play":
		return
	timer -= delta
	main.hud.set_boss(TITLE, float(health) / MAX_HP)
	var me := angle_of(cart.s)
	if not second and health <= MAX_HP / 2:
		second = true
		main.play_sfx("roar")
		main.shake_camera(0.7)
		main.hud.show_message("\"RIGHT. That's going in the BOOK.\"", 2.6)
	if dazed > 0.0:
		if mode != "daze":
			_let_go()
			mode = "daze"
			main.play_sfx("squawk")
		dazed -= delta
		if dazed <= 0.0:
			mode = "think"
			timer = 0.8
	var turn := 2.6 if mode in ["think", "aim", "up", "toss"] else 0.0
	yaw = lerp_angle(yaw, me, clampf(turn * delta, 0.0, 1.0))
	match mode:
		"up":
			visual.position.y = move_toward(visual.position.y, 0.0, 6.0 * delta)
			if timer <= 0.0:
				_think(0.8)
		"think":
			if timer <= 0.0:
				_next(me)
		"raise":
			if timer <= 0.0:
				mode = "sweep"
				timer = 1.05
				struck = false
				sweep_from = yaw - arm * 1.9
				main.play_sfx("wind")
		"sweep":
			var k := 1.0 - maxf(timer, 0.0) / 1.05
			sweep_a = sweep_from + arm * 3.8 * k
			if not struck and absf(wrapf(sweep_a - me, -PI, PI)) < 0.20 and cart.up < 0.62:
				struck = true
				_hurt_you(2)
			if timer <= 0.0:
				_think(0.9)
		"aim":
			if is_instance_valid(mark):
				mark.material_override.set_shader_parameter("fill", clampf(1.0 - timer / 1.2, 0.0, 1.0))
			if timer <= 0.0:
				_slam(me)
		"stuck":
			if timer <= 0.0:
				_let_go()
				_think(0.7)
		"toss":
			if not struck and timer < 0.7:
				struck = true
				_throw()
			if timer <= 0.0:
				_think(1.6)
	lunge = move_toward(lunge, 1.0 if mode in ["stuck", "daze"] or (mode == "aim" and timer < 0.18) else 0.0, delta * 6.0)
	if second:
		bats_t -= delta
		if bats_t <= 0.0:
			bats_t = 15.0
			mine.bats(2)
	_pose(delta)


func _think(wait: float) -> void:
	mode = "think"
	timer = wait * (0.72 if second else 1.0)


func _next(me: float) -> void:
	var can: Array = ["raise", "aim", "aim", "toss"] if not second else ["raise", "aim", "toss", "count", "raise"]
	can = can.filter(func(k): return k != last)
	if not stick.is_empty():
		can.erase("toss")
	last = can[randi() % can.size()]
	arm = 1.0 if randf() < 0.5 else -1.0
	match last:
		"raise":
			# One arm out to the side, and round it comes. Hop.
			mode = "raise"
			timer = 0.95 if not second else 0.78
			# It comes at you, whichever way you're going, so you see it.
			arm = -1.0 if _forward() > 0.0 else 1.0
			main.play_sfx("snarl")
			main.hitmarks.shout("HOP!", cart.global_position + Vector3.UP * 3.0)
		"aim":
			mode = "aim"
			timer = 1.2 if not second else 1.0
			slam_a = me + _forward() * cart.v * timer / ring * (1.0 if randf() < 0.8 else 1.35)
			mark = Bolt.mark(main, _on_ring(slam_a) + Vector3.UP * 0.12, 1.9, "weight")
			main.play_sfx("whirr")
		"toss":
			mode = "toss"
			timer = 1.3
			struck = false
			main.play_sfx("snarl")
		"count":
			# He thumps the floor, and the roof sends down what it's got.
			mode = "toss"
			struck = true
			timer = 1.5
			main.play_sfx("boom")
			main.shake_camera(0.6)
			for i in 4:
				var a := me + _forward() * (0.7 + 0.72 * i)
				var at := _on_ring(a)
				rocks.append({"node": Bolt.mark(main, at + Vector3.UP * 0.12, 1.6, "weight"), "at": at, "t": 0.0, "of": 1.0 + 0.42 * i, "rock": null})


func _forward() -> float:
	## 1 if the cart's going round one way, -1 if the other.
	return signf(wrapf(angle_of(cart.s + 1.5) - angle_of(cart.s), -PI, PI))


func _on_ring(a: float) -> Vector3:
	return global_position + Vector3(sin(a) * ring, -global_position.y + mine.to_global(Vector3.ZERO).y, cos(a) * ring)


func _hurt_you(n: int) -> void:
	main.player.take_damage(n, Vector3.ZERO, true)
	main.player.knock = Vector3.ZERO
	cart.shaken = 0.6
	main.shake_camera(0.6)


func _slam(me: float) -> void:
	if is_instance_valid(mark):
		mark.queue_free()
	main.play_sfx("boom")
	main.shake_camera(0.6)
	main.spawn_burst(_on_ring(slam_a) + Vector3.UP * 0.4, Color(0.62, 0.55, 0.48), 26, 0.25)
	if absf(wrapf(slam_a - me, -PI, PI)) * ring < 2.0:
		_hurt_you(2)
		cart.knock_back()
	mode = "stuck"
	timer = 3.0 if not second else 2.4
	tugs = 0
	yaw = slam_a
	cart.shut = slam_a
	guard.open = maxf(guard.open, timer)


func _let_go() -> void:
	if is_instance_valid(mark):
		mark.queue_free()
	cart.shut = -99.0
	if mode == "stuck":
		guard.open = 0.0


func blocked(a: float) -> bool:
	return mode == "stuck" and absf(wrapf(slam_a - a, -PI, PI)) * ring < 1.7


# ---------------------------------------------------------------- the thing that fizzes

func _throw() -> void:
	var n := Node3D.new()
	main.add_child(n)
	for k in 3:
		Toon.add(n, Toon.cyl(0.10, 0.10, 0.62, 10), Color(0.80, 0.22, 0.18), Vector3(-0.12 + 0.12 * k, 0.06 * (k % 2), 0), Vector3(90, 0, 0))
	Toon.add(n, Toon.cyl(0.21, 0.21, 0.10, 10), Color(0.24, 0.22, 0.24), Vector3(0, 0.03, 0), Vector3(90, 0, 0))
	var f := Toon.add(n, Toon.sphere(0.10, 8, 4), Color.WHITE, Vector3(0, 0.05, 0.42))
	f.material_override = Toon.unshaded(Color(1.0, 0.85, 0.4))
	n.global_position = global_position + Vector3(sin(yaw) * 3.4, 6.0, cos(yaw) * 3.4)
	stick = {"node": n, "t": 0.0, "where": "air", "from": n.global_position, "spark": f}


func _run_stick(delta: float) -> void:
	if stick.is_empty():
		return
	if not is_instance_valid(stick.node) or dead and stick.where != "back":
		if is_instance_valid(stick.node): stick.node.queue_free()
		stick = {}
		return
	stick.t += delta
	stick.spark.scale = Vector3.ONE * (1.0 + 0.6 * absf(sin(stick.t * 21.0)))
	var lap: Vector3 = cart.global_transform * Vector3(0.0, 1.25, -0.55)
	match stick.where:
		"air":
			var k := clampf(stick.t / 0.85, 0.0, 1.0)
			stick.node.global_position = (stick.from as Vector3).lerp(lap, k) + Vector3.UP * sin(k * PI) * 2.6
			stick.node.rotation += Vector3(7, 3, 5) * delta
			if k >= 1.0:
				stick.where = "cart"
				stick.t = 0.0
				main.play_sfx("clang")
				main.hud.show_message("It's in your LAP!  Click, or E, to throw it back.", FUSE)
		"cart":
			stick.node.global_position = lap
			var p: Node3D = main.player
			if fmod(stick.t, 0.4) < delta:
				main.play_sfx("tick")
			if (Input.is_action_just_pressed("attack") and not p.aiming) or Input.is_action_just_pressed("interact"):
				stick.where = "back"
				stick.t = 0.0
				stick.from = lap
				main.play_sfx("swing")
			elif stick.t > FUSE:
				FX.fireball(main, lap, 1.6)
				main.play_sfx("boom")
				_hurt_you(3)
				stick.node.queue_free()
				stick = {}
		"back":
			var goal := global_position + Vector3(0, 5.2, 0)
			var k := clampf(stick.t / 0.55, 0.0, 1.0)
			stick.node.global_position = (stick.from as Vector3).lerp(goal, k) + Vector3.UP * sin(k * PI) * 1.6
			if k >= 1.0:
				FX.fireball(main, goal, 2.6)
				main.play_sfx("boom")
				main.shake_camera(0.8)
				stick.node.queue_free()
				stick = {}
				if not dead:
					hurt = 0.0
					main.might.strike(self, Vector3.BACK, 7.0, "bomb")
					if not dead:
						main.hitmarks.shout("RETURN TO SENDER", goal + Vector3.UP * 2.0)
						guard.open_for = 5.0
						guard._break()


func _run_rocks(delta: float) -> void:
	for m in rocks.duplicate():
		m.t += delta
		m.node.material_override.set_shader_parameter("fill", clampf(m.t / m.of, 0.0, 1.0))
		if m.rock == null and m.t > m.of - 0.5:
			m.rock = Toon.add(main, Toon.model("rock_b"), Color(0.42, 0.40, 0.42), m.at + Vector3.UP * 11.0, Vector3(randf() * 90, randf() * 360, 0), Vector3.ONE * 1.05)
		if m.rock != null:
			m.rock.global_position.y = m.at.y + 11.0 * maxf((m.of - m.t) / 0.5, 0.0)
		if m.t < m.of:
			continue
		rocks.erase(m)
		m.node.queue_free()
		if m.rock != null:
			m.rock.queue_free()
		main.play_sfx("hit")
		main.spawn_burst(m.at + Vector3.UP * 0.5, Color(0.58, 0.55, 0.54), 16, 0.2)
		if not dead and Vector2(cart.global_position.x - m.at.x, cart.global_position.z - m.at.z).length() < 1.7 and cart.up < 1.0:
			_hurt_you(1)


# ---------------------------------------------------------------- what it does to him

func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.10 or mode == "up":
		return
	health -= dmg
	hurt = 0.22
	main.play_sfx("clang" if guard.open <= 0.0 else "hit")
	main.spawn_burst(global_position + Vector3.UP * 4.6 - dir * 2.0, Color(1.0, 0.86, 0.52), 9, 0.14)
	if mode == "stuck":
		tugs += 1
		if tugs >= 7:
			timer = minf(timer, 0.1)
	if health <= 0:
		_die()


func counter_window() -> bool:
	return false


func _die() -> void:
	dead = true
	_let_go()
	remove_from_group("hittable")
	remove_from_group("enemies")
	collision_layer = 0
	for m in rocks:
		m.node.queue_free()
		if m.rock != null: m.rock.queue_free()
	rocks.clear()
	main.hud.set_boss("", 0.0)
	main.play_sfx("howl")
	main.hud.show_message("\"I'll be speaking to... whoever I speak to... about this.\"", 4.0)
	var tw := create_tween()
	for i in 5:
		tw.tween_callback(func():
			FX.fireball(main, global_position + Vector3(randf_range(-2, 2), randf_range(2, 6), randf_range(-2, 2)), 1.4)
			main.play_sfx("boom")
			main.shake_camera(0.6))
		tw.tween_interval(0.4)
	tw.tween_property(visual, "position:y", -12.0, 1.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func(): mine.on_boss_beaten())
	tw.tween_callback(queue_free)


func _exit_tree() -> void:
	if is_instance_valid(mark):
		mark.queue_free()
	for m in rocks:
		if is_instance_valid(m.node): m.node.queue_free()
		if m.rock != null and is_instance_valid(m.rock): m.rock.queue_free()
	if not stick.is_empty() and is_instance_valid(stick.node):
		stick.node.queue_free()


func _pose(delta: float) -> void:
	var ease := clampf(12.0 * delta, 0.0, 1.0)
	visual.rotation.y = lerp_angle(visual.rotation.y, yaw + PI, clampf(9.0 * delta, 0.0, 1.0))
	var out := Vector3(sin(yaw), 0, cos(yaw)) * 2.4 * lunge
	visual.position.x = lerpf(visual.position.x, out.x, ease)
	visual.position.z = lerpf(visual.position.z, out.z, ease)
	visual.rotation.x = lerpf(visual.rotation.x, -0.30 * lunge, ease)
	var breathe := sin(t * 1.9)
	rig.joint("head").rotation = Vector3(0.05 * breathe - (0.30 if mode == "daze" else 0.0), 0.12 * sin(t * 1.1) + (0.35 * sin(t * 5.0) if mode == "daze" else 0.0), 0)
	rig.joint("jaw").rotation.x = -0.25 * absf(sin(t * 7.0)) if mode in ["raise", "toss", "daze"] else -0.04
	for s in [1.0, -1.0]:
		var n := "r" if s > 0.0 else "l"
		var a: Node3D = rig.joint("arm_" + n)
		var h: Node3D = rig.joint("hand_" + n)
		var goal := Vector3(0.10 * breathe, 0, s * 0.10)
		var wrist := Vector3(0.05 * breathe, 0, 0)
		var mine_: bool = s == arm
		match mode:
			"raise":
				if mine_: goal = Vector3(0.3, s * -1.5, s * 0.55)
			"sweep":
				if mine_:
					# Out flat, wherever the sweep's got to.
					goal = Vector3(-0.55, wrapf(sweep_a - yaw, -PI, PI) * 0.9 - s * 0.35, s * 0.35)
					wrist = Vector3(0.4, 0, 0)
			"aim":
				if mine_: goal = Vector3(2.3 if timer > 0.18 else 0.2, 0, s * 0.2)
			"stuck":
				if mine_:
					goal = Vector3(0.10 + 0.10 * sin(t * 18.0), s * 0.45, s * -0.1)
					wrist = Vector3(-0.7, 0, 0)
			"toss":
				if mine_: goal = Vector3(2.4 if timer > 0.75 else 0.2, 0, 0)
			"daze":
				goal = Vector3(-0.3, 0, s * 0.5)
		a.rotation = a.rotation.lerp(goal, 1.0 if mode == "sweep" and mine_ else ease)
		h.rotation = h.rotation.lerp(wrist, ease)
	rig.pose()
	var warn := Color(1, 0.4, 0.25, 0.20 + 0.2 * sin(t * 28.0)) if mode in ["raise", "aim"] else Color(1, 1, 1, 0)
	rig.mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 4.0, 0.0, 0.9)) if hurt > 0.0 else warn)
