extends CharacterBody3D
## The Adjudicator: sixteen stones' worth of opinion, and a hammer to give it with. It doesn't fight
## you, as such. It sets you things to do, quickly, one after another, and marks them. Every so often
## it puts it to the jury, and if you can play the jury's tune back to them, it's overruled.

const Beasts = preload("res://scripts/beasts.gd")
const FX = preload("res://scripts/fx.gd")
const Bolt = preload("res://scripts/bolt.gd")
const Toon = preload("res://scripts/toon.gd")
const GuardScript = preload("res://scripts/guard.gd")
const ShockScript = preload("res://scripts/shockwave.gd")
const MAX_HP := 96
const TITLE := "The Adjudicator"
const SCALE := 1.22
const SAY := {
	"start": "THIS COURT IS IN SESSION. PLEASE BE SEATED. THERE ARE NO SEATS.",
	"gavel": "ORDER.", "sweep": "STAND BACK FROM THE BENCH.", "drums": "EXHIBIT A. EXHIBIT B. MIND YOUR FEET.", "floor": "THE FLOOR IS OPEN.", "wind": "THE WIND HAS SOMETHING TO ADD.", "still": "NOBODY MOVE.",
	"jury": "I PUT IT TO THE JURY.", "half": "NOBODY HAS EVER GOT THIS FAR. IT IS NOT IN THE RULES. I AM LOOKING FOR IT IN THE RULES.",
	"won": "OVERRULED? I CANNOT BE OVERRULED. I AM THE... OH.", "lost": "THE JURY FINDS THAT WRONG. SO DO I.", "end": "I WILL... HAVE TO SIT DOWN."}

var main: Node
var den: Node3D
var player: CharacterBody3D
var home := Vector3.ZERO
var home_radius := 9.5
var health := MAX_HP
var size := 2.3
var dead := false
var mode := "wake"
var timer := 2.8
var face := Vector3(0, 0, 1)
var hurt := 0.0
var t := 0.0
var struck := false
var dazed := 0.0
var second := false
var last := ""
var before := ""
var heard := 0                 # how many times it's been to the jury
var arm := 0.0                 # how far up the hammer is
var spin := 0.0
var glide := 0.0
var eyes := 0.0
var push := Vector3.ZERO
var tap := 0.0
var visual: Node3D
var rig: Node3D
var guard: Node
var rest_at := {}
var marks: Array = []
var drums: Array = []
var arrows: Node3D
var ward: MeshInstance3D
var glow: OmniLight3D


func _ready() -> void:
	player = main.player
	add_to_group("hittable")
	add_to_group("enemies")
	set_meta("danger", 7)
	set_meta("hit_offset", 2.0)
	set_meta("looked", true)
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 1.15
	cap.height = 4.6
	cs.shape = cap
	cs.position.y = 2.3
	add_child(cs)
	visual = Node3D.new()
	visual.scale = Vector3.ONE * SCALE
	add_child(visual)
	rig = Beasts.make(visual, "adjudicator")
	for j in ["base", "body", "chest", "head", "jaw", "chain", "arm_r", "arm_l", "fore_r", "fore_l", "hand_r", "hand_l", "gavel", "slate", "tab_0", "tab_1", "tab_2", "tab_3"]:
		rest_at[j] = rig.joint(j).position
	guard = GuardScript.put(main, self, TITLE, 26.0, 5.0)
	glow = OmniLight3D.new()
	glow.light_color = Color(0.55, 0.95, 1.0)
	glow.omni_range = 9.0
	glow.light_energy = 1.0
	glow.position = Vector3(0, 0.9, 0)
	visual.add_child(glow)
	ward = Toon.add(self, Toon.sphere(3.4, 28, 16), Color(0.6, 0.9, 1.0), Vector3(0, 2.4, 0))
	ward.material_override = Toon.unshaded(Color(0.55, 0.85, 1.0, 0.16), true)
	ward.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ward.visible = false
	arrows = Node3D.new()
	add_child(arrows)
	arrows.top_level = true
	for i in 6:
		for s in [-1.0, 1.0]:
			var bar := Toon.add(arrows, Toon.box(Vector3(3.4, 0.02, 0.5)), Color.WHITE, Vector3(1.2 * s, 0, 8.4 - i * 3.4), Vector3(0, 40 * s, 0))
			bar.material_override = Toon.unshaded(Color(0.70, 0.94, 1.0, 0.5), true)
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrows.visible = false
	main.play_sfx("roar")


