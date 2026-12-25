extends Node
## Dev-only: the Redsails' nastier ships. Each does its trick, each has its answer, and
## none turn up before they should.
var main
var bad := 0
var good := 0
const SEA := Vector3(30, 0, 330)      # room to turn
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func frames(n: int):
	for i in n: await get_tree().physics_frame
func mend():
	main.boat.clear_damage()
	main.player.invuln = 0.0
	main.player.health = main.player.max_health
func ship(kind: String, off: Vector3) -> Node3D:
	var s = main.RaiderScript.new()
	s.kind = kind
	s.main = main
	s.position = main.boat.global_position + off
	s.heading = atan2(off.x, off.z)
	main.add_child(s)
	return s

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(0.4)
	main.sloop_timer = 9999.0
	main.squall_timer = 9999.0
	main.weather_timer = 9999.0
	main.tod = 0.4
	main._board_boat()
	main.boat.global_position = SEA
	main.boat.speed = 0.0
	main.boat.anchored = true
	for f in get_tree().get_nodes_in_group("snapfins"): f.queue_free()
	await frames(4)
	var which := OS.get_cmdline_user_args()
	if which.is_empty() or "fire" in which: await fire()
	if which.is_empty() or "mortar" in which: await mortar()
	if which.is_empty() or "mines" in which: await mines()
	if which.is_empty() or "when" in which: when()
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func fire():
	mend()
	var s = ship("fire", Vector3(34, 0, 0))
	await frames(3)
	ok("nobody at the tiller", not is_instance_valid(s.mate) or s.mate.is_queued_for_deletion())
	var t := 0.0
	while is_instance_valid(s) and t < 12.0:
		await frames(1)
		t += 1.0 / 60.0
	ok("sit still and it finds you", not is_instance_valid(s) and main.boat.holes.size() >= 2, "%.1f s, %d holes" % [t, main.boat.holes.size()])
	mend()
	s = ship("fire", Vector3(40, 0, 0))
	await frames(20)
	var sunk: int = main.sloops_sunk
	main.might.strike(s, Vector3.RIGHT, 9.0, "cannon")
	await frames(3)
	ok("sink it first and it's only noise", main.sloops_sunk == sunk + 1 and main.boat.holes.is_empty())
	await hold(0.5)
	mend()
	s = ship("fire", Vector3(30, 0, 0))
	var other = main.SloopScript.new()
	other.main = main
	other.position = main.boat.global_position + Vector3(34, 0, 3)
	main.add_child(other)
	await frames(3)
	var hp: int = other.health
	main.might.strike(s, Vector3.RIGHT, 9.0, "cannon")
	await frames(3)
	ok("it takes its friends with it", not is_instance_valid(other) or other.dead or other.health < hp)
	if is_instance_valid(other): other.queue_free()
	mend()
	# Get out of its way.
	main.boat.global_position = SEA
	s = ship("fire", Vector3(0, 0, 46))
	main.boat.heading = PI * 0.5
	main.boat.anchored = false
	t = 0.0
	while is_instance_valid(s) and t < 40.0:
		await frames(1)
		t += 1.0 / 60.0
		main.boat.sail_level = 2
		main.boat.speed = 17.0
		main.boat.heading += 0.35 / 60.0
	ok("a boat under way can keep clear until it burns out", main.boat.holes.is_empty(), "%.0f s" % t)
	if is_instance_valid(s): s.queue_free()
	main.boat.global_position = SEA
	main.boat.anchored = true
	main.boat.speed = 0.0

