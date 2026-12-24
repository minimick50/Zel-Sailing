extends Node
## Dev-only: butterflies, crabs and gulls: they turn up, they don't care for you, and they go away.
var main
var p
var w
var bad := 0
var good := 0
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func stand(at: Vector3, s: float):
	p.global_position = at
	p.velocity = Vector3.ZERO
	await hold(s)

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.8)
	p = main.player
	w = main.wildlife
	main.weather_timer = 9999.0
	main.tod = 0.4
	await stand(Vector3(3, 2.2, 6), 9.0)
	ok("butterflies over the grass", w.flies.size() >= 4, str(w.flies.size()))
	ok("above it, not in it", w.flies.all(func(f): return f.at.y > 1.7 and f.at.y < 6.0))
	main.rain = 1.0
	main.rain_target = 1.0
	await hold(2.4)
	ok("none in the rain", w.flies.is_empty(), str(w.flies.size()))
	main.rain = 0.0
	main.rain_target = 0.0
	# Down at the sand.
	var s: Vector3 = w.sand[w.sand.size() / 2]
	await stand(s + Vector3(0, 0.6, 0), 8.0)
	ok("crabs", w.crabs.size() >= 2, str(w.crabs.size()))
	ok("gulls", w.gulls.size() >= 1, str(w.gulls.size()))
	ok("on the beach, all of them", w.crabs.all(func(c): return c.n.global_position.y > -0.1 and c.n.global_position.y < 1.8) and w.gulls.all(func(g): return g.fly or g.n.global_position.y < 1.3))
	if not w.gulls.is_empty():
		var g: Dictionary = w.gulls[0]
		var y0: float = g.n.global_position.y
		p.global_position = g.n.global_position + Vector3(3, 0.6, 0)
		await hold(1.2)
		ok("walk at a gull, and it's off", g.fly and (not is_instance_valid(g.n) or g.n.global_position.y > y0 + 1.5))
	var c: Dictionary = {}
	for k in w.crabs:
		if k.dig <= 0.0 and k.up >= 1.0: c = k
	if not c.is_empty():
		var at: Vector3 = c.n.global_position
		p.global_position = at + Vector3(2.0, 0.5, 0)
		await hold(0.5)
		ok("walk at a crab, and it runs for it", not is_instance_valid(c.n) or c.n.global_position.distance_to(at) > 0.4 or c.dig > 0.0)
		await hold(2.6)
		ok("and digs in", not is_instance_valid(c.n) or c.dig > 0.0 or c.n.global_position.distance_to(p.global_position) > 3.6)
	main.enter_mine()
	await hold(3.5)
	ok("nothing follows you underground", w.flies.is_empty() and w.crabs.is_empty() and w.gulls.is_empty(), "%d %d %d" % [w.flies.size(), w.crabs.size(), w.gulls.size()])
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