func _physics_process(delta: float) -> void:
	_update_marks(delta)
	_update_drums(delta)
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	velocity.y -= 24.0 * delta
	main.hud.set_boss(TITLE, float(health) / MAX_HP)
	if player.health <= 0:
		return
	if dazed > 0.0:
		if mode != "daze":
			_quiet()
			_begin("daze", dazed)
		dazed = 0.0
	var to_p := (player.global_position - global_position) * Vector3(1, 0, 1)
	var dist := to_p.length()
	var dirp := to_p / maxf(dist, 0.01)
	var move := Vector3.ZERO
	var calm := mode in ["walk", "wake"]
	if calm and heard < 3 and health <= MAX_HP * [0.76, 0.51, 0.26][heard]:
		heard += 1
		if heard == 2:
			second = true
		_to_the_jury()
		calm = false
	match mode:
		"wake":
			face = _turn(face, dirp, 2.0 * delta)
			if timer <= 0.0:
				_say("start")
				_begin("walk", 1.4)
		"walk":
			face = _turn(face, dirp, 3.6 * delta)
			if dist > 5.0:
				move = face * (3.0 if not second else 4.0)
			if timer <= 0.0:
				_next(dist)
		"gavel":
			# Up, and a think about it, and down.
			if timer > 0.5:
				face = _turn(face, dirp, 3.0 * delta)
				arm = move_toward(arm, 1.0, delta * 2.6)
			else:
				arm = move_toward(arm, -0.45, delta * 9.0)
			if not struck and timer <= 0.26:
				struck = true
				_bang()
			if timer <= 0.0:
				if second and before != "again" and randf() < 0.55:
					before = "again"
					_begin("gavel", 1.05)
				else:
					before = ""
					_done()
		"sweep":
			if timer < 1.35:
				spin += delta * 11.0
				move = face * 3.4
				if dist < 4.0 and player.global_position.y - global_position.y < 1.5:
					player.take_damage(2, dirp, false)
			else:
				face = _turn(face, dirp, 3.0 * delta)
				spin = -0.7 * (1.0 - (timer - 1.35) / 0.65)
			if timer <= 0.0:
				spin = 0.0
				_done()
		"drums":
			face = _turn(face, dirp, 2.0 * delta)
			arm = 0.5 + 0.3 * sin(t * 6.0)
			if not struck and timer <= 1.4:
				struck = true
				_roll_them(0.0)
				if second:
					_roll_them(PI * 0.5)
			if timer <= 0.0:
				_done()
		"floor":
			arm = move_toward(arm, 1.0 if timer > 0.9 else -0.3, delta * 5.0)
			if not struck and timer <= 1.7:
				struck = true
				_open_floor()
			if timer <= 0.0:
				_done()
		"wind":
			face = _turn(face, -push, 4.0 * delta)
			if timer < 2.2:
				if not struck:
					struck = true
					main.play_sfx("wind")
				player.knock = push * (9.0 if not second else 11.5) * (0.5 if player.blocking else 1.0) * clampf(timer / 0.4, 0.0, 1.0)
				if fmod(t, 0.09) < delta:
					var o := push.cross(Vector3.UP) * randf_range(-12, 12) - push * 12.0
					main.spawn_burst(home + o + Vector3.UP * randf_range(0.4, 2.0), Color(0.86, 0.97, 1.0), 2, 0.10)
			if timer <= 0.0:
				_done()
		"still":
			face = _turn(face, dirp, 5.0 * delta)
			if timer < 1.35 and timer > 0.25:
				eyes = 1.0
				if not struck and (Vector2(player.velocity.x, player.velocity.z).length() > 1.2 or not player.is_on_floor() or player.attack_timer > 0.0):
					struck = true
					_look_at_you()
			else:
				eyes = move_toward(eyes, 0.0, delta * 4.0)
			if timer <= 0.0:
				if not struck:
					# It's got to give you that one.
					main.hitmarks.shout("SEVEN", global_position + Vector3.UP * 6.4)
					guard.take("spin", 1.0)
				_done()
		"jury":
			var in_ := (home - global_position) * Vector3(1, 0, 1)
			move = in_.limit_length(1.0) * 7.0
			ward.visible = true
			guard.left = guard.most
			guard.open = 0.0
			arm = 0.35 + 0.25 * sin(t * 3.0)
			if den.hear == "answer":
				tap -= delta
				if tap <= 0.0:
					tap = 3.4 if not second else 2.6
					arm = -0.4
					ShockScript.send(main, home + Vector3.UP * 0.02, 13.5, 9.0, 1, Color(0.42, 0.50, 0.56), Color(0.50, 0.50, 0.54))
					main.play_sfx("boom")
					main.shake_camera(0.25)
		"daze":
			arm = move_toward(arm, -0.2, delta * 2.0)
			if timer <= 0.0:
				guard.open = 0.0
				guard.left = guard.most
				_begin("walk", 0.8)
	if mode in ["walk", "wake", "still"]:
		arm = move_toward(arm, 0.0, delta * 2.0)
	velocity.x = move_toward(velocity.x, move.x, 26.0 * delta)
	velocity.z = move_toward(velocity.z, move.z, 26.0 * delta)
	move_and_slide()
	var off := (global_position - home) * Vector3(1, 0, 1)
	if off.length() > home_radius:
		global_position -= off.normalized() * (off.length() - home_radius)
	if global_position.y < home.y - 2.0:
		global_position.y = home.y + 0.1
	_pose(delta)


