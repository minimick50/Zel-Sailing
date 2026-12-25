extends Node3D
## The Quiet. A town that went under in one night; you go down in Toby Quayle's
## copper bell. Air runs out, powder won't light, and nothing here likes noise.
## Ring the three lost handbells to open the churchyard. Then mind the church.

const Toon = preload("res://scripts/toon.gd")
const Join = preload("res://scripts/join.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const Kit = preload("res://scripts/dungeonkit.gd")
const FX = preload("res://scripts/fx.gd")
const Fighter = preload("res://scripts/fighter.gd")
const BellScript = preload("res://scripts/quiet_bell.gd")
const JellyScript = preload("res://scripts/jelly.gd")
const MorayScript = preload("res://scripts/moray.gd")
const SextonScript = preload("res://scripts/sexton.gd")
const ClamScript = preload("res://scripts/clam.gd")

const ORIGIN := Vector3(700, 300, 1800)
const KETTLE := Vector3(-218, 0, -152)
const YARD := Vector3(0, 0, -82)
const YARD_R := 18.0
const AIR_MAX := 55.0
const CEIL := 11.0
const FOG := Color(0.035, 0.215, 0.27)
const PAINT := {0: Color(0.44, 0.52, 0.50), 1: Color(0.26, 0.33, 0.35), 2: Color(0.22, 0.44, 0.30), 4: Color(0.22, 0.19, 0.17), 5: Color(1.0, 0.72, 0.34, 1.9), 6: Color(0.30, 0.56, 0.30), 8: Color(0.80, 0.52, 0.32),
	9: Color(0.18, 0.33, 0.40), 11: Color(0.20, 0.24, 0.27), 12: Color(0.86, 0.80, 0.72), 13: Color(0.74, 0.66, 0.36), 14: Color(0.86, 0.42, 0.40), 15: Color(0.72, 0.76, 0.72)}
# model, x, z, faces +x (1) or -x (-1)
const HOUSES := [["quiet_house_a", -9.6, -27.0, 1], ["quiet_house_b", 9.8, -29.5, -1], ["quiet_house_b", -10.0, -38.5, 1], ["quiet_house_a", 9.6, -40.5, -1], ["quiet_house_a", -9.8, -50.0, 1], ["quiet_house_b", 10.0, -51.5, -1]]
const VENTS := [Vector3(5.0, 0, -3.0), Vector3(-7.0, 0, -15.0), Vector3(-10.0, 0, -38.5), Vector3(3.2, 0, -46.0), Vector3(9.6, 0, -40.5), Vector3(-13.5, 0, -76.0), Vector3(13.5, 0, -88.0)]
const LAMPS := [[-4.8, -24.0], [4.8, -33.0], [-4.8, -44.0], [4.8, -55.0]]

var main: Node
var inside := false
var air := AIR_MAX
var gasp := 0.0
var beep := 0.0
var rung: Array = []
var bells: Array = []
var yard_bells: Array = []
var gate_l: Node3D
var gate_r: Node3D
var gate_wall: StaticBody3D
var sexton: Node3D
var kept := {}
var glow: DirectionalLight3D
var boulders := [[], [], [], []]
var ui: CanvasLayer
var dial: Control
var tune: AudioStreamPlayer
var muffle: AudioEffectLowPassFilter
var bubbles: CPUParticles3D
var clock := 0.0
var bed: Node3D
var lamp_lights: Array = []
var toby: Node3D
var told_wet := false


func _ready() -> void:
	bed = Node3D.new()
	add_child(bed)
	bed.position = ORIGIN
	bed.visible = false
	_build_kettle()
	_build_bed()
	_build_street()
	_build_yard()
	Join.run(bed)
	Join.forget()
	_build_ui()
	tune = AudioStreamPlayer.new()
	tune.stream = load("res://audio/quiet_theme.wav")
	tune.bus = "Music"
	tune.volume_db = -60.0
	add_child(tune)


# ------------------------------------------------------------------ up top

func _build_kettle() -> void:
	## Toby's barge: a deck, a crane and a very large bell.
	var b := StaticBody3D.new()
	b.position = KETTLE
	add_child(b)
	Toon.ship_parts(b, 7.4, 2.0, 14.0, Vector3(0, 0.15, 0), Color(0.42, 0.30, 0.22), Color(0.72, 0.46, 0.20), Color(0.62, 0.48, 0.32))
	var deck := Toon.add(b, Toon.box(Vector3(6.6, 0.16, 11.6)), Color(0.60, 0.46, 0.31), Vector3(0, 1.24, 0.3))
	deck.material_override = Toon.mat_surface(Color(0.60, 0.46, 0.31), 4)
	_solid(b, Vector3(7.0, 2.4, 12.6), Vector3(0, 0.12, 0.3))
	_solid(b, Vector3(3.6, 2.4, 2.6), Vector3(0, 0.12, -6.4))
	_piece(b, "dive_bell", Vector3(0, 1.75, 3.6), 0.0, 1.0)
	_solid(b, Vector3(2.2, 2.6, 2.2), Vector3(0, 2.8, 3.6))
	for s in [-1.0, 1.0]:
		Toon.add(b, Toon.cyl(0.13, 0.19, 6.4, 8), Color(0.34, 0.24, 0.17), Vector3(2.3 * s, 4.3, 3.6), Vector3(0, 0, 15.0 * s))
	Toon.add(b, Toon.cyl(0.12, 0.12, 3.4, 8), Color(0.34, 0.24, 0.17), Vector3(0, 7.3, 3.6), Vector3(0, 0, 90))
	Toon.add(b, Toon.cyl(0.035, 0.035, 2.7, 6), Color(0.24, 0.24, 0.27), Vector3(0, 5.95, 3.6))
	Toon.flag(b, Vector2(1.5, 0.8), Color(0.72, 0.46, 0.20), Vector3(1.55, 8.0, 3.6), -80.0, Color(0.95, 0.92, 0.84), 4)
	for q in [["shot_stack", Vector3(-2.5, 1.32, -2.6), 0.4], ["rope_coil", Vector3(2.4, 1.32, -1.2), 1.0], ["fish_net", Vector3(-2.7, 1.32, 1.0), 1.5]]:
		_piece(b, q[0], q[1], q[2], 1.0)
	main._barrels(b, [Vector3(2.6, 1.32, -3.4), Vector3(1.8, 1.32, -4.0)])
	toby = Fighter.crew(b, "ollie", "idle", Vector3(-1.5, 1.32, 0.2), PI * 0.85, 0.96, {0: Color(0.60, 0.40, 0.29), 1: Color(0.15, 0.10, 0.10), 2: Color(0.74, 0.44, 0.16), 5: Color(0.24, 0.24, 0.30), 12: Color(0.15, 0.10, 0.10)})
	toby.set_process(false)
	main.islands.append({"pos": KETTLE, "r": 8.0, "name": "The Kettle"})
	main.add_interactable(KETTLE + Vector3(-1.5, 1.4, 0.2), 2.4, "E  Talk to Toby", talk_toby)
	main.add_interactable(KETTLE + Vector3(0, 1.4, 2.2), 2.2, "E  Go down in the bell", go_down)


func talk_toby() -> void:
	var m := main
	if m.quiet_beaten and not m.has_fins:
		m.has_fins = true
		m.play_sfx("win")
		m.renown.review()
		m.save_game()
		m.open_dialog("Toby Quayle", ["\"You're back. And there's a BELL ringing. I can feel it in my teeth.\"",
			"\"The church was a crab. The church. Was a crab. I've been sending flowers to that church.\"",
			"\"Here. My spare flippers. I only made them for one foot at first, so the left's better.\"\n(Toby's Flippers: you swim much faster, in the Quiet and everywhere else.)"])
		return
	if m.quiet_beaten:
		m.open_dialog("Toby Quayle", ["\"I go down most evenings now. Just to sit in the square. It's nice, with the noise.\""])
		return
	var pages := ["\"Mind the winch. Mind the hose. Mind the other hose.\"",
		"\"Toby Quayle. I find things. There's a whole town down there, it went under in one night. Street lamps, front doors, the lot. They call it the Quiet, because nobody's heard its bell since.\"",
		"\"I'll lower you. You've about a minute of air, so top up wherever you see bubbles coming out of the ground. Guns won't fire wet. A crossbow will.\"",
		"\"The churchyard gate's locked. They did it by ear, in those days: ring the three handbells and it opens. People took them home to be safe. So. Look in people's homes.\""]
	if m.crew.hired.has("ines"):
		pages.push_front("\"You sail with my SISTER? Is she eating? Did she find my note? Don't tell her I asked.\"")
	m.open_dialog("Toby Quayle", pages)


func go_down() -> void:
	main.in_cave = true
	inside = true
	air = AIR_MAX
	main._teleport(at(Vector3(0, 0.4, 3.0)), 0.0)
	main.hud.flash(Color(0.02, 0.12, 0.16, 1), 1.6)
	main.hud.show_card("The Quiet", "Keep your voice down.", "")
	main.play_sfx("splash")
	if is_instance_valid(main.phantom):
		main.phantom.leaving = true
	_air(true)
	main.player.set_hat("Diver's Helm")


func go_up() -> void:
	inside = false
	main.in_cave = false
	_air(false)
	main._teleport(KETTLE + Vector3(-0.6, 1.8, 1.0), PI)
	main.hud.flash(Color(0.6, 0.9, 1.0, 1), 1.2)
	main.play_sfx("splash")
	main.apply_hat()


func _air(on: bool) -> void:
	bed.visible = on
	ui.visible = on
	var env: Environment = main.env
	if on:
		kept = {"fog_d": env.fog_density, "bg": env.background_mode, "sun": main.sun.visible, "col": env.background_color}
		env.fog_density = 0.034
		env.background_mode = Environment.BG_COLOR
		env.background_color = Color(0.012, 0.085, 0.11)
		main.sun.visible = false
		muffle = AudioEffectLowPassFilter.new()
		muffle.cutoff_hz = 1500.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index("SFX"), muffle)
	elif not kept.is_empty():
		env.fog_density = kept.fog_d
		env.background_mode = kept.bg
		env.background_color = kept.col
		main.sun.visible = kept.sun
		kept = {}
		var bus := AudioServer.get_bus_index("SFX")
		for i in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus, i) == muffle:
				AudioServer.remove_bus_effect(bus, i)
		if is_instance_valid(sexton):
			sexton.settle()


