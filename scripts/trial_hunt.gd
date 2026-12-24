extends "res://scripts/trial.gd"
## It's under one of these bits of ground. It's the bit that looks like the others.

const SAYS := [[1.9, "You're STOOD on it"], [4.0, "HOT"], [7.0, "Warmer"], [11.0, "Warm"], [16.0, "Not cold"], [999.0, "Cold"]]

var spots: Array = []          # {"at", "got"}
var it: Dictionary = {}
var dig := 0.0
var tick := 0.0
var got := 0
var bad := 0


func set_up() -> void:
	var mid: Vector3 = trials.middle(q.id)
	for go in 900:
		if spots.size() >= int(q.n):
			break
		var a := g.randf() * TAU
		var o := mid + Vector3(cos(a), 0, sin(a)) * sqrt(g.randf()) * float(q.reach)
		var hit := ground(o, 4.0, 8.0)
		if hit.is_empty() or hit.normal.y < 0.84 or hit.position.y < 0.8 or absf(hit.position.y - Land.y_at(isl.land, o.x - isl.pos.x, o.z - isl.pos.z)) > 0.35:
			continue
		if not clear(hit.position, 0.55) or spots.any(func(s): return s.at.distance_to(hit.position) < 5.0):
			continue
		spots.append({"at": hit.position, "got": false})
	main.add_interactable(Vector3(0, -900, 0), 1.2, "E  Dig here", _dig, func(): return trials.phase == "go" and dig <= 0.0 and not main.player.in_boat)
	it = main.interactables.back()


func from() -> Vector3:
	return trials.beside(q.id)


func near() -> Dictionary:
	var best := {}
	var d := 9999.0
	for s in spots:
		if not s.got and flat(s.at).length() < d:
			d = flat(s.at).length()
			best = s
	return {"d": d, "s": best}


func play(delta: float) -> void:
	it.pos = you()
	var n := near()
	if dig > 0.0:
		dig -= delta
		main.player.velocity.x = 0.0
		main.player.velocity.z = 0.0
		if dig <= 0.0:
			main.player.controls_enabled = true
			_dug(n)
	tick -= delta
	if tick <= 0.0:
		tick = clampf(n.d * 0.11, 0.16, 1.9)
		main.sounds.note("tick0", you(), clampf(1.7 - n.d * 0.055, 0.7, 1.7), -4.0)
	score = t
	over = got >= spots.size()
	if t > float(q.marks[0]) * 1.6:
		over = true
		out = true


func _dig() -> void:
	dig = 0.55
	main.player.controls_enabled = false
	main.sounds.at("sand%d" % (g.randi() % 3), you(), 5.0)
	main.spawn_burst(you() + main.player.facing * 0.5 + Vector3.UP * 0.15, Color(0.46, 0.36, 0.24), 16, 0.13)


func _dug(n: Dictionary) -> void:
	if n.d < 1.9:
		n.s.got = true
		got += 1
		var f := prop("sw_spoon", Vector3.ZERO, 0.0, 1.5, {11: Color(0.86, 0.90, 0.95)}) if q.look == "spoon" else prop("sw_medal", Vector3.ZERO, 0.0, 2.2)
		f.global_position = you() + main.player.facing * 0.6 + Vector3.UP * 0.6
		var tw := f.create_tween()
		tw.tween_property(f, "position:y", f.position.y + 1.2, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		tw.parallel().tween_property(f, "rotation:y", 7.0, 1.0)
		tw.tween_callback(f.queue_free)
		main.sounds.note("chime", you(), 0.85 + 0.08 * got)
		say(q.lines[(got - 1) % q.lines.size()])
	else:
		bad += 1
		main.play_sfx("tick")
		say(["A WORM", "A ROOT", "MORE GROUND", "A DIFFERENT SPOON. NO, A ROOT", "A STONE", "THE WORM AGAIN"][(bad - 1) % 6])


func _exit_tree() -> void:
	main.interactables.erase(it)
	if dig > 0.0 and main.state == "play":
		main.player.controls_enabled = true


func line() -> String:
	var d: float = near().d
	var how := ""
	for s in SAYS:
		if d < s[0]:
			how = s[1]
			break
	return "%s  %d of %d      %s      %s" % [q.unit, got, spots.size(), clock(t), how]