func _begin(m: String, time: float) -> void:
	mode = m
	timer = time
	struck = false


func _done() -> void:
	_begin("walk", randf_range(0.8, 1.4) if not second else randf_range(0.45, 0.9))


func _quiet() -> void:
	arrows.visible = false
	ward.visible = false
	eyes = 0.0
	spin = 0.0


func _next(dist: float) -> void:
	var can: Array = ["gavel", "sweep", "still"] if dist < 4.8 else ["gavel", "drums", "floor", "wind", "still"]
	can.erase(last)
	last = can[randi() % can.size()]
	_say(last)
	_begin(last, {"gavel": 1.5 if not second else 1.25, "sweep": 2.0, "drums": 2.2, "floor": 2.5, "wind": 3.2, "still": 2.5 if not second else 2.1}[last])
	match last:
		"gavel", "sweep": main.play_sfx("whirr")
		"wind":
			var out := (player.global_position - home) * Vector3(1, 0, 1)
			push = (out.normalized() if out.length() > 2.0 else Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)).rotated(Vector3.UP, randf_range(-0.6, 0.6))
			arrows.global_position = home + Vector3.UP * 0.12
			arrows.rotation.y = atan2(-push.x, -push.z)
			arrows.visible = true
			main.play_sfx("whirr")
			get_tree().create_timer(3.0).timeout.connect(func():
				if is_instance_valid(self):
					arrows.visible = false)
		"still": main.sounds.at("clockbell", global_position, 6.0)
		_: main.play_sfx("tick")


func _say(what: String) -> void:
	main.hud.show_message(SAY[what], 2.6 if SAY[what].length() > 40 else 1.7)
	main.sounds.at("groan", global_position + Vector3.UP * 4.0, 4.0)


# ---------------------------------------------------------------- what it sets you

func _bang() -> void:
	var at := global_position + face * 3.1
	at.y = home.y
	main.play_sfx("boom")
	main.shake_camera(0.6)
	main.spawn_burst(at + Vector3.UP * 0.3, Color(0.76, 0.76, 0.80), 30, 0.24)
	FX.shock_ring(main, at, 3.6)
	var d := (player.global_position - at) * Vector3(1, 0, 1)
	if d.length() < 2.5 and player.global_position.y - home.y < 1.6:
		player.take_damage(3, d.normalized() if d.length() > 0.1 else face, true)
		_mark_it(["TWO", "THREE", "ONE"][randi() % 3])
	ShockScript.send(main, at, 12.0, 10.5, 1, Color(0.42, 0.50, 0.56), Color(0.50, 0.50, 0.54))


