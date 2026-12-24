extends CharacterBody3D
## The hero: walks, jumps, rolls, swims and swings a sword.

const FX = preload("res://scripts/fx.gd")
const Toon = preload("res://scripts/toon.gd")
const People = preload("res://scripts/people.gd")
const Gear = preload("res://scripts/gear.gd")
const Arms = preload("res://scripts/arms.gd")
const SLASH = preload("res://shaders/slash.gdshader")
const TuftScript = preload("res://scripts/tuft.gd")

# One row for each grade: the steel, its edge, the grip, and the sweep it leaves in the air.
const BLADES := [
	[Color(0.74, 0.77, 0.82), Color(0.95, 0.95, 0.93), Color(0.80, 0.19, 0.16), Color(0.78, 0.92, 1.0)],
	[Color(0.86, 0.89, 0.93), Color(1.0, 1.0, 1.0, 1.2), Color(0.16, 0.42, 0.52), Color(0.86, 0.96, 1.0)],
	[Color(0.52, 0.62, 0.74), Color(0.86, 0.94, 1.0, 1.4), Color(0.86, 0.58, 0.20), Color(0.62, 0.84, 1.0)],
	[Color(0.26, 0.34, 0.42), Color(0.48, 0.94, 1.0, 2.1), Color(0.14, 0.18, 0.24), Color(0.35, 0.88, 1.0)],
	[Color(0.10, 0.42, 0.44), Color(0.46, 1.0, 0.82, 2.3), Color(0.72, 0.84, 0.80), Color(0.30, 1.0, 0.78)],
	[Color(0.30, 0.20, 0.46), Color(0.84, 0.62, 1.0, 2.4), Color(0.95, 0.76, 0.34), Color(0.74, 0.52, 1.0)],
	[Color(0.98, 0.80, 0.42, 1.3), Color(1.0, 0.96, 0.74, 2.8), Color(0.10, 0.09, 0.12), Color(1.0, 0.84, 0.42)],
]
# Coat, trim, shirt and scarf for each grade; whatever is missing stays as it was sewn.
const COATS := [
	{},
	{2: Color(0.46, 0.20, 0.17), 3: Color(0.88, 0.70, 0.42)},
	{2: Color(0.38, 0.25, 0.16), 3: Color(0.66, 0.46, 0.26), 9: Color(0.90, 0.62, 0.20)},
	{2: Color(0.24, 0.30, 0.40), 3: Color(0.72, 0.76, 0.82), 4: Color(0.56, 0.60, 0.66)},
	{2: Color(0.20, 0.32, 0.38), 3: Color(0.52, 0.80, 0.78), 4: Color(0.88, 0.90, 0.88), 9: Color(0.16, 0.58, 0.56)},
	{2: Color(0.13, 0.15, 0.21), 3: Color(0.46, 0.92, 1.0, 1.6), 4: Color(0.36, 0.40, 0.48), 9: Color(0.30, 0.76, 0.88)},
	{2: Color(0.08, 0.26, 0.20), 3: Color(1.0, 0.80, 0.34, 1.35), 4: Color(0.16, 0.18, 0.18), 9: Color(0.95, 0.72, 0.26)},
]
const SteedScript = preload("res://scripts/steed.gd")
const RIDE_PACE := 1.75
const RIDE_JUMP := 1.3
const SADDLE := 0.78
const WALK_SPEED := 7.5
const SWIM_SPEED := 4.5
const ACCEL := 45.0
const JUMP_VELOCITY := 9.0
const GRAVITY := 24.0
const ROLL_SPEED := 13.0
const ROLL_TIME := 0.42

var main: Node
var cam_rig: Node3D

var max_health := 6
var health := 6
var controls_enabled := false
var in_boat := false
var swimming := false
var head_node: Node3D
var thigh_long := 0.43
var shin_long := 0.52
var hat_node: Node3D

var facing := Vector3(0, 0, -1)
var invuln := 0.0
var knock := Vector3.ZERO
var roll_timer := 0.0
var roll_dir := Vector3.ZERO
var attack_timer := 0.0
var attack_len := 0.3
var combo := 0
var combo_window := 0.0
var input_lock := 0.0
var diving := false
var stroke := 0.0
var gliding := false
var flapped := false            # had your second wind this flight
var riding := false             # up on the Laird
var steed: Node3D
var sat_down := false          # on a bench, looking at something
var sooty := 0.0               # how long till that wears off
var cart: Node3D                # up to your waist in one, underground
var butt_t := 0.0               # his head's down
var butt_cool := 0.0
var butted: Array = []
var grappling := false
var countering := 0.0
var counter_from := Vector3.ZERO
var counter_to := Vector3.ZERO
var counter_side := Vector3.ZERO
var counter_foe: Node3D = null
const COUNTER_TIME := 0.32
var blocking := false
var block_flash := 0.0
var aiming := false
var recoil_t := 0.0
var sword_level := 0       # how good the blade and the coat are, 0 to 6 (see might.gd)
var coat_level := 0
var hatted := false
var arm := "Cutlass"          # what's in your hand when you swing
var arm_nodes := {}
var arm_mats := {}
var slung := {}               # the ones too long for a belt ride across your back
var blow_in := -1.0           # a heavy swing lands a beat after you start it
var blow_big := false
var slowed := 0.0          # seconds of dragging your feet left
var charge := 0.0
const CHARGE_TIME := 0.75

# A press made a moment early is remembered until it can be used.
const BUF_ATTACK := 0.2
const BUF_ROLL := 0.18
const BUF_JUMP := 0.12
const COYOTE := 0.1
const HOP_CUT := 5.0
var buf_attack := 0.0
var buf_roll := 0.0
var buf_jump := 0.0
var coyote := 0.0
var air_jumps := 1            # what the Gale Boots have left in them
var hop_t := 0.0
var down_t := 0.0
var dizzy: Node3D

var visual: Node3D
var body_root: Node3D
var rig: Node3D
var j := {}
var wings: Array = []
var shield_arm: Node3D
var shield_back: Node3D
var sword_node: Node3D
var sword_mat: ShaderMaterial
var sheath: Node3D
var sheathed: Node3D
var gun_root: Node3D
var guns := {}
var trail: MeshInstance3D
var trail_mat: ShaderMaterial
var trail_time := 0.0
var trail_len := 0.16
var dust: CPUParticles3D

# Posing: the legs and the upper body each blend from their last pose into a new one.
const LOWER := ["hips", "leg_l", "leg_r", "shin_l", "shin_r"]
const UPPER := ["chest", "head", "arm_l", "arm_r", "fore_l", "fore_r", "hand_l", "hand_r"]
var low_mode := ""
var low_mix := 1.0
var up_mode := ""
var up_mix := 1.0
var pose_from := {}
var goal := {}
var stride := 0.0
var idle_t := 0.0
var armed := 0.0
var land_t := 0.0
var fall_speed := 0.0
var was_grounded := true
var last_yaw := 0.0
var turn_rate := 0.0
var tail_a := Vector2.ZERO
var tail_v := Vector2.ZERO
var knot_a := Vector2.ZERO
var knot_v := Vector2.ZERO
var stern := 0.0
var helm := 0.0
var hurt_t := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 64
	floor_snap_length = 0.3
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	add_child(cs)
	_build_model()
	_build_trail()
	_build_dust()


func _build_trail() -> void:
	# The arc a blade leaves behind; shaders/slash.gdshader sweeps light along it.
	trail = MeshInstance3D.new()
	trail_mat = ShaderMaterial.new()
	trail_mat.shader = SLASH
	trail.material_override = trail_mat
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.visible = false
	add_child(trail)


static func _arc_mesh(from: float, to: float, inner: float, outer: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 40
	for i in seg:
		for q in [[i, 0], [i, 1], [i + 1, 1], [i, 0], [i + 1, 1], [i + 1, 0]]:
			var u := float(q[0]) / seg
			var a := lerpf(from, to, u)
			var r := outer if q[1] == 1 else inner
			st.set_uv(Vector2(u, q[1]))
			st.add_vertex(Vector3(sin(a) * r, 0.0, -cos(a) * r))
	return st.commit()


func _swoosh(kind: int, big: float) -> void:
	## kind 1 cuts right to left, 2 left to right, 3 all the way round.
	var span := [1.9, -1.7] if kind == 1 else [-1.9, 1.7]
	if kind == 3:
		span = [1.2, 1.2 - TAU * 1.08]
	trail.mesh = _arc_mesh(span[0], span[1], 0.75, 2.05)
	trail.scale = Vector3(big, 1.0, big)
	trail.position = Vector3(0, 1.05, 0)
	trail.rotation = Vector3(0, atan2(-facing.x, -facing.z), 0)
	if kind != 3:
		trail.rotation.z = 0.32 if kind == 1 else -0.32
	var style: String = Arms.of(arm).style
	if style == "thrust":
		# Not an arc at all: a streak down the line of the shaft.
		var far: float = Arms.of(arm).reach[2 if kind == 3 else 0] + (1.4 if big > 1.5 else 0.0)
		trail.mesh = _arc_mesh(0.10, -0.10, 0.9, far)
		trail.scale = Vector3.ONE
		trail.rotation.z = 0.5
	elif style == "chop" and (kind != 3 or big < 1.5):
		trail.mesh = _arc_mesh(1.9, -0.9, 0.85, 2.15)
		trail.scale = Vector3.ONE * (1.0 if kind != 3 else 1.15)
		trail.rotation.z = {1: 1.05, 2: -1.05, 3: PI * 0.5}[kind]
	trail_len = 0.32 if kind != 3 else 0.55
	trail_time = trail_len
	trail.visible = true
	trail_mat.set_shader_parameter("tail", 1.15 if kind != 3 else 0.7)
	var tint := Color(0.78, 0.92, 1.0)
	if big > 1.4:
		tint = Color(1.0, 0.86, 0.45)
	elif sword_level >= 1:
		tint = BLADES[sword_level][3]
	trail_mat.set_shader_parameter("tint", tint)


func _build_dust() -> void:
	# Little puffs kicked up by running feet.
	dust = CPUParticles3D.new()
	dust.amount = 14
	dust.lifetime = 0.55
	dust.lifetime_randomness = 0.3
	dust.local_coords = false
	var m := SphereMesh.new()
	m.radius = 0.13
	m.height = 0.26
	m.radial_segments = 14
	m.rings = 7
	m.material = Toon.mat(Color(0.90, 0.88, 0.78))
	dust.mesh = m
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.16
	dust.direction = Vector3(0, 1, 0)
	dust.spread = 70.0
	dust.gravity = Vector3(0, 0.9, 0)
	dust.damping_min = 1.5
	dust.damping_max = 2.5
	dust.initial_velocity_min = 0.5
	dust.initial_velocity_max = 1.4
	dust.scale_amount_min = 0.45
	dust.scale_amount_max = 1.1
	var c := Curve.new()
	c.add_point(Vector2(0, 0.35))
	c.add_point(Vector2(0.22, 1))
	c.add_point(Vector2(1, 0))
	dust.scale_amount_curve = c
	dust.emitting = false
	dust.position.y = 0.08
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)


