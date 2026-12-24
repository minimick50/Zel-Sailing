extends Node
## The Last Trial: it isn't there until you've done all sixteen, every move it's got gets made, the jury
## can be played back and got wrong, falling off costs you, losing puts everything away, and winning pays.
var bad := 0
var main: Node
var tr: Node3D
var ct: Node3D


func ok(what: String, good: bool) -> void:
	print("[court] ", "ok    " if good else "FAIL  ", what)
	if not good:
		bad += 1


func wait(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func shut_up() -> void:
	var n := 0
	while main.state == "dialog" and n < 40:
		n += 1
		main.hud.dialog_input(true, 0)
		await wait(8)


func _enter() -> void:
	ct.begin("bread")
	var n := 0
	while not is_instance_valid(ct.judge) and n < 900:
		n += 1
		await get_tree().physics_frame


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	tr = main.trials
	ct = tr.court
	while not main.places.done:
		await get_tree().process_frame
	await wait(5)
	ok("shut until you've done them", not ct.open_now())
	for q in tr.LIST:
		tr.best[q.id] = 1
	tr._standing()
	ok("open once you have, and you're told: %s" % [tr.had], ct.open_now())
	main.player.respawn(tr.beside("bread"))
	await wait(10)
	await _enter()
	var j: CharacterBody3D = ct.judge
	ok("it comes up, and it's stood on it", is_instance_valid(j) and main.player.global_position.distance_to(ct.POS) < 14.0 and main.player.global_position.y > 1.0)
	ok("sixteen on the jury, five with something to say", ct.jury.size() == 16 and ct.jury.filter(func(x): return x.say >= 0).size() == 5)
	ok("the objective says so: %s" % ct.line(), main.objective_text().begins_with("The Last Trial"))
	main.player.max_health = 400
	main.player.health = 400
	await wait(200)
	ok("danger %d, %d health" % [main.might.danger_of(j), j.health], main.might.danger_of(j) >= 7)
	for m in ["gavel", "sweep", "drums", "floor", "wind", "still"]:
		main.player.global_position = j.home + Vector3(0, 0.1, 6.0)
		main.player.invuln = 0.0
		var had: int = main.player.health
		j.last = m
		j._begin(m, {"gavel": 1.5, "sweep": 2.0, "drums": 2.2, "floor": 2.5, "wind": 3.2, "still": 2.5}[m])
		if m == "wind":
			j.push = Vector3.BACK
		if m == "still":
			Input.action_press("move_left")
		var n := 0
		while j.mode == m and n < 400:
			n += 1
			await get_tree().physics_frame
		Input.action_release("move_left")
		await wait(150)
		print("   ", m, " took ", had - main.player.health)
		ok("%s comes to an end" % m, j.mode != m or j.timer > 0.0)
	var had2: int = main.player.health
	main.player.global_position = ct.POS + Vector3(20, 0.2, 0)
	main.player.invuln = 0.0
	await wait(90)
	ok("over the edge costs you, and you're put back", main.player.health < had2 and Vector2(main.player.global_position.x - ct.POS.x, main.player.global_position.z - ct.POS.z).length() < 15.0)
	# The jury, right first time.
	j._tidy()
	j.health = int(j.MAX_HP * 0.75)
	j._begin("walk", 0.6)
	await _jury(true)
	ok("overruled, and its guard's down", j.guard.open > 0.0 and j.mode == "daze")
	var was: int = j.health
	j.hurt = 0.0
	j.hit(Vector3.FORWARD, 5)
	ok("and then it feels it", j.health < was)
	await wait(460)
	j.health = int(j.MAX_HP * 0.5)
	j._begin("walk", 0.6)
	await _jury(false)
	ok("got it wrong: it's better, and it says so", j.health > int(j.MAX_HP * 0.5) and j.mode != "jury")
	ok("the second half's quicker", j.second)
	# Losing.
	main.player.max_health = 6
	main.tonics = 0
	main.player.health = 1
	main.player.invuln = 0.0
	main.player.roll_timer = 0.0
	main.player.take_damage(5, Vector3.FORWARD, true)
	await wait(400)
	await shut_up()
	ok("beaten, it all goes away: %s" % main.player.global_position.round(), not is_instance_valid(ct.judge) and ct.ground == null and tr.on == "" and main.hud.boss_name == "")
	ok("and you've not been marked for it", not tr.beaten)
	# Winning.
	main.player.health = main.player.max_health
	await wait(60)
	await _enter()
	j = ct.judge
	await wait(200)
	var glass: int = main.glass
	j.health = 1
	j.mode = "walk"
	j.hurt = 0.0
	j.heard = 3
	j.hit(Vector3.FORWARD, 9)
	ok("down it goes", j.dead)
	await wait(260)
	await shut_up()
	await wait(30)
	await shut_up()
	ok("paid", main.glass >= glass + ct.PURSE)
	ok("the gavel, and it's in your hand", main.might.arms.has("The Gavel") and main.might.arm == "The Gavel")
	ok("the wig", main.hats_owned.has("Judge's Wig"))
	ok("written down", tr.beaten and main.judge_beaten and main.might.has_beaten("adjudicator") and ct.best > 0.0)
	ok("home again: %s" % main.player.global_position.round(), tr.on == "" and main.player.global_position.distance_to(tr.stones["bread"].at) < 6.0 and main.player.controls_enabled)
	main.player.set_hat("Judge's Wig")
	for c in 3:
		main.player.combo_window = 1.0
		main.player.combo = c
		main.player._attack()
		await wait(70)
	main.player._attack(true)
	await wait(80)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(tr.pack()))
	ok("remembered", kept.beaten and float(kept.court) > 0.0)
	print("[court] ", "ALL GOOD" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(bad)


func _jury(right: bool) -> void:
	var n := 0
	while ct.hear != "answer" and n < 1200:
		n += 1
		await get_tree().physics_frame
	ok("the jury hums %d notes" % ct.tune.size(), ct.hear == "answer")
	if not right:
		ct._juror((ct.tune[0] + 1) % 5).hit(Vector3.FORWARD, 1)
		await wait(3)
		return
	for i in ct.tune.size():
		ct._juror(ct.tune[i]).hit(Vector3.FORWARD, 1)
		await wait(30)
