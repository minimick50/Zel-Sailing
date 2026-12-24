extends "res://scripts/trial.gd"
## Get them in the pen. All of them. Including that one.

const FaunaScript = preload("res://scripts/fauna.gd")
const BeastScript = preload("res://scripts/trial_beast.gd")
const SIDE := 2.62             # out to the middle of each fence

var big := 1.0                 # sheep want more of it than hens do
var pen := Vector3.ZERO
var way := Vector3.BACK        # out through the gate
var flock: Array = []
var home_in := 0


func set_up() -> void:
	big = q.get("big", 1.0)
	var mid: Vector3 = trials.middle(q.id)
	pen = _room(mid)
	way = ((mid - pen) * Vector3(1, 0, 1)).normalized() if mid.distance_to(pen) > 1.0 else Vector3.BACK
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	body.global_position = pen
	var a0 := atan2(way.x, way.z)
	for i in range(1, 6):
		var a := a0 + i * TAU / 6.0
		var o := Vector3(sin(a), 0, cos(a)) * SIDE * big
		var hit := ground(pen + o, 2.5, 3.0)
		if not hit.is_empty():
			o.y = hit.position.y - pen.y
		prop("pl_fence", o, a, big, {}, body)
		main._collider(body, o + Vector3(0, 0.45, 0), main._box_shape(Vector3(3.0 * big, 1.0, 0.14)), Vector3(0, rad_to_deg(a), 0))
	beam(pen, Color(0.55, 0.95, 0.70), 7.0)
	var k: Dictionary = FaunaScript.KINDS[q.beast]
	for i in int(q.n):
		var at := Vector3.INF
		for go in 60:
			var a := a0 + g.randf_range(-1.5, 1.5)
			var o := pen + Vector3(sin(a), 0, cos(a)) * g.randf_range(5.8, 10.5)
			var hit := ground(o, 3.0, 5.0)
			if not hit.is_empty() and hit.normal.y > 0.85 and hit.position.y > 0.7 and absf(hit.position.y - pen.y) < 1.9 and clear(hit.position, 0.6) and flock.all(func(b): return b.home.distance_to(hit.position) > 1.6):
				at = hit.position
				break
		if at == Vector3.INF:
			continue
		var b := BeastScript.new()
		b.main = main
		b.fauna = main.fauna
		b.kind = q.beast
		b.k = k
		b.id = "%s%d" % [q.id, i]
		b.isl = isl
		b.home = at
		b.pen = pen
		b.gate = pen + way * (SIDE * big + 0.2)
		b.pen_r = 2.1 * big
		b.home_r = 11.5
		b.flock = flock
		b.stubborn = i == int(q.n) - 1
		add_child(b)
		flock.append(b)


func _room(mid: Vector3) -> Vector3:
	## Somewhere flat enough to put a pen.
	var best := Vector3.INF
	var least := 99.0
	for r in [3.0, 4.5, 6.0, 7.5, 9.0, 11.0, 13.0]:
		for i in 14:
			var o: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 14.0) * r
			var low := 99.0
			var high := -99.0
			for j in 9:
				var e := Vector3.ZERO if j == 8 else Vector3.FORWARD.rotated(Vector3.UP, j * TAU / 8.0) * 3.0 * big
				var hit := ground(mid + o + e, 3.0, 6.0)
				var y: float = hit.position.y if not hit.is_empty() else -9.0
				low = minf(low, y)
				high = maxf(high, y)
			if low < 0.7 or high - low > 1.3:
				continue
			var at := Vector3(mid.x + o.x, (low + high) * 0.5, mid.z + o.z)
			if not clear(at + Vector3.UP * 0.4, 3.0 * big):
				continue
			var tight := 0
			for j in 12:
				var e := Vector3.FORWARD.rotated(Vector3.UP, j * TAU / 12.0) * (5.2 if j % 2 == 0 else 7.6)
				var hit := ground(at + e, 3.0, 6.0)
				if hit.is_empty() or hit.position.y < 0.7 or absf(hit.position.y - at.y) > 1.8 or not clear(hit.position, 0.7):
					tight += 1
			var bad := tight * 0.22 + (high - low) + absf(r - 6.0) * 0.08 + (0.6 if at.distance_to(global_position) < 4.5 else 0.0)
			if bad < least:
				least = bad
				best = at
	if best == Vector3.INF:
		push_warning("no room for a pen")
		return mid
	return best


func from() -> Vector3:
	return trials.beside(q.id)


func play(_delta: float) -> void:
	var n := flock.filter(func(b): return b.is_in).size()
	if n > home_in:
		main.sounds.note("chime", pen, 0.85 + 0.08 * n)
		main.spawn_burst(pen + Vector3.UP, Color(0.75, 0.98, 0.70), 14, 0.12)
		say(q.lines[(n - 1) % q.lines.size()] if n < flock.size() else "THAT ONE!", pen + Vector3.UP * 2.4)
	home_in = n
	score = t
	over = n >= flock.size()
	if t > float(q.marks[0]) * 1.6:
		over = true
		out = true


func line() -> String:
	return "%s in  %d of %d      %s" % [q.unit, home_in, flock.size(), clock(t)]
