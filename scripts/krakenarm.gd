extends Node3D
## One of Old Many's arms. It leans back, a shadow falls across the water, and it comes
## down: be somewhere else. While it's lying there it can't do much about being shot.

const Beasts = preload("res://scripts/beasts.gd")
const FX = preload("res://scripts/fx.gd")
const Bolt = preload("res://scripts/bolt.gd")
const SEGS := 9
const REACH := 14.0
const FOOT := 1.5                 # where on the arm a ball has to land

var main: Node
var owner_: Node3D
var size := 3.4
var health := 9
var dead := false
var wait := 0.0
var crossness := 0
var mode := "coming"              # coming, sway, back, down, lying, up, under, sunk
var timer := 0.0
var rise := 0.0
var lean := 0.0                   # -1 drawn back, 0 upright, 1 flat along the water
var hurt := 0.0
var t := 0.0
var facing := 0.0
var goal := Vector3.ZERO
var mark: MeshInstance3D
var body: Node3D
var rig: Node3D


func _ready() -> void:
	set_meta("danger", 6)
	set_meta("hit_offset", 2.4)
	t = randf() * 20.0
	body = Node3D.new()
	body.scale = Vector3(3.0, 2.75, 3.0)
	add_child(body)
	rig = Beasts.make(body, "kr_arm")
	rig.set_process(false)
	timer = randf_range(2.0, 4.5)
	_show()


func tip() -> Vector3:
	return global_position + Vector3.UP * 9.0 * rise


func _physics_process(delta: float) -> void:
	if main.state == "dialog":
		return
	t += delta
	hurt = maxf(hurt - delta, 0.0)
	if wait > 0.0:
		wait -= delta
		return
	timer -= delta
	var boat: Node3D = main.boat
	var to: Vector3 = boat.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	match mode:
		"coming":
			if rise <= 0.0:
				main.play_sfx("splash")
				main.spawn_burst(global_position + Vector3.UP * 0.4, Color(0.85, 0.95, 1.0), 24, 0.32)
			rise = move_toward(rise, 1.0, delta * 1.5)
			if rise >= 1.0:
				mode = "sway"
				add_to_group("hittable")
		"sway":
			lean = lerpf(lean, 0.0, clampf(delta * 3.0, 0.0, 1.0))
			_face(to, 2.5, delta)
			if timer <= 0.0:
				if dist < REACH - 1.0:
					_wind_up(boat)
				else:
					mode = "under"
					remove_from_group("hittable")
		"back":
			lean = lerpf(lean, -1.0, clampf(delta * 4.0, 0.0, 1.0))
			_face(goal - global_position, 6.0, delta)
			if is_instance_valid(mark):
				mark.global_position.y = main.wave_height(mark.global_position.x, mark.global_position.z) + 0.35
				mark.material_override.set_shader_parameter("fill", clampf(1.0 - timer / _notice(), 0.0, 1.0))
			if timer <= 0.0:
				mode = "down"
		"down":
			lean = move_toward(lean, 1.0, delta * 8.5)
			if lean >= 1.0:
				_slap(boat)
		"lying":
			if timer <= 0.0:
				mode = "up"
		"up":
			lean = move_toward(lean, 0.0, delta * 1.6)
			if lean <= 0.0:
				mode = "sway"
				timer = randf_range(2.2, 3.8) - 0.5 * crossness
		"under":
			# Too far. It goes down here and comes up nearer.
			rise = move_toward(rise, 0.0, delta * 1.6)
			if rise <= 0.0:
				var a := randf() * TAU
				global_position = owner_.keep_in(boat.global_position + boat.velocity * 1.5 + Vector3(cos(a), 0, sin(a)) * randf_range(10.0, 14.0))
				mode = "coming"
				timer = randf_range(0.8, 2.0)
		"sunk":
			rise = move_toward(rise, 0.0, delta * 1.3)
			if rise <= 0.0:
				queue_free()
				return
	global_position.y = main.wave_height(global_position.x, global_position.z)
	_show()