func _build_model() -> void:
	visual = Node3D.new()
	add_child(visual)
	body_root = Node3D.new()
	visual.add_child(body_root)
	rig = People.make(body_root, "hero")
	rig.set_process(false)
	j = rig.joints
	head_node = j["head"]
	thigh_long = -j["shin_r"].position.y
	shin_long = (j["leg_r"].position + j["hips"].position + j["shin_r"].position).y
	sword_node = Node3D.new()
	sword_node.rotation.x = -0.75
	j["hand_r"].add_child(sword_node)
	for id in Arms.ORDER:
		var held: MeshInstance3D = Gear.make(sword_node, Arms.of(id).model)
		held.visible = id == arm
		arm_nodes[id] = held
		arm_mats[id] = held.material_override
		if id != "Cutlass":
			var back := Gear.make(j["chest"], Arms.of(id).model)
			back.material_override = held.material_override
			back.visible = false
			slung[id] = back
	slung["Boarding Axe"].position = Vector3(0.10, 0.00, 0.235)
	slung["Boarding Axe"].rotation_degrees = Vector3(62, 90, 90)
	slung["Whale Lance"].position = Vector3(-0.02, 0.16, 0.215)
	slung["Whale Lance"].rotation_degrees = Vector3(68, 90, 90)
	sword_mat = arm_mats["Cutlass"]
	# Scabbard on the left hip, with a sword in it when the hand is empty.
	sheath = Node3D.new()
	sheath.position = Vector3(-0.285, 0.105, -0.055)
	sheath.rotation_degrees = Vector3(-138, 6, 0)
	j["hips"].add_child(sheath)
	Gear.make(sheath, "scabbard")
	sheathed = Gear.make(sheath, "cutlass")
	(sheathed as MeshInstance3D).material_override = sword_mat
	gun_root = Node3D.new()
	gun_root.visible = false
	j["hand_r"].add_child(gun_root)
	_build_guns()
	set_shield("buckler")
	# The feather cape spreads from both arms while gliding.
	for side in [1.0, -1.0]:
		var w := Node3D.new()
		w.visible = false
		body_root.add_child(w)
		var wing := Gear.make(w, "glide_wing")
		wing.scale.x = side
		wings.append(w)
	dress_wing()


func dress_wing() -> void:
	## Feathers, or feathers and a good deal of moth.
	for w in wings:
		var cols: Dictionary = {15: Color(0.97, 0.91, 0.80), 13: Color(0.74, 0.40, 0.36), 14: Color(0.92, 0.74, 0.46)} if main.has_silk else {}
		People.paint(w.get_child(0).material_override, Gear.colors("glide_wing", cols))


func _build_guns() -> void:
	# Muzzle and fore-end grip, in the gun's own space (barrel along -z).
	var specs := {
		"Flintlock": ["flintlock", Vector3(0, 0.088, -0.47), null],
		"Crossbow": ["crossbow", Vector3(0, 0.083, -0.50), Vector3(0, 0.030, -0.235)],
		"Blunderbuss": ["blunderbuss", Vector3(0, 0.092, -0.60), Vector3(0, 0.040, -0.260)],
		"Gale Blaster": ["gale_blaster", Vector3(0, 0.098, -0.42), Vector3(-0.035, -0.060, 0.030)],
		"Rimelock": ["rimelock", Vector3(0, 0.092, -0.48), Vector3(0, 0.036, -0.235)],
		"Starburst": ["starburst", Vector3(0, 0.108, -0.40), Vector3(0, 0.030, -0.215)],
		"Burning Glass": ["burning_glass", Vector3(0, 0.085, -0.50), Vector3(0, 0.028, -0.200)],
	}
	for n in specs:
		var g := Node3D.new()
		g.visible = false
		gun_root.add_child(g)
		Gear.make(g, specs[n][0])
		g.set_meta("muzzle", specs[n][1])
		if specs[n][2] != null:
			g.set_meta("fore", specs[n][2])
		guns[n] = g
	var fan := Gear.make(guns["Gale Blaster"], "gale_fan")
	fan.position = Vector3(0, 0.098, 0.048)
	guns["Gale Blaster"].set_meta("fan", fan)


func show_gun(gun_name: String) -> void:
	for n in guns:
		guns[n].visible = n == gun_name


func muzzle_position() -> Vector3:
	if not aiming:
		return global_position + Vector3.UP * 1.3 + facing * 0.8
	var cur: String = main.weapons.current
	var m: Vector3 = guns[cur].get_meta("muzzle") if guns.has(cur) else Vector3(0, 0.09, -0.5)
	return gun_root.global_transform * m


func recoil() -> void:
	recoil_t = 0.18


const HAT_MODELS := {"Straw Hat": "hat_straw", "Sailor Cap": "hat_sailor", "Tricorn": "hat_tricorn",
	"Ember Circlet": "hat_ember", "Gale Crown": "hat_gale", "Paper Crown": "hat_gale",
	"Horned Helm": "hat_horned", "Wolf Hood": "hat_wolf", "Bo's Bowler": "hat_bowler", "Admiral's Bicorne": "hat_bicorne", "Diver's Helm": "hat_diver", "Loft's Flying Cap": "hat_flyer", "Woolly Hat": "hat_woolly", "Party Hat": "hat_party", "Judge's Wig": "hat_wig"}


const HAT_PAINT := {"Paper Crown": {8: Color(0.95, 0.90, 0.74), 3: Color(0.95, 0.90, 0.74), 9: Color(0.88, 0.20, 0.22), 5: Color(0.22, 0.52, 0.72), 11: Color(0.95, 0.90, 0.74)}}


func _wear_the_soot(delta: float) -> void:
	## Black all over, and smoking slightly.
	sooty = maxf(sooty - delta, 0.0)
	_paint_hero()
	if sooty > 0.0:
		var cols: Array = (rig.mat.get_shader_parameter("pal") as Array).duplicate()
		var k := 0.86 * smoothstep(0.0, 4.0, sooty)
		for i in cols.size():
			var c: Color = cols[i]
			cols[i] = Color(c.r, c.g, c.b).lerp(Color(0.09, 0.08, 0.09), k if i != 15 else 0.0)
			cols[i].a = c.a
		rig.mat.set_shader_parameter("pal", cols)
		if fmod(sooty, 0.5) < delta:
			main.spawn_burst(global_position + Vector3.UP * 1.9, Color(0.22, 0.20, 0.22), 2, 0.10)


func set_hat(hat_name: String) -> void:
	if hat_node != null:
		hat_node.queue_free()
		hat_node = null
	if head_node == null:
		return
	var on := HAT_MODELS.has(hat_name)
	if on:
		hat_node = Gear.make(head_node, HAT_MODELS[hat_name], HAT_PAINT.get(hat_name, {}))
		if hat_name in ["Ember Circlet", "Gale Crown", "Paper Crown"]:
			# Crowns sit over the hair rather than hiding it.
			hat_node.scale = People.HAT * 1.16
			hat_node.position = Vector3(0, -0.034, -0.002)
		elif hat_name in ["Horned Helm", "Wolf Hood", "Bo's Bowler", "Admiral's Bicorne", "Diver's Helm", "Loft's Flying Cap", "Woolly Hat", "Party Hat", "Judge's Wig"]:
			hat_node.scale = People.HAT * 1.12
			hat_node.position = Vector3(0, -0.028, -0.004)
		else:
			hat_node.scale = People.HAT * 1.05
			hat_node.position = Vector3(0, -0.012, 0)
	hatted = on
	_paint_hero()


func _paint_hero() -> void:
	# Under a hat the wind-blown crest gives way to a shorter cut.
	var look: Array = People.LOOKS["hero"]["colors"].duplicate()
	look[12].a = 0.0 if hatted else 1.0
	look[14].a = 1.0 if hatted else 0.0
	for k in COATS[coat_level]:
		look[k] = COATS[coat_level][k]
	var worn: Dictionary = main.Wardrobe.coat(main.outfit).get("colors", {})
	for k in worn:
		look[k] = worn[k]
	People.paint(rig.mat, look)


class Blaze extends RefCounted:
	var aflame := true
	var kind := "blaze"


var blaze := Blaze.new()


func _fire_ring() -> void:
	main.play_sfx("wind")
	for i in 9:
		var a := i * TAU / 9.0
		FX.muzzle(main, global_position + Vector3(cos(a), 0.12, sin(a)) * 2.9, Vector3(cos(a) * 0.5, 1.0, sin(a) * 0.5).normalized(), Color(1.0, 0.56, 0.2), 0.85, 0)


