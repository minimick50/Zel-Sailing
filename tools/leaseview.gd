extends Node
## Dev-only: pictures of the Redsail offices. Args: isle names with _ for spaces; WON=1 for yours. OUT = folder.
var main: Node


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	get_viewport().disable_3d = true
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	main.tod = 0.40
	while not main.lease.built:
		await get_tree().process_frame
	var cam := Camera3D.new()
	cam.far = 900.0
	cam.fov = 58.0
	add_child(cam)
	for a in OS.get_cmdline_user_args():
		var n := a.replace("_", " ")
		if not main.lease.sites.has(n):
			print("no site on ", n, " ", main.places.dropped)
			continue
		var s: Dictionary = main.lease.sites[n]
		if OS.get_environment("WON") != "":
			main.lease.mine[n] = "fought"
			main.lease.guns[n] = 2
			main.lease._dress(n)
		var turn := Basis(Vector3.UP, s.yaw)
		main.player.respawn(s.at + turn * Vector3(1.2, 0.5, -3.4))
		main.hud.visible = false
		cam.make_current()
		for i in 40:
			await get_tree().process_frame
		var shots := [[s.at + turn * Vector3(3.6, 2.4, -7.6), s.at + Vector3.UP * 1.5], [s.at + turn * Vector3(-13, 9.0, -15), s.at + Vector3.UP * 1.0]]
		if s.has("bell") and OS.get_environment("MORE") != "":
			shots.append([s.bell + turn * Vector3(2.0, 1.9, -4.4), s.bell + Vector3.UP * 1.4])
			shots.append([s.stop + Basis(Vector3.UP, s.stop_yaw) * Vector3(2.4, 2.2, -4.6), s.stop + Vector3.UP * 1.4])
			for g in s.guns:
				shots.append([g.node.global_position + g.node.global_basis * Vector3(3.2, 2.4, 3.8), g.node.global_position + Vector3.UP * 0.6])
		for k in shots.size():
			cam.global_position = shots[k][0]
			cam.look_at(shots[k][1])
			for i in 3:
				await get_tree().process_frame
			get_viewport().disable_3d = false
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/%s_%d.png" % [a.to_lower().replace("'", ""), k])
			get_viewport().disable_3d = true
	get_tree().quit()
