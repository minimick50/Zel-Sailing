extends Node
## Checks the hole in the sea, the stump a broken stack leaves, the Phantom Ship's
## parts and a waterspout's whole life. Prints ok/FAIL lines.
var main
var bad := 0

func check(what: String, good: bool, extra := "") -> void:
	if not good:
		bad += 1
	print("%s %s %s" % ["ok  " if good else "FAIL", what, extra])

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	var f := FileAccess.open("user://seaward_trials_save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"stacks_broken": ["stack_1"]}))
	f.close()
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	await get_tree().create_timer(0.5).timeout
	var c := Vector3(142, 0, 190)
	check("three holes", main.whirls.size() == 3)
	var mid: float = main.wave_height(c.x, c.z)
	check("bottom of the hole", absf(mid + 6.5) < 0.01, "%.2f" % mid)
	var last := -99.0
	var up := true
	for i in 19:
		var h: float = main.wave_height(c.x + i, c.z)
		up = up and h > last - 0.35
		last = h
	check("walls climb to the rim", up and last > -1.2, "%.2f" % last)
	var a: float = main.wave_height(c.x + 17.99, c.z)
	var b: float = main.wave_height(c.x + 18.01, c.z)
	check("no step at the rim", absf(a - b) < 0.02, "%.3f" % absf(a - b))
	var stacks: Array = main.get_children().filter(func(n): return n.get_script() == preload("res://scripts/seastack.gd"))
	check("four stacks", stacks.size() == 4)
	var stump = stacks.filter(func(n): return n.stack_id == "stack_1")[0]
	check("broken stack stays a stump", stump.broken and not stump.is_in_group("hittable") and stump.shape.height < 7.0)
	main._board_boat()
	main.boat.global_position = c + Vector3(7, 0, 0)
	await get_tree().create_timer(0.3).timeout
	check("boat rides down the wall", main.boat.global_position.y < -1.0, "y %.2f tilt %.2f %.2f" % [main.boat.global_position.y, main.boat.visual.rotation.x, main.boat.visual.rotation.z])
	main.boat.global_position = Vector3(30, 0, 30)
	main.rain = 1.0; main.rain_target = 1.0; main.weather_timer = 999.0
	var s = preload("res://scripts/waterspout.gd").new()
	s.main = main
	s.position = Vector3(60, 0, 50)
	main.add_child(s)
	main.spout = s
	while s.grow < 1.0:
		await get_tree().process_frame
	s.hit(Vector3.FORWARD, 5)
	check("one ball only wounds it", s.hp == 1 and not s.dying)
	await get_tree().create_timer(0.8).timeout
	s.hit(Vector3.FORWARD, 5)
	check("the second bursts it", s.dying and s.look.fall >= 0.0)
	await get_tree().create_timer(3.5).timeout
	check("and it is gone", not is_instance_valid(s))
	main.tod = 0.97
	main.night = 1.0
	var g = preload("res://scripts/ghostship.gd").new()
	g.main = main
	g.position = Vector3(60, 0, 60)
	main.add_child(g)
	main.phantom = g
	await get_tree().create_timer(5.5).timeout
	check("phantom is up", g.rise >= 1.0 and g.sail_nodes.size() == 4 and g.mats.size() == 9, "%d mats" % g.mats.size())
	g.health = 1
	g.hurt = 0.0
	main.player.invuln = 9.0
	g.hit(Vector3.FORWARD, 3)
	check("phantom sinks", g.dead)
	await get_tree().create_timer(4.5).timeout
	check("phantom is gone", not is_instance_valid(g))
	print("hazards: ", "all good" if bad == 0 else "%d FAILED" % bad)
	get_tree().quit()
