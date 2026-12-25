extends Node
## What's been put on the isles hasn't been put on top of anything that matters: things you use, people,
## paths, foes, chests, benches. And that most of what was planned found somewhere to go.
const Land = preload("res://scripts/land.gd")
var bad := 0


func ok(what: String, good: bool) -> void:
	print("[places] ", "ok    " if good else "FAIL  ", what)
	if not good:
		bad += 1


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	var started := Time.get_ticks_msec()
	while not main.places.done:
		await get_tree().process_frame
	ok("built in %d ms, %d things, %d lamps" % [Time.get_ticks_msec() - started, main.places.stood, main.places.lamps.size()], main.places.stood > 300)
	for i in 3:
		await get_tree().physics_frame
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var mine := {}
	for r in main.places.get_children():
		if r is StaticBody3D:
			mine[r.get_rid()] = true
	var body := CapsuleShape3D.new()
	body.radius = 0.42
	body.height = 1.6
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = body
	ask.collision_mask = 1
	var hits := func(at: Vector3) -> bool:
		ask.transform = Transform3D(Basis(), at + Vector3(0, 1.25, 0))
		for h in space.intersect_shape(ask, 8):
			if mine.has(h.rid):
				return true
		return false
	var used: Array = []
	for q in main.interactables:
		# A flag, a bell and a bus stop: you stand next to those.
		if q.prompt in ["E  Have a go at the flag", "E  Take their flag down", "E  Read the timetable", "E  Wait for the Ferret", "E  Ring the bell", "E  Talk to the guard"]: continue
		if hits.call(q.pos - Vector3(0, 0.6, 0)):
			used.append("%s %s" % [q.prompt, q.pos.round()])
	ok("nothing's in the way of anything you can use %s" % [used], used.is_empty())
	var stuck: Array = []
	for n in main.get_children():
		if n is Node3D and n.get_script() != null and not n in [main.places, main.player, main.boat] and n.position.length() > 1.0 and n.position.y > 0.5 and n.position.y < 60.0 and not n.get_script().resource_path.ends_with("tuft.gd") and not n.get_script().resource_path.ends_with("haul.gd") and not n.get_script().resource_path.ends_with("pickup.gd") and hits.call(n.position):
			stuck.append("%s %s" % [n.get_script().resource_path.get_file(), n.position.round()])
	ok("nobody's stood inside a wall %s" % [stuck], stuck.is_empty())
	var blocked: Array = []
	for isl in main.islands:
		for line in isl.get("land", {}).get("path", []):
			for i in line.size() / 3 - 1:
				var a := Vector3(line[i * 3], line[i * 3 + 2], line[i * 3 + 1])
				var b := Vector3(line[i * 3 + 3], line[i * 3 + 5], line[i * 3 + 4])
				var n := int(a.distance_to(b)) + 1
				for k in n:
					var at := a.lerp(b, float(k) / n)
					at.y = Land.y_at(isl.land, at.x, at.z)
					if hits.call(isl.pos + at):
						var by: Array = main.places.built.get(isl.name, []).filter(func(b): return b.off.distance_to(Vector2(at.x, at.z)) < 4.0).map(func(b): return "%s %.1f m off" % [b.model, b.off.distance_to(Vector2(at.x, at.z))])
						blocked.append("%s %s %s" % [isl.name, at.snapped(Vector3.ONE * 0.1), by])
	ok("the paths are clear %s" % [blocked], blocked.is_empty())
	for q in main.places.dropped:
		print("[places] no room: %s" % [q])
	ok("%d things found nowhere to go" % main.places.dropped.size(), main.places.dropped.size() < 22)
	var doors: Array = main.interactables.filter(func(q): return q.prompt == "E  Knock")
	ok("%d doors to knock on" % doors.size(), doors.size() >= 10)
	var heard := {}
	for i in 4:
		doors[0].action.call()
		heard[str(main.hud.dialog_pages)] = true
		main.state = "play"
	ok("and somebody in who says something different every time", heard.size() == 4)
	print("[places] %s" % ("ALL OK" if bad == 0 else "%d BAD" % bad))
	get_tree().quit(bad)
