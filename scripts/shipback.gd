extends Node3D
## Old Shipback: a hermit crab as big as a harbour, wearing a galleon. Lies low
## looking like a wreck until you sail close. Cannon shot glances off the iron
## plates on its hull; tear them away with the harpoon, then fire into the holes.

const Beasts = preload("res://scripts/beasts.gd")
const Toon = preload("res://scripts/toon.gd")
const FX = preload("res://scripts/fx.gd")
const TidebombScript = preload("res://scripts/tidebomb.gd")

const LAIR := Vector3(258, 0, -222)
const MAX_HP := 54
const SCALE := 5.0
const SUNK := -3.9
const RISEN := 0.7

var main: Node
var size := 4.2
var full := MAX_HP
var health := MAX_HP
var bell: Node                 # who called it up, if it's a rematch
var anger := 0                 # how many of those it's lost
var regrown := false
var dead := false
var mode := "wreck"
var timer := 0.0
var heading := 0.6
var velocity := Vector3.ZERO
var lift := SUNK
var hurt := 0.0
var t := 0.0
var stride := 0.0
var visual: Node3D
var rig: Node3D
var plates: Array = []
var warn: MeshInstance3D
var warn_mat: StandardMaterial3D
var strike_at := Vector3.ZERO
var arm := "r"
var raise := {"r": 0.0, "l": 0.0}
var cycle := 0
var stagger := 0.0
var hints := {}
var slams := 0
var glow: OmniLight3D


class Plate extends Node3D:
	var boss: Node3D
	var joint: Node3D
	var side := 1.0
	var harpoon_kind := "tear"
	var pluck := 0.8
	var gone := false

	func can_harpoon() -> bool:
		return not gone and not boss.dead and not boss.mode in ["wreck", "rise", "sink"]

	func harpoon_point() -> Vector3:
		return global_position

	func on_torn() -> void:
		gone = true
		boss.plate_off(self)


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("enemies")
	set_meta("hit_offset", 3.0)
	global_position = LAIR
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.make(visual, "hermit")
	rig.scale = Vector3.ONE * SCALE
	rig.mesh.extra_cull_margin = 4.0
	for s in ["r", "l"]:
		for k in 2:
			var p := Plate.new()
			p.boss = self
			p.side = 1.0 if s == "r" else -1.0
			p.joint = rig.joint("plate%d_%s" % [k, s])
			p.set_meta("hook_r", 2.2)
			p.position = Vector3(0.13 * p.side, -0.06, 0.05)
			p.joint.add_child(p)
			p.add_to_group("harpoonable")
			plates.append(p)
	warn = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 4.0
	tm.outer_radius = 5.0
	warn.mesh = tm
	warn_mat = Toon.unshaded(Color(1, 1, 1, 0.0), true)
	warn.material_override = warn_mat
	warn.top_level = true
	warn.visible = false
	add_child(warn)
	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.75, 0.38)
	glow.omni_range = 16.0
	glow.light_energy = 1.2
	glow.position = Vector3(0, 6.5, 6.5)
	visual.add_child(glow)


func plates_left() -> int:
	return plates.filter(func(p): return not p.gone).size()


func fury() -> bool:
	return plates_left() == 0