func _mark_it(s: String) -> void:
	main.hitmarks.shout(s, global_position + Vector3.UP * 6.4)


func _roll_them(turn: float) -> void:
	## Bits of column, five abreast, with a gap. There's always a gap. It's only fair.
	var way := Vector3.FORWARD.rotated(Vector3.UP, (randi() % 8) * TAU / 8.0 + turn)
	var side := way.cross(Vector3.UP)
	var gap := randi_range(-2, 2)
	for k in range(-3, 4):
		if k == gap or k == gap + 1:
			continue
		var n := Node3D.new()
		main.add_child(n)
		n.global_position = home + side * k * 3.3 - way * 14.5 + Vector3.UP * 0.75
		n.rotation.y = atan2(-way.x, -way.z)
		var look := Node3D.new()
		n.add_child(look)
		for q in [[0.75, 2.3, Color(0.60, 0.60, 0.64)], [0.82, 0.4, Color(0.44, 0.45, 0.50)]]:
			Toon.add(look, Toon.cyl(q[0], q[0], q[1], 14), q[2], Vector3.ZERO, Vector3(0, 0, 90)).material_override = Toon.mat_surface(q[2], 3)
		var m := Toon.add(main, Toon.box(Vector3(1.9, 0.02, 27.0)), Color.WHITE, home + side * k * 3.3 + Vector3.UP * 0.12, Vector3(0, rad_to_deg(n.rotation.y), 0))
		m.material_override = Toon.unshaded(Color(1.0, 0.50, 0.25, 0.28), true)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drums.append({"n": n, "look": look, "mark": m, "way": way, "t": 0.0, "gone": 0.0, "hit": false})


func _update_drums(delta: float) -> void:
	for d in drums.duplicate():
		d.t += delta
		var n: Node3D = d.n
		if d.t < 0.95:
			d.mark.material_override.albedo_color.a = 0.22 + 0.14 * sin(d.t * 22.0)
			continue
		if d.mark != null:
			d.mark.queue_free()
			d.mark = null
			main.sounds.at("stone%d" % (randi() % 3), n.global_position, 7.0)
		var v := 11.0 if not second else 13.0
		n.global_position += d.way * v * delta
		d.gone += v * delta
		d.look.rotation.x -= v * delta / 0.75
		var to: Vector3 = player.global_position - n.global_position
		var side: Vector3 = d.way.cross(Vector3.UP)
		if not d.hit and not dead and absf(to.dot(d.way)) < 0.95 and absf(to.dot(side)) < 1.45 and to.y < 0.45:
			d.hit = true
			player.take_damage(2, d.way, false)
		if d.gone > 27.0:
			n.global_position.y -= delta * 9.0
		if d.gone > 33.0:
			drums.erase(d)
			n.queue_free()


func _open_floor() -> void:
	## Every other flag. You'll remember how this goes.
	var kind := randi() % 3
	var j := randi() % 2
	for i in range(-3, 4):
		for k in range(-3, 4):
			var at := Vector3(i, 0, k) * 3.7
			if at.length() > 12.6:
				continue
			var hot: bool = [posmod(i + j, 2) == 0, posmod(k + j, 2) == 0, posmod(i + k + j, 2) == 0][kind]
			if hot:
				marks.append({"node": Bolt.mark(main, home + at + Vector3.UP * 0.12, 1.75, "fire"), "at": home + at, "t": 0.0, "of": 1.35 if not second else 1.1})
	main.play_sfx("tick")


