extends Node
## Dev-only: the fishing spots. Every isle that should have one does, on open beach with
## water in front, and its own fish can be caught there.
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.6)
	var f = main.fishing
	ok("a spot on each", f.places.size() == f.SPOTS.size(), str(f.places.keys()))
	var spots: Array = main.interactables.filter(func(i): return i.prompt == "E  Cast a line")
	main.player.invuln = 999.0
	for isle in f.places:
		var at: Vector3 = f.places[isle]
		main.player.global_position = at + Vector3(0, 0.4, 0)
		main.player.velocity = Vector3.ZERO
		main.playtime = 0.0
		await hold(0.35)
		var stood: bool = main.player.is_on_floor() and not main.player.swimming and main.player.global_position.distance_to(at) < 1.0
		var mine: Array = spots.filter(func(i): return i.pos.distance_to(at) < 1.0)
		main.fish_log = {}
		mine[0].action.call()
		await hold(0.9)
		var sea: float = main.wave_height(f.bobber_pos.x, f.bobber_pos.z)
		var hit = main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(f.bobber_pos + Vector3.UP * 6.0, f.bobber_pos + Vector3.UP * (sea - 0.1), 1))
		var wet: bool = hit.is_empty() and f.phase == "wait"
		var got := false
		for i in 60:
			if f._pick_fish() == f.SPOTS[isle][0]: got = true
		f.fish_kind = f.SPOTS[isle][0]
		f._land_fish()
		f.stop()
		ok("%s: %s" % [isle, f.FISH[f.SPOTS[isle][0]].name], stood and wet and got and main.fish_log.has(f.SPOTS[isle][0]), "at %s, stand %s water %s bites %s" % [str(at.round()), stood, wet, got])
	ok("fine fish in the larder", int(main.galley.larder.get("fine", 0)) == f.SPOTS.size())
	main.fish_log = {"sardine": 1, "snapper": 1, "moonfish": 1, "galefish": 1}
	ok("Pell's happy with the four off the dock", f.dock_done())
	f.start()
	await hold(0.2)
	ok("the dock still fishes north", f.aim == Vector3(0, 0, -1) and f.local == "")
	f.stop()
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
