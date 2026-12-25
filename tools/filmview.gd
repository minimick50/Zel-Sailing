extends Node
## Dev-only: a picture from the middle of every shot of a scene. OUT= folder. Args: ids off Reels.TITLES, land:Isle_Name for a
## landing, or part:k/n for the k-th of n shares of the lot.
var OUT := OS.get_environment("OUT") + "/"
var main: Node
var S: Node


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	while not (main.lease.built and main.places.done):
		await get_tree().process_frame
	S = main.scenes
	main.sloop_timer = 9999.0
	main.weather_timer = 9999.0
	main.player.max_health = 60
	var ids: Array = []
	var all: Array = S.reels.TITLES.keys()
	for a in main.islands:
		if a.name != "" and not a.name in S.NO_ARRIVAL:
			all.append("land:" + a.name.replace(" ", "_"))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("part:"):
			var q := a.trim_prefix("part:").split("/")
			for i in all.size():
				if i % int(q[1]) == int(q[0]): ids.append(all[i])
		else:
			ids.append(a)
	S.enabled = true
	for id in ids:
		if id != "party":
			await _film(id)
	get_tree().quit()


func _film(id: String) -> void:
	var p: Node3D = main.player
	p.health = 60
	main.tod = 0.36
	main.last_tod = 0.36
	if main.indoors.inside != "": main.indoors.leave()
	if p.in_boat: main._leave_boat()
	p.velocity = Vector3.ZERO
	p.global_position = Vector3(6, 2.4, 6)
	main.boat.global_position = main.BOAT_DOCK
	var how := func(): S.show_(id)
	if id.begins_with("land:"):
		for isl in main.islands:
			if isl.name == id.trim_prefix("land:").replace("_", " "):
				main._board_boat()
				main.boat.global_position = isl.pos + Vector3(0, 0, isl.r + 30.0)
				main.boat.speed = 0.0
				how = func(): S.landing(isl)
	elif id == "home":
		main.homestead.owned = true
		main.homestead.built = ["cottage"]
		main.homestead._dress()
	elif id in ["isle1", "isle4", "isle_all"]:
		for n in ["Home Isle", "Breezy Isle", "Stone Isle", "Gull Rock"].slice(0, 1 if id == "isle1" else 4):
			main.lease.mine[n] = "fought"
		S.won_last = ["Home Isle", "fought"]
	elif id == "crake":
		main.crew.hired = ["bex"]
	elif id == "sail":
		main._board_boat()
		main.boat.global_position = Vector3(66, 0, 34)
	for i in 3: await get_tree().physics_frame
	how.call()
	await get_tree().process_frame
	var seen := -1
	for go in 2000:
		if not S.on: break
		if S.shot != seen:
			seen = S.shot
			var long: float = S.shots[seen].t
			for i in 3: await get_tree().process_frame
			if not S.on or S.shot != seen: continue
			S.t = maxf(S.t, long * 0.5)
			for i in 4: await get_tree().process_frame
			if S.on and S.shot == seen:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(OUT + "film_%s_%02d.png" % [id.replace(":", "_"), seen])
			S.t = 999.0
		await get_tree().process_frame
	S.waiting.clear()
	if main.state == "dialog": main.hud.dialog_open = false
	for i in 3: await get_tree().process_frame
