extends Node3D
## Old Many. It lives in the Long Dark, south of everything, and it is mostly arms. Cut
## enough of them down with the cannon and it comes up to see who's doing it: that's when
## it can really be hurt. It does this three times, and it's crosser each time.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const FX = preload("res://scripts/fx.gd")
const ArmScript = preload("res://scripts/krakenarm.gd")
const TidebombScript = preload("res://scripts/tidebomb.gd")

const LAIR := Vector3(-60, 0, 236)
const LAIR_R := 46.0
const TITLE := "Old Many"
const MAX_HP := 63
const ARMS := [5, 6, 7]          # how many come up each time
const SPARE := 1                 # and how many it can do without losing its temper

var main: Node
var size := 4.0
var full := MAX_HP
var health := MAX_HP
var bell: Node                 # who called it up, if it's a rematch
var anger := 0                 # how many of those it's lost
var dead := false
var engaged := false
var mode := "asleep"             # asleep, arms, rising, up, sinking
var round_n := 0
var timer := 0.0
var rise := 0.0
var hurt := 0.0
var facing := 0.0
var t := 0.0
var arms: Array = []
var spit_t := 4.0
var floor_hp := 0                # how far down it lets you take it before it goes under again
var bite_t := 0.0
var head: Node3D
var rig: Node3D
var gape := 0.0
var swirl: CPUParticles3D


func _ready() -> void:
	set_meta("danger", 6)
	set_meta("hit_offset", 2.0)
	global_position = LAIR
	head = Node3D.new()
	head.scale = Vector3.ONE * 3.1
	add_child(head)
	rig = Beasts.make(head, "kr_head")
	rig.set_process(false)
	swirl = CPUParticles3D.new()
	swirl.amount = 40
	swirl.lifetime = 1.6
	swirl.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	swirl.emission_ring_axis = Vector3.UP
	swirl.emission_ring_radius = 6.5
	swirl.emission_ring_inner_radius = 4.0
	swirl.emission_ring_height = 0.2
	swirl.direction = Vector3.UP
	swirl.spread = 30.0
	swirl.gravity = Vector3(0, -5, 0)
	swirl.initial_velocity_min = 1.5
	swirl.initial_velocity_max = 3.5
	swirl.scale_amount_min = 0.5
	swirl.scale_amount_max = 1.5
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	q.material = Toon.soft(Color(0.92, 0.98, 1.0, 0.55))
	swirl.mesh = q
	swirl.emitting = false
	add_child(swirl)
	_show()


func _physics_process(delta: float) -> void:
	if dead:
		return
	var boat: Node3D = main.boat
	var off: Vector3 = boat.global_position - LAIR
	off.y = 0.0
	var fit: bool = main.player.in_boat and main.player.health > 0
	if not engaged:
		if off.length() < LAIR_R - 8.0 and fit and main.state == "play":
			_wake()
		return
	if main.state == "dialog":
		return
	if off.length() > LAIR_R + 22.0 or not fit:
		_give_up()
		return
	t += delta
	timer -= delta
	hurt = maxf(hurt - delta, 0.0)
	bite_t = maxf(bite_t - delta, 0.0)
	main.hud.set_boss(TITLE, float(health) / full)
	arms = arms.filter(func(a): return is_instance_valid(a) and not a.dead)
	match mode:
		"arms":
			rise = move_toward(rise, 0.0, delta)
			spit_t -= delta
			if spit_t <= 0.0 and not arms.is_empty():
				spit_t = randf_range(3.6, 5.4) - 0.7 * round_n
				_spit(arms[randi() % arms.size()].tip())
			if arms.size() <= SPARE and timer <= 0.0:
				_come_up()
		"rising":
			rise = move_toward(rise, 1.0, delta * 0.75)
			if rise >= 1.0:
				mode = "up"
				timer = 11.0
				add_to_group("hittable")
				main.play_sfx("roar")
				main.shake_camera(0.8)
				if anger > 0:
					# Not all of them went down.
					_send_arms(mini(1 + anger, 3), false)
		"up":
			_draw_in(delta, off)
			if timer <= 0.0 or health <= floor_hp:
				_go_under()
		"sinking":
			rise = move_toward(rise, 0.0, delta * 0.8)
			if rise <= 0.0:
				_next_round()
	_show()


