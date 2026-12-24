extends Node
## Dev-only: photographs the hazards. Args: comma list of shots, e.g. whirl_low,whirl_boat,spout_far.
## A shot may end in @0.95 to set the time of day, and in +1.5 to wait that long first.
const OUT := "/tmp/claude-0/s/611976034616/scratchpad/wt/_out/hazards/"
const WHIRL := Vector3(142, 0, 190)
var main
var cam: Camera3D
var ghost
var spout
var stack

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.hud.visible = false
	main.player.set_physics_process(false)
	cam = Camera3D.new(); cam.fov = 60; cam.far = 1500; main.add_child(cam)
	for s in OS.get_cmdline_user_args()[0].split(","):
		var wait := 0.8
		if "+" in s:
			wait = float(s.get_slice("+", 1)); s = s.get_slice("+", 0)
		main.tod = float(s.get_slice("@", 1)) if "@" in s else 0.42
		var n: String = s.get_slice("@", 0)
		call("_" + n.get_slice("_", 0), n.get_slice("_", 1))
		await get_tree().create_timer(wait).timeout
		if n.begins_with("ghost"):
			_ghost(n.get_slice("_", 1))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OUT + s.replace("@", "_") + ".png")
	get_tree().quit()

func _open_sea() -> Vector3:
	## The clearest patch of water within reach of Home Isle.
	var best := Vector3.ZERO
	var far := -1.0
	for x in range(-140, 150, 10):
		for z in range(-140, 150, 10):
			var d := 999.0
			for isl in main.islands:
				d = minf(d, Vector2(x - isl.pos.x, z - isl.pos.z).length() - isl.r)
			for w in main.whirls:
				d = minf(d, Vector2(x - w.x, z - w.y).length() - 20.0)
			for q in main.STACK_SPOTS:
				d = minf(d, Vector2(x - q.x, z - q.z).length())
			if d > far:
				far = d; best = Vector3(x, 0, z)
	return best

func _look(at: Vector3, to: Vector3):
	cam.make_current()
	main.cam_rig.set_process(false)
	main.cam_rig.global_position = at
	main.player.global_position = at + Vector3(0, -40, 0)
	cam.look_at_from_position(at, to)

func _whirl(v):
	var c := WHIRL
	match v:
		"high": _look(c + Vector3(10, 24, 22), c)
		"low": _look(c + Vector3(-19, 3.2, 12), c + Vector3(0, -2.5, 0))
		"far": _look(c + Vector3(-90, 7, 60), c + Vector3(0, 2, 0))
		"rim": _look(c + Vector3(15, 3.6, 9), c + Vector3(-1, -3.5, -2))
		"boat", "deep":
			if not main.player.in_boat:
				main._board_boat()
			main.cam_rig.set_process(true)
			main.boat.set_physics_process(false)
			main.boat.global_position = c + Vector3(15 if v == "boat" else 6, 0, 0)
			main.boat.global_position.y = main.wave_height(main.boat.global_position.x, main.boat.global_position.z) - 0.25
			main.boat.visual.rotation = Vector3(0, 0, 0.0)
			main.boat.heading = 0.4
			main.boat.rotation.y = 0.4
			main.boat.sail_level = 1
			main.cam_rig.cam.make_current()
			main.cam_rig.yaw = PI * 0.5 + 0.35
			main.cam_rig.snap()

func _spout(v):
	if v == "burst":
		main.rain = 1.0
		spout.hp = 1
		spout.hurt = 0.0
		spout.hit(Vector3.FORWARD, 5)
		return
	if v == "hit":
		spout.hit(Vector3.FORWARD, 5)
		return
	var c := _open_sea()
	main.rain = 1.0; main.rain_target = 1.0; main.weather_timer = 999.0
	if not is_instance_valid(spout):
		main._board_boat()
		main.boat.set_physics_process(false)
		spout = preload("res://scripts/waterspout.gd").new()
		spout.main = main
		spout.position = c
		main.add_child(spout)
		spout.life = 999.0
		main.spout = spout
		main.boat.global_position = c + Vector3(-14, 0, 26)
	spout.global_position = c
	main.boat.global_position = c + Vector3(-16, 0, 8)
	match v:
		"far": _look(c + Vector3(-34, 5, 66), c + Vector3(0, 13, 0))
		"mid": _look(c + Vector3(-12, 3.5, 30), c + Vector3(0, 10, 0))
		"base": _look(c + Vector3(-7, 3.4, 11), c + Vector3(0, 2.6, 0))
		"top": _look(c + Vector3(-10, 8, 24), c + Vector3(0, 28, 0))
		"grow", "fall": pass

func _ghost(v):
	if v in ["sink", "fire"]:
		if v == "sink" and not ghost.dead:
			ghost.health = 1; ghost.hit(Vector3.FORWARD, 5)
		return
	if not is_instance_valid(ghost):
		ghost = preload("res://scripts/ghostship.gd").new()
		ghost.main = main
		ghost.position = _open_sea()
		main.night = 1.0
		main.add_child(ghost)
		main.phantom = ghost
		main.boat.global_position = ghost.position + Vector3(60, 0, 10)
	ghost.leaving = false
	if v != "rise":
		ghost.rise = 1.0
	var g: Transform3D = Transform3D(Basis(Vector3.UP, ghost.heading), Vector3(ghost.global_position.x, 0, ghost.global_position.z))
	match v:
		"side", "rise": _look(g * Vector3(17, 4.5, -4), g * Vector3(0, 4.0, 0))
		"bow": _look(g * Vector3(6, 2.4, -14), g * Vector3(0, 3.4, 0))
		"stern": _look(g * Vector3(-6, 5.0, 13), g * Vector3(0, 3.6, 0))
		"deck": _look(g * Vector3(4.5, 5.6, -1.5), g * Vector3(0, 2.2, 2.0))
		"far": _look(g * Vector3(-42, 5.0, -22), g * Vector3(0, 5.0, 0))
		"close": _look(g * Vector3(6.5, 2.0, -3.4), g * Vector3(0, 1.4, -1.6))

func _stack(v):
	var i := 1 if v.begins_with("b") else 0
	var st = main.get_children().filter(func(n): return n.get_script() == preload("res://scripts/seastack.gd") and n.stack_id == "stack_%d" % i)
	if st.size() > 0:
		stack = st[0]
	var c: Vector3 = main.STACK_SPOTS[i]
	match v.substr(1):
		"": _look(c + Vector3(9, 4.4, 14), c + Vector3(0, 4.2, 0))
		"far": _look(c + Vector3(-30, 4, 38), c + Vector3(0, 5, 0))
		"foot": _look(c + Vector3(-4, 1.8, 7), c + Vector3(0, 1.0, 0))
		"back": _look(c + Vector3(-9, 5.4, -13), c + Vector3(0, 4.2, 0))
		"hit": stack.hit(Vector3.FORWARD, 5)
		"brk": stack.hp = 1; stack.hit(Vector3.FORWARD, 5)
