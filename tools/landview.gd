extends Node
## Dev-only: SHOTS=folder: the hero on top of things, and the chart with everywhere on it.
const Land = preload("res://scripts/land.gd")
var main
var shots_of_house := 0
func snap(what: String) -> void:
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), what])
func reel(id: String) -> void:
	var sc = main.scenes
	main.hud._card = {}
	if main.indoors.inside != "": main.indoors.leave()
	if main.player.in_boat: main._leave_boat()
	main.player.global_position = Vector3(6, 2.4, 6)
	main.boat.global_position = main.BOAT_DOCK
	match id:
		"home":
			main.homestead.owned = true
			main.homestead.built = ["cottage"]
			main.homestead._dress()
			main.crumb.with = true
		"crake": main.crew.hired = ["bex"]
		"mire": main.gulper_beaten = true
		"party":
			main.indoors.houses.gifts = main.indoors.houses.GIFTS.keys()
			main.indoors.houses.partied = false
			main.indoors.doors.append({"id": "own", "at": Vector3(0, 3, 0), "away": Vector3.BACK})
			main.indoors.enter("own")
		"sail":
			main._board_boat()
			main.boat.global_position = Vector3(66, 0, 34)
			main.boat.sail_level = 2
	await get_tree().create_timer(0.7).timeout
	if id.begins_with("arrive."):
		for isl in main.islands:
			if isl.name == id.get_slice(".", 1).replace("_", " "):
				main.visited.append(isl.name)
				main._board_boat()
				main.boat.global_position = isl.pos + Vector3(0, 0, isl.r + 24.0)
				main.boat.speed = 0.0
				sc.rest = 0.0
				await get_tree().create_timer(0.8).timeout
				if not sc.arrive(isl, ""): print("SCRIPT it wouldn't arrive at ", isl.name, main.state)
	elif id == "ending": sc.ending(func(): pass)
	else: sc.show_(id)
	var done := -1
	Engine.time_scale = 2.5
	while sc.on:
		await get_tree().process_frame
		if not sc.on: break
		var long: float = sc.shots[sc.shot].t
		if sc.shot != done and (long < 1.0 or sc.t >= long * 0.62):
			done = sc.shot
			if long >= 1.0:
				await snap("reel_%s_%02d" % [id.replace("arrive.", "at_"), done])
			if sc.on and sc.shot == done: sc.t = long
	Engine.time_scale = 1.0
	await get_tree().process_frame


