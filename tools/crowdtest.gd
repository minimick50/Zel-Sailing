extends Node
## Dev-only: six toads, or six pirates, and somebody standing still. On a soft isle they take turns; on a hard one nobody waits.
var main: Node
var p: CharacterBody3D
var bad := 0
var good := 0


func ok(what: String, yes: bool, note := "") -> void:
	print("[crowd] %s  %s  %s" % ["ok  " if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1


func stood(at: Vector3, secs: float, sort := "toad") -> Dictionary:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(at) < 120.0: e.queue_free()
	await get_tree().physics_frame
	p.max_health = 40
	p.health = 40
	p.invuln = 0.0
	p.global_position = at
	var toads: Array = []
	for i in 6:
		var a := TAU * i / 6.0
		var from := at + Vector3(cos(a), 0.3, sin(a)) * 5.0
		toads.append(main.spawn_enemy(from, at, 9.0, Color(0.5, 0.6, 0.3)) if sort == "toad" else main.spawn_pirate(from, at, 9.0))
	var worst := 0
	var last := 40
	var blows := 0
	var goers := {}
	for i in int(secs * 60.0):
		p.global_position = Vector3(at.x, p.global_position.y, at.z)
		main.state = "play"
		main.at_peace = false       # (with the guards gone it can think there's a row on, and beasts keep out of those)
		await get_tree().physics_frame
		if p.health < last: blows += 1
		last = p.health
		worst = maxi(worst, main.might.in_line.size())
		for q in main.might.in_line: goers[q] = true
	return {"blows": blows, "worst": worst, "goers": goers.size(), "left": toads.filter(func(t): return is_instance_valid(t) and not t.dead).size()}


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	p = main.player
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	main.lease.timer = 9999.0
	main.sloop_timer = 9999.0
	var at: Vector3 = main._isle_pos("Breezy Isle") if main.has_method("_isle_pos") else main.lease._isle("Breezy Isle").pos
	at += Vector3(3, 3.0, 8)
	var soft := await stood(at, 14.0)
	ok("two at a time on a soft isle", soft.worst <= 2 and soft.worst > 0, str(soft))
	ok("and they do have a go", soft.blows >= 2, "%d in 14 s" % soft.blows)
	ok("but you'd have time to turn round", soft.blows <= 6, "%d in 14 s" % soft.blows)
	ok("and not always the same two", soft.goers >= 3, str(soft.goers))
	var crew := await stood(at, 14.0, "pirate")
	ok("pirates take turns as well", crew.worst <= 2 and crew.worst > 0, str(crew))
	ok("and they do have a go", crew.blows >= 2, "%d in 14 s" % crew.blows)
	ok("but you'd live", crew.blows <= 7, "%d in 14 s" % crew.blows)
	ok("and more than two of them get one", crew.goers >= 3, str(crew.goers))
	main.might.raised = 1
	main.might.in_line.clear()
	var hard := await stood(at, 14.0)
	ok("with a storm signal up, nobody queues", hard.worst == 0 and hard.blows >= 5, "%d against %d" % [hard.blows, soft.blows])
	var rough := await stood(at, 14.0, "pirate")
	ok("nor do the pirates", rough.worst == 0 and rough.blows > crew.blows, "%d against %d" % [rough.blows, crew.blows])
	main.might.raised = 0
	p.max_health = 6
	p.health = 2
	main.lease.win("Home Isle", "fought")
	ok("winning an isle puts you right", p.health == 6, str(p.health))
	print("[crowd] done ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
