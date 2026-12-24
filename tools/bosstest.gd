extends Node
## Dev-only: the two early bosses. Every trick turns up, does what it should, and has
## its answer; and the fight still ends the way the dungeon expects.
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
func safe():
	main.player.health = main.player.max_health
	main.player.invuln = 9.0
func bare():
	main.player.health = main.player.max_health
	main.player.invuln = 0.0
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.3)
	main.might.grades = {"blade": 1, "coat": 1, "powder": 1, "cannon": 1}
	main.might.dress()
	main.player.max_health = 12
	var which := OS.get_cmdline_user_args()
	if which.is_empty() or "mother" in which: await mother()
	if which.is_empty() or "iron" in which: await iron()
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func mother():
	var d = main.dungeon
	main.in_cave = true
	d.watch.loud = true
	safe()
	main.player.global_position = d.to_global(Vector3(0, 0.3, -36.5))
	await hold(0.8)
	var q = d.queen
	ok("she's up", is_instance_valid(q) and d.fight == "on")
	ok("and has a guard", q.has_node("Guard"))
	# The tongue.
	q._begin("hop")
	await hold(0.6)
	q.last = "leap"
	q.global_position = d.to_global(Vector3(0, 0.1, -46))
	main.player.global_position = d.to_global(Vector3(0, 0.3, -41.5))
	q.velocity = Vector3.ZERO
	q._begin("lash")
	bare()
	main.player.knock = Vector3.ZERO
	var hp: int = main.player.health
	var gap0: float = main.player.global_position.distance_to(q.global_position)
	await hold(1.3)
	var gap1: float = main.player.global_position.distance_to(q.global_position)
	ok("the tongue reaches you and hauls you in", main.player.health < hp and gap1 < gap0 - 0.7, "%.1f to %.1f away" % [gap0, gap1])
	await hold(0.4)
	# On the shield.
	q.global_position = d.to_global(Vector3(0, 0.1, -46))
	main.player.global_position = d.to_global(Vector3(0, 0.3, -41.5))
	main.player.facing = Vector3(0, 0, -1)
	q.velocity = Vector3.ZERO
	q._begin("lash")
	bare()
	hp = main.player.health
	main.player.set_physics_process(false)
	main.player.blocking = true
	await hold(1.2)
	ok("a shield catches it and she's stuck", main.player.health == hp and q.stuck and q.mode == "lash")
	main.player.set_physics_process(true)
	main.player.blocking = false
	await hold(2.0)
	ok("she gets it back in the end", q.mode != "lash" and not q.tongue.visible)
	# The leap.
	q._begin("crouch")
	main.player.global_position = d.to_global(Vector3(3, 0.3, -40))
	bare()
	hp = main.player.health
	var marked := false
	var t := 0.0
	while q.mode in ["crouch", "leap"] and t < 4.0:
		await frames(1)
		t += 1.0 / 60.0
		if is_instance_valid(q.shadow): marked = true
	ok("the leap shows where it's landing, and lands there", marked and main.player.health < hp and q.mode == "rest", "%.1f s" % t)
	ok("and leaves her winded", q.mode == "rest")
	await hold(0.5)
	q._begin("crouch")
	main.player.global_position = d.to_global(Vector3(3, 0.3, -40))
	bare()
	t = 0.0
	while q.mode in ["crouch", "leap"] and t < 4.0:
		await frames(1)
		t += 1.0 / 60.0
		if q.mode == "leap": main.player.global_position = d.to_global(Vector3(-6, 0.3, -48))
	ok("step out of the shadow and you're fine", main.player.health == main.player.max_health)
	# Half way.
	safe()
	q._begin("hop")
	q.health = q.MAX_HP / 2
	await hold(0.5)
	var eggs := get_tree().get_nodes_in_group("enemies").filter(func(e): return e.get_script().resource_path.ends_with("toadegg.gd"))
	ok("half way she lays three", eggs.size() == 3, str(eggs.size()))
	eggs[0].hit(Vector3.ZERO, 1)
	var toads := get_tree().get_nodes_in_group("enemies").size()
	safe()
	for i in 12:
		await hold(0.5)
		safe()
	var after := get_tree().get_nodes_in_group("enemies").filter(func(e): return e.get_script().resource_path.ends_with("/enemy.gd") and absf(e.global_position.x - q.global_position.x) < 14.0 and absf(e.size - 0.8) < 0.01)
	ok("the two you missed hatch", after.size() == 2, str(after.size()))
	# The end.
	q.hurt_timer = 0.0
	q.hit(Vector3.FORWARD, 99)
	await hold(0.5)
	for i in 6:
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e.global_position.distance_to(d.to_global(Vector3(0, 0, -42))) < 16.0:
				if "hurt_timer" in e: e.hurt_timer = 0.0
				e.hit(Vector3.FORWARD, 99)
		await hold(0.3)
		safe()
	ok("and the cave is won", main.cave_cleared and d.fight == "done")

