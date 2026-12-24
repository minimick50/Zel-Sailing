extends StaticBody3D
## A friendly islander you can talk to: turns to the player, breathes, glances
## about and gestures while talking. Figures come from tools/blender/make_townsfolk.py.

const Toon = preload("res://scripts/toon.gd")
const People = preload("res://scripts/people.gd")
const WHO := {"captain": "brine", "shopkeeper": "pell", "wren": "wren", "scholar": "quill",
	"skipper": "tess", "wright": "tamsin", "merchant": "nyx", "brawler": "marlo",
	"harpooner": "halla", "lamplighter": "morel", "weigher": "grett", "carver": "fitch", "spark": "zuzu", "smith": "clinker"}

var main: Node
var style := "captain"
var who := ""                 # as the prompt names them
var over := {}                 # colours that aren't the usual ones
var nod: Label3D              # the mark over their head when they've something to say
var nod_t := 0.0
var visual: Node3D
var rig: Node3D
var t := 0.0
var chat := 0.0


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	add_child(cs)
	visual = Node3D.new()
	add_child(visual)
	rig = People.make(visual, WHO[style])
	if not over.is_empty():
		var cols: Array = People.LOOKS[WHO[style]]["colors"].duplicate()
		for k in over:
			cols[k] = over[k]
		People.paint(rig.mat, cols)
	rig.set_process(false)
	if style in ["merchant", "lamplighter"]:
		var glow := OmniLight3D.new()
		glow.light_color = Color(1.0, 0.8, 0.5)
		glow.omni_range = 5.0
		glow.light_energy = 1.2
		glow.position.y = -0.14
		rig.joint("lamp").add_child(glow)
	t = randf() * 10.0
	_pose(0.0, 0.0)
	nod = Label3D.new()
	nod.font = preload("res://fonts/PirataOne-Regular.ttf")
	nod.font_size = 150
	nod.outline_size = 34
	nod.pixel_size = 0.0045
	nod.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nod.modulate = Color(1.0, 0.83, 0.38)
	nod.outline_modulate = Color(0.16, 0.09, 0.05)
	nod.visible = false
	add_child(nod)


func _process(delta: float) -> void:
	t += delta
	var p: Node3D = main.player
	var d := p.global_position - global_position
	d.y = 0.0
	var want := visual.rotation.y
	if d.length() < 8.0:
		want = atan2(-d.x, -d.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, want, clampf(3.0 * delta, 0.0, 1.0))
	if d.length() > 60.0 or not is_visible_in_tree():
		return
	nod_t -= delta
	if nod_t <= 0.0 and main.favours != null:
		nod_t = 0.6
		nod.text = main.favours.nod(who)
	nod.visible = nod.text != "" and main.state == "play" and d.length() < 45.0
	nod.position.y = 2.55 + 0.07 * sin(t * 2.6)
	var talking: bool = main.state == "dialog" and d.length() < 3.6
	chat = move_toward(chat, 1.0 if talking else 0.0, delta * 4.0)
	rig.mat.set_shader_parameter("talk", chat)
	_pose(chat, clampf(wrapf(want - visual.rotation.y, -PI, PI), -0.9, 0.9))


func _turn(joint_name: String, e: Vector3) -> void:
	rig.joint(joint_name).rotation = e


func _reach(side: String, target: Vector3, pole: Vector3, mix := 1.0, from_arm := Vector3.ZERO, from_fore := Vector3.ZERO) -> void:
	## Hand to a spot in chest space, optionally blended from a gesture.
	var r: Array = rig.reach(side, target, pole)
	rig.joint("arm_" + side).quaternion = Quaternion.from_euler(from_arm).slerp(r[0], mix)
	rig.joint("fore_" + side).quaternion = Quaternion.from_euler(from_fore).slerp(r[1], mix)


