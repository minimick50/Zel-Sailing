extends CharacterBody3D
## Mothilda. She's as big as a rowing boat, she's had eleven of your jumpers, and she's never once
## looked at a lit lamp and thought better of it. Light one, stand back, and let her bump her head.

const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Bolt = preload("res://scripts/bolt.gd")
const Mothlet = preload("res://scripts/mothlet.gd")
const GuardScript = preload("res://scripts/guard.gd")
const TITLE := "Mothilda"
const MAX_HP := 90
const HIGH := 5.6
const SPAN := 2.35             # how much bigger she is than she was made

var main: Node
var den: Node3D
var player: Node3D
var size := 2.4
var health := MAX_HP
var dead := false
var dazed := 0.0
var mode := "wake"             # wake, round, aim, swoop, rise, dust, drawn, bump, off, flop
var timer := 1.6
var ang := 0.0
var at := Vector3.ZERO         # where she is, from the middle of the rug
var face := Vector3(0, 0, 1)
var from := Vector3.ZERO
var to := Vector3.ZERO
var lamp := {}
var again := 0                 # swoops still to come in this go
var last := ""
var landed := false
var bumps := 0.0
var hurt := 0.0
var t := 0.0
var beat := 0.0
var fold := 0.0
var second := false
var tipped := 0.0
var guard: Node
var visual: Node3D
var rig: Node3D
var stars: Node3D
var shade: MeshInstance3D
var dust: CPUParticles3D


func _ready() -> void:
	player = main.player
	for g in ["hittable", "enemies", "always_awake"]:
		add_to_group(g)
	set_meta("danger", den.DANGER)
	set_meta("looked", true)
	set_meta("hit_offset", 0.4)
	collision_layer = 8
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.5
	cs.shape = sh
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.make(visual, "mothilda")
	rig.scale = Vector3.ONE * SPAN
	stars = Node3D.new()
	stars.position = Vector3(0, 1.7, -1.4)
	stars.visible = false
	add_child(stars)
	for i in 3:
		var a := i * TAU / 3.0
		Toon.add(stars, Toon.sphere(0.13, 8, 4), Color(1.0, 0.95, 0.4), Vector3(cos(a) * 0.6, 0, sin(a) * 0.6))
	shade = Bolt.mark(den, den.to_global(den.TOP) + Vector3.UP * 0.16, 1.5, "weight")
	shade.visible = false
	dust = CPUParticles3D.new()
	dust.emitting = false
	dust.amount = 70
	dust.lifetime = 1.0
	dust.local_coords = false
	dust.spread = 22.0
	dust.initial_velocity_min = 11.0
	dust.initial_velocity_max = 17.0
	dust.gravity = Vector3.ZERO
	dust.scale_amount_min = 0.5
	dust.scale_amount_max = 1.7
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(2.6, 0.7, 0.4)
	var q := QuadMesh.new()
	q.size = Vector2(0.8, 0.8)
	q.material = Toon.soft(Color(0.93, 0.86, 0.72, 0.42))
	dust.mesh = q
	add_child(dust)
	guard = GuardScript.put(main, self, TITLE, 16.0, 4.6)
	at = position - den.TOP
	ang = atan2(at.z, at.x)


func fancy(l: Dictionary) -> void:
	## Ooh.
	if dead or mode in ["drawn", "bump", "wake", "flop"] or not lamp.is_empty():
		return
	lamp = l
	if mode in ["swoop", "aim"]:
		return        # when she's finished
	_go_to_lamp()


