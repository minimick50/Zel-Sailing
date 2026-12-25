extends "res://scripts/work.gd"
## The Long Line. A tower on Hookspire, and a wire from the top of it to whichever isles are near
## enough. You sit in half a barrel. Gulls like to sit on the wire; swing round them or bring them.

const HOOK := Vector3(0, 12.0, 0)
const ENDS := 7.6              # how high the far post is
const HANG := 2.15             # from the wire to where you're sat
const MOST := 3                # wires
const FAR := 250.0
const LOW := 3.4               # the least there's to be under your boots

var lines := {}                # isle: Curve3D
var slack := {}
var phase := ""
var to := ""
var s := 0.0
var v := 0.0
var lean := 0.0
var lean_v := 0.0
var chair: Node3D
var birds: Array = []          # [node, how far along, gone]
var hats: Array = []           # the ones who've come with you


func build() -> void:
	piece("wk_mast").visibility_range_end = 420.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			solid(Vector3(0.34, 9.4, 0.34), Vector3(0.96 * sx, 4.7, 0.96 * sz))
	solid(Vector3(2.5, 0.2, 2.5), Vector3(0, 9.6, 0))
	chair = Node3D.new()
	add_child(chair)
	piece("wk_chair", Vector3.ZERO, 0.0, 1.0, {}, chair)
	chair.position = HOOK + Vector3(0, 0, -1.3)
	who("mags", "lookout", Vector3(0.8, 9.65, 0.7), 0.4)
	for q in _nearest():
		_string(q)
	spot(Vector3(0, 0.6, -1.9), 1.9, "E  Go up", ask)
	if lines.is_empty():
		works.set_meta("no_line", true)


func _nearest() -> Array:
	var all: Array = main.lease.sites.keys().filter(func(n): return n != spec.isle and main.lease.sites[n].has("stop") and global_position.distance_to(main.lease.sites[n].stop) < FAR)
	all.sort_custom(func(x, y): return global_position.distance_to(main.lease.sites[x].stop) < global_position.distance_to(main.lease.sites[y].stop))
	return all.slice(0, MOST)


func _string(n: String) -> void:
	var t: Dictionary = main.lease.sites[n]
	var side := Basis(Vector3.UP, float(t.stop_yaw)) * Vector3(2.0, 0, 0)
	var foot: Vector3 = t.stop + side
	foot.y = works._ground(foot)
	var a := to_global(HOOK)
	var b := foot + Vector3.UP * ENDS
	var c := Curve3D.new()
	c.bake_interval = 1.0
	var long := a.distance_to(b)
	var sag := long * 0.012
	# As slack as it can be and still clear everything on the way.
	var need := 0.0
	var space := main.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	for k in 40:
		var u := (k + 1) / 42.0
		var p := a.lerp(b, u) - Vector3.UP * sag * 4.0 * u * (1.0 - u)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 30.0, p - Vector3.UP * 40.0, 1))
		var under: float = maxf(hit.position.y if not hit.is_empty() else 0.0, 0.0)
		if u > 0.05 and u < 0.95:
			need = maxf(need, (under + LOW + HANG - p.y) / maxf(4.0 * u * (1.0 - u), 0.12))
	sag -= need
	for k in 13:
		var u := k / 12.0
		c.add_point(a.lerp(b, u) - Vector3.UP * sag * 4.0 * u * (1.0 - u))
	lines[n] = c
	slack[n] = sag
	var m := ImmediateMesh.new()
	var run: Array = []
	var d := 0.0
	while d < c.get_baked_length():
		run.append(c.sample_baked(d))
		d += 3.0
	run.append(b)
	main.rope._tube(m, run, 0.045)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = main.rope._stuff()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	mi.visibility_range_end = 420.0
	add_child(mi)
	mi.global_transform = Transform3D.IDENTITY
	var post := Node3D.new()
	post.top_level = true
	add_child(post)
	post.global_position = foot
	Toon.add(post, Toon.cyl(0.10, 0.15, ENDS + 0.8, 8), WOOD, Vector3(0, ENDS * 0.5 - 0.1, 0))
	Toon.add(post, Toon.box(Vector3(1.3, 0.14, 0.14)), WOOD, Vector3(0, ENDS - 0.05, 0))
	Toon.add(post, Toon.sphere(0.12, 8, 5), Color(0.95, 0.93, 0.86), Vector3(0, ENDS + 0.36, 0))
	var st := StaticBody3D.new()
	st.collision_mask = 0
	post.add_child(st)
	var cs := CollisionShape3D.new()
	cs.shape = main._cyl_shape(0.17, ENDS)
	cs.position.y = ENDS * 0.5
	st.add_child(cs)


func ask() -> void:
	var rows: Array = []
	var all: Array = lines.keys()
	for n in all:
		rows.append({"text": "%s" % n, "price": 0, "note": "%d metres of wire." % int(lines[n].get_baked_length()) + ("" if main.lease.ours(n) else "  They've cut the ribbon off the far end, and put a man there. When it's yours again, it's yours."), "can": main.lease.ours(n)})
	rows.append("Stay on the ground")
	main.open_dialog("Joan Halyard", ["\"In you get. Keep your elbows in. If there's a gull, LEAN. It only goes the one way, so you'll be getting the boat back. I'll have it sent.\""], rows, func(c: int):
		if c < all.size():
			ride.call_deferred(all[c]))


