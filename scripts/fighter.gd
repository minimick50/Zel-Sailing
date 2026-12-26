extends Node3D
## Animates the sculpted raiders and crew. The owner says what the figure is
## doing (act) and how fast it moves; this blends between the poses.
## Acts: idle, windup, slash, parry, lunge_wind, lunge, stagger, aim, reload,
## tiller, hammer, lookout.

const Toon = preload("res://scripts/toon.gd")
const People = preload("res://scripts/people.gd")
const Rig = preload("res://scripts/rig.gd")
const Gear = preload("res://scripts/gear.gd")

const BODY := ["hips", "chest", "head", "leg_l", "leg_r", "shin_l", "shin_r"]
const ARMS := ["arm_l", "arm_r", "fore_l", "fore_r", "hand_l", "hand_r"]
const MUZZLE := Vector3(0, 0.085, -1.22)

var rig: Node3D
var j := {}
var owed := randf() * 0.03
static var _eye := Vector3.INF
static var _seen_on := -1
var who := ""
var act := "idle"
var watched := false          # through a telescope, from a very long way off
var act_t := 0.0
var t := 0.0
var stride := 0.0
var goal := {}
var gun: Node3D
var blade: Node3D
var pitch := 0.0
var auto := false
var low := Vector4.ZERO
var _gun_q := Quaternion.IDENTITY
var _gun_p := Vector3.ZERO


static func make(parent: Node3D, person: String, weapon := "", over := {}, gear_over := {}) -> Node3D:
	var f := new()
	if person == "redsail" and over.has("who"):
		person = over.who
	f.who = person
	parent.add_child(f)
	var look: Dictionary = People.LOOKS[person]
	var cols: Array = look["colors"].duplicate()
	for k in over:
		if k is int:
			cols[k] = over[k]
	var face := People.features(person)
	face["face_seed"] = randf()
	face["shed"] = Vector2(1.0 if (over.get(13, Color.WHITE) as Color).a < 0.01 else 0.0, 1.0 if (over.get(14, Color.WHITE) as Color).a < 0.01 else 0.0)
	f.rig = Rig.make(f, person, cols, face)
	f.rig.set_process(false)
	f.j = f.rig.joints
	f.t = randf() * 10.0
	var hip: Vector3 = f.j["leg_r"].position + f.j["hips"].position
	f.low = Vector4(hip.y, -f.j["shin_r"].position.y, hip.y + f.j["shin_r"].position.y, 0)
	if weapon == "musket":
		f.gun = Gear.make(f.rig, "musket", gear_over)
	elif weapon != "":
		f.blade = Node3D.new()
		f.blade.rotation.x = -0.75
		f.j["hand_r"].add_child(f.blade)
		Gear.make(f.blade, weapon, gear_over)
	f._gun_p = Vector3(0.1, 1.0, -0.25)
	f.set_process(false)
	f.animate(0.0, "idle", 0.0)
	return f


static func crew(parent: Node3D, person: String, pose: String, pos: Vector3, yaw := 0.0, scl := 1.0, over := {}) -> Node3D:
	## A figure that looks after itself, for decks.
	var f = make(parent, person, "", over)
	f.position = pos
	f.rotation.y = yaw
	f.scale = Vector3.ONE * scl
	f.act = pose
	f.auto = true
	f.set_process(true)
	return f


static func raider(seed_value: int) -> Dictionary:
	## Colours that make each Redsail a different person.
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var skins := [Color(0.90, 0.67, 0.51), Color(0.80, 0.56, 0.40), Color(0.60, 0.40, 0.28), Color(0.45, 0.29, 0.21), Color(0.95, 0.74, 0.62)]
	var hairs := [Color(0.20, 0.13, 0.10), Color(0.10, 0.08, 0.09), Color(0.50, 0.24, 0.10), Color(0.62, 0.46, 0.22), Color(0.46, 0.44, 0.44)]
	var vests := [Color(0.33, 0.17, 0.15), Color(0.17, 0.17, 0.22), Color(0.36, 0.28, 0.17), Color(0.24, 0.13, 0.20)]
	var pants := [Color(0.27, 0.25, 0.33), Color(0.36, 0.28, 0.20), Color(0.20, 0.27, 0.32), Color(0.45, 0.40, 0.32)]
	var hair: Color = hairs[r.randi() % 5]
	var beard := hair.darkened(0.1)
	beard.a = 1.0 if r.randf() < 0.6 else 0.0
	var patch := Color(0.10, 0.08, 0.10, 1.0 if r.randf() < 0.45 else 0.0)
	var cloth := Color(0.76, 0.17, 0.15) if r.randf() < 0.7 else Color(0.16, 0.14, 0.18)
	return {0: skins[r.randi() % 5], 1: hair, 2: vests[r.randi() % 4], 5: pants[r.randi() % 4], 12: cloth, 13: patch, 14: beard, "who": ["redsail", "raider_b", "raider_c", "redsail", "raider_b"][r.randi() % 5]}


