extends Node
## Dev-only: a picture of anything from anywhere. SHOTS= folder; args: name x,y,z x,y,z (from, at) and again.
var main: Node


func _v(s: String) -> Vector3:
	var q := s.split(",")
	return Vector3(float(q[0]), float(q[1]), float(q[2]))


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	main.hud.visible = false
	main.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.40
	main.weather_timer = 999.0
	main.player.set_physics_process(false)
	main.player.global_position = Vector3(0, 300, 0)
	var cam := Camera3D.new()
	cam.fov = 55.0
	cam.far = 1500.0
	main.add_child(cam)
	cam.make_current()
	main.cam_rig.set_process(false)
	var a := OS.get_cmdline_user_args()
	for i in range(0, a.size() - 2, 3):
		cam.look_at_from_position(_v(a[i + 1]), _v(a[i + 2]))
		RenderingServer.global_shader_parameter_set("player_pos", Vector3(0, -900, 0))
		for k in 14: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), a[i]])
	get_tree().quit()
