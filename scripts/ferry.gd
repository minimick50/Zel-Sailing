extends Node3D
## The Ferret. She goes to any isle that's its own again from any other, for a small fare, whether or
## not there's anybody on her. Skipper Moll stands at the wheel and tells you things. You can walk
## about, or have a nap and be there. Now and then the Redsails would like to see your ticket.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const Fighter = preload("res://scripts/fighter.gd")
const WakeTrail = preload("res://scripts/wake_trail.gd")
const Land = preload("res://scripts/land.gd")
const Leases = preload("res://scripts/leases.gd")
const PirateScript = preload("res://scripts/pirate.gd")
const SloopScript = preload("res://scripts/sloop.gd")

const DECK := 0.72             # how high the deck is out of the water
const HALF := Vector2(1.75, 4.3)
const CLEAR := 11.0            # how far off the rocks she keeps
const MOLL := ["\"Mind the bucket. That's the bucket.\"", "\"She's called the Ferret because she goes in one end and comes out the other. Usually.\"", "\"Four tyres each side. We've never needed them. We've never needed NOT to have them.\"",
	"\"There's a timetable. It's more of a mood.\"", "\"I was told I'd be replaced by a bridge. I've seen the bridge. I'm not worried.\"", "\"If you see a whale, wave. She's a regular.\"",
	"\"My husband does the other boat. There's no other boat. We're both happy with it.\"", "\"They used to charge you a landing fee AND a leaving fee. And one for the middle.\"", "\"I've had goats, I've had a piano. I've had a goat playing a piano. That's the sea for you.\"",
	"\"No smoking, no spitting and no standing up. You can stand up.\"", "\"Do you know, it's quite nice when they're not shooting at you.\"", "\"That isle there's called something else on the other side.\""]
const RIDERS := ["wren", "mags", "ollie", "tess", "halla", "morel", "fitch", "grett"]

var main: Node
var on := false
var from := ""
var to := ""
var path := PackedVector3Array()
var long := 0.0
var gone := 0.0
var fast := 0.0
var heading := 0.0
var t := 0.0
var said := 0.0
var rides := 0
var since := 0                 # rides since anybody asked to see your ticket
var hold_up := -1.0            # how far along they'll be waiting
var ship: Node3D               # theirs
var men: Array = []
var state := ""                # going, boarded, nearly
var wet := 0.0
var body: StaticBody3D
var visual: Node3D
var wake: Node
var riders: Array = []
var last := Transform3D()


func build() -> void:
	for n in main.lease.sites:
		var s: Dictionary = main.lease.sites[n]
		if not s.has("stop"):
			continue
		main.add_interactable(s.stop + Vector3.UP * 0.4, 2.3, "E  Wait for the Ferret", wait_at.bind(n), func(): return not on and main.lease.ours(n))
		main.add_interactable(s.stop + Vector3.UP * 0.4, 2.0, "E  Read the timetable", func():
			main.open_dialog("", ["THE FERRET: SUSPENDED\nBy order of %s. This stop is reserved for the use of people who aren't going anywhere." % Leases.COMPANY]), func(): return not on and not main.lease.ours(n))


func stops(but := "") -> Array:
	return main.lease.sites.keys().filter(func(n): return n != but and main.lease.ours(n) and main.lease.sites[n].has("stop"))


func fare(a: String, b: String) -> int:
	return clampi(int(main.lease.berth(a).distance_to(main.lease.berth(b)) / 28.0) + 2, 3, 14)