func _exit_tree() -> void:
	if inside:
		inside = false
		_air(false)


# ------------------------------------------------------------------ building

func at(p: Vector3) -> Vector3:
	return ORIGIN + p


func _solid(b: Node3D, size: Vector3, pos: Vector3, yaw := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	cs.position = pos
	cs.rotation.y = yaw
	b.add_child(cs)


func _piece(parent: Node3D, model: String, pos: Vector3, yaw := 0.0, s := 1.0) -> MeshInstance3D:
	return Beasts._scenery(parent, "quiet", DressScript.BASE, model, pos, yaw, s, PAINT)


func _mesh_solid(b: Node3D, model: String, xf: Transform3D) -> void:
	var cs := CollisionShape3D.new()
	cs.shape = Toon.model(model).create_trimesh_shape()
	cs.transform = xf
	b.add_child(cs)


func _build_bed() -> void:
	var body := StaticBody3D.new()
	bed.add_child(body)
	_solid(body, Vector3(90, 2, 160), Vector3(0, -1, -45))
	var pm := PlaneMesh.new()
	pm.size = Vector2(90, 150)
	pm.center_offset = Vector3(0, 0, -45)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = pm
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/quiet_floor.gdshader")
	fm.set_shader_parameter("noise_tex", load("res://shaders/sea_noise.png"))
	fm.set_shader_parameter("yard_z", YARD.z)
	floor_.material_override = fm
	floor_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bed.add_child(floor_)
	glow = DirectionalLight3D.new()
	glow.light_color = Color(0.62, 0.95, 0.95)
	glow.light_energy = 0.62
	glow.rotation_degrees = Vector3(-72, 24, 0)
	glow.shadow_enabled = true
	glow.directional_shadow_max_distance = 42.0
	glow.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	bed.add_child(glow)
	var g := RandomNumberGenerator.new()
	g.seed = 77
	# Rock on both sides, closing in at the lychgate and opening round the yard.
	var walls := StaticBody3D.new()
	bed.add_child(walls)
	for z in range(14, -64, -5):
		for s in [-1.0, 1.0]:
			var x: float = s * (15.5 if z > -18 else 17.5)
			_rock(g, Vector3(x + g.randf_range(-1, 1), g.randf_range(-0.6, 0.4), z), g.randf_range(2.6, 4.2), Vector3(s, 0, 0))
			if g.randf() < 0.7:
				_rock(g, Vector3(x + s * 3.0, g.randf_range(2.0, 4.0), z + 2.0), g.randf_range(3.0, 4.6), Vector3(s, 0.3, 0))
	for s in [-1.0, 1.0]:
		_solid(walls, Vector3(2, 26, 80), Vector3(s * 15.6, 13, -24))
	_solid(walls, Vector3(34, 26, 2), Vector3(0, 13, 13.5))
	for i in 7:
		_rock(g, Vector3(-13.5 + i * 4.5, 0.0, 14.5), g.randf_range(2.6, 4.0), Vector3(0, 0, 1))
	# The lychgate wall.
	for s in [-1.0, 1.0]:
		for i in 4:
			_rock(g, Vector3(s * (4.9 + i * 3.4), g.randf_range(-0.6, 0.2), -61.5), g.randf_range(2.3, 3.2) * (0.62 if i == 0 else 0.8), Vector3.ZERO)
		_solid(walls, Vector3(14.0, 26, 2.4), Vector3(s * 8.9, 13, -61.5))
	for i in 26:
		var a := i * TAU / 26.0
		var p := YARD + Vector3(sin(a), 0, cos(a)) * (YARD_R + 3.4)
		if absf(p.x) < 4.5 and p.z > YARD.z:
			continue
		_rock(g, p + Vector3(0, g.randf_range(-0.8, 0.2), 0), g.randf_range(2.6, 3.8), Vector3(sin(a), 0, cos(a)))
		_solid(walls, Vector3(6.0, 26, 2), YARD + Vector3(sin(a), 0, cos(a)) * (YARD_R + 1.6) + Vector3(0, 13, 0), a)
	# Weed, coral and clams.
	_grove(g)
	for q in [Vector3(-4.6, 0, 2.0), Vector3(8.2, 0, -9.0), Vector3(-2.4, 0, -13.0), Vector3(11.6, 0, -18.6), Vector3(-12.0, 0, -58.0), Vector3(7.4, 0, -20.5), Vector3(-15.0, 0, -88.0), Vector3(10.0, 0, -97.0)]:
		_piece(bed, "coral_tube", q, g.randf() * TAU, g.randf_range(1.0, 1.9))
		_piece(bed, "dg_coral_a", q + Vector3(g.randf_range(0.8, 1.4), 0, g.randf_range(-0.9, 0.9)), g.randf() * TAU, g.randf_range(0.9, 1.5))
	for v in VENTS:
		_vent(v)
	_set_rocks()
	for i in 3:
		var c := ClamScript.new()
		c.main = main
		c.level = self
		c.id = i
		c.position = [Vector3(-9.0, 0.30, -7.0), Vector3(10.4, 0.30, -13.5), Vector3(12.2, 0.30, -58.0)][i]
		c.rotation.y = [0.9, -0.7, -0.4][i]
		bed.add_child(c)
	for q in [Vector3(3.0, 2.6, -8.0), Vector3(-4.0, 3.4, -11.0), Vector3(1.0, 4.2, -17.5), Vector3(-1.5, 3.2, -31.0), Vector3(2.4, 5.0, -36.0), Vector3(-2.6, 3.0, -47.0), Vector3(1.8, 4.4, -52.0), Vector3(0.0, 6.2, -42.0)]:
		var j := JellyScript.new()
		j.main = main
		j.level = self
		j.position = q
		bed.add_child(j)
	# Shafts of light, and specks.
	for q in [[Vector3(-3, 0, -4), 3.0], [Vector3(6, 0, -13), 2.2], [Vector3(-1, 0, -30), 2.6], [Vector3(3, 0, -48), 2.2], [YARD + Vector3(-4, 0, 5), 3.4], [YARD + Vector3(8, 0, -6), 2.6]]:
		_beam(q[0], q[1])
	var sp := CPUParticles3D.new()
	sp.amount = 90
	sp.lifetime = 8.0
	sp.preprocess = 8.0
	sp.local_coords = false
	sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sp.emission_box_extents = Vector3(12, 5, 12)
	sp.direction = Vector3(0.4, -0.3, 0.2)
	sp.spread = 80.0
	sp.gravity = Vector3.ZERO
	sp.initial_velocity_min = 0.05
	sp.initial_velocity_max = 0.3
	var q2 := QuadMesh.new()
	q2.size = Vector2(0.055, 0.055)
	q2.material = Toon.soft(Color(0.75, 1.0, 0.95, 0.55))
	sp.mesh = q2
	sp.name = "Specks"
	bed.add_child(sp)
	# The bell you came down in.
	_piece(bed, "dive_bell", Vector3(0, 0.62, 7.2), 0.0, 1.15)
	Toon.add(bed, Toon.cyl(0.05, 0.05, 16.0, 6), Color(0.14, 0.17, 0.19), Vector3(0, 11.5, 7.2))
	_solid(body, Vector3(2.4, 3.0, 2.4), Vector3(0, 2.2, 7.2))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.78, 0.46)
	l.omni_range = 9.0
	l.light_energy = 1.6
	l.position = Vector3(0, 2.4, 5.2)
	bed.add_child(l)
	main.add_interactable(at(Vector3(0, 0.8, 5.4)), 2.6, "E  Ride the bell up", go_up, func(): return inside)


