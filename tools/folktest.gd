extends Node
## Dev-only: people about the place. Nobody walks through a wall or off an edge, they stop for you,
## they've something to say, and on Rent Day they've gone in.
const FolkScript = preload("res://scripts/folk.gd")
var main
var p
var bad := 0
var good := 0
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func talk_out():
	for i in 60:
		if main.state != "dialog": return
		main.hud.dialog_chars = 999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.8)
	p = main.player
	var towns: Array = main.get_children().filter(func(n): return n.get_script() == FolkScript)
	ok("two towns, and nine places with somebody in", towns.size() == 11, str(towns.size()))
	var space = main.get_world_3d().direct_space_state
	for town in towns:
		p.global_position = town.position + Vector3(0, 2.6, 7)
		p.velocity = Vector3.ZERO
		await hold(0.8)
		for one in town.folk:
			var who: String = one.get("name", "a child")
			var pts: Array = one.get("path", [])
			if one.has("round"):
				for i in 24:
					var at: Vector3 = one.round + Vector3(sin(i * TAU / 24.0), 0, cos(i * TAU / 24.0)) * one.out
					if one.has("ground"): at.y = one.ground.call(at)
					pts.append(at)
			if one.has("at"): pts = [one.at]
			var wrong := ""
			for i in pts.size():
				var a: Vector3 = town.position + pts[i]
				var b: Vector3 = town.position + pts[(i + 1) % pts.size()]
				for k in 8:
					var at := a.lerp(b, k / 8.0)
					var under = space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN * 1.5, 1))
					if under.is_empty() or absf(under.position.y - at.y) > 0.3: wrong = "no floor at %s (%s)" % [(at - town.position).snapped(Vector3.ONE * 0.1), "none" if under.is_empty() else "%.2f" % (under.position.y - at.y)]
				if a.distance_to(b) > 0.1:
					var wall = space.intersect_ray(PhysicsRayQueryParameters3D.create(a + Vector3.UP * 0.8, b + Vector3.UP * 0.8, 1))
					if not wall.is_empty(): wrong = "something in the way at %s" % (wall.position - town.position).snapped(Vector3.ONE * 0.1)
			ok("%s: a clear way round" % who, wrong == "", wrong)
	var town = towns[0]
	var one = town.folk.filter(func(f): return f.has("path"))[0]
	p.global_position = town.position + Vector3(0, 2.6, 7)
	p.velocity = Vector3.ZERO
	await hold(0.5)
	var was: Vector3 = one.f.position
	await hold(4.0)
	ok("they get about", one.f.position.distance_to(was) > 0.8, "%.1f m" % one.f.position.distance_to(was))
	p.global_position = one.f.global_position + Vector3(1.1, 0.3, 0)
	await hold(0.5)
	was = one.f.position
	await hold(0.8)
	ok("and stop if you're in the way", one.f.position.distance_to(was) < 0.1)
	one.ask.pos = one.f.global_position
	town._chat(one)
	ok("they've something to say", main.state == "dialog" and main.hud.dialog_speaker == one.name)
	await talk_out()
	var early = town.folk.filter(func(f): return str(f.get("name", "")).contains("early"))[0]
	main.theatre.start("mother")
	await hold(0.3)
	ok("nobody stands in front of the stage", not early.f.visible)
	main.theatre.stop()
	await hold(0.3)
	ok("and she's back after", early.f.visible)
	p.global_position = main.mainland.POS + Vector3(0, 2.6, 7)
	main.mainland.rent.on = true
	await hold(0.4)
	var home = towns.filter(func(t): return t.indoors.is_valid())[0]
	ok("on Rent Day they've gone in", home.folk.all(func(f): return not f.f.visible))
	main.mainland.rent.on = false
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