func _physics_process(delta: float) -> void:
	if dead:
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	stagger = maxf(stagger - delta, 0.0)
	var boat: Node3D = main.boat
	var to: Vector3 = boat.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to / maxf(dist, 0.01)
	var home := Vector2(global_position.x - LAIR.x, global_position.z - LAIR.z).length()
	var want_lift := RISEN
	var move := Vector3.ZERO
	var on: bool = main.player.in_boat and main.player.health > 0 and main.state == "play"
	if not mode in ["wreck", "sink"] and (not main.player.in_boat or main.player.health <= 0 or home > 110.0 or dist > 90.0):
		_calm()
	raise.r = move_toward(raise.r, 0.0, delta * 2.0) if arm != "r" or not mode.begins_with("slam") else raise.r
	raise.l = move_toward(raise.l, 0.0, delta * 2.0) if arm != "l" or not mode.begins_with("slam") else raise.l
	match mode:
		"wreck":
			want_lift = SUNK
			global_position = global_position.move_toward(Vector3(LAIR.x, global_position.y, LAIR.z), 6.0 * delta)
			if on and dist < 34.0:
				if main.has_harpoon:
					mode = "rise"
					timer = 2.6
					main.play_sfx("roar")
					main.shake_camera(0.8)
					main.hud.show_message("That's no wreck...", 2.2)
				else:
					_hint("early", "Something under that wreck is breathing...\nBetter come back with a harpoon.")
		"rise":
			if int(t * 6.0) != int((t - delta) * 6.0):
				_splash(global_position + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7)), 16, 0.4)
			if timer <= 0.0:
				main.hud.show_message("OLD SHIPBACK", 2.4)
				_stalk()
		"stalk":
			_face(dir, delta, 1.1)
			if dist > 17.0:
				move = dir * (7.5 if fury() else 6.2)
			elif dist < 11.0:
				move = -dir * 3.0
			if timer <= 0.0 and on:
				cycle += 1
				if dist < 24.0 and cycle % 3 != 0:
					_wind_slam(boat)
				else:
					mode = "lob_wind"
					timer = 0.9
		"slam_wind":
			_face(dir, delta, 1.4)
			raise[arm] = move_toward(raise[arm], 1.0, delta * 1.8)
			if timer > 0.40:
				strike_at = boat.global_position + boat.velocity * 0.55
				var r: Vector3 = strike_at - global_position
				r.y = 0.0
				strike_at = global_position + r.limit_length(19.0)
			warn.visible = true
			warn.global_position = Vector3(strike_at.x, main.wave_height(strike_at.x, strike_at.z) + 0.2, strike_at.z)
			warn_mat.albedo_color = Color(1.0, 0.45, 0.30, 0.40 + 0.35 * absf(sin(timer * 15.0)))
			if timer <= 0.0:
				mode = "slam"
				timer = 0.16
				main.play_sfx("swing")
		"slam":
			raise[arm] = move_toward(raise[arm], -0.55, delta * 11.0)
			if timer <= 0.0:
				_strike(boat)
		"slam_hold":
			if timer <= 0.0:
				if fury() and slams > 0:
					slams -= 1
					arm = "l" if arm == "r" else "r"
					mode = "slam_wind"
					timer = 1.05
				else:
					_stalk()
		"lob_wind":
			_face(dir, delta, 1.4)
			raise.r = move_toward(raise.r, 0.7, delta * 2.0)
			raise.l = move_toward(raise.l, 0.7, delta * 2.0)
			if timer <= 0.0:
				for k in (4 if fury() else 3) + (0 if bell == null else 1):
					_lob(boat, k)
				raise.r = -0.3
				raise.l = -0.3
				_stalk()
		"reel_back":
			_face(dir, delta, 0.4)
			if timer <= 0.0:
				_stalk()
		"sink":
			want_lift = SUNK
			if lift < SUNK + 0.2:
				mode = "wreck"
	if stagger > 0.0:
		move *= 0.2
	velocity = velocity.lerp(move, clampf(2.5 * delta, 0.0, 1.0))
	global_position += velocity * delta
	global_position.y = main.wave_height(global_position.x, global_position.z) * (0.8 if mode == "wreck" else 0.25)
	lift = move_toward(lift, want_lift, delta * (2.4 if mode == "rise" else 1.6))
	visual.position.y = lift
	rotation.y = heading
	_push_boat(boat, to, dist)
	_pose(delta)
	if not mode in ["wreck", "sink"]:
		main.hud.set_boss("Old Shipback", float(health) / full)
		if velocity.length() > 2.0 and int(t * 3.0) != int((t - delta) * 3.0):
			var s := 1.0 if int(t * 3.0) % 2 == 0 else -1.0
			_splash(global_position + global_transform.basis.x * 6.2 * s + global_transform.basis.z * randf_range(-3, 3), 10, 0.3)


func _calm() -> void:
	mode = "sink"
	warn.visible = false
	main.hud.set_boss("", 0.0)
	health = full
	regrown = false
	for p in plates:
		p.gone = false
		p.joint.scale = Vector3.ONE


func _stalk() -> void:
	mode = "stalk"
	timer = (1.5 if fury() else 2.4) / (1.0 if bell == null else 1.2 + 0.08 * anger)


func _wind_slam(_boat: Node3D) -> void:
	mode = "slam_wind"
	timer = 1.35
	slams = 1 if bell == null else 2
	arm = "r" if arm == "l" else "l"
	_hint("slam", "It's raising a claw! Steer out of the ring!")


