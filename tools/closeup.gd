extends Node
## Dev-only: walks round something in the game and takes its picture. OUT= folder, TOD=, FOV=. Each arg is name;what;from|from;at
## where `what` is a property path from main (boat, balloon) or x,y,z, each `from` is x,y,z off it, turning with it, and `at`
## is where to look, off it as well.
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
	if OS.get_environment("UP") != "": main.airship.beaten = true
	main.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.40
	main.weather_timer = 999.0
	main.player.set_physics_process(false)
	var cam := Camera3D.new()
	cam.fov = float(OS.get_environment("FOV")) if OS.get_environment("FOV") != "" else 50.0
	cam.near = 0.05
	cam.far = 1500.0
	main.add_child(cam)
	cam.make_current()
	main.cam_rig.set_process(false)
	for one in " ".join(OS.get_cmdline_user_args()).split(" ", false):
		var a := one.split(";")
		var k := 0
		for from in a[2].split("|"):
			for z in 15:
				var at := Transform3D()
				if a[1].contains(","): at.origin = _v(a[1])
				else:
					var n: Node3D = main.get_indexed(a[1])
					at = Transform3D(Basis(Vector3.UP, n.global_rotation.y), n.global_position)
				main.player.global_position = at * _v(from) + Vector3(0, 60, 0)
				cam.look_at_from_position(at * _v(from), at * _v(a[3]))
				RenderingServer.global_shader_parameter_set("player_pos", Vector3(0, -900, 0))
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [OS.get_environment("OUT"), a[0], k])
			k += 1
	get_tree().quit()