func _go_to_lamp() -> void:
	mode = "drawn"
	timer = 1.15 if not second else 0.95
	from = at
	to = lamp.at - den.TOP + Vector3(0, 3.0, 0)
	shade.visible = false
	dust.emitting = false
	main.play_sfx("whirr")


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	hurt = maxf(hurt - delta, 0.0)
	main.hud.set_boss(TITLE, float(health) / MAX_HP)
	if main.state != "play":
		_pose(delta)
		return
	timer -= delta
	var me: Vector3 = den.to_local(player.global_position) - den.TOP
	var was := at
	var fast := 1.0 if not second else 1.25
	var beating := 7.0
	var flat := 1.0
	fold = move_toward(fold, 0.0, delta * 3.0)
	if not second and health <= MAX_HP / 2:
		second = true
		main.play_sfx("roar")
		main.shake_camera(0.3)
		main.hud.show_message("She's had enough of this jumper. She'd like yours.", 2.6)
		den.spawn_moths(3)
	if dazed > 0.0:
		dazed -= delta
	match mode:
		"wake":
			_look(me - at, delta * 3.0)
			at.y = move_toward(at.y, HIGH, delta)
			if timer <= 0.0:
				main.play_sfx("roar")
				_round()
		"round":
			ang += delta * 0.80 * fast
			var want := Vector3(cos(ang) * 8.2, HIGH + 0.6 * sin(t * 1.4), sin(ang) * 8.2)
			at = at.lerp(want, clampf(delta * 2.6, 0.0, 1.0))
			_look(at - was, delta * 5.0)
			if not lamp.is_empty():
				_go_to_lamp()
			elif timer <= 0.0:
				_choose()
		"aim":
			# Up on her tail, wings right back, having a good look.
			_look(me - at, delta * (6.0 if timer > 0.22 else 0.0))
			at.y = move_toward(at.y, HIGH + 0.8, delta * 1.4)
			beating = 13.0
			shade.visible = true
			var aim_ := Vector3(face.x, 0, face.z).normalized()
			shade.global_position = den.to_global(den.TOP + Vector3(me.x, 0.17, me.z))
			shade.material_override.set_shader_parameter("fill", clampf(1.0 - timer / 0.8, 0.0, 1.0))
			if timer <= 0.0:
				mode = "swoop"
				timer = 0.95 / fast
				landed = false
				from = at
				to = Vector3(me.x, 0.95, me.z)
				face = Vector3(to.x - from.x, 0, to.z - from.z).normalized() if Vector2(to.x - from.x, to.z - from.z).length() > 0.5 else aim_
				main.play_sfx("swing")
		"swoop":
			fold = move_toward(fold, 0.8, delta * 8.0)
			flat = 0.2
			var k := clampf(1.0 - timer / (0.95 / fast), 0.0, 1.0)
			# Down through where you were, and up the other side.
			var on_: Vector3 = to + face * 8.5
			var a := from.lerp(to, k * 2.0) if k < 0.5 else to.lerp(on_, k * 2.0 - 1.0)
			var low := 1.0 - pow(absf(k * 2.0 - 1.0), 1.7)
			at = Vector3(a.x, lerpf(HIGH, 1.0, low), a.z)
			var d := me + Vector3.UP * 0.9 - at
			if not landed and Vector2(d.x, d.z).length() < 2.1 and absf(d.y) < 1.7:
				landed = true
				shade.visible = false
				if player.take_damage(2, face):
					# Straight into a shield. She's very light, really.
					mode = "flop"
					timer = 2.9
					main.shake_camera(0.3)
					main.play_sfx("boom")
					guard.idle = 0.0
					guard.left = maxf(guard.left - 6.0, 0.1)
				else:
					player.knock = face * 13.0
			if timer <= 0.0 and mode == "swoop":
				shade.visible = false
				again -= 1
				at.x = clampf(at.x, -15.0, 15.0)
				at.z = clampf(at.z, -11.5, 17.0)
				if not lamp.is_empty():
					_go_to_lamp()
				elif again > 0:
					mode = "aim"
					timer = 0.62
				else:
					_round()
		"flop":
			at.y = move_toward(at.y, 1.25, delta * 9.0)
			beating = 1.5
			flat = 0.5
			tipped = 0.5
			if timer <= 0.0:
				_round()
		"dust":
			_look(me - at, delta * 3.2)
			at.y = move_toward(at.y, 3.4, delta * 4.0)
			beating = 19.0
			dust.emitting = timer > 0.4 and timer < 2.5
			if dust.emitting:
				dust.direction = Vector3(face.x, -0.24, face.z)
				dust.position = Vector3(face.x, 0, face.z) * 1.6
				var d := me - at
				d.y = 0.0
				if d.length() < 17.0 and face.dot(d.normalized()) > 0.62 and me.y < 5.0 and not player.blocks(face):
					var push := face * 8.4 * clampf(1.4 - d.length() / 17.0, 0.4, 1.0)
					if player.knock.dot(face) < push.length():
						player.knock = push
			if timer <= 0.0:
				dust.emitting = false
				_round()
		"drawn":
			var k := smoothstep(0.0, 1.0, clampf(1.0 - timer / (1.15 if not second else 0.95), 0.0, 1.0))
			at = from.lerp(to, k) + Vector3(0, sin(k * PI) * 1.6, 0) + Vector3(sin(t * 9.0), 0, cos(t * 7.0)) * 0.35 * (1.0 - k)
			_look(to - from, delta * 7.0)
			beating = 15.0
			if timer <= 0.0:
				mode = "bump"
				timer = 4.4 if not second else 3.6
				bumps = 0.0
				main.play_sfx("clang")
				if guard.open <= 0.0:
					guard._break()
				dazed = timer - 0.5
		"bump":
			# Bonk. Bonk. Bonk.
			bumps += delta
			var nod := absf(sin(bumps * 5.2))
			at = to + Vector3(0, -0.75 + 0.32 * nod, 0)
			beating = 9.0
			flat = 0.45
			if nod < 0.12 and fmod(bumps * 5.2, PI) < 0.3 and timer > 0.6 and randf() < 0.4:
				main.play_sfx("tick")
			if timer < 0.5 and not shade.visible:
				shade.visible = true
				shade.global_position = den.to_global(lamp.at) + Vector3.UP * 0.18
				shade.scale = Vector3(3.6, 1, 3.6)
			if shade.visible:
				shade.material_override.set_shader_parameter("fill", clampf(1.0 - timer / 0.5, 0.0, 1.0))
			if timer <= 0.0:
				_puff()
	position = den.TOP + at
	velocity = (at - was) / maxf(delta, 0.001)
	if mode != "flop":
		tipped = move_toward(tipped, 0.0, delta * 2.0)
	beat += delta * beating
	visual.rotation = Vector3((-0.45 if mode == "aim" else 0.35 if mode == "swoop" and timer > 0.45 else -0.25 if mode == "swoop" else 0.0), atan2(-face.x, -face.z), tipped * sin(t * 7.0) * 0.4)
	_pose(delta, flat)


