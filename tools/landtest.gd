extends Node
## Dev-only: the lie of the land. Nothing buried in it or left hanging over it, nothing that
## floats left high and dry, every way up walked by the hero on their own two feet, and hulls
## kept off the rocks. Parts: things, hull, late (Storm Isle), and climb=isle,isle...
const Land = preload("res://scripts/land.gd")
var main
var bad := 0
var good := 0
func ok(what: String, yes: bool, note := "") -> void:
	print("[%s] %s %s" % ["ok" if yes else "FAIL", what, note])
	if yes: good += 1
	else: bad += 1
func hold(s: float): await get_tree().create_timer(s).timeout

func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await hold(1.2)
	main.sloop_timer = 9999.0
	main.weather_timer = 9999.0
	var which := OS.get_cmdline_user_args()
	if which.is_empty() or "things" in which: things()
	if which.is_empty() or "hull" in which: await hull()
	for w in which:
		if w.begins_with("climb="): await climb(w.get_slice("=", 1).split(","))
	if which.is_empty(): await climb(PackedStringArray(["home", "stone", "gull"]))
	if which.is_empty() or "late" in which: await late()
	print("[done] ok=%d fail=%d" % [good, bad])
	get_tree().quit(1 if bad else 0)

func isle_of(p: Vector3) -> Dictionary:
	for isl in main.islands:
		if not isl.get("land", {}).is_empty() and Vector2(p.x - isl.pos.x, p.z - isl.pos.z).length() < Land.reach(isl, p) * 1.06 + 8.0: return isl
	return {}

func sunk(p: Vector3, slack: float) -> String:
	var isl := isle_of(p)
	if isl.is_empty(): return ""
	var g: float = Land.ground(isl, p)
	# The way through the tor's got a hill on top of it.
	if isl.land.key == "mainland" and absf(main.mainland._inside(p - isl.pos).y - p.y) < 1.7 and g > p.y + 4.0: return ""
	if g > p.y + slack: return "%s local (%.1f, %.1f): it's at %.1f, the ground's at %.1f" % [isl.land.key, p.x - isl.pos.x, p.z - isl.pos.z, p.y, g]
	return ""

func things() -> void:
	var n := 0
	for isl in main.islands:
		if not isl.get("land", {}).is_empty(): n += 1
	ok("every isle has its own land", n == 24, "%d" % n)
	var lost: Array = []
	for q in main.interactables:
		var s := sunk(q.pos, 0.7)
		if s != "": lost.append("%s  %s" % [str(q.prompt).left(24), s])
	for g in ["chests", "feathers", "pearls", "enemies", "crystals", "pages"]:
		for e in get_tree().get_nodes_in_group(g):
			var s := sunk(e.global_position, 0.7)
			if s != "": lost.append("%s  %s" % [g, s])
	for e in main.find_children("*", "", true, false):
		if e is Node3D and e.get_script() and str(e.get_script().resource_path).get_file() in ["pickup.gd", "npc.gd", "chest.gd", "crystal.gd", "bramble.gd", "crackrock.gd", "frostseal.gd", "brazier.gd", "puzzle.gd"]:
			var s := sunk(e.global_position, 0.6)
			if s != "": lost.append("%s  %s" % [str(e.get_script().resource_path).get_file(), s])
	for l in lost: print("      ", l)
	ok("nothing's buried", lost.is_empty(), "%d" % lost.size())
	var dry: Array = []
	for e in main.find_children("*", "", true, false):
		if not e is Node3D or not e.get_script(): continue
		var f := str(e.get_script().resource_path).get_file()
		if not f in ["barrel.gd", "salvage.gd", "bottle.gd", "whirlpool.gd", "seastack.gd", "snapfin.gd", "forttower.gd", "raft.gd", "buoy.gd", "bell.gd"]: continue
		if f == "barrel.gd" and e.global_position.y > 1.0: continue
		var isl := isle_of(e.global_position)
		if not isl.is_empty() and Land.ground(isl, e.global_position) > -1.0: dry.append("%s on %s at (%.1f, %.1f)" % [f, isl.land.key, e.global_position.x - isl.pos.x, e.global_position.z - isl.pos.z])
	for l in dry: print("      ", l)
	ok("nothing that floats is aground", dry.is_empty(), "%d" % dry.size())
	# What you see is what you stand on, and what the sums say is there.
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var worst := 0.0
	var where := ""
	var off := 0
	# (Not on somebody's wall, though.)
	var built: Array[RID] = []
	for r in main.places.get_children():
		if r is StaticBody3D: built.append(r.get_rid())
	var tried := 0
	for isl in main.islands:
		if isl.get("land", {}).is_empty(): continue
		for q in Land.grown(isl.land, Land.TREE) + Land.grown(isl.land, Land.TUFT):
			var p: Vector3 = isl.pos + q[0]
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.2, p + Vector3.DOWN * 3.0, 1, built))
			tried += 1
			var d: float = 9.0 if hit.is_empty() else absf(hit.position.y - p.y)
			if d > 0.45: off += 1
			if d > worst:
				worst = d
				where = isl.land.key
	ok("the ground's where it should be", off < tried * 0.03, "%d of %d out, worst %.2f on %s" % [off, tried, worst, where])
	for c in main.regatta.COURSES:
		var near := 99.0
		var by := ""
		for i in c.gates.size():
			var a: Vector2 = c.gates[i]
			var b: Vector2 = c.gates[(i + 1) % c.gates.size()]
			for k in 24:
				var p := a.lerp(b, k / 24.0)
				for isl in main.islands:
					var d := Vector2(p.x - isl.pos.x, p.y - isl.pos.z).length() - Land.reach(isl, Vector3(p.x, 0, p.y)) * 1.06
					if d < near:
						near = d
						by = "%s, leg %d" % [isl.name, i]
		ok("%s: room to race" % c.name, near > 9.0, "%.0f m from %s" % [near, by])