func _face(to: Vector3, rate: float, delta: float) -> void:
	if Vector2(to.x, to.z).length() > 0.5:
		facing = lerp_angle(facing, atan2(-to.x, -to.z), clampf(rate * delta, 0.0, 1.0))


func _notice() -> float:
	return [1.45, 1.25, 1.1][mini(crossness, 2)]


func _wind_up(boat: Node3D) -> void:
	mode = "back"
	timer = _notice()
	goal = boat.global_position + boat.velocity * (_notice() * 0.75)
	goal.y = 0.0
	var d := goal - global_position
	d.y = 0.0
	if d.length() > REACH:
		goal = global_position + d.normalized() * REACH
	mark = Bolt.mark(main, goal + Vector3.UP * 0.4, 4.2, "weight")
	main.play_sfx("whirr")


func _slap(boat: Node3D) -> void:
	mode = "lying"
	timer = 2.2 - 0.3 * crossness
	_unmark()
	main.play_sfx("boom")
	main.play_sfx("splash")
	main.shake_camera(0.45)
	for i in 5:
		var p := global_position.lerp(goal, 0.35 + 0.18 * i)
		main.spawn_burst(p + Vector3.UP * 0.4, Color(0.88, 0.96, 1.0), 14, 0.34)
	var d: Vector3 = boat.global_position - goal
	d.y = 0.0
	if d.length() < 4.4:
		main.sea_bite(d.normalized() if d.length() > 0.1 else Vector3.FORWARD)


func _unmark() -> void:
	if is_instance_valid(mark):
		mark.queue_free()
	mark = null


func _exit_tree() -> void:
	_unmark()


func sink() -> void:
	_unmark()
	mode = "sunk"
	wait = 0.0
	if is_in_group("hittable"):
		remove_from_group("hittable")


func _show() -> void:
	visible = rise > 0.01
	if not visible:
		return
	body.position = Vector3(sin(t * 50.0) * hurt * 0.5, lerpf(-12.5, -0.6, smoothstep(0.0, 1.0, rise)), 0)
	body.rotation.y = facing
	# Drawn back it's a hook, coming down it's a whip, and lying it follows the swell.
	for i in SEGS:
		var f := float(i) / (SEGS - 1)
		var bend := 0.0
		if lean < 0.0:
			bend = -lean * (0.24 - 0.42 * f)
		else:
			bend = -lean * (0.62 if i < 2 else 0.055 - 0.10 * f)
		var wave := (0.035 + 0.10 * f) * sin(t * 1.7 - i * 0.75) * (1.0 - 0.7 * absf(lean))
		var side := (0.03 + 0.08 * f) * sin(t * 1.2 - i * 0.6)
		rig.joint("seg%d" % i).rotation = Vector3(bend + wave + (0.16 * f if hurt > 0.0 else 0.0), 0, side)
	rig.pose()
	rig.mat.set_shader_parameter("flash", Color(1, 1, 1, clampf(hurt * 2.5, 0.0, 0.9)))


func hit(_dir: Vector3, dmg: int) -> void:
	if dead or hurt > 0.15 or rise < 0.8:
		return
	health -= dmg + (dmg / 2 if mode == "lying" else 0)
	hurt = 0.4
	main.play_sfx("hit")
	main.spawn_burst(global_position + Vector3.UP * 3.0, Color(0.36, 0.16, 0.46), 18, 0.3)
	if mode == "back" and health > 0:
		# Knocked off its aim.
		_unmark()
		mode = "sway"
		timer = 1.6
	if health <= 0:
		dead = true
		main.play_sfx("howl")
		main.shake_camera(0.3)
		main.spawn_burst(global_position + Vector3.UP * 2.0, Color(0.85, 0.95, 1.0), 30, 0.35)
		if randf() < 0.5:
			main.spawn_pickup("plank" if randf() < 0.6 else "glass", 1 if randf() < 0.5 else 5, global_position + Vector3.UP * 0.5, false, true)
		sink()
