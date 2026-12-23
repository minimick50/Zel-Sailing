extends Node
## Dev-only: SHOTS=folder: the hero on top of things, and the chart with everywhere on it.
const Land = preload("res://scripts/land.gd")
var main
func snap(what: String) -> void:
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), what])
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://gale_isles_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await get_tree().create_timer(0.6).timeout
	main.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.36
	main.hud.banner_time = 0.0
	for w in OS.get_cmdline_user_args():
		if w == "chart":
			for isl in main.islands:
				if isl.name != "": main.visited.append(isl.name)
			main.hud.map_open = true
			await get_tree().create_timer(0.3).timeout
			await snap("chart")
			main.hud.map_open = false
			continue
		if w == "ride":
			main.mainland.beaten = true
			main.player.get_up_on()
			continue
		if w == "laird":
			main.mainland.called = true
			main.player.max_health = 90
			main.player.health = 90
			continue
		if w == "still":
			for e in get_tree().get_nodes_in_group("enemies"): e.queue_free()
			main.hud.visible = false
			continue
		# key/x,z/yaw in degrees/how high, if it's not on the ground/seconds to wait
		var bits := w.split("/")
		for isl in main.islands:
			if isl.get("land", {}).get("key", "") == bits[0]:
				var q := bits[1].split(",")
				var p: Vector3 = isl.pos + Vector3(float(q[0]), 0, float(q[1]))
				p.y = Land.ground(isl, p) + 0.1 if bits.size() < 4 or bits[3] == "" else float(bits[3])
				main.player.global_position = p
				main.player.velocity = Vector3.ZERO
				main.cam_rig.yaw = deg_to_rad(float(bits[2]))
				main.cam_rig.snap()
				for i in 6: await get_tree().physics_frame
				if bits.size() > 4:
					await get_tree().create_timer(float(bits[4])).timeout
				main.cam_rig.snap()
				await snap("%s_%s" % [bits[0], bits[1].replace(",", "_")])
	get_tree().quit()