func flash(c: Color) -> void:
	rig.mat.set_shader_parameter("flash", c)


func muzzle_position() -> Vector3:
	return gun.global_transform * MUZZLE if gun else global_position + Vector3.UP * 1.2


func _process(delta: float) -> void:
	if auto:
		var cam := get_viewport().get_camera_3d()
		if is_visible_in_tree() and cam and (watched or cam.global_position.distance_squared_to(global_position) < 8000.0):
			animate(delta, act, 0.0)


func _g(joint_name: String, x: float, y := 0.0, z := 0.0) -> void:
	goal[joint_name] = Quaternion.from_euler(Vector3(x, y, z))


func _foot(thigh: float, shin: float) -> float:
	var f := thigh + shin
	return low.x - low.y * cos(thigh) - low.z * cos(f) - (0.15 * sin(-f) if f < 0.0 else 0.06 * sin(f))


func _not_yet(delta: float) -> bool:
	## Thirty metres off nobody can tell sixty a second from thirty, or fifty-five from twenty. It's kept count of, so they
	## don't walk any slower, and somebody looking down a telescope gets the lot.
	owed += delta
	if _seen_on != Engine.get_process_frames():
		_seen_on = Engine.get_process_frames()
		var cam := get_viewport().get_camera_3d()
		_eye = cam.global_position if cam != null and cam.fov > 40.0 else Vector3.INF
	if watched or _eye == Vector3.INF:
		return false
	var far := _eye.distance_squared_to(global_position)
	return far > 900.0 and owed < (0.030 if far < 3025.0 else 0.046)


