extends Node
## Dev-only: looks round Driftmarket by day and night.
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.hud.visible = false
	main.game_best = {"marlin": 300}
	main.driftmarket.show_catch()
	await get_tree().create_timer(0.6).timeout
	var c: Vector3 = main.driftmarket.POS
	main.player.global_position = c + Vector3(0, 1.6, 2)
	var cam := Camera3D.new()
	cam.far = 1500
	cam.fov = 62
	main.add_child(cam)
	cam.make_current()
	main.cam_rig.set_process(false)
	for q in [["a", Vector3(24, 13, 30), Vector3(0, 1.5, -2), 0.45], ["b", Vector3(1, 4.2, 11.5), Vector3(-1, 2.6, -8), 0.45], ["c", Vector3(6.5, 3.2, 3.5), Vector3(14, 2.6, -3), 0.45],
			["d", Vector3(-6, 3.2, 2.5), Vector3(-14, 2.6, -1.5), 0.45], ["e", Vector3(-4.0, 3.2, -2.6), Vector3(-5.2, 2.2, -5.8), 0.45], ["f", Vector3(-0.5, 3.0, 4.2), Vector3(4.6, 2.5, 7.6), 0.45],
			["g", Vector3(20, 9, 27), Vector3(-2, 5, -2), 0.95], ["h", Vector3(4, 3.6, 6), Vector3(-5, 4, -8), 0.95], ["i", Vector3(34, 9, -8), Vector3(-4, 4, 0), 0.70]]:
		main.tod = q[3]
		cam.global_position = c + q[1]
		cam.look_at(c + q[2])
		main.cam_rig.global_position = cam.global_position
		if q[0] == "g":
			for k in 4: main.driftmarket.Fireworks.launch(main, c + Vector3(-17 + k * 2, 5, -8), 18.0)
			await get_tree().create_timer(1.25).timeout
		else:
			await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(SHOTS + "dv_%s.png" % q[0])
	get_tree().quit()
