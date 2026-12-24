extends Node
## Dev-only: looks round the Kettle and the Quiet. Args pick shots by letter.
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.tod = 0.42
	main.weather_timer = 999.0
	var q = main.quiet
	var cam := Camera3D.new()
	cam.far = 1500
	cam.fov = 62
	main.add_child(cam)
	main.cam_rig.set_process(false)
	var want := OS.get_cmdline_user_args()
	var y: Vector3 = q.YARD
	for s in [["a", 0, Vector3(11, 6.5, 13), Vector3(0, 2.4, 0)], ["b", 1, Vector3(2.5, 2.6, 5.5), Vector3(-1, 1.8, -8)], ["c", 1, Vector3(0.5, 3.0, -19), Vector3(0, 2.4, -34)], ["d", 1, Vector3(-3, 6.5, -44), Vector3(3, 1.5, -58)],
			["e", 1, Vector3(-2.5, 2.4, -26.5), Vector3(-9.6, 1.9, -27.4)], ["f", 1, y + Vector3(6, 3.2, 15), y + Vector3(-0.5, 3.4, 0)], ["g", 2, y + Vector3(8.0, 3.2, 9.5), y + Vector3(0, 2.8, 0)], ["h", 3, y + Vector3(7.5, 2.8, 5.5), y + Vector3(0, 2.4, 0)],
			["i", 1, Vector3(-6.6, 1.9, -4.6), Vector3(-9.0, 0.6, -7.0)], ["j", 1, Vector3(4.2, 3.2, -10.5), Vector3(2.0, 3.0, -8.0)]]:
		if not want.is_empty() and not want.has(s[0]): continue
		var o: Vector3 = q.KETTLE if s[1] == 0 else q.ORIGIN
		if s[1] > 0 and not q.inside:
			q.go_down()
		if s[1] == 0:
			main.player.global_position = o + Vector3(1.2, 2.0, 0.5)
		if s[0] == "e":
			for e in get_tree().get_nodes_in_group("morays"): e.mode = "lunge"; e.timer = 5.0
		if s[1] >= 2:
			main.player.global_position = q.at(y + Vector3(2.5, 0.6, 5.0))
			q.rung = [0, 1, 2]
			q.sexton._wake()
			q.sexton.timer = 0.05
			await get_tree().create_timer(0.5).timeout
			q.sexton.mode = "stunned" if s[1] == 3 else "slam_wind"
			q.sexton.timer = 0.6 if s[1] == 2 else 6.0
			q.sexton.aim = main.player.global_position
		cam.make_current()
		cam.global_position = o + s[2]
		cam.look_at(o + s[3])
		main.cam_rig.global_position = cam.global_position
		main.hud.visible = false
		if s[0] in ["b", "c", "d", "e", "i", "j"]:
			main.player.global_position = o + s[3] + Vector3(1.4, -1.2, 1.5) if s[0] in ["b", "c"] else o + Vector3(0, 1, 0)
		q.air = 40.0
		await get_tree().create_timer(0.55).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(SHOTS + "qv_%s.png" % s[0])
	get_tree().quit()