func _pose_chop(p: float) -> void:
	## Up and back while the weight comes round, then down all at once.
	var lands: float = Arms.of(arm).lands[combo - 1] / attack_len
	var up := smoothstep(0.0, lands * 0.8, p)
	var down := smoothstep(lands * 0.72, lands * 1.12, p)
	if blow_big:
		_set_goal("chest", Vector3(-0.05, -0.35, 0))
		_set_goal("arm_r", Vector3(1.5, -1.3, 0))
		_set_goal("arm_l", Vector3(1.3, 0.5, -0.2))
		visual.rotation.y += (1.0 - pow(1.0 - p, 3.0)) * TAU
		return
	var side := 0.0 if combo == 3 else (1.0 if combo == 1 else -1.0)
	_set_goal("chest", Vector3(lerpf(0.24 * up, -0.34, down), side * lerpf(-0.55 * up, 0.50, down), 0))
	_set_goal("head", Vector3(lerpf(-0.10, 0.22, down), side * lerpf(0.35 * up, -0.30, down), 0))
	_set_goal("arm_r", Vector3(lerpf(2.75 * up, 0.62, down), side * lerpf(-0.35, 0.50, down), 0.10))
	_set_goal("fore_r", Vector3(lerpf(0.75, 0.12, down), 0, 0))
	_set_goal("hand_r", Vector3(lerpf(0.10, -0.62, down), 0, 0))
	_set_goal("arm_l", Vector3(lerpf(2.45 * up, 0.55, down), 0.45, -0.05))
	_set_goal("fore_l", Vector3(lerpf(0.9, 0.35, down), 0, 0))


func _pose_thrust(p: float) -> void:
	## Drawn back along the hip, then the whole arm goes with it. The point stays level.
	var lands: float = Arms.of(arm).lands[combo - 1] / attack_len
	var out := smoothstep(lands * 0.35, lands * 1.05, p) * (1.0 - 0.55 * smoothstep(0.62, 1.0, p))
	var a := lerpf(-0.55, 1.42, out)
	var f := lerpf(1.75, 0.08, out)
	_set_goal("chest", Vector3(-0.10 - 0.16 * out, lerpf(-0.75, 0.62, out), 0))
	_set_goal("head", Vector3(0.10, lerpf(0.60, -0.52, out), 0))
	_set_goal("arm_r", Vector3(a, lerpf(0.0, -0.42, out), 0.12))
	_set_goal("fore_r", Vector3(f, 0, 0))
	_set_goal("hand_r", Vector3(0.92 - a - f, lerpf(0.55, -0.12, out), 0))
	_set_goal("arm_l", Vector3(lerpf(1.25, -0.55, out), 0, lerpf(-0.25, -0.75, out)))
	_set_goal("fore_l", Vector3(0.55, 0, 0))


func set_shield(model: String) -> void:
	for n in [shield_arm, shield_back]:
		if n != null:
			n.queue_free()
	shield_arm = Gear.make(j["hand_l"], model)
	shield_arm.position = Vector3(0.0, -0.03, 0.0)
	shield_arm.visible = false
	shield_back = Gear.make(j["chest"], model)
	shield_back.position = Vector3(0.0, 0.19, 0.225)
	shield_back.rotation.x = -PI / 2.0
	shield_back.scale = Vector3.ONE * 0.86


func set_coat(level: int) -> void:
	coat_level = level
	_paint_hero()


func set_blade(level: int) -> void:
	sword_level = level
	_paint_blade(false)


func _paint_blade(glowing: bool) -> void:
	var over := {}
	if glowing:
		over = {11: Color(0.75, 0.95, 1.0, 2.3), 15: Color(1.0, 1.0, 1.0, 2.6)}
	else:
		var b: Array = BLADES[sword_level]
		over = {11: b[0], 15: b[1], 9: b[2], 7: b[2].darkened(0.45)}
	for id in arm_mats:
		People.paint(arm_mats[id], Gear.colors(Arms.of(id).model, over))


func set_arm(id: String) -> void:
	arm = id
	for k in arm_nodes:
		arm_nodes[k].visible = k == id
	combo = 0
	combo_window = 0.0
	blow_in = -1.0


func blocks(from_dir: Vector3) -> bool:
	var d := Vector3(from_dir.x, 0, from_dir.z)
	if not blocking or d.length() < 0.01:
		return false
	return facing.dot(-d.normalized()) > (-0.25 if main.has_pane else 0.3)


func _physics_process(delta: float) -> void:
	invuln = maxf(invuln - delta, 0.0)
	if in_boat:
		_animate_helm(delta)
		return
	_read_buffers(delta)
	if grappling:
		_animate(delta, 0.0)
		return
	if cart != null:
		_in_cart(delta)
		return
	if countering > 0.0:
		_update_counter(delta)
		return
	slowed = maxf(slowed - delta, 0.0)
	attack_timer = maxf(attack_timer - delta, 0.0)
	combo_window = maxf(combo_window - delta, 0.0)
	if blow_in >= 0.0:
		if roll_timer > 0.0 or hurt_t > 0.2 or swimming:
			blow_in = -1.0
		else:
			blow_in -= delta
			if blow_in < 0.0:
				_land_blow(blow_big)
	knock = knock.move_toward(Vector3.ZERO, 30.0 * delta)

	var input := Vector2.ZERO
	if controls_enabled:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var yaw: float = cam_rig.yaw if cam_rig else 0.0
	var dir := Vector3(input.x, 0, input.y).rotated(Vector3.UP, yaw)
	if dir.length() > 1.0:
		dir = dir.normalized()

	var water_y: float = main.wave_height(global_position.x, global_position.z)
	var was_swimming := swimming
	diving = main.quiet != null and main.quiet.inside or main.reef.inside
	# Out of your depth is out of your depth, whatever your feet say.
	swimming = not diving and (global_position.y < water_y - 0.85 and not is_on_floor() or global_position.y < water_y - 1.35)
	stroke = maxf(stroke - delta, 0.0)
	if swimming and not was_swimming and velocity.y < -4.0:
		main.spawn_burst(Vector3(global_position.x, water_y, global_position.z), Color(0.9, 0.97, 1.0), 18, 0.2)
		main.play_sfx("splash")

	if roll_timer > 0.0:
		roll_timer -= delta
		var quick: float = ROLL_SPEED * (1.2 if main.renown.has("heels") else 1.0)
		velocity.x = roll_dir.x * quick
		velocity.z = roll_dir.z * quick
	elif swimming:
		var target: Vector3 = dir * SWIM_SPEED * (1.7 if main.has_fins else 1.0)
		velocity.x = move_toward(velocity.x, target.x, ACCEL * 0.5 * delta)
		velocity.z = move_toward(velocity.z, target.z, ACCEL * 0.5 * delta)
	else:
		var speed: float = WALK_SPEED * (0.6 if slowed > 0.0 else 1.0) * main.heights.legs() * (RIDE_PACE if riding else 1.0)
		var grip := 1.0
		speed *= main.stair.pace()
		if diving:
			speed *= 0.95 if main.has_fins else 0.70
			grip = 0.36
		if blocking:
			speed *= 0.35
		elif aiming:
			speed *= 0.45
		elif main.lock_target != null:
			speed *= 0.8
		if attack_timer > 0.0:
			speed *= 0.25
		if gliding and main.has_silk:
			grip = 0.0        # it goes on going
		var target := dir * speed
		if butt_t > 0.0:
			target = facing * 21.0
			grip = 3.0
		velocity.x = move_toward(velocity.x, target.x, ACCEL * grip * delta)
		velocity.z = move_toward(velocity.z, target.z, ACCEL * grip * delta)

	aiming = controls_enabled and Input.is_action_pressed("aim") and not swimming and roll_timer <= 0.0 \
		and not gliding and main.weapons.has_any() and input_lock <= 0.0
	blocking = controls_enabled and Input.is_action_pressed("shield") and not swimming and not riding \
		and roll_timer <= 0.0 and attack_timer <= 0.0 and not gliding and not aiming
	block_flash = maxf(block_flash - delta, 0.0)
	if blocking or aiming:
		var cam_fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		facing = _turn(facing, cam_fwd, clampf((22.0 if aiming else 10.0) * delta, 0.0, 1.0))
	elif main.lock_target != null and is_instance_valid(main.lock_target) and attack_timer <= 0.0 and roll_timer <= 0.0:
		var to_l: Vector3 = main.lock_target.global_position - global_position
		to_l.y = 0.0
		if to_l.length() > 0.3:
			facing = _turn(facing, to_l.normalized(), clampf(12.0 * delta, 0.0, 1.0))
	elif dir.length() > 0.1 and attack_timer <= 0.0 and roll_timer <= 0.0:
		facing = _turn(facing, dir.normalized(), clampf(14.0 * delta, 0.0, 1.0))

	if swimming:
		var float_y := water_y - 1.15
		velocity.y = lerpf(velocity.y, (float_y - global_position.y) * 6.0, clampf(8.0 * delta, 0.0, 1.0))
	elif diving:
		velocity.y = move_toward(velocity.y, -2.5, 7.0 * delta)
		if not main.reef.inside and global_position.y > main.quiet.ORIGIN.y + main.quiet.CEIL:
			velocity.y = minf(velocity.y, 0.0)
	elif not is_on_floor():
		velocity.y -= GRAVITY * delta
	if riding:
		_ride(delta)
	gliding = main.has_glider and controls_enabled and not riding and not swimming and not diving and not is_on_floor() and velocity.y < 0.0 \
		and roll_timer <= 0.0 and Input.is_action_pressed("jump")
	if gliding:
		velocity.y = maxf(velocity.y, -2.2 * main.heights.wings())
		var gtarget := dir * WALK_SPEED * 1.35
		velocity.x = move_toward(velocity.x, gtarget.x, ACCEL * 0.6 * delta)
		velocity.z = move_toward(velocity.z, gtarget.z, ACCEL * 0.6 * delta)

	input_lock = maxf(input_lock - delta, 0.0)
	if controls_enabled and input_lock <= 0.0:
		if diving and buf_jump > 0.0 and stroke <= 0.0 and roll_timer <= 0.0:
			# Kick upward, from the sea bed or from nothing.
			velocity.y = 5.4 if main.has_fins else 4.7
			stroke = 0.34
			buf_jump = 0.0
			coyote = 0.0
			main.play_sfx("swing")
		elif main.has_boots and buf_jump > 0.0 and coyote <= 0.0 and air_jumps > 0 and not is_on_floor() and not diving and not swimming and roll_timer <= 0.0:
			# The Gale Boots: one more, off nothing.
			air_jumps -= 1
			buf_jump = 0.0
			velocity.y = JUMP_VELOCITY * 0.96
			gliding = false
			main.play_sfx("wind")
			FX.shock_ring(main, global_position + Vector3.UP * 0.1, 0.9)
			main.spawn_burst(global_position + Vector3.UP * 0.1, Color(0.85, 0.97, 1.0), 12, 0.12)
		elif main.falls.second_wind and main.has_glider and buf_jump > 0.0 and coyote <= 0.0 and not flapped and not is_on_floor() and not diving and not swimming and not riding and roll_timer <= 0.0:
			# One good beat of the cape.
			flapped = true
			buf_jump = 0.0
			velocity.y = JUMP_VELOCITY * 1.12
			main.play_sfx("wind")
			main.play_sfx("swing")
			main.spawn_burst(global_position + Vector3.UP * 0.9, Color(0.95, 0.97, 1.0), 16, 0.12)
		elif buf_jump > 0.0 and coyote > 0.0 and roll_timer <= 0.0:
			velocity.y = JUMP_VELOCITY * (RIDE_JUMP if riding else 1.0)
			buf_jump = 0.0
			coyote = 0.0
			hop_t = 0.001
			gliding = false
		if buf_roll > 0.0 and roll_timer <= 0.0 and not swimming and (attack_timer <= 0.0 or attack_timer < attack_len * 0.55):
			# The blow has already landed, so a roll may cut the recovery short.
			attack_timer = 0.0
			buf_roll = 0.0
			get_down()
			roll_timer = ROLL_TIME
			main.renown.on_roll()
			roll_dir = dir.normalized() if dir.length() > 0.1 else facing
			facing = roll_dir
		if aiming:
			if Input.is_action_just_pressed("attack"):
				main.weapons.fire()
			buf_attack = 0.0
			charge = 0.0
		elif riding:
			charge = 0.0
			if buf_attack > 0.0 and butt_cool <= 0.0:
				buf_attack = 0.0
				butt_t = 0.36
				butt_cool = 1.0
				butted.clear()
				main.play_sfx("snarl")
		elif buf_attack > 0.0 and attack_timer <= 0.05 and roll_timer <= 0.0 and not swimming:
			buf_attack = 0.0
			_attack()
			charge = 0.0
		elif Input.is_action_pressed("attack") and buf_attack <= 0.0 and attack_timer <= 0.0 and roll_timer <= 0.0 and not swimming and not blocking:
			var was := charge
			charge += delta * (2.0 if main.renown.has("whirl") else 1.0)
			if was < CHARGE_TIME and charge >= CHARGE_TIME:
				_paint_blade(true)
				main.play_sfx("tick")
				main.spawn_burst(global_position + Vector3.UP * 1.0 + facing * 0.6, Color(0.7, 0.95, 1.0), 10, 0.08)
		if Input.is_action_just_released("attack") or not Input.is_action_pressed("attack") or swimming or roll_timer > 0.0:
			if charge >= CHARGE_TIME and Input.is_action_just_released("attack") and not swimming and roll_timer <= 0.0:
				_attack(true)
			if charge >= CHARGE_TIME:
				_paint_blade(false)
			charge = 0.0

	if hop_t > 0.0:
		# Letting go early makes a short hop, though never less than about a metre.
		hop_t += delta
		if velocity.y <= HOP_CUT:
			hop_t = 0.0
		elif hop_t > 0.07 and not Input.is_action_pressed("jump"):
			hop_t = 0.0
			velocity.y = HOP_CUT

	velocity.x += knock.x
	velocity.z += knock.z
	move_and_slide()
	velocity.x -= knock.x
	velocity.z -= knock.z

	if global_position.y < -30.0:
		main.player_died()

	_animate(delta, Vector2(velocity.x, velocity.z).length())


