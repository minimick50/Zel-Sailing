extends Node
## Dev-only: script time, draw calls and triangles at a few places.
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	main.sloop_timer = 9999.0
	main.weather_timer = 9999.0
	main.tod = 0.42
	await get_tree().create_timer(1.0).timeout
	if OS.get_environment("FULL") != "":
		# As it is a long way on: every isle won, everything built, and Head Office in the middle of it.
		while not main.lease.built: await get_tree().process_frame
		main.lease.letter_due = -1
		for n in main.lease.sites: main.lease.mine[n] = "fought"
		main.lease.timer = 9999.0
		main.towage.rent_t = 9999.0
		for w in main.works.LIST: main.works.up[w.id] = 1
		main.works.look_round()
		main.managers.met = ["stoutly", "twins", "highmark", "approval"]
	var only := OS.get_cmdline_user_args()
	for q in [["home", Vector3(0, 2, 4), false], ["sea", Vector3(60, 0, 60), true], ["bell", Vector3(170, 0, 199), true], ["office", Vector3(108, 0, -112), true], ["lantern", Vector3(-216, 3, -78), false], ["driftmarket", Vector3(-226, 1.6, 160), false], ["emberwick", Vector3(-205, 3, 40), false], ["mainland", Vector3(-201, 3, 306), false], ["theatre", Vector3(-226, 1.6, 160), false], ["attic", Vector3(-95, 98, -124), false], ["up", Vector3(-190, 60, 175), false], ["pub", Vector3.ZERO, false], ["hall", Vector3.ZERO, false], ["ownhome", Vector3.ZERO, false], ["quiet", Vector3.ZERO, false], ["tub", Vector3.ZERO, false], ["grass", Vector3.ZERO, false], ["riddance", Vector3.ZERO, false], ["stair", Vector3.ZERO, false], ["dungeon", Vector3.ZERO, false], ["vault", Vector3.ZERO, false], ["underforge", Vector3.ZERO, false]]:
		if not (only.is_empty() or q[0] in only): continue
		if q[2]:
			main._board_boat()
			main.boat.global_position = q[1]
		else:
			if main.player.in_boat: main._leave_boat()
			main.player.global_position = q[1]
			match q[0]:
				"up":
					main.balloon.owned = true
					main.balloon.spoke = true
					main.balloon._get_in()
					main.balloon.global_position = q[1]
					main.balloon.landed = false
					main.cam_rig.yaw = -1.05
					main.cam_rig.pitch = -0.25
				"pub", "hall", "ownhome":
					if main.balloon.going: main.balloon._get_out(true)
					main.indoors.leave()
					main.indoors.houses.gifts = main.indoors.houses.GIFTS.keys()
					main.indoors.houses.partied = true
					main.indoors.doors.append({"id": q[0].trim_suffix("home"), "at": Vector3(0, 3, 0), "away": Vector3.BACK})
					main.indoors.enter(q[0].trim_suffix("home"))
				"quiet":
					main.indoors.leave()
					if main.balloon.going: main.balloon._get_out(true)
					main.quiet.go_down()
					main.player.global_position = main.quiet.at(Vector3(0, 0.5, -22))
				"tub", "grass", "riddance":
					main.reef.bucket = 3
					if main.reef.inside: main.reef.come_up()
					main.reef.go_down({"tub": 0, "grass": 1, "riddance": 2}[q[0]])
					main.player.max_health = 40
					main.player.health = 40
					main.player.global_position = main.reef.origin() + main.reef.on(main.reef.site, 12.0, 14.0, 2.0)
					main.cam_rig.yaw = deg_to_rad(40.0)
					main.cam_rig.snap()
				"theatre":
					main.cave_cleared = true
					main.theatre.start("mother")
				"stair":
					main.quiet.go_up()
					main.stair.go_down(1)
				"dungeon":
					main.stair.leave()
					main.enter_cave()
				"vault": main.enter_vault()
				"underforge": main.enter_forge()
		main.cam_rig.snap()
		await get_tree().create_timer(0.8).timeout
		var pr := 0.0
		var ph := 0.0
		for i in 12:
			await get_tree().process_frame
			pr += Performance.get_monitor(Performance.TIME_PROCESS)
			ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		var awake := get_tree().get_nodes_in_group("enemies").filter(func(e): return e.can_process()).size()
		print("[perf] %-12s process %.1f ms  physics tick %.1f ms  draws %d  tris %dk  enemies awake %d/%d" % [q[0], pr / 12 * 1000.0, ph / 12 * 1000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, awake, get_tree().get_nodes_in_group("enemies").size()])
	get_tree().quit()