func _pose(c: float, glance: float) -> void:
	## Breathing, a glance toward whoever is near, and a gesture while talking.
	var breath := sin(t * 1.7)
	var wave := sin(t * 5.2) * c
	_turn("chest", Vector3(-0.015 * breath, glance * 0.2, 0.02 * sin(t * 0.8)))
	_turn("head", Vector3(0.03 * breath + 0.05 * wave, glance * 0.7 + 0.12 * sin(t * 0.43) * (1.0 - c), 0.04 * sin(t * 0.61)))
	rig.joint("tail").rotation.x = -0.04 + 0.03 * sin(t * 1.3)
	match style:
		"captain":
			_turn("arm_l", Vector3(0.05, 0, -0.16 - 0.01 * breath))
			_turn("fore_l", Vector3(0.35, 0, 0))
			_turn("arm_r", Vector3(0.10 + 0.55 * c + 0.12 * wave, 0, 0.16 + 0.15 * c))
			_turn("fore_r", Vector3(0.35 + 0.9 * c + 0.2 * wave, 0, 0))
			_turn("beard", Vector3(0.02 * breath + 0.09 * sin(t * 13.0) * c, 0, 0))
		"shopkeeper":
			_turn("arm_l", Vector3(0.12 + 0.3 * c, 0, -0.16))
			_turn("fore_l", Vector3(0.45 + 0.7 * c - 0.15 * wave, 0, 0))
			_turn("arm_r", Vector3(0.12 + 0.4 * c, 0, 0.18 + 0.1 * c))
			_turn("fore_r", Vector3(0.45 + 0.9 * c + 0.25 * wave, 0, 0))
			_turn("braid", Vector3(0.02 * breath, 0, 0.03 * sin(t * 1.1)))
			_turn("knot", Vector3(-0.1 + 0.08 * sin(t * 2.3), 0, 0.05 * sin(t * 1.9)))
		"wren":
			_turn("arm_l", Vector3(0.25 + 0.35 * c, 0, -0.18))
			_turn("fore_l", Vector3(0.6 + 0.6 * c + 0.25 * wave, 0, 0))
			var r: Array = rig.reach("r", Vector3(0.36, 0.86, -0.22) - Vector3(0, 0.66, 0), Vector3(1.0, -1.0, 0.3))
			rig.joint("arm_r").quaternion = r[0]
			rig.joint("fore_r").quaternion = r[1]
			var hop := maxf(sin(t * 7.0), 0.0) * (1.0 if fmod(t, 5.0) < 0.9 else 0.0)
			rig.joint("bird").position.y = rig.skel.get_bone_rest(rig.skel.find_bone("bird")).origin.y + hop * 0.05
			_turn("bird", Vector3(0, 0.6 * signf(sin(t * 1.1)) * smoothstep(0.2, 0.5, absf(sin(t * 1.1))), 0))
		"scholar":
			# Nose in the book; one hand leaves it to make a point.
			var look_up := maxf(c, clampf(absf(glance) * 2.0, 0.0, 1.0))
			rig.joint("head").rotation.x = lerpf(-0.30, 0.02, look_up) + 0.05 * wave
			_reach("l", Vector3(-0.145, 0.045, -0.29), Vector3(0.9, -1.0, 0.3))
			_reach("r", Vector3(0.145, 0.045, -0.29), Vector3(0.9, -1.0, 0.3), 1.0 - c * 0.9, Vector3(0.35, 0, 0.5), Vector3(1.7 + 0.25 * wave, 0, 0))
			rig.joint("book").rotation.x = 0.03 * breath
			_turn("beard", Vector3(0.03 * breath + 0.10 * sin(t * 13.0) * c, 0, 0))
			_turn("plume", Vector3(0.05 * sin(t * 2.1), 0, 0.06 * sin(t * 1.7)))
		"skipper":
			_reach("l", Vector3(-0.235, -0.10, -0.02), Vector3(1.0, 0.0, 0.5))
			_turn("arm_r", Vector3(0.10 + 0.5 * c, 0, 0.16 + 0.25 * c))
			_turn("fore_r", Vector3(0.40 + 1.1 * c + 0.3 * wave, 0, 0))
			_turn("pony", Vector3(0.10 * sin(t * 3.3) + 0.04 * sin(t * 7.1), 0.14 * sin(t * 2.4), 0.05 * sin(t * 4.0)))
			_turn("scarf", Vector3(0.12 * sin(t * 3.9), 0.10 * sin(t * 2.9), 0.0))
		"wright":
			# Hammer over the shoulder.
			_turn("arm_r", Vector3(0.42 + 0.02 * breath + 0.06 * wave, 0, 0.14))
			_turn("fore_r", Vector3(1.95, 0, 0))
			_reach("l", Vector3(-0.275, -0.10, -0.03), Vector3(1.0, 0.0, 0.5), 1.0 - c, Vector3(0.45, 0, -0.25), Vector3(1.2 + 0.25 * wave, 0, 0))
			_turn("braid", Vector3(0.03 * breath, 0, 0.03 * sin(t * 1.1)))
		"merchant":
			_turn("arm_r", Vector3(0.62 + 0.03 * breath, 0, 0.22))
			_turn("fore_r", Vector3(0.95 + 0.04 * sin(t * 0.9), 0, 0))
			_turn("arm_l", Vector3(0.08 + 0.4 * c, 0, -0.14))
			_turn("fore_l", Vector3(0.25 + 1.0 * c + 0.2 * wave, 0, 0))
			rig.joint("head").rotation.z = 0.10 * sin(t * 0.5) + 0.10 * c
			var hang: Basis = rig.joint("hips").global_basis.orthonormalized() * Basis.from_euler(Vector3(0.08 * sin(t * 1.9), 0, 0.10 * sin(t * 1.4)))
			rig.joint("lamp").quaternion = (rig.joint("hand_r").global_basis.orthonormalized().transposed() * hang).get_rotation_quaternion()
			_turn("cat", Vector3(0.10 * sin(t * 1.3), 0.35 * sin(t * 0.9), 0.15 * sin(t * 1.6)))
		"weigher":
			_turn("arm_r", Vector3(0.30 + 0.5 * c + 0.10 * wave, 0, 0.24))
			_turn("fore_r", Vector3(0.75 + 0.35 * c, 0, 0))
			_reach("l", Vector3(-0.300, -0.10, -0.03), Vector3(1.0, 0.0, 0.5), 1.0 - c * 0.6, Vector3(0.45, 0, -0.28), Vector3(1.2 + 0.25 * wave, 0, 0))
			_turn("knot", Vector3(-0.1 + 0.08 * sin(t * 2.3), 0, 0.05 * sin(t * 1.9)))
			var hang2: Basis = rig.joint("hips").global_basis.orthonormalized() * Basis.from_euler(Vector3(0.10 * sin(t * 1.7) + 0.2 * wave, 0, 0.10 * sin(t * 1.3)))
			rig.joint("fish").quaternion = (rig.joint("hand_r").global_basis.orthonormalized().transposed() * hang2).get_rotation_quaternion()
		"carver":
			# Peers at you down that nose, turning a mallet over in one hand.
			_turn("arm_r", Vector3(0.42 + 0.03 * breath, 0, 0.12))
			_turn("fore_r", Vector3(1.15 + 0.10 * sin(t * 1.1), 0, 0))
			_turn("hand_r", Vector3(0, 0, 0.35 * sin(t * 1.4)))
			_turn("arm_l", Vector3(0.10 + 0.45 * c, 0, -0.12 - 0.15 * c))
			_turn("fore_l", Vector3(0.30 + 1.2 * c + 0.25 * wave, 0, 0))
			rig.joint("head").rotation += Vector3(-0.10, 0, 0.08 * sin(t * 0.7))
		"spark":
			# Never quite still.
			var hop2 := absf(sin(t * 6.0)) * 0.035 * (0.35 + c)
			rig.position.y = hop2
			_turn("arm_r", Vector3(0.25 + 1.5 * c + 0.3 * wave, 0, 0.30 + 0.35 * c))
			_turn("fore_r", Vector3(0.70 + 0.5 * c, 0, 0))
			_turn("arm_l", Vector3(0.25 + 1.5 * c - 0.3 * wave, 0, -0.30 - 0.35 * c))
			_turn("fore_l", Vector3(0.70 + 0.5 * c, 0, 0))
			_turn("pack", Vector3(0.04 * sin(t * 6.0), 0, 0.05 * sin(t * 3.0)))
			rig.joint("head").rotation.z = 0.12 * sin(t * 1.3)
		"lamplighter":
			_reach("r", Vector3(0.39, 0.84, -0.25) - Vector3(0, 0.66, 0), Vector3(1.0, -1.0, 0.3))
			_turn("arm_l", Vector3(0.25 + 0.35 * c, 0, -0.18))
			_turn("fore_l", Vector3(0.6 + 0.6 * c + 0.25 * wave, 0, 0))
			_turn("beard", Vector3(0.03 * breath + 0.10 * sin(t * 13.0) * c, 0, 0))
			_turn("lamp", Vector3(0.10 * sin(t * 1.9), 0, 0.12 * sin(t * 1.4)))
			rig.joint("head").rotation.z = 0.07 * sin(t * 0.7)
		"harpooner":
			_reach("r", Vector3(0.40, 0.30, -0.24), Vector3(1.0, -1.0, 0.3))
			_reach("l", Vector3(-0.245, -0.10, -0.03), Vector3(1.0, 0.0, 0.5), 1.0 - c, Vector3(0.45, 0, -0.28), Vector3(1.2 + 0.25 * wave, 0, 0))
			_turn("braid", Vector3(0.03 * breath, 0, 0.03 * sin(t * 1.1)))
		"brawler":
			rig.joint("chest").rotation.x = 0.05 - 0.03 * breath
			_reach("l", Vector3(-0.315, -0.13, -0.06), Vector3(1.0, 0.1, 0.6))
			_reach("r", Vector3(0.315, -0.13, -0.06), Vector3(1.0, 0.1, 0.6), 1.0 - c, Vector3(0.2, 0, 1.45), Vector3(0.0, 0, 2.0 + 0.2 * wave))
			_turn("knot", Vector3(-0.06 + 0.07 * sin(t * 2.3), 0, 0.05 * sin(t * 1.9)))
	rig.pose()