func _read_buffers(delta: float) -> void:
	coyote = COYOTE if is_on_floor() else maxf(coyote - delta, 0.0)
	if is_on_floor() or swimming:
		air_jumps = 1
		flapped = false
	if not controls_enabled or input_lock > 0.0 or grappling:
		clear_buffers()
		return
	buf_attack = BUF_ATTACK if Input.is_action_just_pressed("attack") else maxf(buf_attack - delta, 0.0)
	buf_roll = BUF_ROLL if Input.is_action_just_pressed("roll") else maxf(buf_roll - delta, 0.0)
	buf_jump = BUF_JUMP if Input.is_action_just_pressed("jump") else maxf(buf_jump - delta, 0.0)


func clear_buffers() -> void:
	buf_attack = 0.0
	buf_roll = 0.0
	buf_jump = 0.0


func get_up_on() -> void:
	riding = true
	butt_t = 0.0
	attack_timer = 0.0
	charge = 0.0
	steed = SteedScript.new()
	visual.add_child(steed)
	main.spawn_burst(global_position + Vector3.UP * 0.6, Color(0.86, 0.82, 0.72), 22, 0.2)
	cam_rig.distance = 11.5
	cam_rig.height = 2.6


func get_down() -> void:
	if not riding:
		return
	riding = false
	butt_t = 0.0
	if is_instance_valid(steed):
		steed.queue_free()
	steed = null
	body_root.position = Vector3.ZERO
	main.spawn_burst(global_position + Vector3.UP * 0.6, Color(0.86, 0.82, 0.72), 16, 0.18)
	if not in_boat:
		cam_rig.distance = 9.0
		cam_rig.height = 1.6


func _in_cart(delta: float) -> void:
	## The cart says where. You say what gets shot.
	velocity = Vector3.ZERO
	attack_timer = maxf(attack_timer - delta, 0.0)
	input_lock = maxf(input_lock - delta, 0.0)
	blocking = false
	gliding = false
	swimming = false
	aiming = controls_enabled and Input.is_action_pressed("aim") and main.weapons.has_any() and cart.lost <= 0.0
	var yaw: float = cam_rig.yaw
	var ahead: Vector3 = Vector3(-sin(yaw), 0, -cos(yaw)) if aiming else -cart.global_transform.basis.z * Vector3(1, 0, 1)
	facing = _turn(facing, ahead.normalized(), clampf(12.0 * delta, 0.0, 1.0))
	if aiming and Input.is_action_just_pressed("attack"):
		main.weapons.fire()
		buf_attack = 0.0
	charge = 0.0
	_animate(delta, 0.0)


func _ride(delta: float) -> void:
	butt_cool = maxf(butt_cool - delta, 0.0)
	if butt_t <= 0.0:
		return
	butt_t -= delta
	invuln = maxf(invuln, 0.12)
	for e in get_tree().get_nodes_in_group("hittable"):
		var d: Vector3 = e.global_position - global_position
		if butted.has(e) or absf(d.y) > 2.5 * e.size:
			continue
		d.y = 0.0
		if d.length() < 2.3 + e.size * 0.6 and (d.length() < 0.8 or facing.dot(d.normalized()) > 0.3):
			butted.append(e)
			main.might.strike(e, facing, 4.0 * main.renown.blade_mult(), "charged")
			if e.is_in_group("enemies"):
				main.play_sfx("boom")
				main.shake_camera(0.3)


func _attack(charged := false) -> void:
	if not charged and is_on_floor() and not swimming:
		var foe: Node3D = main.counter_target()
		if foe != null:
			_start_counter(foe)
			return
	combo = combo + 1 if combo_window > 0.0 and combo < 3 else 1
	if charged:
		combo = 3
	# Soft auto-aim: turn toward the nearest enemy roughly in front of us.
	var best: Node3D = null
	var a: Dictionary = Arms.of(arm)
	var best_d := maxf(5.0, a.reach[2] + 1.2)
	for e in get_tree().get_nodes_in_group("enemies"):
		var to_e: Vector3 = e.global_position - global_position
		to_e.y = 0.0
		var dist := to_e.length()
		if dist < best_d and dist > 0.01 and facing.dot(to_e / dist) > -0.2:
			best = e
			best_d = dist
	if best:
		var to_b := best.global_position - global_position
		to_b.y = 0.0
		facing = to_b.normalized()
	attack_len = a.time[combo - 1]
	attack_timer = attack_len
	combo_window = attack_len + 0.35
	if is_on_floor():
		var step: float = {"slash": 5.0, "chop": 3.0, "thrust": 4.0 if combo < 3 else 9.0}[a.style]
		velocity.x += facing.x * step
		velocity.z += facing.z * step
	if charged and a.style == "thrust":
		# Head down and straight through.
		knock = facing * 17.0
		invuln = maxf(invuln, 0.28)
	blow_big = charged
	blow_in = a.lands[combo - 1]
	if blow_in <= 0.0:
		blow_in = -1.0
		_land_blow(charged)
	else:
		_swoosh(combo, 1.0 if combo < 3 else (2.0 if charged else 1.38))


func _land_blow(charged: bool) -> void:
	var a: Dictionary = Arms.of(arm)
	var spin := combo == 3
	var reach: float = a.reach[combo - 1]
	var arc: float = a.arc[combo - 1]
	if charged:
		reach = a.big_reach
		arc = a.big_arc
		main.shake_camera(0.2)
		main.spawn_burst(global_position + Vector3.UP * 0.8, Color(1.0, 0.62, 0.24) if main.has_regulator else Color(0.75, 0.95, 1.0), 26, 0.12)
		if main.has_regulator:
			reach += 0.6
			_fire_ring()
	if main.renown.has("arm"):
		reach += 0.5
	var how := "charged" if charged else ("spin" if spin else "cut")
	var dmg: float = ((4.0 if main.has_regulator else 3.0) * a.heft if charged else a.power[combo - 1]) * main.renown.blade_mult() * main.homestead.edge() + main.stair.edge()
	var hit_any := false
	var grass := true
	var solid := false
	var kill := false
	# The Foreman's regulator sets a charged spin alight, and fire is fire: brambles, braziers and frozen mail all know it.
	if charged and main.has_regulator:
		main.hitting_shot = blaze
	main.might.weight = a.weight
	for e in get_tree().get_nodes_in_group("hittable"):
		var d: Vector3 = e.global_position - global_position
		if absf(d.y) > 2.5 * e.size:
			continue
		d.y = 0.0
		if d.length() > reach + e.size * 0.6:
			continue
		if d.length() < 0.6 or facing.dot(d.normalized()) > arc:
			var foe: bool = e.is_in_group("enemies")
			if foe and not e.has_meta("hp_max") and "health" in e:
				e.set_meta("hp_max", e.health)
			var had = e.health if foe and "health" in e else null
			main.might.strike(e, d.normalized() if d.length() > 0.01 else facing, dmg, how)
			hit_any = true
			grass = grass and e is TuftScript
			solid = solid or (not e is TuftScript and (had == null or e.health != had))
			kill = kill or (foe and "dead" in e and e.dead)
	main.hitting_shot = null
	main.might.weight = 1.0
	if not swimming and main.undergrowth.cut(global_position, facing, reach, arc):
		hit_any = true
	if a.style == "chop" and spin and not swimming:
		var at := global_position + facing * 1.9
		FX.shock_ring(main, at, 1.7)
		main.spawn_burst(at + Vector3.UP * 0.15, Color(0.75, 0.70, 0.60), 10, 0.14)
		main.shake_camera(0.22)
	for f in get_tree().get_nodes_in_group("projectiles"):
		var d: Vector3 = f.global_position - global_position - Vector3.UP * 0.9
		if d.length() < 2.8 and (spin or facing.dot(d.normalized()) > 0.0):
			var cam_dir: Vector3 = Vector3(-sin(cam_rig.yaw), 0, -cos(cam_rig.yaw))
			main.renown.count("reflect")
			f.reflect(facing if spin else facing.lerp(cam_dir, 0.3).normalized())
			hit_any = true
			grass = false
			solid = true
	var weight := "grass" if grass else "light"
	if kill:
		weight = "kill"
	if solid and charged:
		weight = "charged"
	elif solid and spin and not kill:
		weight = "spin"
	main.play_swing(hit_any, weight)
	if a.lands[combo - 1] <= 0.0:
		_swoosh(combo, 1.0 if not spin else (2.0 if charged else 1.38))