func _rock(g: RandomNumberGenerator, p: Vector3, s: float, out: Vector3) -> void:
	## A boulder as big as a house, with its near face about where p is. out: which way's away from everybody.
	var big := s * 1.25
	var at_ := p + out * big * 0.78 + Vector3.UP * big * 0.45
	var tip := Vector3(g.randf_range(-0.20, 0.20), 1.0, g.randf_range(-0.20, 0.20)).normalized()
	var way := Basis(Quaternion(Vector3.UP, tip)) * Basis(Vector3.UP, g.randf() * TAU)
	boulders[g.randi() % 4].append([Transform3D(way * Basis.from_scale(Vector3(big, big * g.randf_range(1.5, 2.4), big)), at_), g.randf_range(-0.05, 0.09)])


func _set_rocks() -> void:
	for k in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Toon.model("rock_" + "abcd"[k])
		mm.instance_count = boulders[k].size()
		for i in boulders[k].size():
			mm.set_instance_transform(i, boulders[k][i][0])
			mm.set_instance_color(i, Color((PAINT[1] as Color).lightened(maxf(boulders[k][i][1], 0.0)).darkened(maxf(-boulders[k][i][1], 0.0)), 1.0))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Toon.mat_surface(Color.WHITE, 3)
		mi.material_override.set_shader_parameter("tinted", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bed.add_child(mi)


func _grove(g: RandomNumberGenerator) -> void:
	## Kelp, in four batches that sway out of step.
	var lots := [[], [], [], []]
	for i in 150:
		var p: Vector3
		if i < 84:
			p = Vector3(g.randf_range(-13.5, 13.5), 0, g.randf_range(-19.0, 4.0))
			if absf(p.x) < 2.6 or p.distance_to(Vector3(0, 0, 5)) < 5.0:
				continue
		elif i < 122:
			p = Vector3((12.6 + g.randf() * 2.2) * (1 if i % 2 else -1), 0, g.randf_range(-59.0, -20.0))
		else:
			var a := g.randf() * TAU
			p = YARD + Vector3(sin(a), 0, cos(a)) * g.randf_range(YARD_R - 2.0, YARD_R + 1.5)
			if absf(p.x) < 4.0 and p.z > YARD.z:
				continue
		var near_vent := false
		for v in VENTS:
			near_vent = near_vent or v.distance_to(p) < 1.7
		if near_vent:
			continue
		lots[i % 4].append(Transform3D(Basis(Vector3.UP, g.randf() * TAU).scaled(Vector3.ONE * g.randf_range(0.9, 1.9)), p))
	for k in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Toon.model(["kelp_a", "kelp_b"][k % 2])
		mm.instance_count = lots[k].size()
		for i in lots[k].size():
			mm.set_instance_transform(i, lots[k][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var mat: ShaderMaterial = Toon.mat_pal(Beasts._pal(DressScript.BASE, PAINT))
		mat.set_shader_parameter("sway", 0.055)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bed.add_child(mi)


func _vent(v: Vector3) -> void:
	for k in 5:
		var small := 0.38 + 0.07 * (k % 3)
		boulders[k % 4].append([Transform3D(Basis(Vector3.UP, k * 1.9) * Basis.from_scale(Vector3(small, small * 1.3, small)), v + Vector3(sin(k * 1.26), 0.06, cos(k * 1.26)) * 0.62), 0.02 * k])
	var p := CPUParticles3D.new()
	p.amount = 34
	p.lifetime = 3.6
	p.preprocess = 3.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.35
	p.direction = Vector3.UP
	p.spread = 7.0
	p.gravity = Vector3(0, 0.6, 0)
	p.initial_velocity_min = 1.3
	p.initial_velocity_max = 2.4
	p.scale_amount_min = 0.35
	p.scale_amount_max = 1.2
	p.mesh = _bubble_mesh(0.15)
	p.position = v + Vector3(0, 0.3, 0)
	bed.add_child(p)
	var l := OmniLight3D.new()
	l.light_color = Color(0.55, 1.0, 0.95)
	l.omni_range = 5.0
	l.light_energy = 0.9
	l.position = v + Vector3(0, 1.3, 0)
	bed.add_child(l)


static var _bub: Mesh

func _bubble_mesh(r: float) -> Mesh:
	if _bub == null:
		var s := SphereMesh.new()
		s.radius = r
		s.height = r * 2.0
		s.radial_segments = 10
		s.rings = 5
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.75, 1.0, 1.0, 0.16)
		m.rim_enabled = false
		m.proximity_fade_enabled = false
		m.grow = false
		s.material = m
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s.get_mesh_arrays())
		am.surface_set_material(0, m)
		var glint := SphereMesh.new()
		glint.radius = r * 0.24
		glint.height = r * 0.48
		glint.radial_segments = 6
		glint.rings = 3
		var arr := glint.get_mesh_arrays()
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in vs.size():
			vs[i] += Vector3(-0.45, 0.5, 0.45) * r
		arr[Mesh.ARRAY_VERTEX] = vs
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		am.surface_set_material(1, Toon.unshaded(Color(0.92, 1.0, 1.0)))
		_bub = am
	return _bub


func _beam(foot: Vector3, r: float) -> void:
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = r * 0.55
	cy.bottom_radius = r
	cy.height = 16.0
	cy.radial_segments = 28
	cy.rings = 1
	cy.cap_top = false
	cy.cap_bottom = false
	mi.mesh = cy
	mi.material_override = Kit.fx_mat("dg_shaft", {"tint": Color(0.55, 0.95, 0.92), "strength": 0.26, "half_len": 8.0, "blades": 0.0, "blade_spin": 0.0})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = foot + Vector3(1.6, 7.8, 0.8)
	mi.rotation_degrees = Vector3(6, 0, -12)
	bed.add_child(mi)


func _build_street() -> void:
	var body := StaticBody3D.new()
	bed.add_child(body)
	var eels: Array = []
	for i in HOUSES.size():
		var h: Array = HOUSES[i]
		var yaw: float = -PI * 0.5 * float(h[3])
		var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(h[1], 0, h[2]))
		var mi := _piece(bed, h[0], xf.origin, yaw, 1.0)
		mi.visibility_range_end = 0.0
		_mesh_solid(body, h[0], xf)
		var w := 1.61 if h[0] == "quiet_house_a" else 1.30
		var d := 2.2 if h[0] == "quiet_house_a" else 2.5
		eels.append([xf * Vector3(w * (1 if i % 2 else -1), 1.95, -d + 0.35), yaw])
		var l := OmniLight3D.new()
		l.light_color = Color(0.45, 0.95, 0.85)
		l.omni_range = 4.5
		l.light_energy = 0.55
		l.position = xf * Vector3(0, 2.4, 0.4)
		bed.add_child(l)
	for i in [0, 1, 3, 4, 5]:
		var e := MorayScript.new()
		e.main = main
		e.level = self
		e.position = eels[i][0]
		e.rotation.y = eels[i][1]
		bed.add_child(e)
	for q in LAMPS:
		var p := Vector3(q[0], 0, q[1])
		_piece(bed, "quiet_lamp", p, 0.0, 1.0)
		_solid(body, Vector3(0.3, 3.4, 0.3), p + Vector3(0, 1.7, 0))
		_lamp_light(p + Vector3(0, 3.15, 0), 1.5)
	# The three handbells: on a roof, in the weed, and in somebody's front room.
	for i in 3:
		var b := BellScript.new()
		b.main = main
		b.level = self
		b.id = i
		b.small = true
		b.position = [Vector3(9.8, 7.0, -29.5), Vector3(-13.0, 2.6, -44.4), Vector3(9.6, 2.7, -41.2)][i]
		bed.add_child(b)
		bells.append(b)
	Toon.add(bed, Toon.cyl(0.05, 0.05, 1.4, 6), Color(0.2, 0.22, 0.24), Vector3(9.8, 6.4, -29.9), Vector3(20, 0, 0))
	Toon.add(bed, Toon.cyl(0.06, 0.07, 2.8, 6), Color(0.24, 0.2, 0.17), Vector3(-13.0, 1.4, -44.8), Vector3(5, 0, 0))
	# The gate.
	_piece(bed, "kirk_gate", Vector3(0, 0, -61.0), 0.0, 1.15)
	for s in [-1.0, 1.0]:
		_solid(body, Vector3(1.2, 8, 1.2), Vector3(2.0 * s, 4, -61.0))
	gate_wall = StaticBody3D.new()
	bed.add_child(gate_wall)
	_solid(gate_wall, Vector3(3.4, 26, 0.5), Vector3(0, 13, -61.0))
	gate_l = Node3D.new()
	gate_l.position = Vector3(-1.48, 0, -61.0)
	bed.add_child(gate_l)
	_piece(gate_l, "gate_leaf", Vector3.ZERO, 0.0, 1.15)
	gate_r = Node3D.new()
	gate_r.position = Vector3(1.48, 0, -61.0)
	bed.add_child(gate_r)
	_piece(gate_r, "gate_leaf", Vector3.ZERO, PI, 1.15)
	for q in [Vector3(1.5, 0.4, -26.0), Vector3(-2.0, 0.4, -36.0), Vector3(1.0, 0.4, -50.0)]:
		main.spawn_crab(at(q), at(q), 7.0)


