extends Node
## Dev-only: the ground itself, from where you'd be stood. SHOTS= folder; args: isles (with _ for spaces). Two pictures of
## each: at the foot of its steepest bit, and along the edge of its highest.
const Land = preload("res://scripts/land.gd")
var main: Node


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	main.hud.visible = false
	main.tod = 0.40
	main.weather_timer = 999.0
	main.player.set_physics_process(false)
	var cam := Camera3D.new()
	cam.fov = 62.0
	cam.far = 1500.0
	main.add_child(cam)
	cam.make_current()
	main.cam_rig.set_process(false)
	for a in OS.get_cmdline_user_args():
		var n := a.replace("_", " ")
		var isl: Dictionary = main.lease._isle(n)
		var land: Dictionary = isl.land
		var wide := float(Array(land.far).max())
		var foot := [0.0, Vector2.ZERO, Vector2.ZERO]
		var top := [0.0, Vector2.ZERO, Vector2.ZERO]
		for i in 40:
			for k in 40:
				var p := Vector2(i / 39.0 - 0.5, k / 39.0 - 0.5) * 2.0 * wide
				var y := Land.y_at(land, p.x, p.y)
				if y < 1.0: continue
				for d in 8:
					var way := Vector2.from_angle(d * TAU / 8.0)
					var up := Land.y_at(land, p.x + way.x * 3.4, p.y + way.y * 3.4) - y
					if up > foot[0] and y < 6.0: foot = [up, p, way]
					var down := y - Land.y_at(land, p.x + way.x * 3.0, p.y + way.y * 3.0)
					if y > 4.0 and down > 2.0 and y + down * 0.2 > top[0]: top = [y + down * 0.2, p, way]
		for q in [["foot", foot, -2.4, 0.9], ["edge", top, -1.2, -0.35]]:
			if q[1][0] <= 0.0: continue
			var at: Vector2 = q[1][1] + q[1][2] * q[2]
			var way: Vector2 = q[1][2]
			var eye := Vector3(isl.pos.x + at.x, maxf(Land.y_at(land, at.x, at.y), 0.3) + 1.7, isl.pos.z + at.y)
			var side := way.rotated(0.55)
			main.player.global_position = eye + Vector3(0, -900, 0)
			RenderingServer.global_shader_parameter_set("player_pos", Vector3(0, -900, 0))
			cam.look_at_from_position(eye, eye + Vector3(side.x, q[3] * 0.5, side.y))
			for i in 14: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/cliff_%s_%s.png" % [OS.get_environment("SHOTS"), a, q[0]])
	get_tree().quit()