func mortar():
	mend()
	await hold(1.0)
	var s = ship("mortar", Vector3(48, 0, 0))
	s.fire_timer = 0.3
	var most := 0
	var t := 0.0
	while t < 7.0 and main.boat.holes.is_empty():
		await frames(1)
		t += 1.0 / 60.0
		most = maxi(most, main.get_children().filter(func(n): return n.get_script() == s.ShellScript).size())
	ok("three shells, and one of them's yours if you sit there", most == 3 and main.boat.holes.size() >= 1, "%d shells, %.1f s" % [most, t])
	await hold(2.0)
	mend()
	ok("it keeps its distance", s.global_position.distance_to(main.boat.global_position) > 30.0, "%.0f m" % s.global_position.distance_to(main.boat.global_position))
	s.global_position = main.boat.global_position + Vector3(14, 0, 0)
	s.fire_timer = 0.2
	await hold(1.2)
	ok("up close it can't touch you", main.get_children().filter(func(n): return n.get_script() == s.ShellScript).is_empty() and main.boat.holes.is_empty())
	s.global_position = main.boat.global_position + Vector3(50, 0, 0)
	s.fire_timer = 0.05
	await frames(8)
	main.boat.anchored = false
	t = 0.0
	while t < 3.6:
		await frames(1)
		t += 1.0 / 60.0
		main.boat.sail_level = 2
		main.boat.speed = 16.0
		main.boat.heading += 0.95 / 60.0
	ok("keep turning and it all lands in the sea", main.boat.holes.is_empty(), "%d holes" % main.boat.holes.size())
	main.boat.anchored = true
	main.boat.speed = 0.0
	for i in 6:
		if is_instance_valid(s) and not s.dead:
			s.hurt = 0.0
			main.might.strike(s, Vector3.RIGHT, 9.0, "cannon")
	ok("and it sinks", s.dead)
	await hold(0.4)
	main.boat.global_position = SEA

func mines():
	mend()
	await hold(0.6)
	var s = ship("mines", Vector3(26, 0, 0))
	var d0: float = s.global_position.distance_to(main.boat.global_position)
	await hold(5.0)
	ok("it runs", s.global_position.distance_to(main.boat.global_position) > d0 + 8.0, "%.0f to %.0f m" % [d0, s.global_position.distance_to(main.boat.global_position)])
	for i in 40:
		if s.laid.size() >= 2: break
		await hold(0.1)
	ok("and leaves a trail", s.laid.size() >= 2, "%d" % s.laid.size())
	var lone: Array = get_tree().get_nodes_in_group("mines")
	var m = lone[0]
	main.boat.global_position = Vector3(m.global_position.x + 1.5, 0, m.global_position.z)
	await frames(4)
	ok("run one over and it goes up", not is_instance_valid(m) and main.boat.holes.size() == 1)
	mend()
	main.boat.global_position = SEA + Vector3(0, 0, -60)
	await frames(3)
	lone = get_tree().get_nodes_in_group("mines")
	var n: int = lone.size()
	lone[0].hit(Vector3.UP, 1)
	await frames(3)
	ok("shoot it and it goes up over there", get_tree().get_nodes_in_group("mines").size() < n and main.boat.holes.is_empty())
	for i in 4:
		if not s.dead:
			s.hurt = 0.0
			main.might.strike(s, Vector3.RIGHT, 9.0, "cannon")
	await hold(3.2)
	ok("sink the ship and the rest see themselves off", s == null or not is_instance_valid(s) or s.dead)
	ok("nothing left in the water", get_tree().get_nodes_in_group("mines").is_empty(), "%d" % get_tree().get_nodes_in_group("mines").size())

func when():
	## Just the choosing.
	var seen := {}
	for d in [1, 2, 3, 5]:
		main.lease.mine = {}
		for n in main.lease.Leases.ids().slice(0, [0, 4, 7, 12][[1, 2, 3, 5].find(d)]): main.lease.mine[n] = "fought"
		for k in main.might.GREAT:
			if k != "crake": main.set(main.might.GREAT[k][0], false)
		var beat: Array = main.might.GREAT.keys().filter(func(k): return k != "crake" and k != "king").slice(0, [0, 0, 3, 12][[1, 2, 3, 5].find(d)])
		for k in beat: main.set(main.might.GREAT[k][0], true)
		var kinds := {}
		var most := 0
		for i in 60:
			for s in get_tree().get_nodes_in_group("sloops"): s.free()
			main._send_raiders()
			var now: Array = get_tree().get_nodes_in_group("sloops")
			most = maxi(most, now.size())
			for s in now: kinds[s.kind if "kind" in s else "sloop"] = true
		for s in get_tree().get_nodes_in_group("sloops"): s.free()
		seen[main.might.sea_danger()] = [kinds.keys(), most]
	ok("only sloops to begin with", seen.has(1) and seen[1][0] == ["sloop"], str(seen.get(1)))
	ok("then fireships", seen.has(2) and seen[2][0].has("fire") and not seen[2][0].has("mortar"), str(seen.get(2)))
	ok("then the lot", seen.keys().max() >= 4 and seen[seen.keys().max()][0].size() == 4 and seen[seen.keys().max()][1] == 2, str(seen))
