extends CharacterBody3D
## The Sexton. A hermit crab the size of a chapel, because the chapel is what it's
## wearing. Nothing gets through the shell. Ring a churchyard bell while it's
## close and it can't bear it: it rears up, and the soft part shows.

const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const FX = preload("res://scripts/fx.gd")
const Toon = preload("res://scripts/toon.gd")

const MAX_HP := 42
const EAR := 11.0
const SCALE := 3.6

var main: Node
var level: Node3D
var player: Node3D
var size := 2.6
var health := MAX_HP
var dead := false
var mode := "asleep"      # asleep, rise, stalk, slam_wind, slam, sweep_wind, sweep, rush_wind, rush, toll, stunned
var timer := 0.0
var face := Vector3(0, 0, 1)
var hurt := 0.0
var t := 0.0
var stride := 0.0
var aim := Vector3.ZERO
var second := false
var landed := false
var since := 0.0
var hints := {}
var visual: Node3D
var rig: Node3D
var tower: Node3D
var mark: MeshInstance3D
var rings: Array = []
var tolls := 0
var steeple_mats: Array = []


func _ready() -> void:
	player = main.player
	add_to_group("enemies")
	add_to_group("always_awake")
	set_meta("hit_offset", 1.6)
	collision_layer = 8
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 1.9
	sh.height = 5.0
	cs.shape = sh
	cs.position.y = 2.5
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.make(visual, "sexton")
	rig.scale = Vector3.ONE * SCALE
	tower = Node3D.new()
	tower.position = Vector3(0, 0.06, 0.34)
	tower.rotation.x = 0.10
	rig.joint("body").add_child(tower)
	var st: MeshInstance3D = level._piece(tower, "steeple", Vector3.ZERO, 0.0, 0.92)
	st.visibility_range_end = 0.0
	mark = MeshInstance3D.new()
	mark.mesh = Toon.torus(0.90, 1.0, 40, 6)
	mark.material_override = Toon.unshaded(Color(1.0, 0.35, 0.22, 0.8), true)
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.visible = false
	level.bed.add_child.call_deferred(mark)
	settle()


func awake() -> bool:
	return not dead and mode != "asleep"


func settle() -> void:
	## Back to being a church.
	mode = "asleep"
	health = MAX_HP
	second = false
	position = level.YARD
	face = Vector3(0, 0, 1)
	visual.position.y = -1.75
	remove_from_group("hittable")
	_clear_rings()
	if main.hud and main.hud.boss_name == "The Sexton":
		main.hud.set_boss("", 0.0)


