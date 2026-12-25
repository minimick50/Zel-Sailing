extends Node
## Dev-only: what you see when you get there: every isle through the game's own camera, stood where you'd land and looking
## up the isle. SHOTS= folder, TOD= time of day (0.4 is morning, 0.95 night), RAIN=1, PICK=x,y (0 to 1 across and
## down) says what's there; args: isles with _ for spaces.
var main: Node


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	main.brine_heard = 3
	main.hud.visible = OS.get_environment("HUD") != ""
	main.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.42
	main.weather_timer = 9999.0
	if OS.get_environment("RAIN") != "":
		main.weather = "rain" if "weather" in main else null
		main.rain = 1.0
	for a in OS.get_cmdline_user_args():
		var n := a.replace("_", " ")
		var isl: Dictionary = main.lease._isle(n)
		var at: Vector3 = main.lease.sites[n].stop if main.lease.sites.has(n) else isl.pos + Vector3(isl.r * 0.8, 3, 0)
		if main.player.in_boat: main._leave_boat()
		main.player.global_position = at + Vector3.UP * 0.6
		main.player.health = 99
		main.player.invuln = 99.0
		var in_: Vector3 = (isl.pos - at) * Vector3(1, 0, 1)
		main.cam_rig.yaw = atan2(-in_.x, -in_.z)
		main.player.facing = in_.normalized()
		main.cam_rig.snap()
		for i in 26: await get_tree().process_frame
		if OS.get_environment("PICK") != "":
			load("res://tools/pick.gd").what(main, a)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/arrive_%s%s.png" % [OS.get_environment("SHOTS"), a, OS.get_environment("TAG")])
	get_tree().quit()
