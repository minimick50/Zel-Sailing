extends Node
## The Seaward Trials: every stone finds a place, every ground has clear water to come up in, and every
## trial can be started, played by somebody of ordinary ability, finished, paid for and remembered.
const TrialsScript = preload("res://scripts/trials.gd")
var bad := 0
var main: Node
var tr: Node3D


func ok(what: String, good: bool) -> void:
	print("[trials] ", "ok    " if good else "FAIL  ", what)
	if not good:
		bad += 1


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	tr = main.trials
	while not main.places.done:
		await get_tree().process_frame
	for i in 4:
		await get_tree().physics_frame
	var lost: Array = TrialsScript.LIST.filter(func(q): return not tr.stones.has(q.id)).map(func(q): return q.isle)
	ok("a stone on every isle %s" % [lost], lost.is_empty())
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var shape := CylinderShape3D.new()
	shape.radius = 9.4
	shape.height = 7.0
	var ask := PhysicsShapeQueryParameters3D.new()
	ask.shape = shape
	ask.collision_mask = 0xffff
	var inway: Array = []
	for q in TrialsScript.LIST:
		if not q.has("sea"):
			continue
		var isl: Dictionary = tr._isle(q.id)
		ask.transform = Transform3D(Basis(), Vector3(isl.pos.x + q.sea[0], 2.9, isl.pos.z + q.sea[1]))
		for h in space.intersect_shape(ask, 6):
			if h.collider != main.boat and h.collider != main.player:
				inway.append("%s: %s %s" % [q.isle, h.collider.get_script().resource_path.get_file() if h.collider.get_script() else h.collider.global_position, h.collider.get_parent().get_script().resource_path.get_file() if h.collider.get_parent().get_script() else h.collider.get_parent().global_position])
	if OS.get_environment("SPOTS") != "":
		var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("SPOTS")))
		for n in all:
			for isl in main.islands:
				if isl.name == n:
					for c in all[n]:
						ask.transform = Transform3D(Basis(), Vector3(isl.pos.x + c[0], 2.9, isl.pos.z + c[1]))
						print("   spot ", n, " ", c, " ", "clear" if space.intersect_shape(ask, 6).filter(func(h): return h.collider != main.boat).is_empty() else "blocked")
	ok("clear water for every ground %s" % [inway], inway.is_empty())
	for id in ["hens", "sheep"]:
		print("   mid ", id, " ", tr.middle(id))
	Engine.time_scale = float(OS.get_environment("FAST")) if OS.get_environment("FAST") != "" else 1.0
	var only := OS.get_environment("ONLY")
	for q in TrialsScript.LIST:
		if only == "" or q.id in only.split(","):
			await _go(q)
	ok("%d of %d stones have a medal on" % [tr.won(), TrialsScript.LIST.size()], only != "" or tr.won() >= 14)
	var kept: Dictionary = JSON.parse_string(JSON.stringify(tr.pack()))
	var again: Node3D = TrialsScript.new()
	again.unpack(kept)
	ok("remembered", again.best == tr.best and again.had == tr.had)
	again.unpack({"best": {"nonsense": 3, "bread": 99}})
	ok("nonsense is ignored", not again.best.has("nonsense") and again.best.bread == 3)
	again.free()
	if only == "":
		ok("given things for it: %s" % [tr.had], tr.had.has("rosette") and tr.had.has("steady") and tr.had.has("iron"))
	ok("back in charge of your own legs", main.player.controls_enabled and tr.on == "")
	print("[trials] ", "ALL GOOD" if bad == 0 else "%d BAD" % bad)
	get_tree().quit(bad)


