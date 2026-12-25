extends Node
## Dev-only: a play at the theatre barge, from a seat. OUT= folder. Args: which great foes (mother, hawk, king and so on).
var OUT := OS.get_environment("OUT") + "/"
func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	for i in 20: await get_tree().process_frame
	main.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.42
	main.weather_timer = 999.0
	var th = main.theatre
	main.player.global_position = th.global_position + Vector3(0, 2.0, 12.0)
	for i in 30: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OUT + "play_outside.png")
	for id in OS.get_cmdline_user_args():
		main.set(main.might.GREAT[id][0], true)
		th.start(id)
		var n := 0
		for i in 260:
			await get_tree().process_frame
			if i in [20, 60, 100, 150, 200, 255]:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(OUT + "play_%s_%d.png" % [id, n])
				n += 1
		th.stop()
		if main.state == "dialog": main.hud.dialog_open = false
		main.state = "play"
	get_tree().quit()