func _update_marks(delta: float) -> void:
	var went := 0
	for m in marks.duplicate():
		m.t += delta
		m.node.material_override.set_shader_parameter("fill", clampf(m.t / m.of, 0.0, 1.0))
		if m.t < m.of:
			continue
		marks.erase(m)
		m.node.queue_free()
		if went == 0:
			main.play_sfx("boom")
			main.shake_camera(0.3)
		if went < 8:
			FX.muzzle(main, m.at + Vector3.UP * 0.1, Vector3.UP, Color(1.0, 0.56, 0.2), 1.3, 0)
		went += 1
		var d: Vector3 = player.global_position - m.at
		if not dead and absf(d.x) < 1.75 and absf(d.z) < 1.75 and d.y < 1.6:
			player.take_damage(2, d * Vector3(1, 0, 1) if Vector2(d.x, d.z).length() > 0.1 else Vector3.BACK, true)


func _look_at_you() -> void:
	main.play_sfx("zap")
	main.shake_camera(0.4)
	var from := global_position + Vector3.UP * 4.6 + face * 0.9
	var to: Vector3 = player.global_position + Vector3.UP * 0.9
	var beam := Toon.add(main, Toon.cyl(0.10, 0.22, from.distance_to(to), 8), Color(0.7, 1.0, 1.0), Vector3.ZERO)
	beam.material_override = Toon.unshaded(Color(0.75, 1.0, 1.0))
	beam.global_transform = Transform3D(Basis.looking_at(to - from, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), (from + to) * 0.5)
	var tw := beam.create_tween()
	tw.tween_property(beam, "scale", Vector3(0.01, 1, 0.01), 0.25)
	tw.tween_callback(beam.queue_free)
	player.take_damage(2, (to - from) * Vector3(1, 0, 1), true)
	_mark_it("I SAW THAT")


func _to_the_jury() -> void:
	_quiet()
	_say("half" if heard == 2 else "jury")
	main.play_sfx("horn")
	_begin("jury", 99.0)
	tap = 2.0
	den.call_jury([4, 5, 6][heard - 1])


func verdict(good: bool) -> void:
	if dead or mode != "jury":
		return
	ward.visible = false
	if good:
		_say("won")
		_begin("daze", 6.5)
		guard.open_for = 6.5
		guard._break()
		dazed = 0.0
		main.hitmarks.shout("OVERRULED", global_position + Vector3.UP * 6.4)
	else:
		_say("lost")
		health = mini(health + 6, MAX_HP)
		_begin("gavel", 1.3)


func hit(dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.2 or mode == "wake":
		return
	if mode == "jury":
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 2.4 - dir * 3.0, Color(0.6, 0.9, 1.0), 8, 0.12)
		return
	health -= dmg
	hurt = 0.3
	main.play_sfx("clang" if guard.open <= 0.0 else "hit")
	main.spawn_burst(global_position + Vector3.UP * 2.0 - dir * 1.2, Color(0.80, 0.80, 0.84), 12, 0.15)
	if health <= 0:
		_yield()


func _yield() -> void:
	dead = true
	health = 0
	remove_from_group("hittable")
	remove_from_group("enemies")
	main.hud.set_boss("", 0.0)
	_quiet()
	_tidy()
	_say("end")
	main.play_sfx("roar")
	main.shake_camera(0.8)
	for j in den.jury:
		if j.say >= 0:
			j.sing()
	var tw := create_tween()
	tw.tween_method(func(v: float):
		_settle(v)
		rig.pose(), 0.0, 1.0, 1.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.4)
	tw.tween_callback(func(): den.on_judged(global_position))


func _settle(v: float) -> void:
	## Everything that was floating stops floating.
	rig.joint("body").position.y = rest_at.body.y - 0.30 * v
	rig.joint("head").rotation = Vector3(-0.42 * v, 0.12 * v, 0.06 * v)
	for s in ["r", "l"]:
		var x := 1.0 if s == "r" else -1.0
		rig.joint("arm_" + s).rotation = Vector3(0.35 * v, 0, 0.12 * x * v)
		rig.joint("fore_" + s).rotation = Vector3(0.5 * v, 0, 0)
	rig.joint("gavel").rotation.x = -0.75 * v