func _go(q: Dictionary) -> void:
	main.player.health = main.player.max_health
	main.player.respawn(tr.beside(q.id))
	for i in 20:
		await get_tree().physics_frame
	var there: bool = main.player.is_on_floor() and main.player.global_position.distance_to(tr.stones[q.id].at) < 4.0
	if not there:
		print("   stone ", tr.stones[q.id], " you ", main.player.global_position, " floor ", main.player.is_on_floor())
	var glass: int = main.glass
	tr.begin(q.id)
	if main.state == "dialog":
		main.hud.dialog_input(true, 0)
	var wait := 0
	while tr.phase != "go" and wait < 900:
		wait += 1
		await get_tree().physics_frame
	if tr.phase != "go":
		ok("%s never got going (%s)" % [q.name, tr.phase], false)
		tr._clear()
		return
	var began: Vector3 = main.player.global_position
	if q.kind == "run":
		ok("%s has %d stops" % [q.name, tr.game.stops.size()], tr.game.stops.size() == int(q.n))
	if q.kind == "herd":
		ok("%s has %d to fetch, and somewhere to put them" % [q.name, tr.game.flock.size()], tr.game.flock.size() == int(q.n) and tr.game.pen.distance_to(tr.middle(q.id)) > 1.0)
	if q.kind == "hunt":
		ok("%s has %d buried" % [q.name, tr.game.spots.size()], tr.game.spots.size() == int(q.n))
	var bot := {"t": 0.0}
	var frames := 0
	while tr.phase == "go" and frames < 60 * (200 if q.kind == "herd" else 135):
		frames += 1
		_play(q, tr.game, bot)
		await get_tree().physics_frame
		if frames % 480 == 0 and OS.get_environment("DEBUG") != "" and is_instance_valid(tr.game):
			print("   .. ", main.player.global_position.round(), " ", tr.line(), " ", tr.game.flock.map(func(b): return [b.global_position.round(), b.is_in, b.state, snappedf(b.speed, 0.1), snappedf(b.stuck, 0.1)]) if q.kind == "herd" else [tr.game.near().s, tr.game.dig, main.player.controls_enabled, main.player.is_on_floor()] if q.kind == "hunt" else "")
		if frames == 30 and OS.get_environment("DEBUG") != "":
			print("   at ", main.player.global_position, " ", tr.line())
	_let_go()
	if OS.get_environment("DEBUG") != "":
		print("   ended at ", main.player.global_position, " health ", main.player.health, " ", tr.line(), " ", tr.phase, " ", tr.game.score if is_instance_valid(tr.game) else "gone", " ", tr.game.t if is_instance_valid(tr.game) else 0.0)
		if q.kind == "run" and is_instance_valid(tr.game):
			print("   not done ", tr.game.stops.filter(func(s): return not s.done).map(func(s): return s.at))
		if q.kind == "herd" and is_instance_valid(tr.game):
			print("   pen ", tr.game.pen, " way ", tr.game.way, " beasts ", tr.game.flock.map(func(b): return [b.global_position.round(), b.is_in]))
		if q.kind == "hunt" and is_instance_valid(tr.game):
			print("   left ", tr.game.spots)
	var m := int(tr.best.get(q.id, 0))
	ok("%-22s %-8s %s   (wants %s)%s" % [q.name, tr.value(q, tr.game.score) if is_instance_valid(tr.game) else "?", TrialsScript.MEDALS[m] if m > 0 else "nothing", q.marks, "" if there else "  !! couldn't stand at the stone"], there and tr.phase == "after" and (m == 0 or main.glass > glass))
	wait = 0
	while main.state != "dialog" and wait < 400:
		wait += 1
		await get_tree().physics_frame
	if main.state == "dialog":
		main.hud.dialog_input(true, 0)
		main.hud.dialog_input(false, 1)
		main.hud.dialog_input(true, 0)
	wait = 0
	while (main.state != "play" or tr.on != "") and wait < 200:
		wait += 1
		if wait % 20 == 10 and main.state == "dialog":
			main.hud.dialog_input(true, 0)
		await get_tree().physics_frame
	for i in 10:
		await get_tree().physics_frame
	if tr.on != "":
		ok("got away from " + q.name, false)
		tr._clear()


func _let_go() -> void:
	for a in ["move_forward", "move_back", "move_left", "move_right", "jump", "attack", "shield", "aim", "roll"]:
		Input.action_release(a)


func _toward(at: Vector3, hard := 1.0) -> void:
	var way: Vector3 = (at - main.player.global_position) * Vector3(1, 0, 1)
	for a in ["move_forward", "move_back", "move_left", "move_right"]:
		Input.action_release(a)
	if way.length() < 0.15 or hard <= 0.0:
		return
	way = way.normalized().rotated(Vector3.UP, -main.cam_rig.yaw) * hard
	Input.action_press("move_right" if way.x > 0 else "move_left", absf(way.x))
	Input.action_press("move_back" if way.z > 0 else "move_forward", absf(way.z))


func _tap(a: String, down: bool) -> void:
	if down:
		Input.action_press(a)
	else:
		Input.action_release(a)