func wait_at(n: String) -> void:
	var list := stops(n)
	if list.is_empty():
		main.open_dialog("Skipper Moll", ["\"I only go to isles that'll have me, love. That's this one.\"\nShe looks round it.\n\"Here we are. No charge.\""])
		return
	if main.lease.trouble_here() or main.battle.on():
		main.open_dialog("Skipper Moll", ["\"I'm not stopping. There's people with swords.\""])
		return
	if main.cargo.active() or main.castaways.active():
		main.open_dialog("Skipper Moll", ["\"%s\"" % ("That's freight, that is. I'm not insured for freight. I'm not insured for me." if main.cargo.active() else "You've promised that one a ride already, love. I don't poach.")])
		return
	var here: Vector3 = main.lease.berth(n)
	list.sort_custom(func(a, b): return main.lease.berth(a).distance_to(here) < main.lease.berth(b).distance_to(here))
	var rows: Array = []
	for m in list:
		rows.append({"text": m, "price": fare(n, m), "can": main.glass >= fare(n, m), "note": "Your boat comes along behind, on a string."})
	rows.append("Stay put")
	main.open_dialog("Skipper Moll", ["\"%s\"" % ["Where to?", "All aboard. Both of you. All of you. You.", "I'm early. Don't tell anybody.", "Hop on. Mind the bucket."][randi() % 4]], rows, func(c: int):
		if c < 0 or c >= list.size():
			return
		var cost := fare(n, list[c])
		if main.glass < cost:
			main.hud.show_message("\"It's %d, love. I've got a boat to feed.\"" % cost, 2.4)
			return
		main.glass -= cost
		set_off(n, list[c]))


# ---------------------------------------------------------------- the boat

func _launch() -> void:
	body = StaticBody3D.new()
	body.collision_layer = 1
	add_child(body)
	body.set_meta("ground", "wood")
	_box(Vector3(3.7, 0.6, 9.4), Vector3(0, DECK - 0.3, 0))
	# The rail, bow and stern. The middle's open, for people getting off in a hurry.
	for s in [-1.0, 1.0]:
		for z in [-3.3, 3.3]:
			_box(Vector3(0.14, 0.9, 2.6), Vector3(1.86 * s, DECK + 0.45, z))
	for z in [-4.7, 4.7]:
		_box(Vector3(3.4, 0.9, 0.14), Vector3(0, DECK + 0.45, z))
	for s in [-1.0, 1.0]:
		_box(Vector3(0.5, 0.44, 3.5), Vector3(1.42 * s, DECK + 0.22, 0.45))
	_box(Vector3(0.7, 1.4, 0.4), Vector3(0, DECK + 0.7, 3.2))
	visual = Node3D.new()
	add_child(visual)
	var hull := Beasts._scenery(visual, "isle", DressScript.BASE, "ls_ferry", Vector3(0, DECK, 0), 0.0, 1.0, {9: Leases.TEAL, 7: Leases.TEAL})
	hull.visibility_range_end = 0.0
	Fighter.crew(visual, "tamsin", "tiller", Vector3(0, DECK + 0.03, 3.72), 0.0, 0.94, {0: Color(0.86, 0.64, 0.52), 1: Color(0.70, 0.68, 0.66), 2: Color(0.16, 0.42, 0.50), 12: Color(0.93, 0.80, 0.36)})
	WakeTrail.attach(main, self, 4.6, 1.5, WakeTrail.ship_outline(5.0, 1.95, 0.0))
	add_to_group("always_awake")