func _lamp_light(p: Vector3, energy: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.74, 0.40)
	l.omni_range = 8.5
	l.light_energy = energy
	l.position = p
	bed.add_child(l)
	lamp_lights.append([l, energy, randf() * 9.0])


func _build_yard() -> void:
	var g := RandomNumberGenerator.new()
	g.seed = 12
	for i in 22:
		var a := i * 2.39996
		var r := lerpf(12.5, YARD_R - 0.6, g.randf())
		var p := YARD + Vector3(sin(a) * r, 0, cos(a) * r)
		if absf(p.x) < 3.2 and p.z > YARD.z:
			continue
		var s := _piece(bed, "gravestone", p, g.randf_range(-0.5, 0.5), g.randf_range(0.9, 1.3))
		s.rotation.z = g.randf_range(-0.16, 0.16)
	for i in 4:
		var a := PI * 0.25 + i * PI * 0.5
		var p := YARD + Vector3(sin(a), 0, cos(a)) * 10.2
		var post := _piece(bed, "bell_post", p, a, 1.0)
		post.visibility_range_end = 0.0
		var body := StaticBody3D.new()
		body.position = p
		bed.add_child(body)
		_solid(body, Vector3(0.6, 2.0, 0.6), Vector3(0, 1.0, 0))
		var b := BellScript.new()
		b.main = main
		b.level = self
		b.id = 10 + i
		b.position = p + Vector3(-sin(a), 0, -cos(a)) * 0.90 + Vector3(0, 2.92, 0)
		b.rotation.y = a
		bed.add_child(b)
		yard_bells.append(b)
	if not main.quiet_beaten:
		_raise_sexton()
	else:
		_prize()


