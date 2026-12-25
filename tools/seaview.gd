extends Node
## Dev-only: at the tiller, through the game's own camera. SHOTS= folder, TOD=, RAIN=1. Args: x,z:heading.
var main: Node


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	main.brine_heard = 3
	main.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.42
	main.weather_timer = 9999.0
	main.sloop_timer = 9999.0
	if OS.get_environment("RAIN") != "":
		main.rain = 1.0
		main.rain_target = 1.0
	var n := 0
	for a in OS.get_cmdline_user_args():
		var at := a.get_slice(":", 0).split(",")
		main.boat.global_position = Vector3(float(at[0]), 0, float(at[1]))
		main.boat.heading = float(a.get_slice(":", 1))
		if not main.player.in_boat: main._board_boat()
		main.cam_rig.yaw = main.boat.heading
		main.cam_rig.snap()
		main.boat.sail_level = 2
		main.boat.anchored = false
		for i in 40: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/sea_%d.png" % [OS.get_environment("SHOTS"), n])
		n += 1
	get_tree().quit()
