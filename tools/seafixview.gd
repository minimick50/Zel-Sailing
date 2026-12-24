extends Node
## Pictures of backing water and of the anchor prompt off a beach, by day and night.
const OUT := "/tmp/claude-0/s/611976034616/scratchpad/wt/_out/seafix/"
var main
func snap(n: String):
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(0.5).timeout
	main.hud.banner_time = 0.0
	main._board_boat()
	main.player.invuln = 1e9
	main.hud.controls_label.modulate.a = 0.0
	var b = main.boat
	Input.action_press("move_back")
	for shot in [["day_side", 0.42, 2.2], ["day_helm", 0.42, 0.0], ["night_side", 0.95, 2.2]]:
		main.tod = shot[1]
		main.phantom_tonight = true
		b.global_position = Vector3(0, 0, 52.0 if shot[2] == 0.0 else 74.0)
		b.heading = 0.0
		b.anchored = false
		b.sail_level = 0
		main.cam_rig.yaw = shot[2]
		main.cam_rig.distance = 11.0
		main.cam_rig.snap()
		for i in 70:
			b.speed = 12.0
			b.global_position.z = maxf(b.global_position.z, 34.0 if shot[2] == 0.0 else 60.0)
			main.cam_rig.yaw = shot[2]
			main.cam_rig.idle_look = 0.0
			await get_tree().physics_frame
		main.cam_rig.snap()
		await snap(shot[0])
		if shot[0] == "day_side":
			for k in 3:
				await get_tree().physics_frame
				await snap("seq%d" % k)
	Input.action_release("move_back")
	get_tree().quit()