func iron():
	var v = main.vault
	main.in_cave = true
	v.watch.loud = true
	safe()
	main.player.global_position = v.to_global(Vector3(0, 0.3, -66))
	await hold(0.6)
	var b = v.boss
	ok("the Ironshell's up", is_instance_valid(b) and v.fight == "on")
	var seen := {}
	var t := 0.0
	while t < 22.0:
		await frames(1)
		t += 1.0 / 60.0
		safe()
		seen[b.mode] = true
		if seen.has("spin") and seen.has("stunned") and seen.has("charge"): break
	ok("it charges, gets giddy and spins", seen.has("spin") and seen.has("stunned") and seen.has("charge"), "%s in %.0f s" % [str(seen.keys()), t])
	b.mode = "spin"
	b.timer = 3.0
	b.spin = 20.0
	b.hurt = 0.0
	var hp: int = b.health
	b.hit(Vector3.FORWARD, 5)
	ok("nothing gets through while it's spinning", b.health == hp)
	var out := false
	for i in 150:
		await frames(1)
		safe()
		if b.global_position.distance_to(b.home) > 13.5 or b.global_position.y > v.global_position.y + 4.0: out = true
	ok("it stays in the room", not out)
	# Block it.
	main.player.set_physics_process(false)
	main.player.blocking = true
	main.player.global_position = v.to_global(Vector3(0, 0.1, -72))
	main.player.facing = Vector3(0, 0, -1)
	b.global_position = v.to_global(Vector3(0, 0.2, -77))
	b.mode = "spin"
	b.timer = 3.0
	b.spin_dir = Vector3(0, 0, 1)
	bare()
	await hold(0.8)
	ok("a shield stops it dead", b.mode == "stunned" and main.player.health == main.player.max_health, b.mode)
	main.player.set_physics_process(true)
	main.player.blocking = false
	# The roof.
	safe()
	b.health = b.MAX_HP / 2
	await frames(3)
	b._bring_down()
	var n: int = b.rocks.size()
	main.player.global_position = v.to_global(Vector3(0, 0.3, -70))
	bare()
	b.rocks[0].pos = main.player.global_position
	var h0: int = main.player.health
	b.set_physics_process(false)
	for i in 130:
		await frames(1)
		b._update_rocks(1.0 / 60.0)
	b.set_physics_process(true)
	ok("the roof falls where it's marked", n >= 2 and main.player.health < h0 and b.rocks.is_empty(), "%d rocks" % n)
	b.hurt = 0.0
	b._stun(1.0)
	safe()
	b.hit(Vector3.FORWARD, 99)
	await hold(0.4)
	for i in 6:
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e.global_position.distance_to(v.to_global(Vector3(0, 0, -74))) < 16.0:
				if "hurt_timer" in e: e.hurt_timer = 0.0
				e.hit(Vector3.FORWARD, 99)
		await hold(0.3)
		safe()
	ok("and the vault is won", main.vault_cleared)
