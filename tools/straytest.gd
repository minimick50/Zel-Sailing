extends Node
## Dev-only: the four strays. That each one stands where it was put, does its trick, and
## has the answer it's meant to have.
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func safe():
	main.player.health = main.player.max_health
	main.player.invuln = 9.0
func bare():
	main.player.health = main.player.max_health
	main.player.invuln = 0.0
	main.player.knock = Vector3.ZERO
func put(at: Vector3):
	main.player.global_position = at
	main.player.velocity = Vector3.ZERO
func make(kind: String, at: Vector3, sort := "") -> Node3D:
	var e: Node3D = main.spawn_stray(kind, at, Vector3(at.x, 1.85, at.z), 9.0, sort)
	e.set_meta("danger", 1)
	e.set_meta("looked", true)
	e.set_meta("hale", true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	return e
func until(what: Callable, most: float) -> bool:
	var t := 0.0
	while t < most:
		if what.call(): return true
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return false

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.4)
	var which := OS.get_cmdline_user_args()
	if which.is_empty() or "place" in which: await places()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.length() < 40.0: e.queue_free()
	await get_tree().physics_frame
	if which.is_empty() or "spine" in which: await spine()
	if which.is_empty() or "maw" in which: await maw()
	if which.is_empty() or "hush" in which: await hush()
	if which.is_empty() or "monkey" in which: await monkey()
	if which.is_empty() or "stair" in which: await stair()
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func places():
	var all := get_tree().get_nodes_in_group("enemies").filter(func(e): return e.get_script() in main.STRAY_SCRIPTS.values() and e.global_position.distance_to(main.mine.global_position) > 330.0)
	ok("they're all out there", all.size() == main.STRAYS.size() + 12, str(all.size()))
	for e in all: e.process_mode = Node.PROCESS_MODE_ALWAYS
	await hold(1.6)
	for e in all:
		if not is_instance_valid(e): continue
		var space = main.get_world_3d().direct_space_state
		var hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(e.global_position + Vector3.UP * 0.8, e.global_position + Vector3.DOWN * 3.0, 1))
		var isl := ""
		for i in main.islands:
			if i.name != "" and Vector2(i.pos.x - e.global_position.x, i.pos.z - e.global_position.z).length() < main.Land.reach(i, e.global_position) * 1.15: isl = i.name
		var fine: bool = isl != "" and not hit.is_empty() and e.global_position.y > 0.4
		if not fine:
			ok("%s on %s" % [main.might._kind(e), isl], fine, "%s, %.1f from home" % [str(e.global_position.round()), Vector2(e.global_position.x - e.home.x, e.global_position.z - e.home.z).length()])
	ok("every one has ground under it", all.all(func(e): return is_instance_valid(e) and e.global_position.y > 0.4))

func spine():
	put(Vector3(0, 2.2, 4))
	await hold(0.4)
	var e: Node3D = await make("spine", Vector3(0, 2.4, 1.6))
	e.set_physics_process(false)
	e.mode = "walk"
	main.player.facing = Vector3(0, 0, -1)
	bare()
	var hp: int = main.player.health
	main.player.combo = 1
	main.player._land_blow(false)
	ok("a fist full of spines hurts you both", main.player.health < hp and e.health < 4)
	e.health = 9
	e.hurt = 0.0
	bare()
	main.might.arms = ["Cutlass", "Whale Lance"]
	main.might.take_up("Whale Lance")
	main.player.combo = 1
	main.player._land_blow(false)
	ok("a lance only hurts it", main.player.health == hp and e.health < 9)
	main.might.take_up("Cutlass")
	e.hurt = 0.0
	bare()
	main.might.strike(e, Vector3.FORWARD, 1.0, "gun")
	ok("so does a gun", main.player.health == hp and e.health < 8)
	e._soften(2.0)
	e.hurt = 0.0
	bare()
	main.player.combo = 1
	main.player._land_blow(false)
	ok("and when it's soft, anything", main.player.health == hp and e.health < 7)
	e.health = 30
	e.set_physics_process(true)
	e.mode = "bristle"
	e.timer = 0.3
	put(Vector3(0, 2.2, 6))
	bare()
	var hurt_: bool = await until(func(): return main.player.health < hp, 3.0)
	ok("it rolls you over", hurt_)
	e.queue_free()
	await hold(0.1)
	e = await make("spine", Vector3(0, 2.4, 0))
	e.mode = "bristle"
	e.timer = 0.3
	put(Vector3(0, 2.1, 4))
	main.player.set_physics_process(false)
	main.player.blocking = true
	main.player.facing = Vector3(0, 0, -1)
	bare()
	var soft: bool = await until(func(): return e.mode == "soft", 3.0)
	ok("a shield bounces it soft", soft and main.player.health == hp)
	main.player.set_physics_process(true)
	main.player.blocking = false
	e.queue_free()