func _raise_sexton() -> void:
	sexton = SextonScript.new()
	sexton.main = main
	sexton.level = self
	sexton.position = YARD
	bed.add_child(sexton)


func _prize() -> void:
	main._chest(at(YARD), "quiet", "heart_container", 0)


# ------------------------------------------------------------------ the bells

func on_rung(b: Node3D) -> void:
	## Everything within earshot minds.
	for e in get_tree().get_nodes_in_group("morays"):
		if e.global_position.distance_to(b.global_position) < 16.0:
			e.startle()
	if is_instance_valid(sexton) and b.id >= 10:
		sexton.hear(b)
	if b.id >= 10 or rung.has(b.id):
		return
	rung.append(b.id)
	if rung.size() < 3:
		main.hud.show_message("Somewhere ahead, a lock clicks.  (%d of 3)" % rung.size(), 2.6)
		return
	main.hud.show_message("The churchyard gate swings open.", 3.0)
	main.play_sfx("win")
	gate_wall.queue_free()
	var tw := create_tween()
	tw.tween_property(gate_l, "rotation:y", 1.5, 2.2).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(gate_r, "rotation:y", -1.5, 2.2).set_trans(Tween.TRANS_SINE)


func on_sexton_beaten() -> void:
	main.quiet_beaten = true
	air = AIR_MAX
	if not main.hats_owned.has("Diver's Helm"):
		main.hats_owned.append("Diver's Helm")
	for i in yard_bells.size():
		get_tree().create_timer(0.7 + i * 0.7).timeout.connect(yard_bells[i].ring.bind(false))
	for q in lamp_lights:
		q[1] *= 1.8
	get_tree().create_timer(2.0).timeout.connect(_prize)
	get_tree().create_timer(3.4).timeout.connect(func(): main.hud.show_message("The town bell rings for the first time in a hundred years.\nThe DIVER'S HELM is yours to keep.", 6.0))
	main.save_game()


