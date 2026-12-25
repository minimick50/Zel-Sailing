extends "res://tools/leaselook.gd"
## Dev-only: pictures of things being moved. Args: piano berg house head rockets whale pub isle rent.


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	cam = Camera3D.new()
	add_child(cam)
	cam.far = 1500.0
	main.start_game()
	while not main.lease.built:
		await get_tree().process_frame
	main.lease.letter_due = -1
	main.brine_heard = 3
	main.tod = 0.42
	for n in main.lease.sites:
		if n != "Redsail Fort": main.lease.mine[n] = "fought"
		if not main.visited.has(n): main.visited.append(n)
	main.lease.timer = 9999.0
	main.lease.supper_t = 9999.0
	main.towage.rent_t = 9999.0
	main._board_boat()
	for a in OS.get_cmdline_user_args():
		if a == "rent": await _rent()
		else: await _tow(a)
	get_tree().quit()


func _tow(id: String) -> void:
	var w: Node3D = main.towage
	var q: Dictionary = w.info(id)
	w.active = ""
	w._away()
	w.look_t = 999.0
	var j: Dictionary = q.duplicate()
	j["at"] = w._spot_of(q, false)
	w.here = w._make(j, false)
	var at: Vector3 = w.here.global_position
	var out: Vector3 = ((at - w._isle(q.from).pos) * Vector3(1, 0, 1)).normalized()
	main.boat.global_position = at + out * 15.0
	main.boat.heading = atan2(-out.x, -out.z)
	w.take(id)
	main.rope._landed({"kind": "thing", "node": w.here})
	main.boat.sail_level = 2
	main.wind_angle = main.boat.heading + PI
	main.wind_target = main.wind_angle
	await wait(18)
	main.hud._card = {}
	main.hud._toasts.clear()
	var side := out.cross(Vector3.UP)
	var h: Vector3 = w.here.global_position
	look(h + side * 9.5 - out * 5.0 + Vector3.UP * 5.0, h + out * 4.0 + Vector3.UP * 1.2, 60.0)
	await snap("tow_" + id)
	main.cam_rig.cam.make_current()
	main.rope.cancel()


func _rent() -> void:
	var w: Node3D = main.towage
	main.lease.mine.erase("Hookspire")
	main.boat.global_position = main.lease.berth("Hookspire") + Vector3(60, 0, 60)
	w.send_rent("Hookspire")
	await wait(40)
	main.hud.visible = false
	var t: Vector3 = w.tug.global_position
	var f: Vector3 = (w.barges[2].global_position - t).normalized()
	look(t - f * 9.0 + f.cross(Vector3.UP) * 11.0 + Vector3.UP * 7.0, t + f * 9.0, 62.0)
	await snap("tow_rent")
	look(t - f * 2.0 + f.cross(Vector3.UP) * 7.0 + Vector3.UP * 3.0, t + Vector3.UP * 1.4, 56.0)
	await snap("tow_tug")
