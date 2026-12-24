extends Node
## Dev-only: every creature alive in the game, a few moments each. Args: tag [names]
const OUT := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var main
var cam: Camera3D
var cells: Array = []
var foe: Node3D
var off := Vector3(0, 1.6, 6)
var look := 0.6
func _process(_d):
	if cam and is_instance_valid(foe):
		var c: Vector3 = foe.global_position
		cam.global_position = c + off
		cam.look_at(c + Vector3(0, look, 0))
func snap():
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(480, 480 * im.get_height() / im.get_width())
	cells.append(im)
func _ready():
	var args := OS.get_cmdline_user_args()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.tod = 0.42
	await get_tree().create_timer(1.0).timeout
	main.hud.visible = false
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var p = main.player
	p.visible = false
	p.invuln = 9999.0
	cam = Camera3D.new()
	cam.fov = 40
	main.add_child(cam)
	cam.make_current()
	var land := Vector3(2, 2.0, 6)
	var sea := Vector3(60, 0, 210)
	var list := {
		"toad": ["enemy", 3.4, 0.5, land, {}], "queen": ["queen", 7.0, 1.4, land, {"size": 2.4}], "boss": ["boss", 8.5, 1.7, land, {"size": 2.8, "health": 30, "color": Color(0.30, 0.45, 0.50)}],
		"crab": ["crab", 3.6, 0.6, land, {}], "shellback": ["shellback", 5.0, 0.7, land, {}], "mossguard": ["mossguard", 7.0, 1.5, land, {}],
		"barnacle": ["barnacle", 10.0, 1.6, land, {}], "divebird": ["divebird", 5.0, 0.0, land, {}], "hawk": ["thunderhawk", 11.0, 0.0, land, {"arena_center": land}],
		"snapfin": ["snapfin", 6.0, 0.2, sea, {"center": sea}], "tidecoil": ["tidecoil", 30.0, 3.0, sea, {}], "whale": ["whale", 26.0, 1.0, sea, {}],
	}
	var want: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray(list.keys())
	for n in want:
		var q: Array = list[n]
		foe = load("res://scripts/%s.gd" % q[0]).new()
		foe.set("main", main)
		foe.set("player", p)
		foe.set("home", q[3])
		foe.set("home_radius", 6.0)
		for k in q[4]:
			foe.set(k, q[4][k])
		foe.position = q[3] + Vector3(0, 0.3, 0)
		main.add_child(foe)
		if n == "whale":
			foe.mode = "surface"
			foe.timer = 7.0
			foe.visible = true
			foe.global_position = sea
			foe.heading = 1.2
		if n == "tidecoil":
			foe.mode = "surfaced"
			foe.engaged = true
			foe.timer = 60.0
			foe.rise = 1.0
			foe.shots_left = 0
			foe.global_position = sea
			foe.facing = PI - 0.5
		p.global_position = q[3] + Vector3(1.5, 0.3, 5.5)
		off = Vector3(-0.45, 0.32, 1).normalized() * q[1]
		look = q[2]
		for k in 4:
			for f in 26:
				p.global_position = q[3] + Vector3(1.5, 0.3, 5.5)
				p.velocity = Vector3.ZERO
				await get_tree().physics_frame
			await snap()
		foe.queue_free()
		main.hud.set_boss("", 0.0)
	var cols := 4
	var w: int = cells[0].get_width()
	var h: int = cells[0].get_height()
	var out := Image.create(w * cols, h * int(ceil(cells.size() / 4.0)), false, Image.FORMAT_RGBA8)
	for i in cells.size():
		out.blit_rect(cells[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	out.save_png(OUT + "bests_" + args[0] + ".png")
	get_tree().quit()