func _physics_process(delta: float) -> void:
	if not level.inside or dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	since += delta
	var to: Vector3 = player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to / maxf(dist, 0.01)
	var move := Vector3.ZERO
	if mode != "asleep" and (player.health <= 0 or player.global_position.distance_to(level.at(level.YARD)) > 34.0):
		settle()
		return
	match mode:
		"asleep":
			if dist < 10.5 and main.state == "play" and level.rung.size() >= 3:
				_wake()
		"rise":
			visual.position.y = lerpf(-1.75, 0.0, smoothstep(0.0, 1.0, 1.0 - timer / 2.4))
			visual.position.x = sin(t * 46.0) * 0.05 * clampf(timer, 0.0, 1.0)
			if timer <= 0.0:
				visual.position = Vector3.ZERO
				add_to_group("hittable")
				_stalk(0.8)
		"stalk":
			face = _turn(dir, delta * (2.0 if second else 1.5))
			if dist > 4.6:
				move = face * (3.6 if second else 2.7)
			if timer <= 0.0:
				_choose(dist)
		"slam_wind":
			if timer > 0.40:
				face = _turn(dir, delta * 2.6)
				aim = player.global_position
				aim.y = level.ORIGIN.y
				var reach: Vector3 = aim - global_position
				if reach.length() > 6.6:
					aim = global_position + reach.normalized() * 6.6
			mark.global_position = aim + Vector3(0, 0.12, 0)
			mark.scale = Vector3.ONE * lerpf(1.2, 2.5, clampf(1.0 - timer / 0.95, 0.0, 1.0))
			if timer <= 0.0:
				_slam()
		"sweep_wind":
			face = _turn(dir, delta * 1.6)
			if timer <= 0.0:
				mode = "sweep"
				timer = 0.45
				landed = false
				main.play_sfx("swing")
				main.play_sfx("wind")
		"sweep":
			var a := face.signed_angle_to(dir, Vector3.UP) if dist > 0.1 else 0.0
			var k := 1.0 - timer / 0.45
			if not landed and dist < 7.0 and absf(a - lerpf(-1.7, 1.7, k)) < 0.7 and player.global_position.y < level.ORIGIN.y + 1.7:
				landed = true
				player.take_damage(1, face.cross(Vector3.UP) * -1.0)
			if timer <= 0.0:
				_stalk(1.1)
		"rush_wind":
			face = _turn(dir, delta * 3.4)
			visual.position.x = sin(t * 50.0) * 0.06
			if timer <= 0.0:
				visual.position.x = 0.0
				mode = "rush"
				timer = 1.15
				landed = false
				main.play_sfx("roar")
		"rush":
			move = face * 11.0
			if not landed and dist < 3.0 and player.global_position.y < level.ORIGIN.y + 3.6:
				landed = true
				player.take_damage(2, face)
			if timer <= 0.0:
				_stalk(1.0)
		"toll":
			if timer <= 0.0:
				tolls -= 1
				if tolls < 0:
					_stalk(1.0)
				else:
					timer = 1.15
					_toll()
		"stunned":
			if timer <= 0.0:
				_stalk(0.9)
	velocity = move
	move_and_slide()
	# The churchyard wall keeps it in.
	var c: Vector3 = level.at(level.YARD)
	var off := global_position - c
	off.y = 0.0
	if off.length() > level.YARD_R - 3.4:
		var q: Vector3 = c + off.normalized() * (level.YARD_R - 3.4)
		global_position = Vector3(q.x, global_position.y, q.z)
		if mode == "rush":
			main.shake_camera(0.5)
			main.play_sfx("boom")
			_silt(global_position + face * 3.0, 20)
			_stalk(1.6)
	mark.visible = mode == "slam_wind"
	_run_rings(delta)
	_pose(delta, move.length())
	if mode != "asleep":
		main.hud.set_boss("The Sexton", float(health) / MAX_HP)
		if since > 16.0 and not hints.has("bell"):
			hints.bell = true
			main.hud.show_message("Nothing gets through that shell. But why did they take the bells away?", 4.0)


func _wake() -> void:
	mode = "rise"
	timer = 2.4
	since = 0.0
	main.play_sfx("roar")
	main.play_sfx("thunder")
	main.shake_camera(0.7)
	main.hud.show_card("The Sexton", "The church is getting up.", "")
	_silt(global_position, 46)


func _stalk(wait: float) -> void:
	mode = "stalk"
	timer = wait * (0.75 if second else 1.0)


func _choose(dist: float) -> void:
	var r := randf()
	if second and r < 0.24:
		mode = "toll"
		tolls = 3
		timer = 0.7
		main.play_sfx("whirr")
	elif dist > 8.0 or (second and r < 0.44):
		if second:
			mode = "rush_wind"
			timer = 0.75
		else:
			timer = 0.3
	elif r < 0.66 or dist > 6.4:
		mode = "slam_wind"
		timer = 0.95
		main.play_sfx("whirr")
	else:
		mode = "sweep_wind"
		timer = 0.65


func _slam() -> void:
	mode = "slam"
	main.play_sfx("boom")
	main.shake_camera(0.55)
	_silt(aim, 26)
	var d: Vector3 = player.global_position - aim
	if Vector2(d.x, d.z).length() < 2.5 and d.y < 2.2:
		player.take_damage(2, Vector3(d.x, 0, d.z).normalized() if Vector2(d.x, d.z).length() > 0.1 else face)
	_stalk(1.2)
	# Bring the claw down on a bell and it has only itself to blame.
	for b in level.yard_bells:
		if Vector2(b.global_position.x - aim.x, b.global_position.z - aim.z).length() < 2.6 and b.ready_to_ring():
			b.ring(true)