func ride(n: String) -> void:
	to = n
	works.begin(self, "sat")
	phase = "go"
	s = 1.3
	v = 2.0
	lean = 0.0
	lean_v = 0.0
	hats = []
	for q in birds:
		if is_instance_valid(q[0]):
			q[0].queue_free()
	birds = []
	var long: float = lines[n].get_baked_length()
	for k in int(long / 42.0) + 1:
		var g := gull()
		var d := 34.0 + k * 36.0 + randf_range(-6.0, 6.0)
		if d < long - 14.0:
			add_child(g)
			g.top_level = true
			g.global_position = lines[n].sample_baked(d) + Vector3.UP * 0.10
			g.rotation.y = randf() * TAU
			birds.append([g, d, false])
		else:
			g.free()
	main.play_sfx("whirr")


func _way() -> Vector3:
	var c: Curve3D = lines[to]
	return (c.sample_baked(minf(s + 1.0, c.get_baked_length())) - c.sample_baked(maxf(s - 1.0, 0.0))).normalized()


func play(delta: float) -> void:
	var p: CharacterBody3D = main.player
	var c: Curve3D = lines[to]
	var long := c.get_baked_length()
	var way := _way()
	v = move_toward(v, clampf(14.0 - way.y * 34.0, 7.0, 23.0) if s < long - 16.0 else 5.0, (7.0 if s < long - 16.0 else 16.0) * delta)
	s = minf(s + v * delta, long)
	var push := Input.get_axis("move_left", "move_right")
	lean_v += (push * 7.0 - sin(lean) * 8.5 - lean_v * 1.5) * delta
	lean = clampf(lean + lean_v * delta, -1.25, 1.25)
	var here := c.sample_baked(s)
	var side := way.cross(Vector3.UP).normalized()
	var flat := (way * Vector3(1, 0, 1)).normalized()
	chair.top_level = true
	chair.global_transform = Transform3D(Basis(way, lean) * Basis.looking_at(flat, Vector3.UP), here)
	p.global_position = here + (Vector3.DOWN * cos(lean) + side * sin(lean)) * (HANG + 0.42)
	p.facing = flat
	p.visual.rotation.z = lean * 0.0
	for q in birds:
		if q[2] or absf(q[1] - s) > maxf(v * delta, 0.6):
			continue
		q[2] = true
		if absf(lean) > 0.42:
			main.hitmarks.shout(["MISSED IT", "MORNING", "'SCUSE ME"][randi() % 3], here + Vector3.UP * 0.6)
			main.sounds.at("gull", here, 0.0)
		else:
			hats.append(q[0])
			main.play_sfx("pop")
			main.sounds.at("gull", here, 4.0)
			main.hitmarks.shout("GULL", here + Vector3.UP * 0.4)
			v *= 0.72
	for i in hats.size():
		if is_instance_valid(hats[i]):
			hats[i].global_position = p.global_position + Vector3.UP * (1.95 + 0.32 * i) + side * 0.05 * sin(main.time * 6.0 + i)
			hats[i].rotation.y = atan2(-flat.x, -flat.z)
	if fmod(s, 9.0) < v * delta:
		main.play_sfx("whirr")
	works.view(p.global_position - flat * 6.8 + side * 1.4 + Vector3.UP * 1.9, p.global_position + flat * 9.0 + Vector3.UP * 0.2, delta, 70.0, 7.0)
	if s >= long - 0.4:
		_there(p, flat)


func _there(p: CharacterBody3D, flat: Vector3) -> void:
	var n := to
	var ends := p.global_position
	var berth: Vector3 = main.lease.berth(n)
	main.boat.global_position = Vector3(berth.x, main.boat.global_position.y, berth.z)
	main.boat.speed = 0.0
	main.boat.anchored = true
	var step: Vector3 = main.ferry._dry(main.lease.sites[n].stop, ((ends - main.lease.sites[n].stop) * Vector3(1, 0, 1)).normalized())
	works.finish(step, atan2(-flat.x, -flat.z))
	main.shore.follow_to(step)
	var g := hats.size()
	for h in hats:
		if is_instance_valid(h):
			var tw: Tween = h.create_tween()
			tw.tween_property(h, "global_position", h.global_position + Vector3(randf_range(-9, 9), 12, randf_range(-9, 9)), 2.4)
			tw.tween_callback(h.queue_free)
	hats = []
	var clean: Dictionary = works.note(id)
	if g == 0 and not clean.has(n):
		clean[n] = 1
		main.glass += 60
		main.play_sfx("win")
		main.hud.show_card("Not One Gull", "%s, by wire, and nobody on your head." % n, "+60 doubloons")
	else:
		main.play_sfx("bell_small")
		main.hud.show_message("%s. %s" % [n, "All change." if g == 0 else "One gull. It says it was going this way anyway." if g == 1 else "You've brought %d gulls." % g], 3.0)
	_tidy()
	main.save_game()


func _tidy() -> void:
	phase = ""
	chair.top_level = false
	chair.transform = Transform3D(Basis(), HOOK + Vector3(0, 0, -1.3))
	for q in birds:
		if is_instance_valid(q[0]) and not q[2]:
			q[0].queue_free()
	birds = []


func stop() -> void:
	for h in hats:
		if is_instance_valid(h):
			h.queue_free()
	hats = []
	_tidy()


func paint(ci: Control) -> void:
	says(ci, "A/D  Lean round the gulls")


func line() -> String:
	return "To %s      %d m" % [to, int(lines[to].get_baked_length() - s)]
