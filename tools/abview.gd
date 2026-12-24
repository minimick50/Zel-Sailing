extends Node
## Dev-only: fixed views with everything held still, for comparing two builds. OUT = folder, VIEWS = some of them.
func _ready():
	seed(7)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	main.hud.visible = false
	main.weather_timer = 999.0
	main.player.set_physics_process(false)
	var cam := Camera3D.new()
	cam.far = 1500
	cam.fov = 60
	main.add_child(cam)
	main.cam_rig.set_process(false)
	var d: Vector3 = main.driftmarket.POS
	for v in [["home", Vector3(13, 5, 15), Vector3(0, 3, -2)], ["far", Vector3(34, 9, 34), Vector3(0, 3, 0)], ["npc", Vector3(10.0, 3.6, 2.2), Vector3(12.5, 2.6, -2.2)], ["drift", d + Vector3(7, 3.6, 6), d + Vector3(-5, 2, -5)], ["ember", Vector3(-190, 7, 55), Vector3(-206, 3, 35)]]:
		if OS.get_environment("VIEWS") != "" and not v[0] in OS.get_environment("VIEWS").split(","):
			continue
		main.tod = 0.42
		main.time = 100.0
		cam.make_current()
		cam.global_position = v[1]
		cam.look_at(v[2])
		main.cam_rig.global_position = v[1]
		for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("OUT"), v[0]])
	get_tree().quit()
