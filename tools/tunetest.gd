extends Node
## Dev-only: the right tune in the right place, and only the one.
var main
var p
var bad := 0
var good := 0
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout

func loud() -> Array:
	## Everything you could hear, loudest first.
	var out: Array = []
	for q in main.get_children():
		if q is AudioStreamPlayer and q.bus == "Music" and q.playing and q.volume_db > -34.0:
			out.append([q.volume_db, str(q.stream.resource_path).get_file().get_slice("_theme", 0)])
	out.sort_custom(func(a, b): return a[0] > b[0])
	return out.map(func(q): return q[1])

func at(what: String, want: String) -> void:
	await hold(3.2)
	var l := loud()
	ok("%s: %s" % [what, want], l == [want], str(l))

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.8)
	main.sloop_timer = 9999.0
	main.weather_timer = 9999.0
	p = main.player
	p.max_health = 60
	p.health = 60
	main.tod = 0.36
	await at("home", "home")
	for q in [["the Fort", "Redsail Fort", "fort"], ["Emberwick", "Emberwick Isle", "ember"], ["Stone Isle", "Stone Isle", "sea"]]:
		for i in main.islands:
			if i.name == q[1]: p.global_position = i.pos + Vector3(2, 5, 6)
		await at(q[0], q[2])
	main.tod = 0.95
	await at("after dark", "night")
	main.tod = 0.36
	p.global_position = main.mainland.POS + Vector3(0, 2.4, 4)
	await at("the Mainland", "land")
	main.mainland.rent.on = true
	await at("Rent Day", "fight")
	main.mainland.rent.on = false
	main.laird_beaten = true
	main.might.grades.powder = 5
	main.enter_mine()
	await at("down the mine", "mine")
	main.exit_mine()
	p.global_position = main.theatre.global_position + Vector3(24, 2.0, 0.6)
	await at("Driftmarket", "market")
	main.theatre.start("mother")
	await at("curtain up", "show")
	main.theatre.stop()
	await at("and down again", "market")
	p.global_position = main.attic.to_global(main.attic.LAND + Vector3(0, 0.4, 0))
	main.attic.beaten = true
	await at("the Attic", "attic")
	p.global_position = main.attic.to_global(main.attic.LAND + Vector3(0, -30, 60))
	main.has_glider = true
	Input.action_press("jump")
	await at("and off the end of it", "sky")
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