# ------------------------------------------------------------------ animation

func _set_goal(joint_name: String, e: Vector3) -> void:
	goal[joint_name] = Quaternion.from_euler(e)


func _blend(names: Array, mix: float) -> void:
	var k := smoothstep(0.0, 1.0, mix)
	for n in names:
		var to: Quaternion = goal[n]
		j[n].quaternion = to if k >= 1.0 else (pose_from[n] as Quaternion).slerp(to, k)


func _enter(names: Array) -> void:
	for n in names:
		pose_from[n] = j[n].quaternion


func _foot_low(thigh: float, shin: float) -> float:
	## How far a bent leg's sole hangs above the ground when the hips stay put.
	var f := thigh + shin
	return thigh_long + shin_long - thigh_long * cos(thigh) - shin_long * cos(f) - (0.15 * sin(-f) if f < 0.0 else 0.06 * sin(f))


func _enemy_near() -> bool:
	if main == null or main.state != "play":
		return false
	if main.lock_target != null:
		return true
	for e in get_tree().get_nodes_in_group("enemies"):
		if e is Node3D and e.global_position.distance_squared_to(global_position) < 110.0:
			return true
	return false


func _animate(delta: float, hspeed: float) -> void:
	idle_t += delta
	hurt_t = maxf(hurt_t - delta, 0.0)
	recoil_t = maxf(recoil_t - delta, 0.0)
	if health <= 0:
		_animate_down(delta)
		return
	if down_t > 0.0:
		_get_up()
	if trail_time > 0.0:
		trail_time -= delta
		var done := 1.0 - clampf(trail_time / trail_len, 0.0, 1.0)
		var q := clampf(done / 0.72, 0.0, 1.0)
		trail_mat.set_shader_parameter("prog", (1.0 - pow(1.0 - q, 3.0)) * 1.04)
		trail_mat.set_shader_parameter("fade", clampf((1.0 - done) * 2.6, 0.0, 1.0))
		if trail_time <= 0.0:
			trail.visible = false
	var grounded := is_on_floor()
	dust.emitting = grounded and hspeed > 5.5 and not swimming
	if riding:
		armed = 0.0
	var walk := clampf(hspeed / WALK_SPEED, 0.0, 1.0)
	stride += delta * (3.2 + hspeed * 1.32) if walk > 0.03 else 0.0
	if walk <= 0.03:
		stride = lerp_angle(stride, 0.0, clampf(8.0 * delta, 0.0, 1.0))
	if grounded and not was_grounded:
		land_t = clampf(-fall_speed / 14.0, 0.0, 1.0)
	was_grounded = grounded
	fall_speed = velocity.y
	land_t = move_toward(land_t, 0.0, delta * 4.5)
	if attack_timer > 0.0 or blocking or charge > 0.1 or (Engine.get_physics_frames() % 15 == 0 and _enemy_near()):
		armed = 3.0
	armed = maxf(armed - delta, 0.0)
	if swimming or gliding:
		armed = 0.0

	var yaw := atan2(-facing.x, -facing.z)
	turn_rate = lerpf(turn_rate, clampf(wrapf(yaw - last_yaw, -PI, PI) / maxf(delta, 0.001), -8.0, 8.0), clampf(10.0 * delta, 0.0, 1.0))
	last_yaw = yaw
	visual.rotation.y = yaw

	# Which way the feet travel compared with where the body faces.
	var go := Vector3(velocity.x, 0, velocity.z)
	go = go.normalized() if go.length() > 0.3 else facing
	var fwd := go.dot(facing)
	var side := go.dot(facing.cross(Vector3.UP))

	# Body: lean, crouch and tumble.
	var lean := -0.13 * walk * fwd
	var roll_lean := clampf(-turn_rate * 0.035 * walk, -0.18, 0.18)
	var lift := 0.0
	var mode := "ground"
	var s := sin(stride)
	var c := cos(stride)
	if sat_down:
		mode = "sat"
		_set_goal("hips", Vector3(0.10, 0, 0))
		_set_goal("leg_l", Vector3(1.42 + 0.03 * sin(idle_t * 1.1), 0, -0.10))
		_set_goal("leg_r", Vector3(1.36, 0, 0.12))
		_set_goal("shin_l", Vector3(-1.38 + 0.10 * sin(idle_t * 1.1), 0, 0))
		_set_goal("shin_r", Vector3(-1.30, 0, 0))
		lean = 0.06
	elif cart != null:
		mode = "cart"
		_set_goal("hips", Vector3(0.08, 0, 0))
		_set_goal("leg_l", Vector3(0.50 + 0.9 * cart.duck, 0, -0.14))
		_set_goal("leg_r", Vector3(0.30 + 0.9 * cart.duck, 0, 0.14))
		_set_goal("shin_l", Vector3(-0.80 - 1.1 * cart.duck, 0, 0))
		_set_goal("shin_r", Vector3(-0.60 - 1.1 * cart.duck, 0, 0))
		lean = -0.16 - 0.55 * cart.duck
	elif riding:
		mode = "ride"
		_set_goal("hips", Vector3(0.10, 0, 0))
		_set_goal("leg_l", Vector3(1.05, 0, -0.62))
		_set_goal("leg_r", Vector3(1.05, 0, 0.62))
		_set_goal("shin_l", Vector3(-1.35, 0, 0.30))
		_set_goal("shin_r", Vector3(-1.35, 0, -0.30))
		lean = -0.10 * walk - (0.30 if butt_t > 0.0 else 0.0)
	elif swimming:
		mode = "swim"
		var kick := idle_t * (6.5 + walk * 3.0)
		_set_goal("hips", Vector3.ZERO)
		_set_goal("leg_l", Vector3(sin(kick) * 0.42, 0, -0.10))
		_set_goal("leg_r", Vector3(-sin(kick) * 0.42, 0, 0.10))
		_set_goal("shin_l", Vector3(-0.35 - maxf(cos(kick), 0.0) * 0.5, 0, 0))
		_set_goal("shin_r", Vector3(-0.35 - maxf(-cos(kick), 0.0) * 0.5, 0, 0))
		lean = lerpf(-0.18, -1.02, walk)
	elif roll_timer > 0.0:
		mode = "roll"
		_set_goal("hips", Vector3.ZERO)
		for n in ["_l", "_r"]:
			_set_goal("leg" + n, Vector3(2.0, 0, 0))
			_set_goal("shin" + n, Vector3(-2.2, 0, 0))
	elif gliding:
		mode = "glide"
		_set_goal("hips", Vector3(-0.1, 0, 0))
		_set_goal("leg_l", Vector3(-0.12 + sin(idle_t * 2.0) * 0.05, 0, -0.06))
		_set_goal("leg_r", Vector3(-0.26 - sin(idle_t * 2.0) * 0.05, 0, 0.06))
		_set_goal("shin_l", Vector3(-0.35, 0, 0))
		_set_goal("shin_r", Vector3(-0.55, 0, 0))
		lean = lerpf(-0.45, -0.85, walk)
	elif not grounded:
		mode = "rise" if velocity.y > 0.0 else "fall"
		_set_goal("hips", Vector3.ZERO)
		if mode == "rise":
			_set_goal("leg_l", Vector3(1.05, 0, -0.05))
			_set_goal("shin_l", Vector3(-1.45, 0, 0))
			_set_goal("leg_r", Vector3(-0.30, 0, 0.05))
			_set_goal("shin_r", Vector3(-0.55, 0, 0))
		else:
			_set_goal("leg_l", Vector3(0.62, 0, -0.14))
			_set_goal("shin_l", Vector3(-0.75, 0, 0))
			_set_goal("leg_r", Vector3(-0.10, 0, 0.14))
			_set_goal("shin_r", Vector3(-0.62, 0, 0))
		lean = -0.08 if mode == "rise" else 0.04
	else:
		var a_l := 0.06 * walk
		var a_r := 0.06 * walk
		var k_l := -0.05
		var k_r := -0.05
		if blocking or aiming or (armed > 0.0 and walk < 0.05) or attack_timer > 0.0:
			# A fighting stance: left foot forward, knees soft.
			mode = "stance"
			var calm := 1.0 - walk
			var deep := 1.0 if attack_timer > 0.0 and combo < 3 else 0.55
			a_l += (0.50 * deep) * calm
			k_l += (-0.55 * deep) * calm
			a_r += (-0.42 * deep) * calm
			k_r += (-0.30 * deep) * calm
		if walk > 0.03:
			var amp := lerpf(0.42, 0.86, walk) * minf(walk * 3.0, 1.0)
			a_l += s * amp
			a_r -= s * amp
			k_l -= walk * (0.20 + 1.25 * maxf(c, 0.0))
			k_r -= walk * (0.20 + 1.25 * maxf(-c, 0.0))
		a_l += land_t * 0.55
		a_r += land_t * 0.35
		k_l -= land_t * 1.1
		k_r -= land_t * 0.95
		var out := 0.05 + 0.03 * (1.0 - walk)
		_set_goal("hips", Vector3(0, 0.14 * s * walk + (0.35 if mode == "stance" else 0.0) * (1.0 - walk), 0))
		_set_goal("leg_l", Vector3(a_l * absf(fwd) * (1.0 if fwd >= -0.2 else -1.0) if walk > 0.03 else a_l, 0, -out + side * s * 0.4 * walk))
		_set_goal("leg_r", Vector3(a_r * absf(fwd) * (1.0 if fwd >= -0.2 else -1.0) if walk > 0.03 else a_r, 0, out - side * s * 0.4 * walk))
		_set_goal("shin_l", Vector3(k_l, 0, 0))
		_set_goal("shin_r", Vector3(k_r, 0, 0))
		lift = 0.06 * walk * absf(c)
	if mode != low_mode:
		low_mode = mode
		low_mix = 0.0
		_enter(LOWER)
	low_mix = minf(low_mix + delta / 0.13, 1.0)
	_blend(LOWER, low_mix)

	var soft := clampf(14.0 * delta, 0.0, 1.0)
	if roll_timer > 0.0:
		var spin := 1.0 - roll_timer / ROLL_TIME
		var b := Basis(Vector3.RIGHT, -smoothstep(0.0, 1.0, spin) * TAU)
		body_root.transform = Transform3D(b, Vector3(0, 0.62, 0) + b * Vector3(0, -0.92, 0))
	else:
		var y := 0.0
		if grounded and not swimming:
			y = lift - minf(_foot_low(j["leg_l"].rotation.x, j["shin_l"].rotation.x), _foot_low(j["leg_r"].rotation.x, j["shin_r"].rotation.x))
		var up_vec := body_root.rotation
		if absf(up_vec.x) > 1.3:
			up_vec = Vector3.ZERO
		up_vec = up_vec.lerp(Vector3(lean, 0, roll_lean), soft)
		body_root.rotation = up_vec
		# Swimming and gliding pivot round the chest so the head keeps its place.
		var pivot := 1.15 if swimming or gliding else 0.0
		var off := Vector3(0, pivot, 0) - Basis.from_euler(up_vec) * Vector3(0, pivot, 0)
		body_root.position = body_root.position.lerp(off + Vector3(0, y + (0.05 + sin(idle_t * 2.6) * 0.04 if swimming else 0.0), 0), 1.0 if grounded and low_mix >= 1.0 else soft)

	if sat_down:
		body_root.position = Vector3(0, -0.24, 0.0)
	if cart != null:
		body_root.position = Vector3(0, -0.10 - 0.52 * cart.duck, 0)
	if riding:
		body_root.position = Vector3(0, SADDLE + steed.bob(), 0.12)
		steed.ride(delta, hspeed, grounded, butt_t > 0.0)
	_animate_upper(delta, 0.0 if riding else walk, s, c)
	_swing_cloth(delta, walk)

	shield_arm.visible = blocking
	shield_back.visible = not blocking and not gliding
	var in_hand := (armed > 0.0 or attack_timer > 0.0) and not aiming and not swimming and not gliding
	sword_node.visible = in_hand
	sheathed.visible = not in_hand or arm != "Cutlass"
	for id in slung:
		slung[id].visible = id == arm and not in_hand and not gliding
	gun_root.visible = aiming
	for w in wings:
		w.visible = gliding
	# Blink while invulnerable after getting hit.
	visual.visible = (invuln <= 0.0 or fmod(invuln, 0.16) > 0.08) and not (cam_rig and cam_rig.zoom > 0.2)
	rig.mat.set_shader_parameter("flash", Color(1.0, 0.35, 0.25, clampf(hurt_t * 2.0, 0.0, 0.7)))
	if sooty > 0.0:
		_wear_the_soot(delta)
	stern = move_toward(stern, 1.0 if in_hand or aiming else 0.0, delta * 4.0)
	rig.mat.set_shader_parameter("brow_shape", Vector4(0.0370 - 0.0065 * stern, 0.42 * stern, 0.0058, 0.0310))
	rig.mat.set_shader_parameter("lid", Vector2(0.12 + 0.08 * stern, 0.32 * stern))
	rig.mat.set_shader_parameter("squint", 1.0 if hurt_t > 0.12 else 0.0)
	if is_visible_in_tree():
		rig.pose()