func _play(q: Dictionary, g: Node3D, bot: Dictionary) -> void:
	bot.t += 1.0 / 60.0
	var p: CharacterBody3D = main.player
	# It hasn't got eyes. If it's been ten seconds getting nowhere, somebody points it the right way.
	var done: int = g.got if "got" in g else g.home_in if "home_in" in g else -1
	bot.since = 0.0 if done != bot.get("done_", -2) else bot.since + 1.0 / 60.0
	bot.done_ = done
	if bot.since > 10.0:
		bot.since = 0.0
		if q.kind == "hunt":
			p.respawn(g.near().s.at + Vector3(0.4, 0.6, 0.4))
		elif q.kind == "run":
			p.respawn(g.stops.filter(func(s): return not s.done)[0].at + Vector3(0.6, 1.0, 0.6))
		elif q.kind == "herd":
			var b: Node3D = g.flock.filter(func(b): return not b.is_in)[0]
			p.respawn(b.global_position + ((b.global_position - g.pen) * Vector3(1, 0, 1)).normalized() * 3.0 + Vector3.UP * 1.0)
	match q.kind:
		"run":
			# By the paths, from corner to corner, the way anybody would.
			var left: Array = g.stops.filter(func(s): return not s.done)
			if left.is_empty():
				return
			left.sort_custom(func(a, b): return a.at.distance_to(p.global_position) < b.at.distance_to(p.global_position))
			_walk(g.isl, left[0].at, bot)
		"herd":
			var out_: Array = g.flock.filter(func(b): return not b.is_in)
			if out_.is_empty():
				return
			out_.sort_custom(func(a, b): return a.global_position.distance_to(g.pen) < b.global_position.distance_to(g.pen))
			var b: Node3D = out_[0]
			if p.global_position.y < g.pen.y - 3.0 or p.swimming or p.global_position.distance_to(g.pen) < 2.0:
				p.respawn(g.pen + g.way * 4.4 + Vector3.UP * 1.5)
			var from: Vector3 = b.global_position - b.gate
			from.y = 0
			var behind: Vector3 = b.global_position + from.normalized() * 2.4
			var side: Vector3 = (p.global_position - b.global_position) * Vector3(1, 0, 1)
			if side.normalized().dot(from.normalized()) < 0.2:
				behind = b.global_position + side.normalized().rotated(Vector3.UP, 0.7) * 6.0
			_toward(behind)
			if p.is_on_wall() and int(bot.t * 60) % 30 == 0:
				_tap("jump", true)
			else:
				_tap("jump", false)
		"hush":
			var left: Array = g.wool.filter(func(w): return not w.got)
			if g.mood != "hum" or g.left < 0.12:
				_toward(p.global_position)
				return
			left.sort_custom(func(a, b): return a.node.global_position.distance_to(p.global_position) < b.node.global_position.distance_to(p.global_position))
			var at: Vector3 = g.basket.global_position if left.is_empty() or g.held().size() >= g.ARMS else left[0].node.global_position
			var mid: Vector3 = g.global_position
			if Geometry2D.get_closest_point_to_segment(Vector2(mid.x, mid.z), Vector2(p.global_position.x, p.global_position.z), Vector2(at.x, at.z)).distance_to(Vector2(mid.x, mid.z)) < 1.6:
				var off: Vector3 = (p.global_position - mid) * Vector3(1, 0, 1)
				at = mid + off.normalized().rotated(Vector3.UP, 0.9) * maxf(off.length(), 2.4)
			_toward(at)
		"chimes":
			if g.on == "hear" and bot.t > 0.45:
				bot.t = 0.0
				g.bells[g.tune[g.at_] if g.tune.size() < 8 else (g.tune[g.at_] + 1) % g.bells.size()].hit(Vector3.FORWARD, 1)
		"aim":
			if bot.t > 1.15:
				var can: Array = g.get_children().filter(func(m): return m.is_in_group("hittable") and m.get("kind") != "mum" and not m.down)
				if not can.is_empty():
					bot.t = 0.0
					can[0].hit(Vector3.FORWARD, 1)
		"gust":
			var want: Vector3 = g.global_position - (g.way * 5.6 if g.on != "lull" else Vector3.ZERO)
			_toward(want)
			_tap("shield", g.on == "blow" and p.global_position.distance_to(want) < 3.0)
		"barrels":
			var best := p.global_position
			var least := 99.0
			for i in range(-3, 4):
				for k in range(-3, 4):
					var at: Vector3 = g.global_position + Vector3(i, 0, k) * 1.9
					if Vector2(i, k).length() > 3.1:
						continue
					var risk := at.distance_to(p.global_position) * 0.35 + at.distance_to(g.global_position) * 0.1
					for keg in g.kegs:
						var to: Vector3 = at - keg.global_position
						var along: float = to.dot(keg.way)
						if along > -1.0 and (to - keg.way * along).length() * Vector2(1, 0).x < 1.5 and along < 18.0:
							risk += 6.0
					if risk < least:
						least = risk
						best = at
			_toward(best)
			var close: bool = g.kegs.any(func(k): return k.wait <= 0.0 and (p.global_position - k.global_position).dot(k.way) > 0.0 and k.global_position.distance_to(p.global_position) < 2.6 and ((p.global_position - k.global_position) - k.way * (p.global_position - k.global_position).dot(k.way)).length() < 1.2)
			_tap("jump", close)
		"hunt":
			var n: Dictionary = g.near()
			if n.s.is_empty() or g.dig > 0.0:
				return
			if n.d < 1.2:
				_toward(p.global_position)
				g._dig()
			else:
				_walk(g.isl, n.s.at, bot)
		"plates":
			var here: Vector3 = g.to_local(p.global_position)
			var best := Vector3.ZERO
			var least := 99.0
			for pl in g.plates:
				var d: float = Vector2(pl.at.x - here.x, pl.at.z - here.z).length() + (40.0 if pl.hot else 0.0) + pl.at.length() * 0.05
				if d < least:
					least = d
					best = pl.at
			_toward(g.to_global(best))
		"ice":
			var here: Vector3 = g.to_local(p.global_position)
			var goal := Vector3.ZERO
			var fish: Array = g.fish.filter(func(f): return f.on.down <= 0.0 and f.t < 4.0)
			if not fish.is_empty():
				fish.sort_custom(func(a, b): return a.b.distance_to(here) < b.b.distance_to(here))
				goal = fish[0].b
			var best := here
			var least := 999.0
			for f in g.floes:
				var d: float = Vector2(f.at.x - here.x, f.at.z - here.z).length()
				if f.down > 0.0 or d > 3.9 or d < 0.9:
					continue
				var room: int = g.floes.filter(func(o): return o.down <= 0.0 and o.weight < 0.2 and o.at.distance_to(f.at) < 3.0).size()
				var r: float = f.at.distance_to(goal) - 0.5 * room + (30.0 if f.weight > 0.25 else 0.0) + (1.5 if f.at.length() > 7.0 else 0.0)
				if r < least:
					least = r
					best = f.at
			_toward(g.to_global(best))
		"beat":
			_tap("attack", false)
			if g.i < g.beats.size() and absf(g.t - g.beats[g.i]) < 0.10 and bot.get("done", -1) != g.i:
				bot.done = g.i
				_tap("attack", true)


