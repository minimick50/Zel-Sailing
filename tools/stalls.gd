extends Node
## Dev-only: does it ever stop for a moment? Sails round every isle there is and gets off at each, in real time with nothing
## drawn, and writes down every frame that took a lot longer than the ones round it: where, how long, and what turned up in
## it. OVER= how many milliseconds is too many (14). Run it by itself: anything else going on shows up as a stall.
const Land = preload("res://scripts/land.gd")
var main: Node
var came := {}
var many := 0
var over := 14.0
var found: Array = []
var doing := ""
var last := 0
var usual := 6.0
var frames := 0
var said := ""


func _ready() -> void:
	over = float(OS.get_environment("OVER")) if OS.get_environment("OVER") != "" else 14.0
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	await get_tree().create_timer(3.0).timeout
	main.brine_heard = 3
	main.sail_lesson = 9
	get_tree().node_added.connect(func(n: Node):
		many += 1
		var k: String = n.get_script().resource_path.get_file() if n.get_script() else n.get_class()
		came[k] = came.get(k, 0) + 1)
	last = Time.get_ticks_usec()
	set_process(true)
	var p: Node3D = main.player
	for isl in main.islands:
		if isl.name == "" or not main.lease.sites.has(isl.name) and not isl.name in ["Driftmarket", "The Plot", "Storm Isle"]: continue
		doing = "sailing to " + isl.name
		if not p.in_boat:
			p.global_position = main.boat.global_position
			main._board_boat()
		var b: Node3D = main.boat
		b.anchored = false
		b.water = 0.0
		var stop: Vector3 = main.lease.sites[isl.name].stop if main.lease.sites.has(isl.name) else isl.pos + Vector3(isl.r, 0, 0)
		var out: Vector3 = (stop - isl.pos) * Vector3(1, 0, 1)
		var from: Vector3 = b.global_position
		var to: Vector3 = isl.pos + out.normalized() * (out.length() + 14.0)
		to = Land.afloat(to, 6.0)
		var goes := 0
		while Vector2(b.global_position.x - to.x, b.global_position.z - to.z).length() > 3.0 and goes < 700:
			# Twice as fast as she goes, and round whatever's in the way: straight through it would be a stall of its own.
			goes += 1
			p.health = 99
			var way: Vector3 = (to - b.global_position) * Vector3(1, 0, 1)
			var at: Vector3 = b.global_position + way.normalized() * 0.8
			var clear: Vector3 = Land.afloat(at, 6.0)
			if clear.distance_to(at) > 0.05: clear += (clear - at).normalized().cross(Vector3.UP) * 0.5
			b.global_position = Vector3(clear.x, b.global_position.y, clear.z)
			b.heading = atan2(-way.x, -way.z)
			main.cam_rig.yaw = b.heading
			await get_tree().physics_frame
		doing = "landing on " + isl.name
		main._leave_boat()
		p.global_position = stop + Vector3.UP
		for i in 120:
			p.health = 99
			await get_tree().physics_frame
		doing = "walking about on " + isl.name
		for i in 240:
			p.health = 99
			p.invuln = 1.0
			var a: float = i * TAU / 240.0
			var at: Vector3 = isl.pos + Vector3(cos(a), 0, sin(a)) * isl.r * 0.6
			if i % 24 == 0: p.global_position = at + Vector3.UP * 9.0
			await get_tree().physics_frame
		if main.in_cave or main.state != "play":
			main.hud.dialog_open = false
			main.state = "play"
			p.controls_enabled = true
	found.sort_custom(func(a, b): return a[0] > b[0])
	print("[stall] %d frames, usually %.1f ms, %d of them over by %d or more" % [frames, usual, found.size(), over])
	for f in found.slice(0, 40): print("[stall] %5.1f ms  %s  +%d nodes  %s" % f)
	get_tree().quit()


func _process(_delta: float) -> void:
	if last == 0: return
	var now := Time.get_ticks_usec()
	var ms := (now - last) / 1000.0
	last = now
	frames += 1
	if frames > 30 and ms > usual + over:
		var top := came.keys()
		top.sort_custom(func(a, b): return came[a] > came[b])
		found.append([ms, "%s at %s" % [doing, main.boat.global_position.round()], many, ", ".join(top.slice(0, 5).map(func(k): return "%s x%d" % [k, came[k]]))])
	usual = lerpf(usual, minf(ms, 40.0), 0.02)
	came.clear()
	many = 0