func _animate_down(delta: float) -> void:
	## Knocked out: over backwards, a small bounce, then flat out with arms wide.
	if down_t <= 0.0:
		_enter(LOWER)
		_enter(UPPER)
		low_mode = "down"
		up_mode = "down"
		trail.visible = false
		trail_time = 0.0
		roll_timer = 0.0
		attack_timer = 0.0
		if charge >= CHARGE_TIME:
			_paint_blade(false)
		charge = 0.0
		sword_node.visible = false
		sheathed.visible = true
		gun_root.visible = false
		shield_arm.visible = false
		shield_back.visible = false
		dust.emitting = false
		for w in wings:
			w.visible = false
		if dizzy == null:
			dizzy = Node3D.new()
			visual.add_child(dizzy)
			for k in 3:
				var a := k * TAU / 3.0
				Toon.add(dizzy, Toon.sphere(0.075, 8, 4), Color(1.0, 0.92, 0.4), Vector3(cos(a) * 0.34, 0, sin(a) * 0.34))
	var before := down_t
	down_t += delta
	var landed := 0.38
	if before < landed and down_t >= landed and is_on_floor():
		main.spawn_burst(global_position + facing * -0.7 + Vector3.UP * 0.15, Color(0.88, 0.84, 0.72), 14, 0.16)
	var f := clampf(down_t / landed, 0.0, 1.0)
	var fall := f * f
	if down_t > landed:
		var b := clampf((down_t - landed) / 0.3, 0.0, 1.0)
		fall = 1.0 - sin(b * PI) * 0.085 * (1.0 - b * 0.3)
	visual.rotation.y = atan2(-facing.x, -facing.z)
	visual.visible = true
	var float_up := sin(idle_t * 2.0) * 0.05 + 0.75 if swimming else 0.0
	body_root.rotation = Vector3(1.50 * fall, 0, 0)
	body_root.position = Vector3(0, 0.20 * fall + float_up, -0.75 * fall)
	var breath := sin(idle_t * 1.3)
	_set_goal("hips", Vector3(0.05, 0, 0))
	_set_goal("chest", Vector3(0.10 + 0.03 * breath, 0, 0))
	_set_goal("head", Vector3(0.12, 0.45 * smoothstep(0.3, 0.7, down_t), 0.0))
	_set_goal("arm_l", Vector3(0.10, 0, -1.25))
	_set_goal("arm_r", Vector3(0.25, 0, 1.75))
	_set_goal("fore_l", Vector3(0.35, 0, 0))
	_set_goal("fore_r", Vector3(0.75, 0, 0))
	_set_goal("hand_l", Vector3.ZERO)
	_set_goal("hand_r", Vector3.ZERO)
	_set_goal("leg_l", Vector3(0.50 * (1.0 - fall) + 0.05, 0, -0.24))
	_set_goal("leg_r", Vector3(0.95 * (1.0 - fall) + 0.55, 0, 0.12))
	_set_goal("shin_l", Vector3(-0.15, 0, 0))
	_set_goal("shin_r", Vector3(-1.05, 0, 0))
	var mix := clampf(down_t / 0.3, 0.0, 1.0)
	_blend(LOWER, mix)
	_blend(UPPER, mix)
	_swing_cloth(delta, 0.0)
	dizzy.visible = f >= 1.0
	dizzy.position = Vector3(0, 0.85 + float_up + 0.03 * sin(idle_t * 3.0), 0.75)
	dizzy.rotation = Vector3(0.12 * sin(idle_t * 2.2), idle_t * 4.0, 0.12 * cos(idle_t * 2.2))
	rig.mat.set_shader_parameter("flash", Color(1.0, 0.35, 0.25, clampf(hurt_t * 2.0, 0.0, 0.7)))
	rig.mat.set_shader_parameter("squint", 1.0)
	if is_visible_in_tree():
		rig.pose()


func _get_up() -> void:
	down_t = 0.0
	dizzy.visible = false
	body_root.transform = Transform3D.IDENTITY
	low_mode = ""
	up_mode = ""


