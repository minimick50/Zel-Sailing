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
		if id == "court":
			await _court(tr, cam)
			continue
		if id.begins_with("barn"):
			# The things on roofs, and the bird in the barn, and what's floating off the point.
			var k := int(id.substr(4))
			var v: Dictionary = main.trimmings.vanes[k % main.trimmings.vanes.size()]
			var at: Vector3 = v.n.global_position
			main.player.respawn(at + Vector3(4, 1, 6))
			main.hud.visible = false
			cam.make_current()
			for i in 14:
				await get_tree().process_frame
			cam.global_position = at + Vector3(3.6, 1.2, 4.6)
			cam.look_at(at + Vector3.UP * 0.4)
			await _snap(id + "_0")
			cam.global_position = at + Vector3(9, 3.5, 13)
			cam.look_at(at + Vector3.UP * 1.0)
			await _snap(id + "_1")
			var b: Dictionary = main.trimmings.floats[k % main.trimmings.floats.size()]
			cam.global_position = b.n.global_position + Vector3(3, 2.2, 5)
			for i in 14:
				await get_tree().process_frame
			cam.look_at(b.n.global_position + Vector3.UP * 1.6)
			await _snap(id + "_2")
			continue
		if id == "menu":
			await _menu(tr)
			continue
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
			if not tr.crowd.is_empty():
				main.hud.visible = false
				var c: Vector3 = tr.crowd[0].global_position
				var off: Vector3 = ((mid - c) * Vector3(1, 0, 1)).normalized()
				cam.global_position = c + off * 5.0 + off.cross(Vector3.UP) * 2.0 + Vector3.UP * 1.8
				cam.look_at(c + Vector3.UP * 1.2)
				await _snap(id + "_4")
		tr._clear()
		main.cam_rig.cam.make_current()
	get_tree().quit()


func _court(tr: Node3D, cam: Camera3D) -> void:
	for q in tr.LIST:
		tr.best[q.id] = 1 + randi() % 3
	tr.had.append("court")
	tr.court.begin("bread")
	while not is_instance_valid(tr.court.judge):
		await get_tree().process_frame
	var j: CharacterBody3D = tr.court.judge
	main.player.max_health = 60
	main.player.health = 60
	for i in 30:
		await get_tree().process_frame
	await _snap("court_0")
	cam.make_current()
	main.hud.visible = false
	cam.global_position = j.global_position + Vector3(3.5, 3.4, 8.5)
	cam.look_at(j.global_position + Vector3.UP * 2.7)
	await _snap("court_1")
	cam.global_position = tr.court.POS + Vector3(20, 17, 24)
	cam.look_at(tr.court.POS + Vector3.UP * 2)
	await _snap("court_2")
	for q in [["gavel", 0.62, 3], ["floor", 0.85, 4], ["drums", 0.72, 5], ["wind", 1.9, 6]]:
		main.player.global_position = j.home + Vector3(2.0, 0.1, 7.0)
		j._tidy()
		if q[0] == "wind":
			j.push = Vector3.BACK
			j.arrows.global_position = j.home + Vector3.UP * 0.12
			j.arrows.rotation.y = atan2(0, -1)
			j.arrows.visible = true
		j._begin(q[0], {"gavel": 1.5, "drums": 2.2, "floor": 2.5, "wind": 3.2}[q[0]])
		while j.mode == q[0] and j.timer > q[1]:
			await get_tree().process_frame
		cam.global_position = j.home + Vector3(6, 6.0, 17)
		cam.look_at(j.home + Vector3.UP * 1.6)
		await _snap("court_%d" % q[2])
		for i in 20:
			await get_tree().process_frame
	j.health = 60
	j._begin("walk", 0.4)
	while tr.court.hear != "answer":
		await get_tree().process_frame
	await _snap("court_7")
	tr.court.rest()
	main.cam_rig.cam.make_current()


func _menu(tr: Node3D) -> void:
	tr.met = true
	for q in tr.LIST.slice(0, 11):
		tr.best[q.id] = 1 + randi() % 3
		tr.marks[q.id] = float(q.marks[tr.best[q.id] - 1])
	for i in main.islands:
		main.visited.append(i.name)
	tr._standing()
	main.hud.visible = true
	main.set_paused(true)
	main.hud.menu.show_page("trials")
	await _snap("menu_0")
	main.set_paused(false)
	main.hud.map_open = true
	await _snap("menu_1")


func _snap(n: String) -> void:
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + n + ".png")
	get_viewport().disable_3d = true