func _wake() -> void:
	engaged = true
	round_n = 0
	health = full
	main.hud.show_boss_card(TITLE, "It has been counting the boats." if bell == null else "It has been counting you.", "Danger %d" % main.might.danger_of(self))
	main.play_sfx("roar")
	main.shake_camera(0.6)
	_arms_up()


func _arms_up() -> void:
	mode = "arms"
	timer = 3.0
	_send_arms(ARMS[mini(round_n, ARMS.size() - 1)] + (0 if bell == null else mini(1 + anger, 3)))
	main.hud.show_message(["Arms! Shoot them down, and keep moving!", "More of them. Of course there are.", "Every arm it has left!"][mini(round_n, 2)], 3.0)


func _send_arms(n: int, close := true) -> void:
	var a0 := randf() * TAU
	for i in n:
		var a := a0 + i * TAU / n
		var arm := ArmScript.new()
		arm.main = main
		arm.owner_ = self
		arm.wait = 0.25 * i
		arm.crossness = round_n if bell == null else mini(round_n + 1, 3)
		main.add_child(arm)
		arm.global_position = keep_in(main.boat.global_position + Vector3(cos(a), 0, sin(a)) * (randf_range(15.0, 20.0) if close else randf_range(20.0, 26.0)))
		arms.append(arm)


func keep_in(p: Vector3) -> Vector3:
	var d := p - LAIR
	d.y = 0.0
	if d.length() > LAIR_R - 4.0:
		d = d.normalized() * (LAIR_R - 4.0)
	return LAIR + d


func _come_up() -> void:
	mode = "rising"
	# Somewhere you can see it, and not underneath you.
	var boat: Node3D = main.boat
	var ahead := Vector3(-sin(boat.heading), 0, -cos(boat.heading))
	var at := keep_in(boat.global_position + ahead.rotated(Vector3.UP, 0.5 if randf() < 0.5 else -0.5) * 21.0)
	if at.distance_to(boat.global_position * Vector3(1, 0, 1)) < 13.0:
		at = keep_in(LAIR * 2.0 - at)
	global_position = at
	rise = 0.0
	floor_hp = maxi(health - int(ceil(full / 3.0)), 0)
	swirl.emitting = true
	main.play_sfx("wind")
	main.play_sfx("splash")
	main.shake_camera(0.5)
	main.hud.show_message("It's coming up. Aim between the eyes, and don't let it pull you in!", 3.2)


func _draw_in(delta: float, _off: Vector3) -> void:
	## It breathes in, and the sea comes too.
	var boat: Node3D = main.boat
	var to: Vector3 = global_position - boat.global_position
	to.y = 0.0
	var dist := to.length()
	facing = lerp_angle(facing, atan2(to.x, to.z), clampf(delta * 2.0, 0.0, 1.0))
	if dist > 6.0 and dist < 30.0:
		boat.global_position += to.normalized() * (2.6 + 0.8 * round_n) * delta
	gape = lerpf(gape, 1.0 if dist < 15.0 else 0.35 + 0.2 * sin(t * 2.0), clampf(delta * 4.0, 0.0, 1.0))
	if dist < 9.0 and bite_t <= 0.0:
		bite_t = 2.6
		gape = 0.0
		main.play_sfx("snarl")
		main.sea_bite(-to.normalized())
		boat.global_position -= to.normalized() * 4.0
		boat.speed = 0.0


func _go_under() -> void:
	mode = "sinking"
	remove_from_group("hittable")
	swirl.emitting = false
	main.play_sfx("splash")
	main.spawn_burst(global_position + Vector3.UP, Color(0.85, 0.95, 1.0), 40, 0.4)
	for a in arms:
		if is_instance_valid(a):
			a.sink()