func _animate_upper(delta: float, walk: float, s: float, _c: float) -> void:
	var breath := sin(idle_t * 1.7)
	var mode := "free"
	_set_goal("chest", Vector3(-0.02 * breath * (1.0 - walk), -0.22 * s * walk, 0))
	_set_goal("head", Vector3(0.05 * walk, 0.16 * s * walk, 0))
	_set_goal("arm_l", Vector3(-0.88 * s * walk + 0.02 * breath, 0, -0.16 - 0.05 * walk))
	_set_goal("fore_l", Vector3(0.22 + 0.92 * walk, 0, 0))
	_set_goal("hand_l", Vector3.ZERO)
	_set_goal("arm_r", Vector3(0.88 * s * walk + 0.02 * breath, 0, 0.16 + 0.05 * walk))
	_set_goal("fore_r", Vector3(0.22 + 0.92 * walk, 0, 0))
	_set_goal("hand_r", Vector3.ZERO)
	if roll_timer > 0.0:
		mode = "roll"
		_set_goal("chest", Vector3(-0.7, 0, 0))
		_set_goal("head", Vector3(-0.6, 0, 0))
		for n in ["_l", "_r"]:
			_set_goal("arm" + n, Vector3(1.3, 0, 0.2 if n == "_l" else -0.2))
			_set_goal("fore" + n, Vector3(1.2, 0, 0))
	elif swimming:
		mode = "swim"
		var st := idle_t * (2.4 + 2.2 * walk)
		var pull := sin(st)
		_set_goal("chest", Vector3(0.08, 0, 0.06 * pull))
		_set_goal("head", Vector3(lerpf(0.1, 0.75, walk), 0, 0))
		var up := lerpf(1.0, 2.3, walk)
		_set_goal("arm_l", Vector3(up + pull * 0.45, 0, -0.45 - 0.35 * cos(st)))
		_set_goal("arm_r", Vector3(up + pull * 0.45, 0, 0.45 + 0.35 * cos(st)))
		_set_goal("fore_l", Vector3(0.5 - 0.35 * pull, 0, 0))
		_set_goal("fore_r", Vector3(0.5 - 0.35 * pull, 0, 0))
	elif gliding:
		mode = "glide"
		var flap := sin(idle_t * 1.5) * 0.07
		_set_goal("chest", Vector3(0.12, 0, 0))
		_set_goal("head", Vector3(0.55, 0, 0))
		_set_goal("arm_l", Vector3(0.05, 0, -1.50 + flap))
		_set_goal("arm_r", Vector3(0.05, 0, 1.50 - flap))
		_set_goal("fore_l", Vector3(0.06, 0, 0))
		_set_goal("fore_r", Vector3(0.06, 0, 0))
	elif attack_timer > 0.0:
		var style: String = Arms.of(arm).style
		mode = "%s%d" % [style, combo]
		var p := 1.0 - attack_timer / attack_len
		var e := 1.0 - pow(1.0 - p, 3.0)
		_set_goal("fore_r", Vector3(0.16, 0, 0))
		_set_goal("hand_r", Vector3(-0.72, 0, 0))
		_set_goal("arm_l", Vector3(-0.5, 0, -0.55))
		_set_goal("fore_l", Vector3(0.9, 0, 0))
		if style == "chop":
			_pose_chop(p)
		elif style == "thrust":
			_pose_thrust(p)
		else: match combo:
			1:
				_set_goal("chest", Vector3(-0.08, lerpf(-0.75, 0.55, e), 0))
				_set_goal("head", Vector3(0, lerpf(0.5, -0.45, e), 0))
				_set_goal("arm_r", Vector3(1.45, lerpf(-1.15, 1.0, e), 0))
			2:
				_set_goal("chest", Vector3(-0.08, lerpf(0.6, -0.7, e), 0))
				_set_goal("head", Vector3(0, lerpf(-0.45, 0.45, e), 0))
				_set_goal("arm_r", Vector3(1.45, lerpf(1.0, -1.35, e), 0))
			_:
				_set_goal("chest", Vector3(-0.05, -0.35, 0))
				_set_goal("arm_r", Vector3(1.5, -1.3, 0))
				_set_goal("arm_l", Vector3(0.2, 0, -1.2))
				visual.rotation.y += e * TAU
	elif blocking:
		mode = "block"
		var kick := block_flash * 1.6
		_set_goal("chest", Vector3(-0.04 + kick * 0.2, -0.28, 0))
		_set_goal("head", Vector3(0.0, 0.24, 0))
		_set_goal("arm_r", Vector3(-0.15, 0, 0.42))
		_set_goal("fore_r", Vector3(1.25, 0, 0))
		_set_goal("hand_r", Vector3(-0.35, 0, 0))
	elif aiming:
		mode = "aim"
	elif countering > 0.0 or grappling:
		mode = "leap"
		_set_goal("chest", Vector3(-0.2, 0, 0))
		_set_goal("arm_r", Vector3(2.3, 0, 0.3) if grappling else Vector3(1.4, -0.9, 0))
		_set_goal("fore_r", Vector3(0.15, 0, 0))
		_set_goal("arm_l", Vector3(-0.3, 0, -0.7))
	elif not is_on_floor():
		mode = "air_up" if velocity.y > 0.0 else "air_down"
		var flail := sin(idle_t * 9.0) * 0.12 * clampf(-velocity.y / 12.0, 0.0, 1.0)
		var open := 0.75 if velocity.y > 0.0 else 1.25
		_set_goal("arm_l", Vector3(0.45, 0, -open + flail))
		_set_goal("arm_r", Vector3(0.45 if armed <= 0.0 else 0.1, 0, open + flail))
		_set_goal("fore_l", Vector3(0.5, 0, 0))
		_set_goal("fore_r", Vector3(0.5, 0, 0))
	elif armed > 0.0:
		mode = "armed"
		_set_goal("chest", Vector3(-0.03 - 0.02 * breath * (1.0 - walk), -0.18 * s * walk - 0.20 * (1.0 - walk), 0))
		_set_goal("head", Vector3(0, 0.12 * s * walk + 0.16 * (1.0 - walk), 0))
		_set_goal("arm_r", Vector3(0.10 + s * 0.35 * walk + 0.03 * breath, 0, 0.34))
		_set_goal("fore_r", Vector3(0.85 + 0.15 * walk, 0, 0))
		_set_goal("hand_r", Vector3(-0.10, 0, 0))
		_set_goal("arm_l", Vector3(0.28 * (1.0 - walk) - 0.75 * s * walk, 0, -0.34))
		_set_goal("fore_l", Vector3(0.95, 0, 0))
	else:
		# At ease: look about now and then.
		var look := sin(idle_t * 0.37) * sin(idle_t * 0.23 + 1.0)
		_set_goal("head", Vector3(0.05 * walk + 0.03 * breath, 0.16 * s * walk + 0.55 * smoothstep(0.35, 0.8, absf(look)) * signf(look) * (1.0 - walk), 0))
	if hurt_t > 0.1:
		mode = "hurt"
		_set_goal("chest", Vector3(0.35, 0, 0))
		_set_goal("head", Vector3(-0.35, 0.2, 0))
		_set_goal("arm_l", Vector3(0.9, 0, -0.9))
		_set_goal("arm_r", Vector3(0.7, 0, 0.9))
	if mode != up_mode:
		up_mode = mode
		up_mix = 0.0
		_enter(UPPER)
	var fast: bool = mode.begins_with("slash") or mode == "block" or mode == "hurt"
	up_mix = minf(up_mix + delta / (0.055 if fast else 0.12), 1.0)
	_blend(["chest", "head"], up_mix)
	if mode == "block":
		var hold: Array = rig.reach("l", Vector3(-0.055, 0.17, -0.44 + block_flash * 0.35), Vector3(1.0, -0.5, 0.1))
		goal["arm_l"] = hold[0]
		goal["fore_l"] = hold[1]
	elif mode == "aim":
		_aim_goals()
	_blend(["arm_l", "arm_r", "fore_l", "fore_r"], up_mix)
	if mode == "block":
		# Keep the buckler square to whatever is coming.
		var face_dir := Basis(Vector3.UP, visual.rotation.y) * Basis(Vector3.RIGHT, PI * 0.5 + block_flash)
		goal["hand_l"] = (j["fore_l"].global_basis.orthonormalized().transposed() * face_dir).get_rotation_quaternion()
	elif mode == "aim":
		var g := _aim_basis()
		goal["hand_r"] = (j["fore_r"].global_basis.orthonormalized().transposed() * g * Basis(Vector3.RIGHT, PI * 0.5)).get_rotation_quaternion()
		if guns[main.weapons.current].has_meta("fore"):
			goal["hand_l"] = (j["fore_l"].global_basis.orthonormalized().transposed() * g * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, -0.7)).get_rotation_quaternion()
	_blend(["hand_l", "hand_r"], up_mix)
	if mode == "aim":
		gun_root.global_basis = _aim_basis()
		var fan = guns[main.weapons.current].get_meta("fan", null)
		if fan != null:
			fan.rotation.z += delta * (4.0 + recoil_t * 160.0)
	if gliding:
		for i in 2:
			var n: String = ["r", "l"][i]
			var out_dir: Vector3 = (j["hand_" + n].global_position - j["arm_" + n].global_position).normalized()
			var back := (Vector3.UP * 0.10 - facing).normalized()
			var x_dir := out_dir if i == 0 else -out_dir
			back = (back - x_dir * back.dot(x_dir)).normalized()
			wings[i].global_transform = Transform3D(Basis(x_dir, back.cross(x_dir), back), j["arm_" + n].global_position + Vector3.UP * 0.05)


func _aim_basis() -> Basis:
	var pitch: float = cam_rig.pitch if cam_rig else 0.0
	return Basis(Vector3.UP, visual.rotation.y) * Basis(Vector3.RIGHT, pitch + recoil_t * 2.0)


func _aim_goals() -> void:
	## Right hand on the grip along the line of sight; left hand on the fore-end.
	var g := _aim_basis()
	var two: bool = guns[main.weapons.current].has_meta("fore")
	var eye := body_root.global_transform * Vector3(0.10, 1.30, 0.0)
	_set_goal("chest", Vector3(0, -0.42 if two else 0.12, 0))
	_set_goal("head", Vector3(clampf(cam_rig.pitch if cam_rig else 0.0, -0.6, 0.5) * 0.7, 0.42 if two else -0.10, 0.0))
	var grip := eye + g * (Vector3(0.06, -0.03, -0.30 + recoil_t * 0.5) if two else Vector3(0.10, 0.02, -0.46 + recoil_t * 0.6))
	var r: Array = rig.reach("r", rig.to_parent("arm_r", grip), Vector3(1.0, -0.8, 0.2))
	goal["arm_r"] = r[0]
	goal["fore_r"] = r[1]
	if two:
		var fore: Vector3 = guns[main.weapons.current].get_meta("fore")
		var l: Array = rig.reach("l", rig.to_parent("arm_l", grip + g * (fore + Vector3(-0.02, -0.035, 0.0))), Vector3(0.7, -1.0, 0.0))
		goal["arm_l"] = l[0]
		goal["fore_l"] = l[1]
	else:
		_set_goal("arm_l", Vector3(-0.25, 0, -0.35))
		_set_goal("fore_l", Vector3(1.25, 0, 0))