func _strike(boat: Node3D) -> void:
	mode = "slam_hold"
	timer = 0.7
	warn.visible = false
	var at := Vector3(strike_at.x, main.wave_height(strike_at.x, strike_at.z), strike_at.z)
	_splash(at, 40, 0.75)
	_splash(at + Vector3(1.5, 0, -1), 20, 0.5)
	FX.shock_ring(main, at, 11.0)
	main.shake_camera(0.6)
	main.play_sfx("boom")
	var d: Vector3 = boat.global_position - at
	d.y = 0.0
	if d.length() < 5.4:
		main.sea_bite(d.normalized() if d.length() > 0.2 else Vector3.FORWARD)
		if randf() < 0.5:
			boat.punch_hole(d.normalized() if d.length() > 0.2 else Vector3.FORWARD)


func _lob(boat: Node3D, k: int) -> void:
	var b := TidebombScript.new()
	b.main = main
	b.color = Color(0.42, 0.40, 0.40)
	main.add_child(b)
	b.scale = Vector3.ONE * 1.7
	var claw: Node3D = rig.joint("claw_" + ("r" if k % 2 == 0 else "l"))
	b.global_position = claw.global_position + Vector3.UP * 3.0
	var lead: Vector3 = boat.global_position + boat.velocity * randf_range(0.5, 1.4) + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)) * (0.0 if k == 0 else 1.0)
	var d: Vector3 = lead - b.global_position
	var flat := Vector3(d.x, 0, d.z)
	var flight := clampf(flat.length() / 17.0, 1.1, 2.6) + k * 0.12
	b.velocity = flat / flight + Vector3.UP * ((d.y + 0.5 * 11.0 * flight * flight) / flight)
	main.play_sfx("whirr")


func _push_boat(boat: Node3D, to: Vector3, dist: float) -> void:
	## Nothing sails through a harbour-sized crab.
	if dist < 7.4 and main.player.in_boat:
		boat.global_position += to.normalized() * (7.4 - dist) * 0.5
		boat.speed *= 0.9


func _splash(at: Vector3, n: int, s: float) -> void:
	main.spawn_burst(Vector3(at.x, main.wave_height(at.x, at.z), at.z), Color(0.9, 0.97, 1.0), n, s)


func _face(dir: Vector3, delta: float, rate: float) -> void:
	heading = rotate_toward(heading, atan2(-dir.x, -dir.z), rate * delta * (0.3 if stagger > 0.0 else 1.0))


func _pose(delta: float) -> void:
	var pace := velocity.length()
	stride += delta * (2.0 + pace * 0.7)
	var up := clampf((lift - SUNK) / (RISEN - SUNK), 0.0, 1.0)
	var shiver := sin(t * 34.0) * 0.05 * (1.0 if stagger > 0.0 else 0.0)
	for s in ["r", "l"]:
		var o := 1.0 if s == "r" else -1.0
		for k in 3:
			var ph := stride + k * 2.1 + (PI if s == "l" else 0.0)
			var g := clampf(pace / 5.0, 0.12, 1.0)
			rig.joint("leg%d_%s" % [k, s]).rotation = Vector3(0, 0.26 * sin(ph) * g * o, o * (0.20 * maxf(cos(ph), 0.0) * g - 0.9 * (1.0 - up)))
		var r: float = raise[s]
		rig.joint("claw_" + s).rotation = Vector3(0.95 * maxf(r, 0.0) + 0.75 * minf(r, 0.0) + 0.05 * sin(t * 1.6 + o), o * (0.12 + 0.18 * r), o * -0.1 * r)
		rig.joint("pinch_" + s).rotation.x = -0.30 - 0.35 * maxf(r, 0.0) + 0.16 * sin(t * 2.3 + o)
		rig.joint("eye_" + s).rotation = Vector3(0.10 * sin(t * 1.9 + o), 0.12 * sin(t * 1.3), 0.08 * o * sin(t * 2.2))
	rig.joint("body").rotation = Vector3(0.05 * sin(stride) * clampf(pace / 5.0, 0.0, 1.0) + shiver, 0, 0.03 * sin(stride * 0.5) + shiver)
	rig.joint("shell").rotation = Vector3(0.03 * sin(t * 0.9), 0, 0.045 * sin(t * 0.8) + shiver * 1.5)
	rig.joint("sail").rotation = Vector3(0.10 * sin(t * 1.5), 0, 0.03 * sin(t * 1.1))
	rig.pose()
	var col := Color(1, 1, 1, clampf(hurt * 2.5, 0.0, 0.8))
	if mode == "slam_wind" and hurt <= 0.0:
		col = Color(1, 0.4, 0.3, 0.12 + 0.12 * sin(t * 26.0))
	rig.mat.set_shader_parameter("flash", col)