func _next_round() -> void:
	# It only gets crosser if you actually hurt it.
	if health <= floor_hp:
		round_n += 1
		for i in 2:
			main.spawn_pickup("plank", 2, main.boat.global_position + Vector3(randf_range(-6, 6), 0.5, randf_range(-6, 6)), false, true)
	_arms_up()


func _spit(from: Vector3) -> void:
	var boat: Node3D = main.boat
	var b := TidebombScript.new()
	b.main = main
	b.color = Color(0.24, 0.12, 0.34)
	main.add_child(b)
	b.global_position = from
	var lead: Vector3 = boat.global_position + boat.velocity * randf_range(0.5, 1.3)
	var d := lead - from
	var flat := Vector3(d.x, 0, d.z)
	var flight := clampf(flat.length() / 15.0, 0.9, 2.2)
	b.velocity = flat / flight + Vector3.UP * ((d.y + 0.5 * 11.0 * flight * flight) / flight)
	main.play_sfx("swing")


func _give_up() -> void:
	engaged = false
	mode = "asleep"
	rise = 0.0
	swirl.emitting = false
	if is_in_group("hittable"):
		remove_from_group("hittable")
	_clear_arms()
	global_position = LAIR
	main.hud.set_boss("", 0.0)
	_show()


func _clear_arms() -> void:
	for a in arms:
		if is_instance_valid(a):
			a.queue_free()
	arms.clear()


func _show() -> void:
	var sea: float = main.wave_height(global_position.x, global_position.z)
	head.visible = rise > 0.01
	swirl.position.y = sea + 0.2
	if not head.visible:
		return
	var k := smoothstep(0.0, 1.0, rise)
	head.position = Vector3(sin(t * 60.0) * hurt * 0.4, sea + lerpf(-9.5, 0.4, k) + 0.25 * sin(t * 1.1), 0)
	head.rotation = Vector3(0.05 * sin(t * 0.9), facing, 0.05 * sin(t * 0.7))
	rig.joint("mantle").rotation = Vector3(0.05 * sin(t * 1.9), 0, 0.04 * sin(t * 1.3))
	rig.joint("mantle").scale = Vector3.ONE * (1.0 + 0.035 * sin(t * 2.4))
	rig.joint("beak_u").rotation.x = 0.42 * gape
	rig.joint("beak_d").rotation.x = -0.50 * gape
	var shut := 0.75 if hurt > 0.0 else (0.12 + 0.88 * maxf(sin(t * 0.8) - 0.96, 0.0) * 25.0)
	for s in ["r", "l"]:
		rig.joint("lid_" + s).rotation.x = -0.9 * clampf(shut, 0.0, 1.0)
	rig.pose()
	rig.mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 2.5, 0.0, 0.9)))


func hit(_dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.15 or mode != "up":
		return
	health -= dmg
	hurt = 0.4
	main.play_sfx("hit")
	main.shake_camera(0.3)
	main.spawn_burst(global_position + Vector3.UP * 4.0, Color(0.36, 0.16, 0.46), 28, 0.35)
	if health <= 0:
		_die()


func _die() -> void:
	dead = true
	remove_from_group("hittable")
	swirl.emitting = false
	main.hud.set_boss("", 0.0)
	for a in arms:
		if is_instance_valid(a):
			a.sink()
	main.play_sfx("howl")
	main.play_sfx("roar")
	main.shake_camera(0.9)
	(bell if bell != null else main).on_kraken_beaten(global_position)
	var tw := create_tween()
	for i in 5:
		tw.tween_callback(func(): main.spawn_burst(global_position + Vector3(randf_range(-3, 3), randf_range(1, 6), randf_range(-3, 3)), Color(0.36, 0.16, 0.46), 26, 0.4))
		tw.tween_interval(0.3)
	tw.tween_method(func(v: float): rise = v; t += 0.016; _show(), 1.0, 0.0, 3.0).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)