func _walk(isl: Dictionary, at: Vector3, bot: Dictionary) -> void:
	## Along the paths: the nearest corner that's nearer to where you're going.
	var p: CharacterBody3D = main.player
	if not bot.has("net"):
		var pts: Array = []
		var net := AStar3D.new()
		for line in isl.land.path:
			var last := -1
			for i in line.size() / 3:
				var n := pts.size()
				var q: Vector3 = isl.pos + Vector3(line[i * 3], line[i * 3 + 2], line[i * 3 + 1])
				pts.append(q)
				net.add_point(n, q)
				if last >= 0:
					net.connect_points(last, n)
				last = n
		for a in pts.size():
			for b in pts.size():
				if a < b and pts[a].distance_to(pts[b]) < 4.5:
					net.connect_points(a, b)
		bot.net = net
	var net: AStar3D = bot.net
	var go := at
	if p.global_position.distance_to(at) > 7.0:
		var way := net.get_point_path(net.get_closest_point(p.global_position), net.get_closest_point(at))
		for i in way.size():
			if way[i].distance_to(p.global_position) > 2.2:
				go = way[i]
				break
	_toward(go)
	bot.still = bot.get("still", 0.0) + 1.0 / 60.0 if Vector2(p.velocity.x, p.velocity.z).length() < 2.0 else 0.0
	_tap("jump", bot.still > 0.25 and int(bot.t * 60) % 24 < 12)
	if bot.still > 0.9 and bot.get("round", 0.0) <= 0.0:
		bot.round = 0.9
		bot.way = (-1.0 if randf() < 0.5 else 1.0) * randf_range(1.0, 2.2)
	bot.round = bot.get("round", 0.0) - 1.0 / 60.0
	if bot.round > 0.0:
		_toward(p.global_position + ((go - p.global_position) * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, bot.way) * 3.0)