func _choose() -> void:
	var pick := "swoop"
	var roll := randf()
	if roll < 0.32 and last != "dust":
		pick = "dust"
	elif roll < 0.48 and last != "moths" and get_tree().get_nodes_in_group("mothlets").size() < 2:
		pick = "moths"
	last = pick
	match pick:
		"swoop":
			mode = "aim"
			timer = 0.85
			again = 2 if second else 1
			shade.scale = Vector3(1.5, 1, 1.5)
		"dust":
			mode = "dust"
			timer = 2.9
			main.play_sfx("wind")
		"moths":
			den.spawn_moths(2 if not second else 3)
			main.play_sfx("squawk")
			_round()


func _round() -> void:
	mode = "round"
	timer = randf_range(1.6, 2.6) if not second else randf_range(1.0, 1.7)
	ang = atan2(at.z, at.x)
	shade.visible = false


func _puff() -> void:
	## She breathes out, and that's that for the lamp, and for anybody stood near it.
	var spot: Vector3 = den.to_global(lamp.at)
	den.snuff(lamp)
	FX.shock_ring(main, spot + Vector3.UP * 0.3, 3.8)
	FX.smoke(main, spot + Vector3.UP * 0.8, 2.6, 8, Color(0.92, 0.86, 0.74))
	main.play_sfx("whirr")
	var d: Vector3 = player.global_position - spot
	if Vector2(d.x, d.z).length() < 3.8 and absf(d.y) < 2.4:
		var dir := Vector3(d.x, 0, d.z).normalized()
		player.take_damage(1, dir)
		player.knock = dir * 12.0
	lamp = {}
	# Another one lit? Well, then.
	for l in den.lamps:
		if l.lit:
			lamp = l
	_round()


func _look(way: Vector3, w: float) -> void:
	way.y = 0.0
	if way.length() < 0.02:
		return
	way = way.normalized()
	if face.dot(way) < -0.98:
		face = face.rotated(Vector3.UP, 0.2)
	face = face.slerp(way, clampf(w, 0.0, 1.0)).normalized()


func _pose(_delta: float, wide := 1.0) -> void:
	var lift := sin(beat) * 0.72 * wide + (0.55 if mode == "aim" else 0.0)
	Mothlet.flutter(rig, lift, fold, t)
	stars.visible = dazed > 0.0 or mode == "flop"
	stars.rotation.y = t * 6.0
	var c := Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0))
	if hurt <= 0.0 and mode == "aim" and timer < 0.4:
		c = Color(1, 0.35, 0.25, 0.3 + 0.3 * sin(t * 30.0))
	rig.mat.set_shader_parameter("flash", c)


# ---------------------------------------------------------------- being hit

func counter_window() -> bool:
	return false


func grapple_stun() -> void:
	## A hook in the jumper. Down she comes.
	if dead or mode in ["bump", "drawn", "flop", "wake"]:
		return
	mode = "flop"
	timer = 1.8
	shade.visible = false
	dust.emitting = false


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.14 or mode == "wake":
		return
	health -= dmg
	hurt = 0.26
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3.UP * 0.4, Color(0.97, 0.92, 0.84), 16, 0.18)
	tipped = 0.25
	if health <= 0:
		_down()


func _down() -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	clear()
	stars.visible = false
	main.play_sfx("roar")
	rig.mat.set_shader_parameter("flash", Color(1, 1, 1, 0))
	# Down like a cushion, and there she stays, for as long as you do.
	var tw := create_tween()
	tw.tween_property(self, "position", den.TOP + Vector3(clampf(at.x, -6.0, 6.0) * 0.5, 1.25, clampf(at.z, -6.0, 6.0) * 0.5), 1.1).set_ease(Tween.EASE_IN)
	tw.parallel().tween_method(func(k: float): Mothlet.flutter(rig, lerpf(0.4, -0.10, k), k, k * 5.0), 0.0, 1.0, 1.1)
	tw.tween_callback(func():
		main.spawn_burst(global_position, Color(0.95, 0.90, 0.82), 40, 0.3)
		den.on_moth_beaten())
	set_physics_process(false)


func clear() -> void:
	if is_instance_valid(shade):
		shade.queue_free()
		shade = null
	dead = true


func _process(_delta: float) -> void:
	if dead and not is_physics_processing() and rig != null:
		# Asleep, more or less.
		var k := Time.get_ticks_msec() * 0.001
		Mothlet.flutter(rig, -0.10 + 0.05 * sin(k * 1.3), 1.0, k * 0.5)
