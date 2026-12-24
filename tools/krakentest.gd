extends Node
## Dev-only: Old Many, from the boat. It wakes, the arms come up and slap where they said
## they would, enough of them down brings it up, and three rounds of that finishes it.
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func frames(n: int):
	for i in n: await get_tree().physics_frame
func sail(at: Vector3, yaw := 0.0):
	if not main.player.in_boat: main._board_boat()
	main.boat.global_position = at
	main.boat.heading = yaw
	main.boat.anchored = false
	main.boat.speed = 0.0
func shoot(e: Node3D):
	if "hurt" in e: e.hurt = 0.0
	main.might.strike(e, Vector3.FORWARD, 3.0, "cannon")
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.4)
	var K = main.KrakenScript
	var k = main.kraken
	ok("it's down there", is_instance_valid(k) and k.mode == "asleep")
	ok("six-pounders won't do", main.might.bite("cannon", 6) < 0.25)
	main.might.grades.cannon = 5
	main.might.dress()
	sail(K.LAIR + Vector3(0, 0, -30))
	await hold(0.6)
	ok("sail in and it wakes", k.engaged and k.arms.size() == 5 and main.hud.boss_name == K.TITLE)
	ok("and the light goes", main.gloom > 0.5, "%.2f" % main.gloom)
	main.player.invuln = 99.0
	# One arm, closely.
	await hold(2.5)
	var a = k.arms[0]
	for q in k.arms.slice(1): q.timer = 99.0
	k.spit_t = 99.0
	a.global_position = main.boat.global_position + Vector3(9, 0, 0)
	a.mode = "sway"
	a.rise = 1.0
	a.timer = 0.0
	main.player.invuln = 0.0
	main.boat.clear_damage()
	await frames(3)
	ok("it leans back and marks the water", a.mode == "back" and is_instance_valid(a.mark))
	var held := 0
	var t := 0.0
	while a.mode != "lying" and t < 4.0:
		await frames(1)
		t += 1.0 / 60.0
	ok("then comes down on you, and that's a hole", a.mode == "lying" and main.boat.holes.size() >= 1, "%.1f s" % t)
	# Out of the way this time.
	main.boat.clear_damage()
	main.player.invuln = 0.0
	a.mode = "sway"
	a.lean = 0.0
	a.timer = 0.0
	await frames(3)
	main.boat.global_position += Vector3(0, 0, 9)
	t = 0.0
	while a.mode != "lying" and t < 4.0:
		await frames(1)
		t += 1.0 / 60.0
	ok("move and it hits the sea", main.boat.holes.is_empty())
	# A shot while it's winding up.
	a.mode = "sway"
	a.lean = 0.0
	a.timer = 0.0
	a.health = 30
	await frames(3)
	shoot(a)
	ok("shoot it winding up and it loses its place", a.mode == "sway" and not is_instance_valid(a.mark))
	main.player.invuln = 999.0
	var rounds := 0
	var most := 0
	var shots := 0
	t = 0.0
	while is_instance_valid(k) and not k.dead and t < 120.0:
		main.player.invuln = 99.0
		if main.state == "dialog": break
		most = maxi(most, k.arms.size())
		if k.mode == "arms" and k.arms.size() > K.SPARE:
			var up := k.arms.filter(func(q): return is_instance_valid(q) and q.is_in_group("hittable")) as Array
			if not up.is_empty():
				shoot(up[0])
				shots += 1
			for q in k.arms:
				if is_instance_valid(q): q.timer = 5.0
			k.timer = minf(k.timer, 0.2)
		elif k.mode == "up":
			if k.timer > 10.7: rounds += 1
			shoot(k)
			shots += 1
			await frames(6)
		await frames(4)
		t += 4.0 / 60.0
	ok("three rounds of it, more arms each time", k.dead and k.round_n == 2 and most == 7, "%d shots, round %d, %d arms at most, %.0f s" % [shots, k.round_n + 1, most, t])
	ok("and that's that", main.many_beaten and main.might.has_beaten("many"))
	await hold(5.6)
	var g := 0
	while main.state == "dialog" and g < 60:
		main.hud.dialog_chars = 9999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
	ok("the sky clears", main.gloom < 0.05)
	main.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://seaward_trials_save.json"))
	ok("it's in the save", d.get("many_beaten") == true)
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