func _swing_cloth(delta: float, walk: float) -> void:
	## Coat tails and bandana lag behind the body on light springs.
	var gust := sin(idle_t * 3.1) * 0.05 + sin(idle_t * 7.7) * 0.025
	var rise := clampf(-velocity.y * 0.055, -0.3, 1.0) if not is_on_floor() and not swimming else 0.0
	var tail_to := Vector2(-0.10 - 0.62 * walk - maxf(rise, 0.0) * 0.9 + gust * (0.4 + walk), clampf(turn_rate * 0.07, -0.45, 0.45))
	var knot_to := Vector2(-0.12 - 0.95 * walk - maxf(rise, 0.0) * 1.3 + gust * (0.8 + 2.0 * walk), clampf(turn_rate * 0.12, -0.8, 0.8) + gust)
	var dt := minf(delta, 0.03)
	tail_v += ((tail_to - tail_a) * 95.0 - tail_v * 9.0) * dt
	tail_a += tail_v * dt
	knot_v += ((knot_to - knot_a) * 70.0 - knot_v * 6.0) * dt
	knot_a += knot_v * dt
	j["tail"].rotation = Vector3(tail_a.x + 0.05 * sin(stride * 2.0) * walk, 0, tail_a.y)
	j["knot"].rotation = Vector3(knot_a.x, 0, knot_a.y)


func take_helm() -> void:
	## Step up to the wheel (called when boarding the boat).
	visual.rotation = Vector3.ZERO
	visual.visible = true
	facing = Vector3(0, 0, -1)
	body_root.transform = Transform3D.IDENTITY
	for n in ["blocking", "aiming", "gliding", "swimming"]:
		set(n, false)
	clear_buffers()
	coyote = 0.0
	hop_t = 0.0
	attack_timer = 0.0
	roll_timer = 0.0
	recoil_t = 0.0
	armed = 0.0
	trail.visible = false
	dust.emitting = false
	low_mode = "helm"
	up_mode = "helm"
	low_mix = 1.0
	up_mix = 1.0
	shield_arm.visible = false
	shield_back.visible = true
	sword_node.visible = false
	sheathed.visible = true
	gun_root.visible = false
	for w in wings:
		w.visible = false
	_animate_helm(0.0)


func _animate_helm(delta: float) -> void:
	idle_t += delta
	var boat: Node3D = main.boat
	if boat == null or boat.wheel == null:
		return
	helm = lerpf(helm, boat.rudder, clampf(6.0 * delta, 0.0, 1.0))
	var pace := clampf(absf(boat.speed) / 14.0, 0.0, 1.0)
	var breath := sin(idle_t * 1.7)
	# Braced on both feet, leaning into the turn against the roll of the deck.
	var tilt: float = clampf(boat.visual.rotation.z, -0.35, 0.35)
	body_root.rotation = Vector3(-0.05 - 0.05 * pace, 0, -tilt * 0.6 - helm * 0.05)
	_set_goal("hips", Vector3(0, 0.25, 0))
	_set_goal("leg_l", Vector3(0.30, 0, -0.16 + tilt * 0.4))
	_set_goal("leg_r", Vector3(-0.20, 0, 0.16 + tilt * 0.4))
	_set_goal("shin_l", Vector3(-0.38, 0, 0))
	_set_goal("shin_r", Vector3(-0.24, 0, 0))
	_blend(LOWER, 1.0)
	body_root.position = Vector3(0, -minf(_foot_low(0.30, -0.38), _foot_low(-0.20, -0.24)), 0)
	_set_goal("chest", Vector3(-0.06 - 0.02 * breath, -0.25 - helm * 0.12, 0))
	_set_goal("head", Vector3(0.08, 0.05 - helm * 0.42 + sin(idle_t * 0.41) * 0.12, 0))
	_blend(["chest", "head"], 1.0)
	var hub: Vector3 = boat.wheel.global_position
	var b: Basis = boat.visual.global_basis.orthonormalized()
	for n in ["l", "r"]:
		var a := (0.92 if n == "r" else -0.92) + helm * 0.55
		var at := hub + b * Vector3(sin(a) * 0.44, cos(a) * 0.44, 0.035)
		var r: Array = rig.reach(n, rig.to_parent("arm_" + n, at), Vector3(0.8, -1.0, 0.2))
		goal["arm_" + n] = r[0]
		goal["fore_" + n] = r[1]
	_set_goal("hand_l", Vector3(-0.35, 0, 0))
	_set_goal("hand_r", Vector3(-0.35, 0, 0))
	_blend(["arm_l", "arm_r", "fore_l", "fore_r", "hand_l", "hand_r"], 1.0)
	var gust := sin(idle_t * 5.3) * 0.10 + sin(idle_t * 8.9 + 1.0) * 0.06
	j["tail"].rotation = Vector3(-0.12 - 0.35 * pace + gust * (0.3 + pace), 0, gust * 0.3 - tilt)
	j["knot"].rotation = Vector3(-0.25 - 0.95 * pace + gust * (0.6 + 1.4 * pace), sin(idle_t * 3.7) * 0.15, sin(idle_t * 4.3) * 0.12)
	stern = move_toward(stern, 0.0, delta * 4.0)
	rig.mat.set_shader_parameter("brow_shape", Vector4(0.0370, 0.0, 0.0058, 0.0310))
	rig.mat.set_shader_parameter("lid", Vector2(0.12, 0.0))
	rig.mat.set_shader_parameter("flash", Color(0, 0, 0, 0))
	rig.mat.set_shader_parameter("squint", 0.0)
	if is_visible_in_tree():
		rig.pose()


func take_damage(amount: int, from_dir: Vector3, unblockable := false) -> bool:
	if invuln > 0.0 or roll_timer > 0.0 or in_boat or health <= 0:
		return false
	if not unblockable and blocks(from_dir):
		knock = Vector3(from_dir.x, 0, from_dir.z).normalized() * 6.0
		invuln = 0.0
		block_flash = 0.25
		main.play_sfx("clang")
		main.spawn_burst(global_position + Vector3.UP * 1.0 + facing * 0.7, Color(1.0, 0.95, 0.6), 12, 0.12)
		main.shake_camera(0.15)
		main.renown.on_block()
		return true
	if main.stair.glance():
		invuln = 0.6
		main.play_sfx("clang")
		return false
	health = maxi(health - main.might.soak(amount, from_dir), 0)
	invuln = 1.2
	hurt_t = 0.45
	knock = from_dir.normalized() * (4.5 if main.trials.steady() else 9.0)
	velocity.y = 5.0
	hop_t = 0.0
	main.on_player_hurt(from_dir)
	if health <= 0 and Vector2(from_dir.x, from_dir.z).length() > 0.01:
		facing = -Vector3(from_dir.x, 0, from_dir.z).normalized()
	if health <= 0:
		main.player_died()
	return false


func heal(amount: int) -> void:
	health = mini(health + amount, max_health)


func respawn(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	knock = Vector3.ZERO
	health = max_health
	invuln = 1.5
	roll_timer = 0.0
	attack_timer = 0.0
	clear_buffers()
	coyote = 0.0
	hop_t = 0.0


func _turn(from: Vector3, to: Vector3, w: float) -> Vector3:
	if from.length_squared() < 0.0001 or to.length_squared() < 0.0001:
		return to.normalized() if to.length_squared() > 0.0001 else from
	if from.dot(to) > 0.9995:
		return to.normalized()
	if from.dot(to) < -0.999:
		from = from.rotated(Vector3.UP, 0.15)
	return from.slerp(to, w).normalized()


func _start_counter(e: Node3D) -> void:
	counter_foe = e
	countering = COUNTER_TIME
	invuln = maxf(invuln, COUNTER_TIME + 0.3)
	input_lock = COUNTER_TIME + 0.1
	attack_timer = 0.0
	counter_from = global_position
	var ef = e.get("face")
	if ef == null:
		ef = e.get("facing")
	var efv: Vector3 = ef if ef is Vector3 else (e.global_position - global_position)
	efv.y = 0.0
	if efv.length() < 0.01:
		efv = -facing
	efv = efv.normalized()
	var sz: float = float(e.get("size")) if e.get("size") != null else 1.0
	var behind: Vector3 = e.global_position - efv * (1.4 + sz * 0.8)
	behind.y = e.global_position.y
	var from_c: Vector3 = e.global_position + Vector3.UP
	var space := get_world_3d().direct_space_state
	var blocked := space.intersect_ray(PhysicsRayQueryParameters3D.create(from_c, behind + Vector3.UP, 1))
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(behind + Vector3.UP, behind + Vector3.DOWN * 2.5, 1))
	if not blocked.is_empty() or ground.is_empty():
		behind = global_position
	else:
		behind.y = ground.position.y
	counter_to = behind
	var across := counter_to - counter_from
	across.y = 0.0
	counter_side = across.cross(Vector3.UP).normalized() * minf(across.length() * 0.45, 2.0) if across.length() > 0.1 else Vector3.ZERO
	if counter_side != Vector3.ZERO:
		var mid: Vector3 = (counter_from + counter_to) * 0.5 + Vector3.UP
		if not space.intersect_ray(PhysicsRayQueryParameters3D.create(mid, mid + counter_side * 1.2, 1)).is_empty():
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(mid, mid - counter_side * 1.2, 1)).is_empty():
				counter_side = -counter_side
			else:
				counter_side = Vector3.ZERO
	main.play_sfx("whirr")
	main.hud.flash(Color(1, 1, 1, 0.25), 0.15)


func _update_counter(delta: float) -> void:
	countering -= delta
	var f := clampf(1.0 - countering / COUNTER_TIME, 0.0, 1.0)
	var pos := counter_from.lerp(counter_to, f) + counter_side * sin(f * PI) + Vector3.UP * sin(f * PI) * 1.1
	velocity = Vector3.ZERO
	global_position = pos
	visual.rotation.y += delta * 28.0
	var e := counter_foe
	if is_instance_valid(e):
		var to_e: Vector3 = e.global_position - global_position
		to_e.y = 0.0
		if to_e.length() > 0.1:
			facing = to_e.normalized()
	if countering <= 0.0:
		global_position = counter_to
		combo = 3
		_swoosh(3, 1.38)
		if is_instance_valid(e) and not e.get("dead"):
			var d: Vector3 = e.global_position - global_position
			d.y = 0.0
			var dir: Vector3 = d.normalized() if d.length() > 0.01 else facing
			main.might.strike(e, dir, 4.0, "counter")
			main.play_sfx("hit")
			main.shake_camera(0.3)
			main.renown.on_counter()
			main.spawn_burst(e.global_position + Vector3.UP * 1.0, Color(1.0, 0.95, 0.6), 24, 0.14)
		counter_foe = null
		_animate(delta, 0.0)
