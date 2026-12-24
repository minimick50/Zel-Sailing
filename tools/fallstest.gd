extends Node
## Dev-only: the Society's hills, each flown down by a bot doing only what a player can do:
## point the camera, hold forward, hold or let go of jump. Args: hill,hill... (default all)
const Falls = preload("res://scripts/falls.gd")
var main
var p
var f
var bad := 0
var good := 0
func ok(what: String, yes: bool, note = "") -> void:
	print("[%s] %s  %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout
func talk_out(pick := 0):
	for i in 90:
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
	await hold(1.0)
	main.sloop_timer = 9999.0
	main.weather_timer = 9999.0
	p = main.player
	f = main.falls
	var only := OS.get_cmdline_user_args()
	var hills: Array = Falls.HILLS.map(func(h): return h.id) if only.is_empty() else Array(only[0].split(","))
	if only.is_empty():
		f.ask("breezy")
		ok("no cape, no falling", main.state == "dialog" and f.on == "")
		await talk_out()
	main.has_glider = true
	if "flap" in only:
		f.second_wind = true
		hills = []
		await flap()
	if only.is_empty():
		f.ask("mainland")
		ok("members only", main.state == "dialog")
		await talk_out()
		ok("and it stays that way", f.on == "")
	for id in hills:
		await fly(id)
	if only.is_empty():
		f.best = {"breezy": 3, "stone": 3, "gull": 3}
		f._standing()
		ok("three golds and you've got your second wind", f.second_wind)
		var d: Dictionary = JSON.parse_string(JSON.stringify(f.pack()))
		f.unpack({})
		ok("an old save's no trouble", f.best.is_empty() and not f.second_wind)
		f.unpack(d)
		ok("medals are kept", f.golds() == 3 and f.second_wind)
		await flap()
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func fly(id: String):
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.global_position.distance_to(main.falls._isle(id).pos) < 150.0: e.queue_free()
	p.health = p.max_health
	f.begin(id)
	var n: int = f.hoops.size()
	await hold(0.7)
	ok("%s: standing at the top" % id, p.is_on_floor() and p.global_position.distance_to(f.top) < 1.5, "%.1f m off it" % p.global_position.distance_to(f.top))
	var goal: Vector3 = f.raft.global_position
	Input.action_press("move_forward")
	Input.action_press("jump")
	var t := 0.0
	var log: Array = []
	var seen := 0
	while f.on == id and t < 60.0:
		p.invuln = 9.0
		var to: Vector3 = f.hoops[f.next].at if f.next < f.hoops.size() else goal
		var d: Vector3 = to - (p.global_position + Vector3.UP * 0.9)
		var flat := Vector2(d.x, d.z).length()
		main.cam_rig.yaw = atan2(-d.x, -d.z)
		# Too high for it? Let go for a bit.
		var need := -d.y if f.next < f.hoops.size() else -d.y - 1.3
		var sinks := flat * 2.2 / 10.1
		if p.velocity.y < 0.5 and need > sinks + 0.35: Input.action_release("jump")
		else: Input.action_press("jump")
		if f.next >= f.hoops.size() and flat < 0.6: Input.action_release("move_forward")
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if p.get_slide_collision_count() > 0 and f.aloft > 0.5 and not p.is_on_floor(): log.append("hit %s at %s" % [p.get_slide_collision(0).get_collider().name, (p.global_position - f._isle(id).pos).snapped(Vector3.ONE * 0.1)])
		if f.got > seen: seen = f.got
	Input.action_release("move_forward")
	Input.action_release("jump")
	if not log.is_empty(): print("      ", log.slice(0, 3))
	var medal := int(f.best.get(id, 0))
	print("      landed %.1f m from the middle" % Vector2(p.global_position.x - goal.x, p.global_position.z - goal.z).length())
	ok("%s: every hoop can be flown" % id, seen == n, "%d of %d in %.0f s, ended %s" % [seen, n, t, (p.global_position - f._isle(id).pos).snapped(Vector3.ONE * 0.1)])
	ok("%s: and gold can be had" % id, medal == 3, Falls.MEDALS[medal])
	f._clear()
	await hold(0.2)
	await talk_out()

func flap():
	f._clear()
	await hold(0.4)
	await talk_out()
	main.has_boots = false
	p.global_position = main.falls._isle("mainland").pos + Vector3(-55, 62, -38)
	p.velocity = Vector3.ZERO
	Input.action_press("jump")
	await hold(0.5)
	var y0: float = p.global_position.y
	print("      state %s controls %s gliding %s coyote %.2f lock %.2f floor %s swim %s y %.1f" % [main.state, p.controls_enabled, p.gliding, p.coyote, p.input_lock, p.is_on_floor(), p.swimming, y0])
	Input.action_release("jump")
	p.flapped = false  # that first press may have been it
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_press("jump")
	var top := y0
	for i in 50:
		await get_tree().physics_frame
		top = maxf(top, p.global_position.y)
	ok("one beat of the cape takes you up", top > y0 + 1.2, "%.1f m" % (top - y0))
	Input.action_release("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	var y1: float = p.global_position.y
	Input.action_press("jump")
	for i in 40: await get_tree().physics_frame
	ok("but only the one", p.global_position.y < y1)
	Input.action_release("jump")
