extends Node
## Dev-only: a picture from anywhere. OUT = folder. Each argument is name=from/to, both x,y,z in the world,
## or name=Isle Name/from/to to measure from that isle.
func _vec(t: String) -> Vector3:
	var n := t.split_floats(",")
	return Vector3(n[0], n[1], n[2])

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	main.hud.visible = false
	main.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.42
	if OS.get_environment("LAMPS") != "":
		for f in main.bell.FOES: main.bell.wins[f.id] = 1
		main.bell._light_up()
	main.weather_timer = 999.0
	main.player.set_physics_process(false)
	await get_tree().create_timer(0.4).timeout
	var cam := Camera3D.new()
	cam.fov = 56
	cam.far = 1500
	main.add_child(cam)
	cam.make_current()
	main.cam_rig.set_process(false)
	for a in OS.get_cmdline_user_args():
		var parts := a.get_slice("=", 1).split("/")
		var from := Vector3.ZERO
		if parts.size() == 3:
			for isl in main.islands:
				if isl.name == parts[0]: from = isl.pos
			parts.remove_at(0)
		cam.global_position = from + _vec(parts[0])
		cam.look_at(from + _vec(parts[1]))
		main.cam_rig.global_position = cam.global_position
		main.player.global_position = cam.global_position + Vector3(0, -40, 0)
		main.boat.global_position = Vector3(cam.global_position.x, 0, cam.global_position.z) + cam.global_basis.z * 30.0
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/sp_%s.png" % [OS.get_environment("OUT"), a.get_slice("=", 0)])
	get_tree().quit()