func maw():
	put(Vector3(0, 2.2, 5))
	await hold(0.3)
	var e: Node3D = await make("maw", Vector3(0, 2.4, -3), "sand")
	ok("under the ground you can't touch it", not e.is_in_group("hittable") and not e.visual.visible)
	bare()
	var hp: int = main.player.health
	var stopped: bool = await until(func(): return e.mode == "rumble", 9.0)
	ok("it comes to you and stops", stopped and e.global_position.distance_to(main.player.global_position) < 2.5)
	ok("and marks the spot", is_instance_valid(e.mark))
	await until(func(): return e.mode == "up", 2.0)
	await hold(0.1)
	ok("stand there and up you go", main.player.health < hp and main.player.velocity.y > 2.0)
	ok("now you can hit it", e.is_in_group("hittable"))
	safe()
	var h0: int = e.health
	e.hurt = 0.0
	main.might.strike(e, Vector3.FORWARD, 2.0, "cut")
	ok("and it feels it", e.health < h0)
	var down: bool = await until(func(): return e.mode == "under", 6.0)
	ok("then it goes down again", down and not e.is_in_group("hittable"))
	await until(func(): return e.mode == "rumble", 9.0)
	put(e.global_position + Vector3(4.5, 0.5, 0))
	bare()
	await until(func(): return e.mode == "up", 2.0)
	await hold(0.2)
	ok("step away in time and it misses", main.player.health == main.player.max_health)
	e.hurt = 0.0
	e.hit(Vector3.FORWARD, 99)
	await hold(0.4)
	ok("dead is dead", not is_instance_valid(e))

func hush():
	put(Vector3(0, 2.2, 6))
	await hold(0.3)
	var e: Node3D = await make("hush", Vector3(0, 2.4, -2))
	bare()
	var hp: int = main.player.health
	var seen := [0]
	var let_go: bool = await until(func(): return get_tree().get_nodes_in_group("projectiles").size() > 0, 7.0)
	ok("it lets a light go", let_go)
	# (There's a well, with posts, and one that goes wide goes into it. It's got more.)
	var burnt: bool = await until(func(): return main.player.health < hp, 24.0)
	ok("which finds you", burnt)
	safe()
	put(e.global_position + Vector3(0, 0, 1.5))
	var at := e.global_position
	e.blink_t = 0.0
	e.mode = "drift"
	await hold(0.2)
	ok("get close and it's gone", e.global_position.distance_to(at) > 3.0, "%.1f m" % e.global_position.distance_to(at))
	e.shots = 2
	e._let_go()
	ok("after three it's spent", e.mode == "spent")
	var o: Node = get_tree().get_nodes_in_group("projectiles")[-1]
	e.health = 20
	var h0: int = e.health
	o.reflect(Vector3.FORWARD)
	var back: bool = await until(func(): return e.health < h0, 3.0)
	ok("bat one back and it goes home", back)
	e.queue_free()
	for q in get_tree().get_nodes_in_group("projectiles"): q.queue_free()
	await hold(0.1)
	e = await make("hush", Vector3(0, 2.4, -2), "cold")
	put(Vector3(0, 2.2, 5))
	bare()
	main.player.slowed = 0.0
	await until(func(): return main.player.slowed > 1.0, 9.0)
	ok("the northern ones slow you", main.player.slowed > 1.0)
	e.queue_free()

func monkey():
	put(Vector3(0, 2.2, 7))
	await hold(0.3)
	var e: Node3D = await make("monkey", Vector3(0, 2.4, -1))
	bare()
	var hp: int = main.player.health
	var threw: bool = await until(func(): return get_tree().get_nodes_in_group("projectiles").size() > 0, 5.0)
	ok("it throws", threw)
	var boom: bool = await until(func(): return main.player.health < hp, 4.0)
	ok("and a bomb you stand on goes off", boom)
	safe()
	var d0: float = 3.0
	put(e.global_position + Vector3(0, 0.3, d0))
	await hold(0.9)
	ok("come at it and it runs", e.global_position.distance_to(main.player.global_position) > d0 + 0.8, "%.1f m" % e.global_position.distance_to(main.player.global_position))
	put(e.global_position + Vector3(0, 0.3, 7))
	e.health = 20
	e.mode = "wind"
	e.timer = 0.3
	e.thrown = false
	await until(func(): return get_tree().get_nodes_in_group("projectiles").any(func(q): return q.shooter == e), 2.0)
	await hold(0.15)
	var mine := get_tree().get_nodes_in_group("projectiles").filter(func(q): return "shooter" in q and q.shooter == e)
	if not mine.is_empty(): mine[-1].reflect(Vector3.FORWARD)
	var hurt_: bool = await until(func(): return e.health < 20, 3.0)
	ok("bat it back", hurt_ and not mine.is_empty())
	safe()
	e.hurt = 0.0
	e.hit(Vector3.FORWARD, 99)
	await hold(0.1)
	ok("its keg goes too, in a moment", get_tree().get_nodes_in_group("projectiles").size() > 0)
	await hold(3.0)
	ok("and that's that", get_tree().get_nodes_in_group("projectiles").is_empty())

func stair():
	## All of them turn up down the Stair too, and in Marlo's Gauntlet.
	var st = main.stair
	main.in_cave = true
	st.inside = true
	st.floor_n = 11
	put(st.to_global(Vector3(0, 0.4, 7)))
	for k in ["spine", "monkey", "hush"]:
		var e: Node3D = st._spawn(k, st.to_global(Vector3(0, 0.9, -4)))
		safe()
		await hold(1.2)
		safe()
		ok("%s on the Stair" % k, is_instance_valid(e) and st.to_local(e.global_position).y > -0.4 and st.to_local(e.global_position).y < 3.0 and main.might.danger_of(e) == st.danger(), str(st.to_local(e.global_position).round()))
		e._die(false)
	st.leave()
	main.in_cave = false
	var kinds := {}
	for w in main.arena.GAUNTLET:
		for g in w: kinds[g[0]] = true
	ok("and the Gauntlet asks for three of them", kinds.has("spine") and kinds.has("monkey") and kinds.has("hush"))