func fighting() -> bool:
	return inside and is_instance_valid(sexton) and sexton.awake()


func objective() -> String:
	if main.quiet_beaten:
		return "Ride the bell up when you're ready"
	if rung.size() < 3:
		return "Ring the three handbells   (%d/3)" % rung.size()
	return "Find out why the church bell stopped"


# ------------------------------------------------------------------ breathing

func _build_ui() -> void:
	ui = CanvasLayer.new()
	ui.layer = 1
	ui.visible = false
	add_child(ui)
	dial = Control.new()
	dial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial.draw.connect(_draw_air)
	ui.add_child(dial)
	bubbles = CPUParticles3D.new()
	bubbles.amount = 10
	bubbles.lifetime = 1.8
	bubbles.local_coords = false
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bubbles.emission_sphere_radius = 0.12
	bubbles.direction = Vector3.UP
	bubbles.spread = 22.0
	bubbles.gravity = Vector3(0, 1.4, 0)
	bubbles.initial_velocity_min = 0.7
	bubbles.initial_velocity_max = 1.4
	bubbles.scale_amount_min = 0.2
	bubbles.scale_amount_max = 0.55
	bubbles.mesh = _bubble_mesh(0.15)
	bubbles.emitting = false
	bed.add_child(bubbles)


func _draw_air() -> void:
	var n := 11
	var left := air / AIR_MAX * n
	var low := air < 12.0
	var beat := absf(sin(clock * 5.0)) if low else 0.0
	var o := Vector2(40, 95 + 31 * ceilf(main.player.max_health / 20.0))
	for i in n:
		var c := o + Vector2(i * 25.0, sin(clock * 2.0 + i * 0.7) * 1.8)
		var f := clampf(left - i, 0.0, 1.0)
		dial.draw_circle(c, 10.5, Color(0.02, 0.10, 0.13, 0.62))
		if f > 0.0:
			var col := Color(0.62, 0.95, 1.0).lerp(Color(1.0, 0.45, 0.35), beat)
			dial.draw_circle(c, 9.0 * (0.45 + 0.55 * f), Color(col, 0.55))
			dial.draw_arc(c, 9.0 * (0.45 + 0.55 * f), 0.0, TAU, 22, Color(col.lightened(0.4), 0.95), 1.8, true)
			dial.draw_circle(c + Vector2(-3, -3.4) * f, 2.2 * f, Color(1, 1, 1, 0.9))
	if low:
		dial.draw_rect(Rect2(Vector2.ZERO, dial.size), Color(0.02, 0.04, 0.10, 0.22 * beat + 0.10))