func _ready():
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await get_tree().create_timer(0.6).timeout
	main.tod = float(OS.get_environment("TOD")) if OS.get_environment("TOD") != "" else 0.36
	main.hud.banner_time = 0.0
	for w in OS.get_cmdline_user_args():
		if main.balloon.going and not w.begins_with("up="): main.balloon._get_out(true)
		if w.begins_with("near="):
			# near=Isle Name:kind:how far:round:up:secs   an animal, or an enemy by its script's name, from close to
			var q := w.get_slice("=", 1).split(":")
			for isl in main.islands:
				if isl.name == q[0].replace("_", " "):
					var g := 2.5
					main.player.global_position = isl.pos + Vector3(0, 6.0 + g, 4.0)
			main.player.max_health = 60
			main.player.health = 60
			for i in 5: await get_tree().physics_frame
			await get_tree().create_timer(1.6).timeout
			var one: Node3D = null
			for a in main.fauna.here:
				if a.kind == q[1] and one == null: one = a
			if one == null:
				for e in get_tree().get_nodes_in_group("enemies"):
					if main.might._kind(e) == q[1] and e.global_position.distance_to(main.player.global_position) < 90.0 and one == null: one = e
			if one == null:
				print("SCRIPT nobody called ", q[1], " on ", q[0])
				continue
			var a_ := deg_to_rad(float(q[3]))
			main.player.global_position = one.global_position + Vector3(sin(a_), 0.4, cos(a_)) * 9.0 + Vector3.UP * 0.8
			await get_tree().create_timer(float(q[5])).timeout
			var cam := Camera3D.new()
			add_child(cam)
			cam.fov = 45
			cam.current = true
			var mid: Vector3 = one.global_position + Vector3.UP * float(q[6] if q.size() > 6 else "0.4")
			cam.look_at_from_position(mid + Vector3(sin(a_) * float(q[2]), float(q[4]), cos(a_) * float(q[2])), mid)
			await get_tree().process_frame
			await get_tree().process_frame
			await snap("near_" + q[1])
			cam.queue_free()
			continue
		if w.begins_with("scene="):
			# scene=name:2,5,9   a cutscene, at so many seconds in; or scene=arrive.Isle_Name:2,4
			var q := w.get_slice("=", 1).split(":")
			main.scenes.enabled = true
			main.hud._card = {}
			main.player.global_position = Vector3(6, 2.4, 6)
			await get_tree().create_timer(0.8).timeout
			if q[0].begins_with("arrive."):
				for isl in main.islands:
					if isl.name == q[0].get_slice(".", 1).replace("_", " "):
						main.visited.append(isl.name)
						main._board_boat()
						main.boat.global_position = isl.pos + Vector3(0, 0, isl.r + 24.0)
						main.boat.speed = 0.0
						main.scenes.rest = 0.0
						await get_tree().create_timer(1.0).timeout
						print("SCENE " if main.scenes.arrive(isl, "Danger 1") else "SCRIPT it wouldn't: ", main.state, main.player.is_on_floor())
			elif q[0] == "ending": main.scenes.ending(func(): pass)
			else: main.scenes.show_(q[0])
			var gone := 0.0
			var n := 0
			for at in q[1].split(","):
				# By the scene's own clock, however slow this machine is.
				while main.scenes.on and n < 9999:
					var before := 0.0
					for i in main.scenes.shot: before += main.scenes.shots[i].t
					if before + main.scenes.t >= float(at): break
					n += 1
					await get_tree().process_frame
				await snap("scene_%s_%s" % [q[0].get_slice(".", 1) if "." in q[0] else q[0], at])
			if main.scenes.on: main.scenes._end()
			continue
		if w == "roll":
			# Everything's been seen, for the picture box.
			for id in main.scenes.reels.TITLES: main.might.told("scene_" + id)
			for isl in main.islands: if isl.name != "": main.visited.append(isl.name)
			continue
		if w.begins_with("reel="):
			# reel=name,name   a picture out of the middle of every shot. arrive.Isle_Name for landings
			main.scenes.enabled = true
			for id in main.scenes.reels.TITLES: main.might.told("scene_" + id)
			for id in w.get_slice("=", 1).split(","):
				await reel(id)
			continue
		if w.begins_with("sit="):
			# sit=Isle_Name:secs
			var q := w.get_slice("=", 1).split(":")
			await get_tree().create_timer(0.6).timeout
			for s in main.benches.seats:
				if s.id == q[0].replace("_", " "):
					main.player.global_position = s.at + Vector3(0, 1.2, 0)
					await get_tree().create_timer(1.2).timeout
					main.benches.sit(s)
					main.haste = 1.0
					await get_tree().create_timer(float(q[1])).timeout
					await snap("sit_" + q[0])
					main.benches.get_up()
			continue
		if w.begins_with("late="):
			# late=Isle_Name:round:how far   one of the Late Shift, at night, from his front
			var q := w.get_slice("=", 1).split(":")
			main.tod = 0.95
			for isl in main.islands:
				if isl.name == q[0].replace("_", " "):
					main.player.global_position = isl.pos + Vector3(0, 9, 0)
			await get_tree().create_timer(0.8).timeout
			for e in main.get_children():
				if main.might._kind(e) == "lateshift" and e.home.distance_to(main.player.global_position) < 90.0:
					var in_: Vector3 = ((main.player.global_position - e.home) * Vector3(1, 0, 1)).normalized()
					main.player.max_health = 60
					main.player.health = 60
					main.player.global_position = e.home + in_ * 6.0 + Vector3.UP * 1.5
					await get_tree().create_timer(4.0).timeout
					var cam := Camera3D.new()
					add_child(cam)
					cam.fov = 48
					cam.current = true
					var a := deg_to_rad(float(q[1]))
					cam.look_at_from_position(e.global_position + in_.rotated(Vector3.UP, a) * float(q[2]) + Vector3.UP * 1.5, e.global_position + Vector3.UP * 1.0)
					await get_tree().process_frame
					await get_tree().process_frame
					await snap("late_" + q[0])
					cam.queue_free()
					break
			continue
		if w.begins_with("house="):
			# house=id[:x:z[:yaw degrees[:tilt degrees[:how far[:secs]]]]]   indoors, stood at x, z
			var q := w.get_slice("=", 1).split(":")
			if not main.indoors.houses.spec(q[0]).is_empty() and not main.indoors.doors.any(func(d): return d.id == q[0]):
				main.indoors.doors.append({"id": q[0], "at": Vector3(0, 3, 0), "away": Vector3.BACK})
			if main.indoors.inside != q[0]:
				if main.indoors.inside != "":
					main.indoors.leave()
				main.indoors.enter(q[0])
			main.hud._card = {}
			main.hud.visible = OS.get_environment("HUD") != ""
			await get_tree().create_timer(0.3).timeout
			if q.size() > 2:
				main.player.global_position = main.indoors.ORIGIN + Vector3(float(q[1]), 0.1, float(q[2]))
			if q.size() > 3:
				main.cam_rig.yaw = deg_to_rad(float(q[3]))
			if q.size() > 4:
				main.cam_rig.pitch = deg_to_rad(float(q[4]))
			if q.size() > 5:
				main.cam_rig.distance = float(q[5])
			main.cam_rig.snap()
			await get_tree().create_timer(float(q[6]) if q.size() > 6 else 1.6).timeout
			shots_of_house += 1
			await snap("house_%s_%d" % [q[0], shots_of_house])
			continue
		if w.begins_with("play="):
			# play=darts:secs   a parlour game, in whichever house it's in
			var q := w.get_slice("=", 1).split(":")
			main.indoors.leave()
			main.indoors.enter({"darts": "pub", "buns": "mill", "wrestle": "hall"}[q[0]])
			main.hud._card = {}
			main.hud.visible = false
			await get_tree().create_timer(0.6).timeout
			match q[0]:
				"darts": main.indoors.parlour.darts(0, Callable())
				"buns": main.indoors.parlour.buns(Callable())
				"wrestle": main.indoors.parlour.wrestle(0, Callable())
			await get_tree().create_timer(float(q[1])).timeout
			await snap("play_" + q[0])
			main.indoors.parlour.stop()
			continue
		if w.begins_with("step="):
			# step=id[:how far[:round degrees[:tilt]]]   on the doorstep, looking at the door
			var q := w.get_slice("=", 1).split(":")
			for d in main.indoors.doors:
				if d.id == q[0]:
					main.player.global_position = d.at + Vector3(0, 0.4, 0)
					main.player.facing = -d.away
					main.cam_rig.yaw = atan2(d.away.x, d.away.z) + deg_to_rad(float(q[2]) if q.size() > 2 else 0.0)
					main.cam_rig.pitch = deg_to_rad(float(q[3]) if q.size() > 3 else -12.0)
					main.cam_rig.distance = float(q[1]) if q.size() > 1 else 6.0
					main.cam_rig.snap()
			await get_tree().create_timer(2.0).timeout
			await snap("step_" + q[0])
			continue
		if w == "name":
			# The back of the boat.
			main.indoors.houses.boat_name = "Lower Your Expectations"
			main.indoors.houses.paint_name()
			var c := Camera3D.new()
			main.add_child(c)
			var b: Node3D = main.boat.visual
			c.look_at_from_position(b.global_transform * Vector3(0.9, 1.5, 6.2), b.global_transform * Vector3(0, 0.8, 2.0))
			c.fov = 40.0
			c.make_current()
			await get_tree().create_timer(1.2).timeout
			await snap("name")
			main.cam_rig.cam.make_current()
			continue
		if w.begins_with("ask="):
			# ask=words   whichever prompt in this house starts like that, spaces as _
			for a in main.indoors.asks:
				if str(a.prompt).begins_with("E  " + w.get_slice("=", 1).replace("_", " ")):
					main.player.global_position = a.pos * Vector3(1, 0, 1) + Vector3(0.7, main.indoors.ORIGIN.y + 0.1, 0.9)
					await get_tree().create_timer(0.8).timeout
					a.action.call()
					break
			main.hud.visible = true
			await get_tree().create_timer(2.6).timeout
			await snap("ask_" + w.get_slice("=", 1))
			continue
		if w == "gifts":
			main.indoors.houses.gifts = main.indoors.houses.GIFTS.keys()
			main.indoors.houses.boat_name = "Reasonable Doubt"
			main.indoors.houses.partied = true
			continue
		if w == "party":
			main.indoors.houses.gifts = main.indoors.houses.GIFTS.keys()
			main.indoors.houses.partied = false
			continue
		if w.begins_with("menu="):
			main.set_paused(true, w.get_slice("=", 1))
			for i in 12: await get_tree().process_frame
			await snap("menu_" + w.get_slice("=", 1))
			main.set_paused(false)
			continue
		if w == "nettie":
			# Her longest speech, and the fullest page of her book.
			main.reef.bucket = 2
			main.reef.marbles = []
			for s in ["tub", "grass", "riddance"]:
				for i in 5: main.reef.marbles.append(s + str(i))
			main.reef.paid = 9
			main.reef.book = main.reef.BOOK.keys()
			main.player.global_position = main.reef.floats[0][1] + Vector3(0, 1.3, 1.4)
			main.cam_rig.yaw = 0.3
			main.cam_rig.snap()
			await get_tree().create_timer(1.0).timeout
			main.reef.talk()
			main.hud.dialog_chars = 9999.0
			await get_tree().create_timer(0.4).timeout
			await snap("nettie_1")
			main.hud.close_dialog() if main.hud.has_method("close_dialog") else null
			main.reef._read()
			main.hud.dialog_page = 2
			main.hud.dialog_chars = 9999.0
			await get_tree().create_timer(0.4).timeout
			await snap("nettie_2")
			continue
		if w == "bucket":
			main.reef.bucket = 1
			continue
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
		if w.begins_with("crumb"):
			# crumb: she's with you from here on
			main.crumb.met = true
			main.crumb.with = true
			continue
		if w == "asleep":
			main.attic.beaten = true
			main.attic._bed_down(main.attic.TOP + Vector3(1.4, 1.25, -1.0))
			for l in main.attic.lamps: main.attic._glow(l, true)
			continue
		if w == "loft":
			main.loft_beaten = true
			main.airship.beaten = true
			continue
		if w == "kite":
			main.balloon._tie_one_on()
			continue
		if w.begins_with("boat="):
			# boat=x,z:heading:yaw
			var q := w.get_slice("=", 1).split(":")
			main._board_boat()
			main.boat.global_position = Vector3(float(q[0].split(",")[0]), 0, float(q[0].split(",")[1]))
			main.boat.heading = deg_to_rad(float(q[1]))
			main.boat.anchored = false
			main.boat.sail_level = 2
			await get_tree().create_timer(1.2).timeout
			main.cam_rig.yaw = main.boat.heading + deg_to_rad(float(q[2]))
			main.cam_rig.distance = 7.0 if q.size() < 4 else float(q[3])
			main.cam_rig.snap()
			await get_tree().create_timer(0.3).timeout
			main.cam_rig.yaw = main.boat.heading + deg_to_rad(float(q[2]))
			await snap("boat_%s" % q[2])
			main._leave_boat()
			continue
		if w.begins_with("reef="):
			# reef=which:x,y,z:yaw:pitch:secs   y is off the bottom
			var q := w.get_slice("=", 1).split(":")
			var r = main.reef
			r.bucket = 3
			main.might.lessons.append("bucket")
			if r.inside: r.come_up()
			r.go_down(int(q[0]))
			main.player.max_health = 20
			main.player.health = 20
			if q[1].begins_with("@"):
				# reef=which:@what:how far:round:up   a close look at something out of the book
				await get_tree().create_timer(1.6).timeout
				var cam := Camera3D.new()
				add_child(cam)
				cam.current = true
				cam.fov = 45
				for e in r.look_at:
					if e[0] == q[1].substr(1) and e[1] == r.bed:
						var mid: Vector3 = r.origin() + e[2].call()
						var a := deg_to_rad(float(q[3]))
						main.player.global_position = mid + Vector3(0, 3.0, 9.0)
						cam.look_at_from_position(mid + Vector3(sin(a) * float(q[2]), float(q[4]), cos(a) * float(q[2])), mid)
						break
				await get_tree().process_frame
				await get_tree().process_frame
				await snap("reef_" + q[1].substr(1))
				cam.queue_free()
				continue
			var at := q[1].split(",")
			for i in 3: await get_tree().process_frame
			main.hud._card = {}
			main.player.global_position = r.origin() + r.on(r.site, float(at[0]), float(at[2]), float(at[1]))
			main.player.velocity = Vector3.ZERO
			main.cam_rig.yaw = deg_to_rad(float(q[2]))
			main.cam_rig.pitch = deg_to_rad(float(q[3]))
			main.cam_rig.snap()
			await get_tree().create_timer(float(q[4])).timeout
			main.cam_rig.snap()
			await snap("reef_%s_%s" % [q[0], q[1].replace(",", "_")])
			continue
		if w.begins_with("attic="):
			# attic=x,y,z:yaw:pitch:secs[:fly] | attic=moth:mode:secs:yaw
			var q := w.get_slice("=", 1).split(":")
			var a = main.attic
			main.has_glider = true
			main.might.grades.coat = 6
			main.player.max_health = 60
			main.player.health = 60
			main.might.lessons.append("mothilda")
			if q[0] == "moth":
				main.player.global_position = a.to_global(a.TOP + Vector3(0, 0.2, 5))
				await get_tree().create_timer(0.4).timeout
				if not a.fight: a._begin()
				await get_tree().create_timer(1.8).timeout
				match q[1]:
					"lamp": a.light_up(a.lamps[int(q[4])])
					"aim", "dust":
						a.moth.mode = q[1]
						a.moth.timer = 2.9
				main.cam_rig.yaw = deg_to_rad(float(q[3]))
				main.cam_rig.pitch = -0.12
				main.cam_rig.snap()
				await get_tree().create_timer(float(q[2])).timeout
				await snap("attic_moth_" + q[1])
				a._give_up()
				continue
			var at := q[0].split(",")
			var there: Vector3 = a.to_global(Vector3(float(at[0]), float(at[1]), float(at[2])))
			if q.size() > 4:
				main.balloon.owned = true
				main.balloon.spoke = true
				if not main.balloon.going:
					main.player.global_position = main.balloon.global_position + Vector3(1.9, 0.4, 0)
					main.balloon._get_in()
				main.balloon.global_position = there
				main.balloon.landed = false
				main.balloon._place()
			else:
				main.player.global_position = there
			main.cam_rig.yaw = deg_to_rad(float(q[1]))
			main.cam_rig.pitch = deg_to_rad(float(q[2]))
			main.cam_rig.snap()
			await get_tree().create_timer(float(q[3])).timeout
			main.cam_rig.snap()
			await snap("attic_%s" % q[0].replace(",", "_"))
			continue
		if w.begins_with("air="):
			# air=x,y,z:yaw:pitch:secs - somewhere about the Overhang (in her own metres), flying unless :deck; air=boss:x,z:yaw:secs
			var q := w.get_slice("=", 1).split(":")
			main.balloon.owned = true
			main.balloon.spoke = true
			main.flagship_beaten = true
			main.sky_cleared = true
			main.has_glider = true
			main.might.grades.coat = 6
			main.might.grades.powder = 5
			main.player.max_health = 60
			main.player.health = 60
			var s = main.airship
			s.seen = true
			main.might.lessons.append("loft")
			await get_tree().process_frame
			await get_tree().process_frame
			s.going = 0.0
			if q[0] == "ride":
				# air=ride:x,y,z:yaw:pitch:secs:isle - stood on her, on the way there
				s.beaten = true
				main.loft_beaten = true
				main.balloon.fit_screw()
				var r := q[1].split(",")
				main.player.global_position = s.to_global(Vector3(float(r[0]), float(r[1]), float(r[2])))
				await get_tree().create_timer(0.4).timeout
				for isl in main.islands:
					if isl.name == q[5]: s.set_course(q[5], isl.pos)
				main.cam_rig.yaw = s.rotation.y + deg_to_rad(float(q[2]))
				main.cam_rig.pitch = deg_to_rad(float(q[3]))
				main.cam_rig.snap()
				await get_tree().create_timer(float(q[4])).timeout
				main.cam_rig.yaw = s.rotation.y + deg_to_rad(float(q[2]))
				main.cam_rig.snap()
				await get_tree().create_timer(0.2).timeout
				await snap("air_ride_%s" % q[1].replace(",", "_"))
				continue
			if q[0] == "raid":
				# air=raid:x,z:yaw:pitch:secs:raids so far
				s.beaten = true
				main.loft_beaten = true
				var r := q[1].split(",")
				main.player.global_position = s.to_global(Vector3(float(r[0]), 0.3, float(r[1])))
				await get_tree().create_timer(0.5).timeout
				s.raids = int(q[5])
				s._raid()
				s.wave_wait = 0.1
				main.cam_rig.yaw = s.rotation.y + deg_to_rad(float(q[2]))
				main.cam_rig.pitch = deg_to_rad(float(q[3]))
				main.cam_rig.snap()
				await get_tree().create_timer(float(q[4])).timeout
				await snap("air_raid_%s" % q[4])
				continue
			if q[0] == "boss":
				var at := q[1].split(",")
				if s.phase != "duel":
					main.player.global_position = s.to_global(Vector3(float(at[0]), 0.4, float(at[1])))
					await get_tree().create_timer(0.3).timeout
					for e in s.foes:
						e.dead = true
						e.queue_free()
					s.foes = []
					await get_tree().create_timer(2.0).timeout
				main.player.global_position = s.to_global(Vector3(float(at[0]), 0.4, float(at[1])))
				main.cam_rig.yaw = s.rotation.y + deg_to_rad(float(q[2]))
				main.cam_rig.snap()
				if q.size() > 4:
					s.loft.global_position = s.to_global(Vector3(float(at[0]) + 0.4, 0.1, float(at[1]) + 3.0))
					s.loft.since_heel = 0.0
					match q[4]:
						"panic":
							s.loft.global_position = s.to_global(Vector3(3.4, 0.1, float(at[1]) + 3.0))
							s.loft.mode = "walk"
							s.loft._panic()
						"heel": s.heel()
						_: s.loft._begin(q[4], float(q[3]) + 0.12)
				await get_tree().create_timer(float(q[3])).timeout
				await snap("air_boss_%s" % (q[4] if q.size() > 4 else q[3]))
				continue
			var at := q[0].split(",")
			var there: Vector3 = s.to_global(Vector3(float(at[0]), float(at[1]), float(at[2])))
			if q.size() > 4:
				main.player.global_position = there
			else:
				main.player.global_position = main.balloon.global_position + Vector3(1.9, 0.4, 0)
				if not main.balloon.going: main.balloon._get_in()
				main.balloon.global_position = there
				main.balloon.landed = false
				main.balloon._place()
			main.cam_rig.yaw = s.rotation.y + deg_to_rad(float(q[1]))
			main.cam_rig.pitch = deg_to_rad(float(q[2]))
			main.cam_rig.snap()
			await get_tree().create_timer(float(q[3])).timeout
			await snap("air_%s" % q[0].replace(",", "_"))
			continue
		if w.begins_with("up="):
			# up=x,y,z:yaw[:pitch]
			var q := w.get_slice("=", 1).split(":")
			var at := q[0].split(",")
			main.balloon.owned = true
			main.balloon.spoke = true
			if not main.balloon.going:
				main.player.global_position = main.balloon.global_position + Vector3(1.9, 0.4, 0)
				main.balloon._get_in()
			main.balloon.global_position = Vector3(float(at[0]), float(at[1]), float(at[2]))
			main.balloon.landed = false
			main.cam_rig.yaw = deg_to_rad(float(q[1]))
			if q.size() > 2: main.cam_rig.pitch = deg_to_rad(float(q[2]))
			main.balloon._place()
			main.cam_rig.snap()
			await get_tree().create_timer(0.5).timeout
			main.cam_rig.snap()
			await snap("up_%s" % q[0].replace(",", "_"))
			continue
		if w.begins_with("show="):
			# show=foe:seconds:foe:seconds
			var q := w.get_slice("=", 1).split(":")
			for i in q.size() / 2:
				main.player.global_position = main.theatre.global_position + Vector3(24, 1.5, 0.6)
				if not main.theatre.on: main.theatre.start(q[i * 2])
				await get_tree().create_timer(float(q[i * 2 + 1])).timeout
				await snap("show_%s_%s" % [q[i * 2], q[i * 2 + 1]])
				main.theatre.stop()
			continue
		if w.begins_with("mine="):
			# mine=room:x,z:yaw | mine=down:metres | mine=out:metres | mine=boss:seconds
			var q := w.get_slice("=", 1).split(":")
			var m = main.mine
			main.might.grades.powder = 5
			main.might.grades.coat = 6
			main.player.max_health = 60
			main.player.health = 60
			if not main.in_cave: main.enter_mine()
			match q[0]:
				"room":
					var at := q[1].split(",")
					main.player.global_position = m.to_global(Vector3(float(at[0]), 0.2, float(at[1])))
					main.cam_rig.yaw = deg_to_rad(float(q[2]))
					main.cam_rig.snap()
					await get_tree().create_timer(0.7).timeout
				"down", "out":
					if q[0] == "down": m._ride_down()
					else:
						m.cart.put_on(m.round_, 0.4)
						m.cart.board()
						m._ride_out()
					await get_tree().process_frame
					m.cart.s = float(q[1])
					m.chase = m.cart.s - 9.0
					m.cart.v = 11.0
					m.cart._place(0.01)
					var f: Vector3 = m.cart.track.way(m.cart.s + 3.0)
					main.cam_rig.yaw = atan2(-f.x, -f.z)
					main.cam_rig.snap()
					await get_tree().create_timer(0.45).timeout
				"boss":
					main.hud.banner_time = 0.0
					main.player.global_position = m.to_global(Vector3(0, 0.3, -219))
					await get_tree().create_timer(0.2).timeout
					m._ride_round()
					await get_tree().create_timer(float(q[1])).timeout
			await snap("mine_%s_%s" % [q[0], q[1].replace(",", "_")])
			m.abandon_fight()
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
				if main.crumb.with: print("SCRIPT crumb at ", main.crumb.global_position, " you ", main.player.global_position, " seen ", main.crumb.visible, " ", main.crumb.state)
				await snap("%s_%s" % [bits[0], bits[1].replace(",", "_")])
	get_tree().quit()
