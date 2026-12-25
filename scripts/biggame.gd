extends Node3D
## A fish worth a harpoon. Cruises with its fin showing and leaps now and then.

const Land = preload("res://scripts/land.gd")
const Beasts = preload("res://scripts/beasts.gd")

const KINDS := {
	"gildfin": {"name": "Gildfin", "lo": 90, "hi": 240, "rate": 0.38, "scale": 2.0, "speed": 6.0, "pluck": 1.0, "deep": -0.35, "leap": 2.6},
	"moonfish": {"name": "Moonfish", "lo": 280, "hi": 720, "rate": 0.17, "scale": 2.3, "speed": 2.6, "pluck": 0.7, "deep": -0.55, "leap": 1.4},
	"marlin": {"name": "Sabre Marlin", "lo": 180, "hi": 430, "rate": 0.44, "scale": 2.4, "speed": 9.0, "pluck": 1.5, "deep": -0.30, "leap": 3.6},
}
const ORDER := ["gildfin", "moonfish", "marlin"]

var main: Node
var kind := "gildfin"
var weight := 100
var size := 1.6
var harpoon_kind := "fight"
var pluck := 1.0
var velocity := Vector3.ZERO
var heading := 0.0
var t := 0.0
var leap := -1.0
var leap_t := 3.0
var visual: Node3D
var rig: Node3D
var hook: Node3D
var bear := 0.0
var bear_v := 0.0
var spec: Dictionary
var turn := 0.2


func _ready() -> void:
	add_to_group("harpoonable")
	add_to_group("biggame")
	spec = KINDS[kind]
	pluck = spec.pluck
	set_meta("hook_r", 1.9)
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.make(visual, kind)
	var k := inverse_lerp(float(spec.lo), float(spec.hi), float(weight))
	rig.scale = Vector3.ONE * float(spec.scale) * lerpf(0.82, 1.18, k)
	heading = randf() * TAU
	t = randf() * 9.0


func harpoon_point() -> Vector3:
	return visual.global_position + Vector3.UP * 0.25


func _process(delta: float) -> void:
	t += delta
	var boat: Node3D = main.boat
	var fwd := Vector3(-sin(heading), 0, -cos(heading))
	if hook == null:
		var d: Vector3 = global_position - boat.global_position
		d.y = 0.0
		if d.length() > 150.0:
			queue_free()
			return
		if randf() < delta * 0.3:
			turn = randf_range(-0.35, 0.35)
		if d.length() < 12.0:
			heading = lerp_angle(heading, atan2(-d.x, -d.z), delta * 1.5)
		for isl in main.managers.shoals():
			var o: Vector3 = global_position - isl.pos
			o.y = 0.0
			if o.length() < Land.reach(isl, global_position) + 16.0:
				heading = lerp_angle(heading, atan2(-o.x, -o.z), delta * 3.0)
		heading += turn * delta
		velocity = fwd * float(spec.speed) * (1.0 if d.length() > 12.0 else 1.25)
		global_position += velocity * delta
		leap_t -= delta
		if leap_t <= 0.0:
			leap_t = randf_range(5.0, 9.0)
			_jump()
	else:
		var tip: Vector3 = hook.gun_tip()
		bear_v = move_toward(bear_v, turn * (1.6 if hook.running else 0.5), delta * 1.5)
		bear += bear_v * delta
		var at := tip + Vector3(cos(bear), 0, sin(bear)) * float(hook.dist)
		for isl in main.managers.shoals():
			var o := Vector3(at.x - isl.pos.x, 0, at.z - isl.pos.z)
			var edge := Land.reach(isl, at) + 6.0
			if o.length() < edge:
				at = Vector3(isl.pos.x, at.y, isl.pos.z) + (o.normalized() if o.length() > 0.1 else Vector3.RIGHT) * edge
		var step := at - global_position
		step.y = 0.0
		if step.length() > 0.02:
			var face := step if hook.running else -(at - tip)
			heading = lerp_angle(heading, atan2(-face.x, -face.z), clampf(4.0 * delta, 0.0, 1.0))
		velocity = step / maxf(delta, 0.001)
		global_position = Vector3(at.x, 0, at.z)
	global_position.y = main.wave_height(global_position.x, global_position.z)
	rotation.y = heading
	var lift: float = spec.deep
	var tilt := 0.0
	if leap >= 0.0:
		leap += delta * 1.15
		if leap >= 1.0:
			leap = -1.0
			_splash(18, 0.26)
		else:
			lift += sin(leap * PI) * float(spec.leap)
			tilt = cos(leap * PI) * 0.8
	visual.position.y = lift
	visual.rotation.x = tilt
	visual.rotation.z = (0.35 * sin(t * 6.0) if hook != null and hook.running else 0.06 * sin(t * 1.4)) + (0.25 if kind == "moonfish" and hook == null and leap < 0.0 else 0.0)
	var quick := 11.0 if hook != null and hook.running else 4.0 + float(spec.speed) * 0.4
	rig.joint("body").rotation.y = 0.10 * sin(t * quick)
	rig.joint("tail").rotation.y = 0.42 * sin(t * quick - 0.9)
	rig.pose()


func _jump() -> void:
	if leap < 0.0:
		leap = 0.0
		_splash(12, 0.2)


func _splash(n: int, s: float) -> void:
	main.spawn_burst(Vector3(global_position.x, main.wave_height(global_position.x, global_position.z), global_position.z), Color(0.9, 0.97, 1.0), n, s)
	if global_position.distance_to(main.cam_rig.global_position) < 45.0:
		main.play_sfx("splash")


func on_harpooned(h: Node3D) -> void:
	hook = h
	var d: Vector3 = global_position - h.gun_tip()
	bear = atan2(d.z, d.x)
	turn = 0.35 if randf() < 0.5 else -0.35
	_jump()


func on_run() -> void:
	turn = randf_range(0.2, 0.55) * (-1.0 if randf() < 0.6 else 1.0) * signf(turn if turn != 0.0 else 1.0)
	_jump()


func on_loosed() -> void:
	hook = null
	leap_t = 4.0


func on_landed() -> void:
	main.on_big_fish(kind, weight)
	_splash(20, 0.3)
	queue_free()
