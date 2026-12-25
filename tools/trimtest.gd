extends Node
## The small things: you can get up every lookout and down again, the weathercocks turn, the markers float
## where the trials come up, somebody comes to watch, and the four new front doors have somewhere to stand.
var bad := 0
var main: Node


func ok(what: String, good: bool) -> void:
	print("[trim] ", "ok    " if good else "FAIL  ", what)
	if not good:
		bad += 1


func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	while not main.places.done:
		await get_tree().process_frame
	await wait(6)
	var tm: Node3D = main.trimmings
	var ups: Array = main.interactables.filter(func(i): return i.prompt == "E  Climb the lookout")
	ok("a lookout for everything there is to say about one: %d" % ups.size(), ups.size() == tm.VIEWS.size())
	for u in ups:
		main.player.respawn(u.pos + Vector3.UP * 0.3)
		# (Gull Rock's is next door to the Redsails' camp, and they don't wait for you to get down.)
		main.player.invuln = 99.0
		await wait(30)
		var stood: bool = main.player.is_on_floor() and main.player.global_position.distance_to(u.pos) < 2.6
		var glass: int = main.glass
		u.action.call()
		await wait(60)
		var p: Vector3 = main.player.global_position
		ok("up at %s: %.1f higher" % [tm.climbed[-1], p.y - u.pos.y], stood and main.player.is_on_floor() and p.y - u.pos.y > 3.0 and main.glass == glass + tm.PURSE)
		u.action.call()
		await wait(20)
		ok("and it only pays the once", main.glass == glass + tm.PURSE)
		var down: Array = main.interactables.filter(func(i): return i.prompt == "E  Climb down" and i.pos.distance_to(p) < 2.4)
		ok("a way down", down.size() == 1)
		if down.size() == 1:
			down[0].action.call()
			await wait(50)
			ok("back on the ground %s %s" % [main.player.global_position.round(), u.pos.round()], main.player.is_on_floor() and absf(main.player.global_position.y - u.pos.y) < 2.1)
	ok("%d weathercocks, %d barns with swallows, %d markers" % [tm.vanes.size(), tm.flocks.size(), tm.floats.size()], tm.vanes.size() >= 6 and tm.flocks.size() >= 3 and tm.floats.size() == 10)
	if not tm.vanes.is_empty():
		var v: Dictionary = tm.vanes[0]
		main.player.respawn(v.n.global_position + Vector3(3, 0, 3))
		main.cam_rig.snap()
		v.arm.rotation.y = atan2(main.wind_dir.x, main.wind_dir.z) + 2.0
		await wait(260)
		ok("they mind which way the wind is", absf(angle_difference(atan2(main.wind_dir.x, main.wind_dir.z), v.arm.rotation.y)) < 0.7)
	for q in main.trials.LIST:
		if not q.has("sea"):
			continue
		main.player.respawn(main.trials.beside(q.id))
		await wait(4)
		main.trials.begin(q.id)
		await wait(3)
		ok("%d come to watch %s" % [main.trials.crowd.size(), q.name], main.trials.crowd.size() >= 2)
		main.trials._clear()
		await wait(2)
	ok("and they go home again", main.trials.crowd.is_empty())
	for id in ["winnie", "ragna", "flo", "joan"]:
		var d: Array = main.indoors.doors.filter(func(x): return x.id == id)
		if d.is_empty():
			ok("%s has a front door" % id, false)
			continue
		main.player.respawn(d[0].at + d[0].away * 0.5 + Vector3.UP * 0.4)
		await wait(40)
		ok("%s: you can stand at the door" % id, main.player.is_on_floor() and main.player.global_position.distance_to(d[0].at) < 1.7)
		main.indoors.enter(id)
		await wait(10)
		var inside: bool = main.indoors.inside == id
		main.indoors.leave()
		await wait(40)
		ok("%s: in, and out again" % id, inside and main.indoors.inside == "" and main.player.is_on_floor())
	print("[trim] ", "ALL GOOD" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(bad)
