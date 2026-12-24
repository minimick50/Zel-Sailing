extends Node
## Dev-only: close looks at what dress.gd puts down.
const SHOTS := "/tmp/claude-0/s/611976034616/scratchpad/shots/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.hud.visible = false
	main.tod = 0.42
	main.player.set_physics_process(false)
	await get_tree().create_timer(0.4).timeout
	var cam := Camera3D.new(); cam.fov = 52; cam.far = 1500; main.add_child(cam); cam.make_current()
	main.cam_rig.set_process(false)
	for q in [["ruin", Vector3(25, 0, 140), Vector3(4, 3.4, -28), Vector3(1, 2.4, -12)], ["gull", Vector3(-150, 0, 110), Vector3(26, 4.4, 14), Vector3(10, 2.6, 6)], ["stone", Vector3(-110, 0, -40), Vector3(-3, 3.4, -14.5), Vector3(0, 2.6, -3)],
			["ring", Vector3(170, 0, 150), Vector3(2, 4.2, 7), Vector3(-1, 2.2, -14)], ["windspire", Vector3(-60, 0, 156), Vector3(8, 3.6, 10), Vector3(0, 2.6, 0)], ["home", Vector3(0, 0, 0), Vector3(1, 4.6, 16.5), Vector3(-1.5, 1.8, 7)],
			["ember", Vector3(-205, 0, 35), Vector3(17, 4.0, 19), Vector3(4, 2.6, 6)], ["fort", Vector3(165, 0, -150), Vector3(-1, 5.0, 8), Vector3(-1, 2.0, -3)], ["breezy", Vector3(105, 0, -50), Vector3(12.5, 3.8, 9), Vector3(5, 3.2, -1)]]:
		cam.global_position = q[1] + q[2]
		cam.look_at(q[1] + q[3])
		main.cam_rig.global_position = cam.global_position
		main.player.global_position = q[1] + Vector3(0, -40, 0)
		await get_tree().create_timer(0.7).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(SHOTS + "lm_%s.png" % q[0])
	get_tree().quit()
