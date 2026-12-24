extends Node
## Dev-only: Lenswick. That the puzzle isn't solved to begin with, can be solved, can't
## be broken, and pays out; and that the gun inside does what it says.
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func close():
	var g := 0
	while main.state == "dialog" and g < 80:
		main.hud.dialog_chars = 9999.0
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.4)
	var L = main.lenswick
	var p = main.player
	# On paper first.
	ok("nothing's lit to start with", L.trace(L.START).ends == -1)
	var ways := {0: 0, 1: 0, 2: 0}
	var best := {0: 99, 1: 99, 2: 99}
	for n in 256:
		var at := [n & 3, (n >> 2) & 3, (n >> 4) & 3, (n >> 6) & 3]
		var e: int = L.trace(at).ends
		if e >= 0:
			ways[e] += 1
			var cost := 0
			for i in 4: cost += posmod(at[i] - L.START[i], 4)
			best[e] = mini(best[e], cost)
	ok("every crystal can be reached", ways.values().all(func(v): return v > 0), "ways %s, fewest turns %s" % [str(ways), str(best)])
	ok("they get harder, and there's one way to do the last two", best[0] < best[1] and best[1] < best[2] and ways[1] == 1 and ways[2] == 1)
	# In person.
	p.global_position = L.POS + Vector3(2.5, 3.0, 12.5)
	p.invuln = 999.0
	await hold(1.0)
	ok("you can stand there", p.is_on_floor() and main.visited.has("Lenswick"), str(p.global_position - L.POS))
	ok("danger 4", main.might.danger_here() == 4)
	var chest: Node = null
	for c in get_tree().get_nodes_in_group("chests"): if c.chest_id == "lenswick": chest = c
	var can := func(): return main.interactables.any(func(i): return i.prompt == "E  Open chest" and i.pos.distance_to(chest.global_position) < 0.5 and i.valid.call())
	ok("the chest is behind the door", not can.call() and L.door.position.y > 1.0)
	for goal in 3:
		var found := []
		for n in 256:
			var at := [n & 3, (n >> 2) & 3, (n >> 4) & 3, (n >> 6) & 3]
			if L.trace(at).ends == goal:
				found = at
				break
		for i in 4:
			while L.turns[i] != found[i]: L.turn(i)
		await hold(1.3)
		p.invuln = 999.0
		ok("crystal %d takes the light and keeps it" % (goal + 1), L.lit[goal] and main.lens_lit.size() == goal + 1 and L.beams.filter(func(b): return b.visible).size() == L.path.size() - 1, "%d legs" % (L.path.size() - 1))
	await hold(3.6)
	ok("and the door goes down", L.door.position.y < -2.5 and can.call())
	# Walk in.
	var yaw := PI * 0.5
	p.global_position = L.POS + Vector3(L.TOWER.x - 5.0, L.Y + 0.3, L.TOWER.y)
	p.velocity = Vector3.ZERO
	await hold(0.3)
	var ev := InputEventAction.new()
	main.cam_rig.yaw = -PI * 0.5
	ev.action = "move_forward"
	ev.pressed = true
	Input.parse_input_event(ev)
	await hold(1.1)
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	await hold(0.1)
	ok("there's room to walk in", Vector2(p.global_position.x - L.POS.x - L.TOWER.x, p.global_position.z - L.POS.z - L.TOWER.y).length() < 2.6, str((p.global_position - L.POS).round()))
	main.on_chest_opened(chest)
	await close()
	var w = main.weapons
	ok("the Burning Glass", w.owned.has("Burning Glass") and w.current == "Burning Glass")
	# The gun.
	p.global_position = Vector3(0, 2.4, 8)
	await hold(0.4)
	for e in get_tree().get_nodes_in_group("enemies"): if e.global_position.length() < 40.0: e.queue_free()
	await get_tree().process_frame
	var toad: Node3D = main.spawn_enemy(Vector3(0, 2.4, 0), Vector3(0, 2, 0), 6.0, Color.WHITE, 1.4)
	toad.set_meta("looked", true)
	toad.set_meta("hale", true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	toad.set_physics_process(false)
	toad.health = 60
	var from := Vector3(0, 3.0, 7)
	var dir := (toad.global_position + Vector3.UP * 0.84 - from).normalized()
	ok("the beam finds what it's pointed at", w.ray._along(from, dir).foe == toad)
	toad.hurt_timer = 0.0
	w.ray.scorch(toad, dir)
	ok("and scorches it", toad.health < 60)
	var br: Node = null
	for q in get_tree().get_nodes_in_group("braziers"): if not q.lit and not q.eternal: br = q
	w.ray.scorch(br, Vector3.FORWARD)
	ok("it lights a brazier", br.lit)
	var bush: Node = get_tree().get_nodes_in_group("brambles")[0]
	w.ray.scorch(bush, Vector3.FORWARD)
	ok("and burns brambles", bush.burning)
	ok("nothing's left holding the flame", main.hitting_shot == null)
	# Held down.
	main.cam_rig.yaw = 0.0
	Input.action_press("aim")
	Input.action_press("attack")
	await hold(0.6)
	ok("hold the trigger and it burns", w.ray.on and w.ray.visible and w.ray.heat > 0.1, "%.2f" % w.ray.heat)
	await hold(2.6)
	ok("until it's too hot", w.ray.spoiled and not w.ray.on)
	Input.action_release("aim")
	Input.action_release("attack")
	await hold(2.4)
	ok("then it cools", not w.ray.spoiled and w.ray.heat < 0.2)
	main.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("user://seaward_trials_save.json"))
	ok("it's all in the save", d.get("lens_lit").size() == 3 and d.guns.has("Burning Glass"))
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)