func animate(delta: float, what: String, speed: float) -> void:
	if delta > 0.0 and is_inside_tree():
		if _not_yet(delta) and what == act:
			return
		delta = owed
		owed = 0.0
	t += delta
	act_t = act_t + delta if what == act else 0.0
	act = what
	var walk := clampf(speed / 4.0, 0.0, 1.0)
	stride += delta * (3.6 + speed * 1.7) if walk > 0.05 else 0.0
	var s := sin(stride)
	var c := cos(stride)
	var breath := sin(t * 1.9)
	var rate := 11.0
	# Legs: a loose, bandy walk or a wide stance.
	var a_l := 0.16 * (1.0 - walk)
	var a_r := -0.14 * (1.0 - walk)
	var k_l := -0.22
	var k_r := -0.16
	if walk > 0.05:
		var amp := lerpf(0.45, 0.80, walk) * minf(walk * 3.0, 1.0)
		a_l += s * amp
		a_r -= s * amp
		k_l -= walk * 1.05 * maxf(c, 0.0)
		k_r -= walk * 1.05 * maxf(-c, 0.0)
	_g("hips", 0, 0.15 * s * walk, 0)
	_g("chest", -0.07 - 0.10 * walk - 0.015 * breath, -0.24 * s * walk, 0.03 * sin(t * 0.9))
	_g("head", 0.05, 0.16 * s * walk + 0.10 * sin(t * 0.7) * (1.0 - walk), 0)
	_g("arm_l", 0.10 - 0.80 * s * walk, 0, -0.24)
	_g("fore_l", 0.55 + 0.35 * walk)
	_g("hand_l", 0)
	_g("arm_r", 0.12 + 0.30 * s * walk, 0, 0.34)
	_g("fore_r", 0.80)
	_g("hand_r", -0.10)
	match act:
		"windup":
			# The blade goes right up over the shoulder.
			rate = 13.0
			a_l = 0.42; k_l = -0.45; a_r = -0.30; k_r = -0.30
			_g("chest", 0.14, -0.55, 0)
			_g("head", -0.10, 0.50, 0)
			_g("arm_r", 2.75, 0, 0.35)
			_g("fore_r", 0.95)
			_g("hand_r", 0.35)
			_g("arm_l", 0.75, 0, -0.30)
			_g("fore_l", 0.75)
		"slash":
			rate = 30.0
			a_l = 0.62; k_l = -0.62; a_r = -0.46; k_r = -0.20
			_g("chest", -0.30, 0.55, 0)
			_g("head", 0.20, -0.45, 0)
			_g("arm_r", 0.75, 0.55, 0)
			_g("fore_r", 0.15)
			_g("hand_r", -0.45)
			_g("arm_l", -0.60, 0, -0.55)
			_g("fore_l", 0.90)
		"parry":
			rate = 34.0
			_g("chest", 0.08, 0.30, 0)
			_g("arm_r", 1.35, 0.75, 0)
			_g("fore_r", 0.75)
			_g("hand_r", 0.70)
			_g("arm_l", -0.20, 0, -0.60)
		"lunge_wind":
			a_l = 0.70; k_l = -1.00; a_r = -0.25; k_r = -0.75
			_g("chest", -0.10, -0.70, 0)
			_g("head", 0.05, 0.65, 0)
			_g("arm_r", -0.45, 0, 0.45)
			_g("fore_r", 1.75)
			_g("hand_r", -0.55)
			_g("arm_l", 1.35, 0, -0.10)
			_g("fore_l", 0.20)
		"lunge":
			rate = 34.0
			a_l = 1.05; k_l = -0.95; a_r = -0.75; k_r = -0.10
			_g("chest", -0.42, 0.42, 0)
			_g("head", 0.38, -0.36, 0)
			_g("arm_r", 1.72, 0.10, 0)
			_g("fore_r", 0.05)
			_g("hand_r", -0.80)
			_g("arm_l", -0.85, 0, -0.50)
			_g("fore_l", 0.25)
		"stagger":
			var sway := sin(t * 8.0)
			a_l = 0.12 + 0.10 * sway; a_r = 0.05 - 0.10 * sway; k_l = -0.45; k_r = -0.40
			_g("chest", 0.22, 0.12 * sway, 0.10 * sway)
			_g("head", -0.30, 0.20 * sin(t * 5.0), 0.25 * sin(t * 6.0))
			_g("arm_l", 0.35, 0, -0.65 - 0.15 * sway)
			_g("fore_l", 0.25)
			_g("arm_r", 0.30, 0, 0.60 - 0.15 * sway)
			_g("fore_r", 0.20)
			_g("hand_r", -0.60)
		"pistol":
			# Side on, left arm out straight, taking his time over it.
			rate = 14.0
			a_l = 0.30; k_l = -0.25; a_r = -0.28; k_r = -0.20
			_g("chest", 0.04, -0.85, 0)
			_g("head", 0.02, 0.80, 0.06)
			_g("arm_l", 1.52 + pitch, 0.80, 0)
			_g("fore_l", 0.06)
			_g("hand_l", 0.0)
			_g("arm_r", -0.35, 0, 0.50)
			_g("fore_r", 0.95)
		"slam_wind":
			# Both arms and the whole back behind it.
			rate = 7.0
			a_l = 0.35; k_l = -0.55; a_r = -0.45; k_r = -0.35
			_g("chest", 0.34, -0.12, 0)
			_g("head", -0.25, 0.10, 0)
			_g("arm_r", 3.0, 0, 0.18)
			_g("fore_r", 0.55)
			_g("hand_r", 0.60)
			_g("arm_l", 2.7, 0, -0.10)
			_g("fore_l", 0.80)
		"slam":
			rate = 32.0
			var tug := 0.06 * sin(t * 11.0) if act_t > 0.35 else 0.0
			a_l = 0.95; k_l = -1.15; a_r = -0.55; k_r = -0.75
			_g("chest", -0.72 + tug, 0.10, 0)
			_g("head", 0.35, -0.05, 0)
			_g("arm_r", 1.05 + tug, 0.10, 0)
			_g("fore_r", 0.12)
			_g("hand_r", -0.95)
			_g("arm_l", 1.10 + tug, 0, 0.18)
			_g("fore_l", 0.25)
		"roar":
			var shake := 0.05 * sin(t * 26.0)
			a_l = 0.30; k_l = -0.45; a_r = -0.25; k_r = -0.35
			_g("chest", 0.30 + shake, 0, 0)
			_g("head", 0.35 + shake, 0, 0)
			_g("arm_r", 0.55, 0, 1.15 + shake)
			_g("fore_r", 0.85)
			_g("arm_l", 0.55, 0, -1.15 - shake)
			_g("fore_l", 0.85)
		"wave":
			a_l = 0.10; a_r = -0.08
			var hop := maxf(sin(t * 3.0), 0.0)
			_g("chest", 0.05, 0.10 * sin(t * 1.5), 0.05 * sin(t * 6.0))
			_g("head", 0.12, 0.15 * sin(t * 1.1), 0)
			_g("arm_l", 2.75, 0, -0.35 - 0.35 * sin(t * 6.0))
			_g("fore_l", 0.25)
			_g("arm_r", 2.55 * hop + 0.2, 0, 0.35 + 0.30 * sin(t * 6.0) * hop)
			_g("fore_r", 0.30)
		"cower":
			# Knees gone, both arms over his eyes, and not coming out.
			var shake := 0.04 * sin(t * 31.0)
			a_l = 0.85; k_l = -1.55; a_r = 0.55; k_r = -1.35
			_g("chest", -0.42 + shake, shake, 0)
			_g("head", -0.40, shake * 2.0, 0)
			_g("arm_l", 2.10, 0.35, 0.10)
			_g("fore_l", 1.65)
			_g("arm_r", 2.10, -0.35, -0.10)
			_g("fore_r", 1.65)
		"sit":
			a_l = 1.50; k_l = -1.35; a_r = 1.40; k_r = -1.30
			_g("chest", -0.10 - 0.02 * breath, 0.05 * sin(t * 0.5), 0)
			_g("head", 0.06, 0.40 * sin(t * 0.42), 0)
			_g("arm_l", 0.70, 0, -0.05)
			_g("fore_l", 0.75)
			_g("arm_r", 0.70, 0, 0.05)
			_g("fore_r", 0.75)
		"tiller":
			a_l = 0.25; k_l = -0.35; a_r = -0.20; k_r = -0.22
			_g("hips", 0, 0.45, 0)
			_g("chest", -0.05, -0.30 + 0.06 * sin(t * 0.8), 0.05 * sin(t * 1.1))
			_g("head", 0.05, -0.10 + 0.30 * sin(t * 0.5), 0)
			_g("arm_r", 0.45, 0, 0.30)
			_g("fore_r", 0.75 + 0.12 * sin(t * 0.8))
			_g("arm_l", 0.25, 0, -0.45)
			_g("fore_l", 1.10)
		"lookout":
			a_l = 0.12; a_r = -0.10
			_g("chest", 0.02 - 0.02 * breath, 0.25 * sin(t * 0.45), 0)
			_g("head", 0.02, 0.35 * sin(t * 0.45), 0.04 * sin(t * 0.9))
			_g("arm_l", 0.10, 0, -0.20)
			_g("fore_l", 0.35)
			if fmod(t, 9.0) < 4.5:
				# Hand up to shade the eyes.
				_g("arm_r", 1.75, 0, 0.42)
				_g("fore_r", 1.72)
				_g("hand_r", 0.10, 0, 0.20)
			else:
				_g("arm_r", 0.10, 0, 0.20)
				_g("fore_r", 0.35)
		"hammer":
			rate = 26.0
			var knock := absf(sin(t * 7.0))
			a_l = 1.45; k_l = -1.60; a_r = -0.10; k_r = -1.55
			_g("chest", -0.45 - 0.10 * (1.0 - knock), 0.10, 0)
			_g("head", 0.10, 0, 0)
			_g("arm_l", 0.95, 0, -0.10)
			_g("fore_l", 0.50)
			_g("arm_r", 0.75 + 1.10 * knock, 0, 0.12)
			_g("fore_r", 0.35 + 0.90 * knock)
			_g("hand_r", -0.15 + 0.35 * knock)
		"sleep":
			# Sat up, chin on chest, a long way off.
			a_l = 1.42; k_l = -1.20; a_r = 1.34; k_r = -1.05
			var deep := sin(t * 1.1)
			_g("chest", -0.16 - 0.05 * deep, 0.0, 0.05)
			_g("head", -0.52 - 0.06 * deep, 0.10, 0.16)
			_g("arm_l", 0.42 + 0.02 * deep, 0, 0.10)
			_g("fore_l", 1.10)
			_g("arm_r", 0.42 + 0.02 * deep, 0, -0.10)
			_g("fore_r", 1.15)
		"lie":
			a_l = 0.05; k_l = -0.10; a_r = 0.16; k_r = -0.34
			_g("chest", 0.02 + 0.025 * sin(t * 1.0), 0, 0)
			_g("head", 0.06, 0.22, 0.05)
			_g("arm_l", 0.30, 0, -0.16)
			_g("fore_l", 1.35)
			_g("arm_r", 0.10, 0, 0.22)
			_g("fore_r", 0.30)
		"knit":
			a_l = 1.50; k_l = -1.38; a_r = 1.44; k_r = -1.32
			_g("chest", -0.12 - 0.02 * breath, 0.04 * sin(t * 0.5), 0)
			_g("head", -0.16 + 0.05 * sin(t * 0.6), 0.10 * sin(t * 0.37), 0)
			_g("arm_l", 0.62 + 0.05 * sin(t * 9.0), 0, 0.12)
			_g("fore_l", 1.30 + 0.12 * sin(t * 9.0))
			_g("arm_r", 0.62 + 0.05 * sin(t * 9.0 + 2.0), 0, -0.12)
			_g("fore_r", 1.30 + 0.12 * sin(t * 9.0 + 2.0))
		"drink":
			# Up it goes, and round it goes, and down it goes.
			a_l = 1.50; k_l = -1.35; a_r = 1.40; k_r = -1.28
			var sip := smoothstep(0.55, 0.80, sin(t * 0.55))
			_g("chest", -0.08 + 0.16 * sip, 0.06 * sin(t * 0.8), 0)
			_g("head", 0.04 + 0.42 * sip, 0.45 * sin(t * 0.43) * (1.0 - sip), 0)
			_g("arm_r", 0.72 + 0.62 * sip, 0, -0.10 * sip)
			_g("fore_r", 0.95 + 1.05 * sip)
			_g("arm_l", 0.80, 0, -0.06)
			_g("fore_l", 0.70)
		"play":
			# A squeezebox: out, in, and a boot going.
			a_l = 1.50; k_l = -1.35; a_r = 1.42; k_r = -1.25 - 0.16 * maxf(sin(t * 7.6), 0.0)
			var pull := sin(t * 2.4)
			_g("chest", -0.10, 0.10 * pull, 0.05 * sin(t * 3.8))
			_g("head", 0.02 + 0.05 * sin(t * 7.6), 0.18 * sin(t * 1.2), 0.12 * sin(t * 3.8))
			_g("arm_l", 0.70, 0, -0.18 - 0.16 * pull)
			_g("fore_l", 1.35)
			_g("arm_r", 0.70, 0, 0.18 + 0.16 * pull)
			_g("fore_r", 1.35)
		"stir":
			a_l = 0.16; a_r = -0.12
			_g("chest", -0.16, 0.10 * sin(t * 2.6), 0)
			_g("head", -0.20, 0.12 * sin(t * 1.3), 0)
			_g("arm_r", 0.80 + 0.12 * sin(t * 2.6), 0, 0.10 + 0.14 * cos(t * 2.6))
			_g("fore_r", 0.90)
			_g("arm_l", 0.30, 0, -0.45)
			_g("fore_l", 1.25)
		"arm":
			# Elbow on the table, and waiting.
			a_l = 1.50; k_l = -1.35; a_r = 1.42; k_r = -1.30
			_g("chest", -0.30 - 0.02 * breath, -0.12, 0.04)
			_g("head", 0.20, 0.10, 0)
			_g("arm_r", 1.05 + pitch, 0, 0.12)
			_g("fore_r", 1.25)
			_g("arm_l", 0.95, 0, -0.35)
			_g("fore_l", 1.20)
		"lean":
			# On the end of a rope, with everything behind it.
			a_l = 0.85; k_l = -0.40; a_r = 0.35; k_r = -0.75
			_g("chest", 0.42 + 0.05 * sin(t * 5.0), 0, 0)
			_g("head", -0.30, 0, 0)
			_g("arm_l", 1.35, 0, 0.16)
			_g("arm_r", 1.15, 0, -0.16)
			_g("fore_l", 0.35 + 0.12 * sin(t * 5.0))
			_g("fore_r", 0.55 + 0.12 * sin(t * 5.0))
		"dance":
			var beat := absf(sin(t * 4.2))
			a_l = 0.55 * maxf(sin(t * 4.2), 0.0); a_r = 0.55 * maxf(-sin(t * 4.2), 0.0)
			k_l = -0.9 * maxf(sin(t * 4.2), 0.0) - 0.1; k_r = -0.9 * maxf(-sin(t * 4.2), 0.0) - 0.1
			_g("hips", 0, 0.30 * sin(t * 4.2), 0)
			_g("chest", 0.04, -0.25 * sin(t * 4.2), 0.10 * sin(t * 8.4))
			_g("head", 0.10, 0.2 * sin(t * 2.1), 0.10 * sin(t * 8.4))
			_g("arm_l", 1.9 + 0.5 * beat, 0, -0.55)
			_g("fore_l", 0.75)
			_g("arm_r", 1.9 + 0.5 * beat, 0, 0.55)
			_g("fore_r", 0.75)
	_g("leg_l", a_l, 0, -0.07)
	_g("leg_r", a_r, 0, 0.07)
	_g("shin_l", k_l)
	_g("shin_r", k_r)
	var k := 1.0 if delta <= 0.0 else 1.0 - exp(-rate * delta)
	_ease(BODY, k)
	if gun:
		_hold_gun(k, breath, walk, s)
	_ease(ARMS, k)
	rig.position.y = -minf(_foot(j["leg_l"].rotation.x, j["shin_l"].rotation.x), _foot(j["leg_r"].rotation.x, j["shin_r"].rotation.x))
	if gun:
		gun.transform = Transform3D(Basis(_gun_q), _gun_p)
	var flap := 0.05 * sin(t * 3.3) + 0.03 * sin(t * 7.9)
	if j.has("tail"):
		j["tail"].rotation.x = lerpf(j["tail"].rotation.x, -0.08 - 0.60 * walk + flap, k)
	for n in ["knot", "scarf", "mane"]:
		if j.has(n):
			var heavy := 0.35 if n == "mane" else 1.0
			j[n].rotation = Vector3(lerpf(j[n].rotation.x, (-0.10 - 0.80 * walk + flap * 1.8) * heavy, k), 0, flap * heavy)
	if j.has("beard"):
		j["beard"].rotation.x = 0.03 * breath - 0.25 * walk * absf(s)
	rig.pose()


