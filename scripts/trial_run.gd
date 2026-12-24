extends "res://scripts/trial.gd"
## Round everybody's door and back before it goes cold. Any order you like. There's always one at the
## top of something.

const NEAR := 2.1

var stops: Array = []          # {"at", "flag", "beam", "done"}
var got := 0


func set_up() -> void:
	## As far apart as they'll go, and all of them on a path, so nobody has to climb in at a window.
	var from_ := Vector2(global_position.x - isl.pos.x, global_position.z - isl.pos.z)
	var can: Array = []
	for way in isl.land.get("path", []):
		for i in way.size() / 3:
			var at := Vector2(way[i * 3], way[i * 3 + 1])
			# Not the top of the mountain. Nobody's ordered anything up there.
			if at.distance_to(from_) > 7.0 and at.distance_to(from_) < float(q.reach) and way[i * 3 + 2] < global_position.y + 5.5:
				can.append(at)
	var picked: Array = [from_]
	while picked.size() <= int(q.n) and not can.is_empty():
		can.sort_custom(func(a, b): return _apart(a, picked) > _apart(b, picked))
		var best := Vector3.INF
		while best == Vector3.INF and not can.is_empty():
			var at: Vector2 = can.pop_front()
			best = _beside(at)
			if best != Vector3.INF:
				picked.append(at)
				_stop(best)


func _apart(at: Vector2, from_: Array) -> float:
	var d := 999.0
	for o in from_:
		d = minf(d, at.distance_to(o))
	return d


func _beside(at: Vector2) -> Vector3:
	for i in 8:
		var o := Vector2.from_angle(i * TAU / 8.0 + 0.4) * 1.35
		var hit := ground(Vector3(isl.pos.x + at.x + o.x, Land.y_at(isl.land, at.x, at.y), isl.pos.z + at.y + o.y), 2.4, 3.0)
		if not hit.is_empty() and hit.normal.y > 0.8 and hit.position.y > 0.6 and clear(hit.position, 0.4):
			return hit.position
	return Vector3.INF


func _stop(at: Vector3) -> void:
	var f := prop("sw_flag", Vector3.ZERO, g.randf() * TAU, 1.0, {7: q.get("tint", Color(0.80, 0.22, 0.17))})
	f.global_position = at
	stops.append({"at": at, "flag": f, "beam": beam(at, Color(1.0, 0.76, 0.34)), "done": false})


func from() -> Vector3:
	return trials.beside(q.id)


func play(_delta: float) -> void:
	for s in stops:
		if s.done or s.at.distance_to(you()) > NEAR + (0.9 if not main.player.is_on_floor() else 0.0):
			continue
		s.done = true
		got += 1
		s.beam.queue_free()
		s.flag.queue_free()
		prop("sw_flag", Vector3.ZERO, 0.0, 1.0, {7: Color(1.0, 0.80, 0.30, 0.5)}).global_position = s.at
		main.sounds.note("chime", s.at, 0.85 + 0.09 * got)
		main.spawn_burst(s.at + Vector3.UP * 1.8, Color(1.0, 0.82, 0.40), 18, 0.13)
		say(q.lines[(got - 1) % q.lines.size()], s.at + Vector3.UP * 2.5)
	score = t
	over = got >= stops.size()
	if t > float(q.marks[0]) * 1.6:
		over = true
		out = true


func line() -> String:
	return "%s  %d of %d      %s" % [q.unit, got, stops.size(), clock(t)]
