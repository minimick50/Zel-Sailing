extends Node
## Dev-only: pictures of the trials. Args: ids. For each: the stone, the ground from above, and what you see.
## OUT = folder. AT = how many seconds into it (default 6).
const TrialsScript = preload("res://scripts/trials.gd")
var main: Node


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	get_viewport().disable_3d = true
	add_child(main)
	main.start_game()
	main.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.40
	while not main.places.done:
		await get_tree().process_frame
	var cam := Camera3D.new()
	cam.far = 900.0
	cam.fov = 62.0
	add_child(cam)
	for id in OS.get_cmdline_user_args():
		var tr: Node3D = main.trials
		var q: Dictionary = TrialsScript.info(id)
		var s: Dictionary = tr.stones[id]
		main.player.respawn(tr.beside(id))
		for i in 12:
			await get_tree().process_frame
		main.hud.visible = false
		var front := Vector3(sin(s.yaw + PI), 0, cos(s.yaw + PI))
		cam.make_current()
		cam.global_position = s.at + front * 6.0 + front.cross(Vector3.UP) * 3.0 + Vector3.UP * 2.6
		cam.look_at(s.at + Vector3.UP * 1.3)
		await _snap(id + "_0")
		cam.global_position = s.at + front * 9.0 + Vector3.UP * 26.0
		cam.look_at(s.at + front * 2.0)
		await _snap(id + "_1")
		tr.begin(id)
		main.hud.visible = true
		main.cam_rig.cam.make_current()
		while tr.phase != "go" and tr.on != "":
			await get_tree().process_frame
		var secs := float(OS.get_environment("AT")) if OS.get_environment("AT") != "" else 6.0
		while tr.phase == "go" and tr.game.t < secs:
			await get_tree().process_frame
		await _snap(id + "_2")
		if tr.phase == "go":
			var mid: Vector3 = tr.ground.global_position if tr.ground != null else tr.game.pen if q.kind == "herd" else tr.middle(id)
			cam.make_current()
			cam.global_position = mid + Vector3(9.0, 9.5, 13.0)
			cam.look_at(mid)
			await _snap(id + "_3")
		tr._clear()
		main.cam_rig.cam.make_current()
	get_tree().quit()


func _snap(n: String) -> void:
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + n + ".png")
	get_viewport().disable_3d = true