func _ease(names: Array, k: float) -> void:
	for n in names:
		j[n].quaternion = j[n].quaternion.slerp(goal[n], k)


func _hold_gun(k: float, breath: float, walk: float, s: float) -> void:
	## Musket in both hands: carried across the body, levelled, or being reloaded.
	var sh: float = (j["chest"].position + j["arm_r"].position + j["hips"].position).y
	var p := Vector3(0.20, sh - 0.42 + 0.012 * breath, -0.20)
	var b := Basis(Vector3.UP, 0.75 + 0.06 * s * walk) * Basis(Vector3.RIGHT, 0.85)
	var fore := Vector3(0, 0.030, -0.33)
	if act == "aim":
		p = Vector3(0.13, sh + 0.02, -0.30)
		b = Basis(Vector3.RIGHT, pitch)
		_g("chest", 0.0, -0.50, 0)
		_g("head", clampf(pitch, -0.5, 0.5) * 0.7, 0.42, -0.12)
	elif act == "reload":
		p = Vector3(0.10, sh - 0.50, -0.26)
		b = Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 1.25)
		fore = Vector3(0, 0.05, -0.42 - 0.16 * (0.5 + 0.5 * sin(t * 9.0)))
		_g("head", -0.28, 0.12, 0)
	elif act == "stagger":
		p = Vector3(0.24, sh - 0.55, -0.12)
		b = Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, -0.5)
	_gun_q = _gun_q.slerp(b.get_rotation_quaternion(), k)
	_gun_p = _gun_p.lerp(p, k)
	var g := Basis(_gun_q)
	for side in ["r", "l"]:
		var spot: Vector3 = _gun_p + g * (fore + Vector3(0, -0.035, 0) if side == "l" else Vector3.ZERO)
		var r: Array = rig.reach(side, rig.to_parent("arm_" + side, rig.global_transform * (spot - g * Vector3(0, 0, -0.075) * (1.0 if side == "r" else 0.3))), Vector3(0.9, -1.0, 0.2))
		goal["arm_" + side] = r[0]
		goal["fore_" + side] = r[1]
		var hand := rig.global_basis.orthonormalized() * g * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, 0.0 if side == "r" else -0.6)
		goal["hand_" + side] = (j["fore_" + side].global_basis.orthonormalized().transposed() * hand).get_rotation_quaternion()
