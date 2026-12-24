extends Node
## Dev-only: pictures of some of the Stair's floors. OUT = folder, FLOORS = "1,6,11,16".
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	main.hud.visible = false
	var size := func(m): return (load("res://scripts/toon.gd").model(m) as Mesh).get_aabb()
	for m in OS.get_cmdline_user_args(): print("[box] ", m, " ", size.call(m))
	main.player.invuln = 9999.0
	for f in OS.get_environment("FLOORS").split(","):
		main.stair.rng.seed = int(f)
		main.stair.go_down(int(f))
		main.stair.phase = "idle"
		await get_tree().create_timer(0.8).timeout
		main.cam_rig.set_process(false)
		var cam := Camera3D.new()
		cam.fov = 70
		main.add_child(cam)
		cam.make_current()
		cam.global_position = main.stair.to_global(Vector3(7.5, 5.2, 8.6))
		cam.look_at(main.stair.to_global(Vector3(-1.5, 0.8, -3.5)))
		for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/stair%s.png" % [OS.get_environment("OUT"), f])
		cam.queue_free()
		main.stair.leave()
	get_tree().quit()