func hear(b: Node3D) -> void:
	if not awake() or mode == "rise":
		return
	var d := Vector2(b.global_position.x - global_position.x, b.global_position.z - global_position.z).length()
	if d > EAR:
		if not hints.has("far"):
			hints.far = true
			main.hud.show_message("It flinches. Too far off. Get it closer to the bell.", 2.6)
		return
	mode = "stunned"
	timer = 5.0
	since = 0.0
	mark.visible = false
	main.play_sfx("roar")
	main.shake_camera(0.4)
	_silt(global_position, 24)


func _toll() -> void:
	main.play_sfx("bell")
	main.shake_camera(0.2)
	var mi := MeshInstance3D.new()
	mi.mesh = Toon.torus(0.93, 1.0, 56, 8)
	mi.material_override = Toon.unshaded(Color(1.0, 0.80, 0.42, 0.75), true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level.bed.add_child(mi)
	mi.global_position = Vector3(global_position.x, level.ORIGIN.y + 0.55, global_position.z)
	rings.append({"node": mi, "r": 2.0, "hit": false})
	if not hints.has("ring"):
		hints.ring = true
		main.hud.show_message("It's found its own bell! Swim up over the rings.", 2.6)


func _run_rings(delta: float) -> void:
	for q in rings:
		q.r += 8.0 * delta
		q.node.scale = Vector3(q.r, 2.6, q.r)
		var d: Vector3 = player.global_position - q.node.global_position
		if not q.hit and absf(Vector2(d.x, d.z).length() - q.r) < 0.55 and d.y < 0.75:
			q.hit = true
			player.take_damage(1, Vector3(d.x, 0, d.z).normalized())
		if q.r > level.YARD_R + 2.0:
			q.node.queue_free()
	rings = rings.filter(func(q): return q.r <= level.YARD_R + 2.0)


func _clear_rings() -> void:
	for q in rings:
		q.node.queue_free()
	rings.clear()


func _silt(p: Vector3, n: int) -> void:
	FX.smoke(main, p + Vector3(0, 0.2, 0), 1.1, n / 8, Color(0.30, 0.40, 0.36))
	main.spawn_burst(p + Vector3(0, 0.4, 0), Color(0.44, 0.50, 0.40), n, 0.22)


func _j(n: String, r: Vector3, k: float) -> void:
	var j: Node3D = rig.joint(n)
	j.rotation = j.rotation.lerp(r, k)


func _pose(delta: float, pace: float) -> void:
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(delta * 8.0, 0.0, 1.0))
	stride += delta * (2.0 + pace * 1.9) if pace > 0.2 else 0.0
	var k := clampf(delta * 9.0, 0.0, 1.0)
	var body := Vector3(0, 0, sin(stride * 2.0) * 0.03)
	var lift := 0.0
	var cr := Vector3(0.10 + 0.05 * sin(t * 1.6), 0.15, 0)
	var cl := Vector3(0.10 + 0.05 * sin(t * 1.6 + 1.0), -0.15, 0)
	var pinch := 0.25 + 0.20 * sin(t * 3.0)
	match mode:
		"slam_wind":
			cr = Vector3(1.35, 0.25, 0)
			body.x = 0.12
			pinch = 0.7
		"stalk":
			if timer > 0.75:
				cr = Vector3(-0.35, 0.30, 0)
		"sweep_wind":
			cl = Vector3(0.0, 1.15, 0)
			body.y = 0.35
		"sweep":
			k = clampf(delta * 22.0, 0.0, 1.0)
			cl = Vector3(-0.10, -1.35, 0)
			body.y = -0.45
		"rush_wind", "rush":
			cr = Vector3(0.30, 0.75, 0)
			cl = Vector3(0.30, -0.75, 0)
			body.x = -0.10
		"toll":
			body.z = sin(t * 9.0) * 0.12
		"stunned":
			body = Vector3(0.62, sin(t * 2.0) * 0.06, sin(t * 3.4) * 0.05)
			lift = 0.10
			cr = Vector3(1.0 + 0.2 * sin(t * 9.0), 0.75, 0)
			cl = Vector3(1.0 + 0.2 * cos(t * 9.0), -0.75, 0)
			pinch = 0.6 + 0.3 * sin(t * 14.0)
		"asleep":
			cr = Vector3(-0.5, 1.0, 0)
			cl = Vector3(-0.5, -1.0, 0)
	_j("body", body, k)
	rig.joint("body").position.y = lerpf(rig.joint("body").position.y, 0.52 + lift + 0.012 * absf(sin(stride * 2.0)), k)
	_j("claw_r", cr, k)
	_j("claw_l", cl, k)
	_j("thumb_r", Vector3(pinch, 0, 0), k)
	_j("thumb_l", Vector3(pinch * 0.8, 0, 0), k)
	_j("belly", Vector3(-0.5 if mode == "stunned" else 0.0, sin(t * 3.0) * 0.12, 0), k)
	for s in ["r", "l"]:
		var sg := 1.0 if s == "r" else -1.0
		_j("eye_" + s, Vector3(sin(t * 1.3 + sg) * 0.14 - (0.6 if mode == "stunned" else 0.0), sin(t * 0.9) * 0.2, sg * -0.1), k)
		for i in 3:
			var ph := stride + i * 2.1 + (0.0 if s == "r" else PI)
			var up := maxf(sin(ph), 0.0) * (1.0 if pace > 0.2 or mode == "rush" else 0.0)
			_j("leg%d_%s" % [i, s], Vector3(0, cos(ph) * 0.22 * (1.0 if pace > 0.2 else 0.0), sg * (up * 0.35 + (0.12 if mode == "stunned" else 0.0))), k)
			_j("foot%d_%s" % [i, s], Vector3(0, 0, -sg * up * 0.25), k)
	var f := Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0))
	if hurt <= 0.0:
		if mode in ["slam_wind", "sweep_wind", "rush_wind"]:
			f = Color(1.0, 0.40, 0.22, 0.22 + 0.22 * sin(t * 28.0))
		elif mode == "stunned":
			f = Color(1.0, 0.85, 0.5, 0.12 + 0.10 * sin(t * 12.0))
		else:
			f = Color(0, 0, 0, 0)
	rig.mat.set_shader_parameter("flash", f)
	rig.pose()