func _process(delta: float) -> void:
	var cam: Vector3 = main.cam_rig.global_position if main.cam_rig else Vector3.ZERO
	var near_top := cam.distance_to(KETTLE) < 60.0
	if toby.is_processing() != near_top:
		toby.set_process(near_top)
	if inside and not main.in_cave:
		# Carried home by the tide.
		inside = false
		_air(false)
		main.apply_hat()
	tune.volume_db = lerpf(tune.volume_db, -11.0 if inside and not fighting() else -60.0, clampf(delta * 1.5, 0.0, 1.0))
	if inside and not tune.playing:
		tune.play()
	elif not inside and tune.playing and tune.volume_db < -55.0:
		tune.stop()
	if not inside:
		return
	clock += delta
	dial.queue_redraw()
	var env: Environment = main.env
	env.ambient_light_color = Color(0.42, 0.80, 0.84)
	env.ambient_light_energy = 0.55
	env.fog_density = 0.034
	env.fog_light_color = FOG
	env.adjustment_saturation = 1.10
	bed.get_node("Specks").global_position = cam
	for q in lamp_lights:
		q[0].light_energy = q[1] * (0.86 + 0.10 * sin(clock * 3.1 + q[2]) + 0.06 * sin(clock * 11.0 + q[2]))
	var p: Node3D = main.player
	var head := p.global_position + Vector3(0, 1.5, 0)
	bubbles.global_position = head
	bubbles.emitting = fmod(clock, 2.6) < 0.7 and p.health > 0
	if main.state != "play" or p.health <= 0:
		return
	var local := p.global_position - ORIGIN
	var fresh := local.distance_to(Vector3(0, 0.6, 7.2)) < 4.4
	for v in VENTS:
		if Vector2(local.x - v.x, local.z - v.z).length() < 1.5 and local.y < 6.0:
			fresh = true
	if fresh:
		if air < AIR_MAX - 1.0 and fmod(clock, 0.35) < delta:
			main.play_sfx("tick")
		air = minf(air + delta * 24.0, AIR_MAX)
		gasp = 0.0
		return
	air = maxf(air - delta, 0.0)
	if air < 12.0:
		beep -= delta
		if beep <= 0.0:
			beep = lerpf(0.35, 1.1, air / 12.0)
			main.play_sfx("tick")
	if air <= 0.0:
		gasp += delta
		if gasp > 1.6:
			gasp = 0.0
			p.invuln = 0.0
			p.take_damage(1, Vector3.ZERO, true)


func wet_powder() -> void:
	main.play_sfx("tick")
	if not told_wet:
		told_wet = true
		main.hud.show_message("Wet powder. Try the sword, a crossbow, or something the Windsmiths made.", 2.6)
