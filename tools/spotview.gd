extends Node
## Dev-only: close looks at places where something stood off the ground or in the way.
const OUT := "/tmp/claude-0/s/611976034616/scratchpad/wt/_out/landfix/"
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	main.hud.visible = false
	main.tod = 0.42
	main.player.set_physics_process(false)
	await get_tree().create_timer(0.4).timeout
	var cam := Camera3D.new(); cam.fov = 52; cam.far = 1500; main.add_child(cam); cam.make_current()
	main.cam_rig.set_process(false)
	var only := OS.get_cmdline_user_args()
	for q in [["marlo", Vector3(170, 0, 150), Vector3(-7.5, 2.6, 15.5), Vector3(1.0, 1.9, 12.4)], ["marlo_front", Vector3(170, 0, 150), Vector3(0.6, 3.2, 20.5), Vector3(0.6, 2.4, 10)],
			["hatch", Vector3(13, 0, 135), Vector3(0.6, 3.6, 8.5), Vector3(0, 2.4, 0)], ["hatch_side", Vector3(13, 0, 135), Vector3(-6.5, 4.6, 8.0), Vector3(0.6, 2.2, 3.0)],
			["morel", Vector3(-244, 0, -78), Vector3(9.0, 3.4, -1.6), Vector3(10.6, 2.4, -7.2)], ["morel_side", Vector3(-244, 0, -78), Vector3(17.0, 2.6, -8.0), Vector3(10.0, 2.2, -7.6)],
			["captain", Vector3(12.5, 0, -2.2), Vector3(3.5, 2.8, 3.8), Vector3(0, 2.2, 0)],
			["s_ruin", Vector3(28, 0, 153.5), Vector3(-3.4, 2.2, 3.0), Vector3(0, 1.8, 0)], ["s_gull", Vector3(-146, 0, 122.5), Vector3(-3.4, 2.2, 3.0), Vector3(0, 1.8, 0)],
			["s_stone", Vector3(-10.5, 0, -9), Vector3(-3.4, 2.2, 3.0), Vector3(0, 1.8, 0)], ["s_wind", Vector3(-56.5, 0, 156.5), Vector3(-3.4, 2.2, 3.0), Vector3(0, 1.8, 0)],
			["s_fort", Vector3(157.2, 0, -140.9), Vector3(-3.4, 2.2, 3.0), Vector3(0, 1.8, 0)], ["s_reach", Vector3(91.5, 0, -243), Vector3(-3.4, 2.2, 3.0), Vector3(0, 1.8, 0)],
			["cave", Vector3(700, 300, 680), Vector3(0, 2.0, 7.0), Vector3(0, 4.5, -1)]]:
		if not only.is_empty() and not only.has(q[0]):
			continue
		main.in_cave = q[1].y > 100.0
		cam.global_position = q[1] + q[2]
		cam.look_at(q[1] + q[3])
		main.cam_rig.global_position = cam.global_position
		main.player.global_position = q[1] + Vector3(0, -40 if q[1].y < 100.0 else 0, 0)
		await get_tree().create_timer(0.7).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OUT + "sv_%s.png" % q[0])
	get_tree().quit()