func _box(size: Vector3, at: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = at
	body.add_child(cs)


func _passengers() -> void:
	for r in riders:
		if is_instance_valid(r):
			r.queue_free()
	riders.clear()
	var who := RIDERS.duplicate()
	who.shuffle()
	for i in 1 + randi() % 2:
		riders.append(Fighter.crew(visual, who[i], "lookout", Vector3(-0.9 + 1.8 * i, DECK + 0.03, -2.9 + 0.5 * i), 0.5 - i, 0.94))


static func way(a: Vector3, b: Vector3, islands: Array) -> PackedVector3Array:
	## From one berth to another, round whatever's in between.
	var pts: Array = []
	var n := clampi(int(a.distance_to(b) / 9.0), 8, 44)
	for i in n + 1:
		pts.append(a.lerp(b, float(i) / n) * Vector3(1, 0, 1))
	for turn in 160:
		var moved := 0.0
		for i in range(1, n):
			var p: Vector3 = pts[i]
			var q: Vector3 = p.lerp((pts[i - 1] + pts[i + 1]) * 0.5, 0.45)
			var give := minf(minf(i, n - i) / 3.0, 1.0)
			for isl in islands:
				var off: Vector3 = (q - isl.pos) * Vector3(1, 0, 1)
				var room: float = Land.reach(isl, q) + CLEAR * give + 1.0
				if off.length() < room:
					if off.length() < 0.5:
						off = (b - a).cross(Vector3.UP)
					var side: Vector3 = (b - a).normalized().cross(Vector3.UP)
					var out: Vector3 = off.normalized()
					# Straight through the middle: go round whichever side's nearer, and stick to it.
					out = (out + side * signf(side.dot(off) + 0.001) * 0.35).normalized()
					q += out * minf(room - off.length(), 6.0)
			moved = maxf(moved, q.distance_to(p))
			pts[i] = q
		if moved < 0.05:
			break
	# However it's come out, not on the rocks.
	for i in range(2, n - 1):
		for isl in islands:
			var off: Vector3 = (pts[i] - isl.pos) * Vector3(1, 0, 1)
			var room: float = Land.reach(isl, pts[i]) + CLEAR * 0.65
			if off.length() < room and off.length() > 0.1:
				pts[i] = isl.pos * Vector3(1, 0, 1) + off.normalized() * room
	return PackedVector3Array(pts)


# ---------------------------------------------------------------- going there

func set_off(a: String, b: String) -> void:
	if body == null:
		_launch()
	from = a
	to = b
	path = way(main.lease.berth(a), main.lease.berth(b), main.managers.shoals())
	long = 0.0
	for i in path.size() - 1:
		long += path[i].distance_to(path[i + 1])
	gone = 0.0
	fast = 0.0
	said = 3.0
	state = "going"
	on = true
	visible = true
	rides += 1
	since += 1
	wet = 0.0
	_passengers()
	hold_up = -1.0
	if main.lease.abroad() >= 2 and not main.lease.beaten and long > 90.0 and since >= 2 and randf() < (0.30 + 0.15 * since) * (0.5 if main.lease.ours("Redsail Fort") else 1.0):
		hold_up = long * randf_range(0.36, 0.60)
	main.rope.cancel()
	main.hud.flash(Color(0, 0, 0, 1), 1.0)
	var at := _at(0.0)
	var d := _at(4.0) - at
	heading = atan2(-d.x, -d.z)
	global_position = Vector3(at.x, 0, at.z)
	rotation.y = heading
	body.collision_layer = 1
	last = global_transform
	force_update_transform()
	main.player.respawn(to_global(Vector3(0, DECK + 0.3, -0.6)))
	main.cam_rig.yaw = heading
	main.cam_rig.snap()
	main.shore.follow_to(to_global(Vector3(0, DECK + 0.3, -1.6)))
	main.play_sfx("bell_small")
	main.hud.show_message("The Ferret, for %s.\nE  Have a nap, and be there" % b, 4.0)
	main.renown.count("ferry")


func _at(d: float) -> Vector3:
	for i in path.size() - 1:
		var k := path[i].distance_to(path[i + 1])
		if d <= k or i == path.size() - 2:
			return path[i].lerp(path[i + 1], clampf(d / maxf(k, 0.01), 0.0, 1.0))
		d -= k
	return path[path.size() - 1]


func aboard(p: Vector3) -> bool:
	var q := to_local(p)
	return absf(q.x) < HALF.x + 0.5 and absf(q.z) < HALF.y + 0.7 and q.y > DECK - 0.7 and q.y < DECK + 4.5


func prompt() -> String:
	return "E  Have a nap, and be there" if on and state == "going" else ""


func nap() -> void:
	## Eyes shut. If somebody's going to stop you, you'll be woken up for it.
	if state != "going":
		return
	main.hud.flash(Color(0, 0, 0, 1), 1.6)
	if hold_up > gone:
		_go_to(hold_up - 6.0)
		main.crew.subs.line("Moll", "\"Wake up, love. There's a gentleman.\"")
	else:
		_go_to(long)
		_arrive()


func _go_to(d: float) -> void:
	gone = d
	_move(0.0)


func _physics_process(delta: float) -> void:
	if not on:
		return
	if main.state == "dialog" or main.scenes.on:
		return
	t += delta
	match state:
		"going":
			fast = move_toward(fast, clampf(long / 24.0, 9.0, 17.0) * clampf((long - gone) / 14.0, 0.25, 1.0), delta * 4.0)
			_move(delta)
			said -= delta
			if said <= 0.0:
				said = randf_range(9.0, 13.0)
				main.crew.subs.line("Moll", MOLL[randi() % MOLL.size()])
			if hold_up > 0.0 and gone >= hold_up:
				_stopped()
			elif gone >= long - 0.6:
				_arrive()
				return
			if Input.is_action_just_pressed("interact") and main.state == "play" and gone > 3.0:
				nap()
				return
		"boarded":
			fast = move_toward(fast, 0.0, delta * 8.0)
			_move(delta)
			men = men.filter(func(m): return is_instance_valid(m) and not m.dead and m.global_position.y > -0.6)
			if men.is_empty() and is_instance_valid(ship) and ship.has_meta("alongside"):
				_seen_off()
	if main.player.health <= 0:
		_give_up()
		return
	# Over the side. She's got a hook for that.
	if not aboard(main.player.global_position) and not main.player.is_on_floor():
		wet += delta
		if wet > 1.6:
			wet = 0.0
			main.hud.flash(Color(0, 0, 0, 1), 0.5)
			main.player.respawn(to_global(Vector3(0, DECK + 0.4, 1.0)))
			main.crew.subs.line("Moll", ["\"I've got a hook for that.\"", "\"That's the third this week.\"", "\"You've got to PAY to swim, love.\""][randi() % 3])
	else:
		wet = 0.0


func _move(delta: float) -> void:
	gone = minf(gone + fast * delta, long)
	var at := _at(gone)
	var d := _at(gone + 5.0) - at
	if d.length() > 0.5:
		var want := atan2(-d.x, -d.z)
		heading = lerp_angle(heading, want, clampf(delta * 1.4, 0.0, 1.0)) if delta > 0.0 else want
	var was := global_transform
	global_position = Vector3(at.x, 0.10 * sin(t * 0.9), at.z)
	rotation.y = heading
	force_update_transform()
	visual.rotation.z = 0.018 * sin(t * 1.1)
	visual.rotation.x = 0.012 * sin(t * 0.8)
	# Everybody on her goes with her.
	var step := global_transform * was.affine_inverse()
	for who in [main.player] + main.shore.hands + men:
		if is_instance_valid(who) and who.is_inside_tree() and _was_on(was, who.global_position):
			who.global_position = step * who.global_position
			if who == main.player:
				who.facing = step.basis * who.facing
	if is_instance_valid(ship) and ship.has_meta("alongside"):
		ship.global_transform = step * ship.global_transform
	# And your boat, on a string.
	var tail := _at(maxf(gone - 11.0, 0.0))
	var b: Node3D = main.boat
	b.global_position = Vector3(tail.x, b.global_position.y, tail.z) if gone > 11.0 else Vector3(at.x, b.global_position.y, at.z) + global_transform.basis.z * 11.0
	b.heading = heading
	b.speed = 0.0
	b.anchored = true


func _was_on(was: Transform3D, p: Vector3) -> bool:
	var q := was.affine_inverse() * p
	return absf(q.x) < HALF.x + 0.6 and absf(q.z) < HALF.y + 0.9 and q.y > DECK - 0.8 and q.y < DECK + 5.0


# ---------------------------------------------------------------- tickets, please

func _stopped() -> void:
	state = "boarded"
	since = 0
	hold_up = -1.0
	ship = SloopScript.new()
	ship.main = main
	ship.stays = true
	ship.announced = true
	var side := 1.0 if randf() < 0.5 else -1.0
	var out := global_transform.basis.x * side
	ship.position = global_position + out * 24.0 - global_transform.basis.z * 8.0
	ship.heading = heading
	main.add_child(ship)
	ship.set_physics_process(false)
	ship.remove_from_group("sloops")
	ship.remove_from_group("hittable")
	ship.rotation.y = heading
	main.play_sfx("horn")
	main.hud.show_message("TICKET INSPECTION\nThey haven't got a ticket either. Mind the edge. (Q  Shove)", 4.5)
	main.crew.subs.line("Moll", "\"Here we go. Mind my benches.\"")
	var berth_ := global_position + out * 4.0
	var s := ship
	var tw := s.create_tween()
	tw.tween_property(s, "global_position", berth_, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if not on or not is_instance_valid(s):
			return
		s.set_meta("alongside", true)
		var danger := clampi(main.lease.stage() * 2 + 1, 1, 6)
		for i in 3 + main.lease.stage() / 2:
			var p := PirateScript.new()
			p.main = main
			p.home = global_position
			p.home_radius = 9.0
			p.position = to_global(Vector3(side * 1.2, DECK + 0.9 + 0.3 * i, -2.4 + 1.5 * i))
			p.set_meta("danger", danger)
			p.add_to_group("boarders")
			main.add_child(p)
			men.append(p))


func _seen_off() -> void:
	state = "going"
	men.clear()
	main.play_sfx("win")
	main.glass += 25
	main.renown.count("tickets")
	main.hud.show_message("That's everybody's tickets inspected.  (+25 doubloons, down the back of a bench)", 4.0)
	main.crew.subs.line("Moll", "\"You can come again.\"")
	var s := ship
	ship = null
	s.remove_meta("alongside")
	var tw := s.create_tween()
	tw.tween_property(s, "global_position", s.global_position + (s.global_position - global_position).normalized() * 60.0, 9.0).set_ease(Tween.EASE_IN)
	tw.tween_callback(s.queue_free)


func _tidy() -> void:
	for m in men:
		if is_instance_valid(m):
			m.queue_free()
	men.clear()
	if is_instance_valid(ship):
		ship.queue_free()
	ship = null
	state = ""
	on = false


func _give_up() -> void:
	_tidy()
	visible = false
	body.collision_layer = 0


func _arrive() -> void:
	var s: Dictionary = main.lease.sites[to]
	var b: Vector3 = main.lease.berth(to)
	_tidy()
	main.hud.flash(Color(0, 0, 0, 1), 0.9)
	main.boat.global_position = Vector3(b.x, main.boat.global_position.y, b.z)
	main.boat.speed = 0.0
	main.boat.anchored = true
	var out: Vector3 = ((b - s.stop) * Vector3(1, 0, 1)).normalized()
	var step := _dry(s.stop, out)
	main.player.respawn(step)
	main.cam_rig.yaw = atan2(out.x, out.z)
	main.cam_rig.snap()
	main.shore.follow_to(step)
	main.play_sfx("bell_small")
	main.hud.show_message("%s. All change." % to, 2.6)
	visible = false
	body.collision_layer = 0
	main.save_game()


func _dry(at: Vector3, out: Vector3) -> Vector3:
	## Somewhere by the stop with nothing on it.
	for k in 12:
		var p: Vector3 = at + out.rotated(Vector3.UP, (k % 2 * 2 - 1) * 0.5 * ((k + 1) / 2)) * (1.7 + 0.12 * k)
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.6, p + Vector3.DOWN * 1.6, 1))
		if hit.is_empty() or hit.normal.y < 0.75 or absf(hit.position.y - at.y) > 1.0 or hit.position.y < 0.6:
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 0.42
		q.shape = ball
		q.transform.origin = hit.position + Vector3.UP * 0.95
		q.collision_mask = 1
		if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return hit.position + Vector3.UP * 0.3
	return at + Vector3.UP * 0.8
