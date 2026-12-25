extends Node
## Dev-only: indoors and under water, through the game's own camera. SHOTS= folder, TOD= time of day. Args: a house's
## id (brine, pub, granny...), reef:tub:x,z:yaw, or cave:<dungeon>:x,y,z:yaw. A house can have :x,z:yaw as well.
var main: Node


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	main.brine_heard = 3
	main.reef.bucket = 1
	main.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.42
	main.weather_timer = 9999.0
	if main.player.in_boat: main._leave_boat()
	var n := 0
	for a in OS.get_cmdline_user_args():
		var bit := a.split(":")
		main.player.health = 99
		main.player.invuln = 999.0
		var yaw := 0.0
		if bit[0] == "reef":
			main.reef.go_down(["tub", "grass", "riddance"].find(bit[1]))
			var q := bit[2].split(",")
			main.player.global_position = main.reef.origin() + main.reef.on(main.reef.site, float(q[0]), float(q[1]), 0.6)
			yaw = float(bit[3])
		elif bit[0] == "cave":
			var room: Node3D = main.get(bit[1])
			room.enter()
			var q := bit[2].split(",")
			main.player.global_position = room.to_global(Vector3(float(q[0]), float(q[1]), float(q[2])))
			yaw = float(bit[3])
		else:
			main.indoors.enter(bit[0])
			yaw = main.cam_rig.yaw
			if bit.size() > 1:
				var q := bit[1].split(",")
				main.player.global_position = main.indoors.ORIGIN + Vector3(float(q[0]), 0.1, float(q[1]))
				yaw = float(bit[2])
		main.player.velocity = Vector3.ZERO
		main.cam_rig.yaw = yaw
		main.player.facing = Vector3(-sin(yaw), 0, -cos(yaw))
		main.cam_rig.snap()
		main.hud.visible = false
		for i in 24: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/in_%s_%d.png" % [OS.get_environment("SHOTS"), a.replace(":", "_").replace(",", "_"), n])
		n += 1
		if main.indoors.inside != "": main.indoors.leave()
		if main.reef.inside: main.reef.come_up()
		await get_tree().process_frame
	get_tree().quit()
