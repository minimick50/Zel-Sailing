extends Node
## Dev-only: the hero in every pose, on a contact sheet. Args: tag [list]
const OUT := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var main
var cam: Camera3D
var cells: Array = []
var yaw := 2.5
var dist := 4.2
var up := 0.5
var focus := 1.1
var follow := true
func _process(_d):
	if cam and follow and main:
		var p: Vector3 = main.player.global_position + Vector3(0, focus, 0)
		cam.global_position = p + Vector3(sin(yaw), 0, cos(yaw)) * dist + Vector3(0, up, 0)
		cam.look_at(p)
func snap(label: String):
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(480, 480 * im.get_height() / im.get_width())
	cells.append(im)
	print("shot ", label, " mode=", main.player.up_mode, "/", main.player.low_mode)
func hold(sec: float):
	await get_tree().create_timer(sec).timeout
func hits(a: String):
	Input.action_press(a)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(a)
func _ready():
	var args := OS.get_cmdline_user_args()
	var want: PackedStringArray = args[1].split(",") if args.size() > 1 else PackedStringArray(["idle", "run", "armed", "slash1", "slash2", "spin", "block", "flint", "crossbow", "blunder", "blaster", "jump", "fall", "glide", "swim", "roll", "hats", "helm"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.tod = 0.42
	await hold(1.2)
	main.hud.visible = false
	var p = main.player
	var spot := Vector3(2, 2.2, 6)
	p.global_position = spot
	p.facing = Vector3(0, 0, 1)
	main.cam_rig.yaw = PI
	cam = Camera3D.new()
	cam.fov = 38.0
	main.add_child(cam)
	cam.make_current()
	await hold(0.8)
	yaw = 0.5
	if "idle" in want:
		await snap("idle")
		yaw = PI + 0.5
		await hold(0.1)
		await snap("idle back")
		yaw = 0.5
	if "run" in want:
		for y in [1.57, 0.5, PI + 0.5]:
			p.global_position = spot + Vector3(-3, 0, -2)
			main.cam_rig.yaw = PI
			yaw = y
			Input.action_press("move_forward")
			await hold(0.62 + y * 0.03)
			await snap("run")
			Input.action_release("move_forward")
		p.global_position = spot
		await hold(0.4)
	if "armed" in want:
		p.armed = 5.0
		await hold(0.4)
		await snap("armed")
		yaw = PI + 0.6
		await hold(0.1)
		await snap("armed back")
		yaw = 0.5
	if "sweep" in want:
		# Frame by frame, slowed down, from behind like in play.
		yaw = PI + 0.25
		up = 2.0
		dist = 6.0
		Engine.time_scale = 0.12
		for n in 3:
			Input.action_press("attack")
			await get_tree().physics_frame
			await get_tree().physics_frame
			Input.action_release("attack")
			for k in 5:
				await snap("sweep")
				await hold(0.042 if n < 2 else 0.075)
			await hold(0.10 if n < 2 else 0.3)
		Engine.time_scale = 1.0
		yaw = 0.5
		up = 0.5
		dist = 4.2
	if "slash1" in want:
		p.combo_window = 0.0
		await hits("attack")
		await snap("slash1 a")
		await hold(0.06)
		await snap("slash1 b")
		await hold(0.2)
		if "slash2" in want:
			await hits("attack")
			await hold(0.06)
			await snap("slash2")
			await hold(0.2)
			if "spin" in want:
				await hits("attack")
				await hold(0.12)
				await snap("spin")
				await hold(0.8)
	if "block" in want:
		Input.action_press("shield")
		p.facing = Vector3(0, 0, 1)
		await hold(0.5)
		await snap("block")
		yaw = 1.57
		await hold(0.1)
		await snap("block side")
		yaw = 0.5
		Input.action_release("shield")
		await hold(0.3)
	main.weapons.owned = ["Flintlock", "Crossbow", "Blunderbuss", "Gale Blaster"]
	for g in [["flint", "Flintlock"], ["crossbow", "Crossbow"], ["blunder", "Blunderbuss"], ["blaster", "Gale Blaster"]]:
		if g[0] in want:
			main.weapons.current = g[1]
			p.show_gun(g[1])
			main.cam_rig.yaw = PI
			main.cam_rig.pitch = -0.05
			Input.action_press("aim")
			await hold(0.6)
			dist = 3.2
			focus = 1.3
			yaw = 0.9
			await hold(0.1)
			await snap(g[0])
			yaw = PI - 0.9
			await hold(0.1)
			await snap(g[0] + " back")
			Input.action_release("aim")
			dist = 4.2
			focus = 1.1
			yaw = 0.5
			await hold(0.2)
	if "jump" in want:
		await hits("jump")
		await hold(0.12)
		await snap("jump")
		await hold(0.42)
		await snap("fall")
		await hold(0.5)
	if "glide" in want:
		main.has_glider = true
		p.global_position = spot + Vector3(0, 9, 0)
		await hold(0.3)
		Input.action_press("jump")
		Input.action_press("move_forward")
		await hold(0.7)
		await snap("glide")
		yaw = PI + 0.5
		up = 1.6
		await hold(0.1)
		await snap("glide back")
		up = 0.5
		yaw = 0.5
		Input.action_release("jump")
		Input.action_release("move_forward")
	if "roll" in want:
		p.global_position = spot
		await hold(0.6)
		await hits("roll")
		await hold(0.1)
		yaw = 1.57
		await snap("roll")
		await hold(0.5)
	if "swim" in want:
		p.global_position = Vector3(30, 0.4, 22)
		yaw = 1.0
		up = 1.6
		await hold(1.2)
		await snap("tread")
		Input.action_press("move_forward")
		await hold(1.0)
		await snap("swim")
		Input.action_release("move_forward")
		up = 0.5
	if "hats" in want:
		p.global_position = spot
		p.facing = Vector3(0, 0, 1)
		dist = 2.4
		focus = 1.75
		up = 0.3
		await hold(0.6)
		for hat in ["Straw Hat", "Sailor Cap", "Tricorn", "Ember Circlet", "Gale Crown", "Horned Helm", "Wolf Hood"]:
			p.set_hat(hat)
			yaw = 0.6
			await hold(0.15)
			await snap(hat)
		p.set_hat("")
		dist = 4.2
		focus = 1.1
		up = 0.5
	if "town" in want:
		# Every islander, idle and then talking.
		main.nyx.visible = true
		var folk: Array = main.get_children().filter(func(n): return n is StaticBody3D and "style" in n and "chat" in n)
		follow = false
		for n in folk:
			var h := 0.85 if n.style == "wren" else (1.25 if n.style in ["scholar", "brawler"] else 1.15)
			var away := Vector3(0, 0, 1)
			main.state = "map"
			p.visible = false
			n.visual.rotation.y = PI
			for talking in [false, true]:
				main.state = "dialog" if talking else "map"
				p.global_position = n.global_position + away * 3.0 + Vector3(0, 0.2, 0)
				p.velocity = Vector3.ZERO
				for k in 40:
					p.global_position = n.global_position + away * 3.0 + Vector3(0, 0.2, 0)
					await get_tree().physics_frame
				var f: Vector3 = n.global_position + Vector3(0, h, 0)
				cam.global_position = f + Vector3(-1.3, 0.25, 3.2)
				cam.look_at(f)
				await hold(0.05)
				await snap(n.style)
		main.state = "play"
		p.visible = true
		follow = true
	if "helm" in want:
		var b = main.boat
		b.global_position = Vector3(60, 0, 210)
		p.global_position = b.global_position + Vector3(0, 1, 0)
		main._board_boat()
		cam.make_current()
		b.anchored = false
		b.heading = atan2(-main.wind_dir.x, -main.wind_dir.z) + 1.3
		b.set_sail_level(2)
		await hold(2.5)
		for q in [[0.6, 1.3], [PI + 0.5, 1.6], [PI * 0.5, 0.5]]:
			yaw = b.heading + PI + q[0] if q[0] < 3.0 else b.heading + q[0] - PI
			if q[0] == PI * 0.5:
				yaw = b.heading + PI * 0.5
			up = q[1]
			await hold(0.1)
			await snap("helm")
	var cols := 5
	var w: int = cells[0].get_width()
	var h: int = cells[0].get_height()
	var rows := int(ceil(cells.size() / float(cols)))
	var out := Image.create(w * cols, h * rows, false, Image.FORMAT_RGBA8)
	for i in cells.size():
		out.blit_rect(cells[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	out.save_png(OUT + "pose_" + args[0] + ".png")
	get_tree().quit()