func _tidy() -> void:
	for m in marks:
		m.node.queue_free()
	marks.clear()
	for d in drums:
		d.n.queue_free()
		if d.mark != null:
			d.mark.queue_free()
	drums.clear()


func _exit_tree() -> void:
	for m in marks:
		if is_instance_valid(m.node):
			m.node.queue_free()
	for d in drums:
		if is_instance_valid(d.n):
			d.n.queue_free()
		if d.mark != null and is_instance_valid(d.mark):
			d.mark.queue_free()


func counter_window() -> bool:
	return false


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	if to.length_squared() < 0.0001 or from.dot(to) > 0.9995:
		return from
	if from.dot(to) < -0.995:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, clampf(w, 0.0, 1.0)).normalized()


func _pose(delta: float) -> void:
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-face.x, -face.z), clampf(9.0 * delta, 0.0, 1.0)) if mode != "sweep" else atan2(-face.x, -face.z) + spin
	var v := Vector2(velocity.x, velocity.z).length()
	glide += delta * v * 0.9
	# The millstone goes round. Everything else keeps up, a bit late.
	rig.joint("base").rotation.y = glide
	rig.joint("body").rotation.y = -glide
	var bob := 0.05 * sin(t * 1.9)
	rig.joint("body").position.y = rest_at.body.y + 0.10 + bob
	rig.joint("chest").position.y = rest_at.chest.y + 0.05 + 0.03 * sin(t * 1.9 - 0.7)
	rig.joint("head").position.y = rest_at.head.y + 0.05 + 0.035 * sin(t * 1.9 - 1.4)
	rig.joint("head").rotation = Vector3(-0.14 + 0.10 * eyes + 0.03 * sin(t * 1.3), 0.10 * sin(t * 0.7) * (1.0 - eyes) + (0.35 * sin(t * 5.0) if mode == "daze" else 0.0), 0.12 * sin(t * 3.0) if mode == "daze" else 0.0)
	rig.joint("jaw").rotation.x = -0.16 * absf(sin(t * 9.0)) if timer > 0.0 and struck == false and mode != "walk" and mode != "still" else 0.0
	rig.joint("chain").rotation.x = 0.06 * sin(t * 2.3)
	for k in 4:
		var a := k * PI / 2.0 + 0.785
		var out := 0.10 + 0.05 * v + 0.55 * (1.0 if mode == "sweep" and timer < 1.35 else 0.0)
		rig.joint("tab_%d" % k).position = rest_at["tab_%d" % k] + Vector3(sin(a), 0, -cos(a)) * out + Vector3.UP * 0.06 * sin(t * 2.2 + k * 1.3)
	var hold := maxf(arm, 0.0)
	rig.joint("arm_r").rotation = Vector3(2.5 * hold + 0.95 * minf(arm, 0.0) * -1.0, 0, 0.22 - 0.25 * hold)
	rig.joint("fore_r").rotation = Vector3(0.55 * hold + 0.30, 0, 0)
	rig.joint("gavel").rotation = Vector3(0.35 * hold + 0.55 * minf(arm, 0.0) - 0.25, 0, 0)
	rig.joint("arm_l").rotation = Vector3(0.55 + 0.10 * sin(t * 1.5), 0, -0.24)
	rig.joint("fore_l").rotation = Vector3(0.75, 0.2, 0)
	rig.joint("slate").rotation = Vector3(-1.1, 0.0, 0.05 * sin(t * 1.1))
	for s in ["r", "l"]:
		rig.joint("fore_" + s).position = rest_at["fore_" + s] + Vector3(0, -0.05 + 0.035 * sin(t * 2.6 + (1.0 if s == "r" else 2.4)), 0)
		rig.joint("hand_" + s).position = rest_at["hand_" + s] + Vector3(0, -0.05 + 0.035 * sin(t * 2.6 + (2.0 if s == "r" else 3.4)), 0)
	rig.pose()
	glow.light_energy = 1.0 + 0.4 * sin(t * 2.0) + 2.4 * eyes
	rig.mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 3.0, 0.0, 1.0)) if hurt > 0.0 else Color(1.0, 0.95, 0.5, 0.18 * eyes))