func _turn(to: Vector3, w: float) -> Vector3:
	var a := face.signed_angle_to(to, Vector3.UP) if to.length() > 0.1 else 0.0
	return face.rotated(Vector3.UP, clampf(a, -w, w)).normalized()


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.12 or mode in ["asleep", "rise"]:
		return
	if mode != "stunned":
		hurt = 0.0
		main.play_sfx("clang")
		main.spawn_burst(player.global_position + dir * 1.6 + Vector3(0, 1.2, 0), Color(1.0, 0.9, 0.6), 6, 0.08)
		return
	health -= dmg
	hurt = 0.28
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3(0, 2.4, 0) - dir * 1.2, Color(1.0, 0.75, 0.6), 14, 0.16)
	if not second and health <= MAX_HP / 2:
		second = true
		main.hud.show_message("The steeple starts to swing...", 2.4)
	if health <= 0:
		_die()


func _die() -> void:
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	mark.queue_free()
	_clear_rings()
	main.hud.set_boss("", 0.0)
	main.play_sfx("roar")
	main.play_sfx("boom")
	main.shake_camera(0.9)
	# It slips out of the church and leaves at speed.
	rig.mat.set_shader_parameter("flash", Color(0, 0, 0, 0))
	var keep := tower.global_transform
	tower.reparent(level.bed)
	tower.global_transform = keep
	var tw := create_tween()
	tw.tween_property(tower, "global_transform", Transform3D(Basis(Vector3.UP, visual.rotation.y).scaled(Vector3.ONE * SCALE), Vector3(global_position.x, level.ORIGIN.y - 0.1, global_position.z)), 1.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		main.play_sfx("boom")
		main.shake_camera(0.6)
		_silt(global_position, 40))
	var away: Vector3 = (global_position - level.at(level.YARD)) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.5 else Vector3(1, 0, -0.3).normalized()
	visual.rotation.y = atan2(-away.x, -away.z)
	var run := create_tween()
	run.tween_property(visual, "position", away * 30.0 + Vector3(0, 0.4, 0), 2.6).set_ease(Tween.EASE_IN).set_delay(0.5)
	run.tween_callback(func(): visual.visible = false)
	collision_layer = 0
	level.on_sexton_beaten()