func plate_off(p: Node3D) -> void:
	var at: Vector3 = p.global_position
	p.joint.scale = Vector3.ONE * 0.001
	health -= 6
	hurt = 0.4
	stagger = 2.6
	mode = "reel_back"
	timer = 1.8
	warn.visible = false
	main.play_sfx("roar")
	main.play_sfx("clang")
	var junk := Toon.add(main, Toon.box(Vector3(2.3, 2.0, 0.25)), Color(0.35, 0.22, 0.20), Vector3.ZERO, Vector3(0, randf() * 360.0, 0))
	junk.global_position = at
	var tw := junk.create_tween()
	tw.tween_property(junk, "global_position", at + Vector3(p.side * randf_range(3, 5), 2.5, randf_range(-2, 2)), 0.35).set_ease(Tween.EASE_OUT)
	tw.tween_property(junk, "global_position:y", -3.0, 0.7).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(junk, "rotation:x", 5.0, 0.7)
	tw.tween_callback(junk.queue_free)
	if plates_left() > 0:
		main.hud.show_message("A plate tears loose! %d to go." % plates_left(), 2.2)
	else:
		main.hud.show_message("Its hull is wide open! Hammer it with the cannon!", 3.0)
	if health <= 0:
		_die()


func hit(_dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.15 or mode in ["wreck", "rise", "sink"]:
		return
	if plates_left() > 0:
		health = maxi(health - 1, 1)
		hurt = 0.18
		main.play_sfx("clang")
		_hint("plates", "Shot glances off those iron plates.\nHook one with the harpoon (G) and heave!")
		return
	health -= maxi(dmg, 1)
	hurt = 0.35
	main.play_sfx("hit")
	main.shake_camera(0.2)
	main.spawn_burst(global_position + Vector3(0, 4.5, 0), Color(0.95, 0.62, 0.40), 26, 0.35)
	if health <= 0:
		_die()
	elif bell != null and anger > 0 and not regrown and health <= full / 2:
		_grow_back(4 if anger > 1 else 2)


func _grow_back(n: int) -> void:
	## It's learned something. It goes down as far as the eyes, and comes up with its coat on.
	regrown = true
	stagger = 1.2
	main.play_sfx("clang")
	main.play_sfx("roar")
	main.shake_camera(0.6)
	main.hud.show_message("It's putting the plates back on! Get the harpoon out again!", 3.4)
	for i in n:
		var p: Node3D = plates[[0, 2, 1, 3][i]]
		p.gone = false
		var tw: Tween = p.joint.create_tween()
		tw.tween_property(p.joint, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_splash(global_position + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)), 18, 0.45)


func _hint(key: String, text: String) -> void:
	if not hints.has(key):
		hints[key] = true
		main.hud.show_message(text, 3.6)


func _die() -> void:
	if dead:
		return
	dead = true
	remove_from_group("hittable")
	remove_from_group("enemies")
	warn.visible = false
	for p in plates:
		p.remove_from_group("harpoonable")
	main.hud.set_boss("", 0.0)
	main.play_sfx("roar")
	main.shake_camera(0.9)
	var at := global_position
	var tw := create_tween()
	for k in 7:
		tw.tween_property(visual, "rotation:z", 0.16 * (1 if k % 2 == 0 else -1), 0.22)
		tw.tween_callback(func():
			FX.fireball(main, at + Vector3(randf_range(-4, 4), randf_range(3, 7), randf_range(-4, 4)), 1.8)
			main.play_sfx("boom"))
	tw.tween_property(visual, "rotation:z", 0.75, 1.6).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(visual, "position:y", -13.0, 2.6).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		for k in 6:
			_splash(at + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5)), 22, 0.5)
		(bell if bell != null else main).on_shipback_beaten(at)
		queue_free())
