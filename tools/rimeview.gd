extends Node
## Dev-only: Rimehold from several spots. Args: tag [shot names]
const OUT := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
var main
var cam: Camera3D
var cells: Array = []
func shot(from: Vector3, to: Vector3, tod := 0.42, wait := 0.7, fov := 55.0):
	main.tod = tod
	cam.fov = fov
	cam.global_position = from
	cam.look_at(to)
	main.cam_rig.global_position = from
	await get_tree().create_timer(wait).timeout
	main.tod = tod
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	cells.append(im)
func _ready():
	var args := OS.get_cmdline_user_args()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(1.0).timeout
	main.hud.visible = false
	var p = main.player
	var c: Vector3 = main.rimehold.POS
	p.global_position = c + Vector3(2.0, 2.4, 6.0)
	p.invuln = 9999.0
	main.cam_rig.set_process(false)
	main.cam_rig.set_physics_process(false)
	cam = Camera3D.new()
	cam.far = 1500.0
	main.add_child(cam)
	cam.make_current()
	if args.size() > 1:
		main.nyx.visible = true
		await shot(Vector3(-22.5, 4.0, 9.0), Vector3(-16.5, 1.6, 3.4), 0.93, 1.2)
		var g: Node3D = main.birds[0].node
		for k in 3:
			cam.global_position = g.global_position + Vector3(2.5, 0.8, 3.0)
			await shot(g.global_position + Vector3(2.5, 0.8, 3.0), g.global_position, 0.42, 0.05)
		_finish(args[0])
		return
	await shot(c + Vector3(34, 13, 38), c + Vector3(0, 3, 0))
	await shot(c + Vector3(3, 4.2, 15), c + Vector3(3.0, 3.2, -4))
	await shot(c + Vector3(-1.5, 4.0, 7.0), main.rimehold.arena + Vector3(-1.5, 1.0, -6))
	await shot(c + Vector3(-5.0, 4.4, 13.0), c + Vector3(-12, 2.0, 4))
	await shot(c + Vector3(8.6, 3.0, 7.8), c + Vector3(5.0, 2.9, 3.0), 0.42, 0.7, 45.0)
	var k: Vector3 = main.rimehold.CALVING
	await shot(k + Vector3(20, 12, 20), k + Vector3(0, 5, 0))
	var w: Vector3 = main.rimehold.SKERRY
	await shot(w + Vector3(7, 5.5, 13), w + Vector3(0, 2, -1))
	await shot(c + Vector3(20, 6, 46), c + Vector3(-8, 24, -40), 0.93, 1.0, 65.0)
	_finish(args[0])


func _finish(tag: String):
	var cols := 2
	var W: int = cells[0].get_width()
	var H: int = cells[0].get_height()
	var out := Image.create(W * cols, H * int(ceil(cells.size() / 2.0)), false, Image.FORMAT_RGBA8)
	for i in cells.size():
		out.blit_rect(cells[i], Rect2i(0, 0, W, H), Vector2i((i % cols) * W, (i / cols) * H))
	out.save_png(OUT + "rime_" + tag + ".png")
	get_tree().quit()