func hull() -> void:
	## Straight at every isle from eight sides.
	main._board_boat()
	main.boat.anchored = false
	var aground: Array = []
	var stuck := 0
	for isl in main.islands:
		if isl.get("land", {}).is_empty(): continue
		for k in 8:
			var a := k * TAU / 8.0 + 0.3
			var out := Vector3(cos(a), 0, sin(a))
			var from: float = Land.reach(isl, isl.pos + out) * 1.06 + 7.0
			main.boat.global_position = isl.pos + out * from
			main.boat.heading = atan2(out.x, out.z)
			main.player.invuln = 9.0
			for i in 26:
				main.boat.speed = 24.0
				await get_tree().physics_frame
			var g: float = Land.ground(isl, main.boat.global_position)
			if g > 0.1: aground.append("%s from %d: ground %.1f under the keel" % [isl.land.key, k, g])
			main.boat.clear_damage()
	for l in aground: print("      ", l)
	ok("no hull gets ashore", aground.is_empty(), "%d" % aground.size())

func late() -> void:
	main.pearls = main.PEARLS_TOTAL
	for id in main.STONES:
		if not main.collected_pearls.has(id): main.collected_pearls.append(id)
	if main.has_method("_spawn_storm_isle"): main._spawn_storm_isle()
	elif main.has_method("_build_storm"): main._build_storm()
	await hold(0.4)
	var storm := {}
	for isl in main.islands:
		if isl.name == "Storm Isle": storm = isl
	ok("Storm Isle comes up with its teeth in", not storm.is_empty() and storm.land.key == "storm")

func climb(keys: PackedStringArray) -> void:
	var p: Node3D = main.player
	if p.in_boat: main._leave_boat()
	for key in keys:
		var isl := {}
		for i in main.islands:
			if i.get("land", {}).get("key", "") == key: isl = i
		if isl.is_empty():
			ok("%s's there" % key, false)
			continue
		var n := 0
		for line in isl.land.path:
			n += 1
			var pts: Array = []
			for i in line.size() / 3: pts.append(isl.pos + Vector3(line[i * 3], line[i * 3 + 2], line[i * 3 + 1]))
			p.global_position = pts[0] + Vector3.UP * 1.2
			p.velocity = Vector3.ZERO
			await hold(0.5)
			var t := 0.0
			var at := 1
			var hops := 0
			var slow := 0.0
			Input.action_press("move_forward")
			while at < pts.size() and t < 26.0:
				for e in get_tree().get_nodes_in_group("enemies"):
					if e.global_position.distance_to(p.global_position) < 14.0: e.queue_free()
				p.invuln = 9.0
				p.health = p.max_health
				if main.state == "dialog": main.hud.dialog_input(true, 0)
				var to: Vector3 = pts[at] - p.global_position
				main.cam_rig.yaw = atan2(-to.x, -to.z)
				var was: Vector3 = p.global_position
				await get_tree().physics_frame
				t += 1.0 / 60.0
				slow = slow + 1.0 / 60.0 if Vector2(p.global_position.x - was.x, p.global_position.z - was.z).length() < 0.03 else 0.0
				if slow > 0.35 and p.is_on_floor():
					slow = 0.0
					hops += 1
					Input.action_press("jump")
					await get_tree().physics_frame
					await get_tree().physics_frame
					Input.action_release("jump")
				if Vector2(to.x, to.z).length() < (1.6 if at == pts.size() - 1 else 0.9): at += 1
				if OS.get_environment("DBG") != "" and int(t * 60.0) % 12 == 0 and t < 9.0: print("   %.1fs (%.1f, %.1f) y %.1f  to %d" % [t, p.global_position.x - isl.pos.x, p.global_position.z - isl.pos.z, p.global_position.y, at], "  bump " + str(p.get_last_slide_collision().get_collider().name) + str(p.get_last_slide_collision().get_normal().snapped(Vector3.ONE * 0.1)) if p.get_last_slide_collision() else "")
			Input.action_release("move_forward")
			await hold(0.15)
			ok("%s: up path %d" % [key, n], at >= pts.size() and absf(p.global_position.y - pts[-1].y) < 1.6, "%.0f s, %d hops, stood at %.1f (meant to be %.1f), got to %d of %d" % [t, hops, p.global_position.y - isl.pos.y, pts[-1].y, at, pts.size()])
