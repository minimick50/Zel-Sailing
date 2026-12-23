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
		if w.begins_with("fall="):
			# fall=hill:n - gliding in at hoop n (0: stood at the board)
			main.has_glider = true
			var f = main.falls
			var id := w.get_slice("=", 1).get_slice(":", 0)
			var n := int(w.get_slice(":", 1))
			f.begin(id)
			if n > 0:
				var to: Vector3 = f.hoops[n].at if n < f.hoops.size() else f.raft.global_position
				var from: Vector3 = f.hoops[n - 1].at
				f.next = n
				f.got = n
				f._light()
				f.aloft = 1.0
				var d := to - from
				main.player.global_position = from + d * 0.2 + Vector3.UP * 0.6
				main.cam_rig.yaw = atan2(-d.x, -d.z)
				main.player.facing = Vector3(d.x, 0, d.z).normalized()
				main.cam_rig.snap()
				Input.action_press("jump")
				Input.action_press("move_forward")
				await get_tree().create_timer(0.35).timeout
			else:
				main.cam_rig.yaw += 2.5
				main.cam_rig.snap()
				await get_tree().create_timer(0.3).timeout
			await snap("fall_%s_%d" % [id, n])
			Input.action_release("jump")
			Input.action_release("move_forward")
			f._clear()
			continue
		if w.begins_with("camp="):
			# camp=id:degrees round it:how far:yours
			var q := w.get_slice("=", 1).split(":")
			var s: Dictionary = main.camps.sites[q[0]]
			if q.size() > 3:
				main.camps.mine[q[0]] = true
				main.camps._flags(s)
			var a := deg_to_rad(float(q[1]))
			var at: Vector3 = s.at + Vector3(sin(a), 0, cos(a)) * float(q[2])
			at.y = maxf(Land.ground(s.isl, at), 0.6) + 0.1
			main.player.global_position = at
			main.player.velocity = Vector3.ZERO
			main.player.invuln = 60.0
			main.cam_rig.yaw = a
			main.cam_rig.snap()
			await get_tree().create_timer(1.4).timeout
			main.player.invuln = 0.0
			main.cam_rig.snap()
			await snap("camp_" + q[0])
			continue
		if w.begins_with("rent="):
			# rent=lot:x,z:yaw:seconds - that lot ashore, seen from there
			var q := w.get_slice("=", 1).split(":")
			var r = main.mainland.rent
			main.mainland.home = main.mainland.HERD.map(func(h): return h.id)
			main.mainland.beaten = true
			main.might.grades.blade = 4
			main.might.grades.coat = 4
			r.begin()
			r.lot = int(q[0])
			r.wait = 0.1
			var at := q[1].split(",")
			main.player.global_position = main.mainland.on(Vector2(float(at[0]), float(at[1])), 0.4)
			main.player.get_up_on()
			main.cam_rig.yaw = deg_to_rad(float(q[2]))
			main.cam_rig.snap()
			main.player.invuln = 60.0
			await get_tree().create_timer(float(q[3])).timeout
			main.player.invuln = 0.0
			await get_tree().process_frame
			await snap("rent_" + q[0])
			r._tidy()
			main.player.get_down()
			continue
		if w == "laird":
			main.mainland.called = true
			main.player.max_health = 90
			main.player.health = 90
			continue
		if w == "nohud":
			main.hud.visible = false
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
