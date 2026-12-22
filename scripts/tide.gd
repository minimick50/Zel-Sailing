extends Node3D
## The Redsail Tide. The Squall King's storm was also what kept the Redsail home
## fleet out. With it gone, squadrons set out for the isles, one at a time, and
## cross the chart as a red pennant. Meet them at sea, or haul their flag down
## afterwards. Take enough signal flags and the Admiral comes out to see to it herself.

const Toon = preload("res://scripts/toon.gd")
const PrizeScript = preload("res://scripts/prize.gd")
const SloopScript = preload("res://scripts/sloop.gd")
const MeridianScript = preload("res://scripts/meridian.gd")

const FROM := Vector3(300, 0, 238)
const CROSSING := 240.0
const FLAGS_NEEDED := 5
# Isles they'll try for, and where the flag goes up.
const TARGETS := {
	"Breezy Isle": Vector3(8.4, 1.85, 3.4), "Stone Isle": Vector3(-4.0, 1.85, 6.2), "Ruin Isle": Vector3(-7.4, 1.85, 9.4),
	"Gull Rock": Vector3(-9.6, 1.85, 5.2), "Emberwick Isle": Vector3(5.2, 1.85, 9.2),
}
const LETTERS := {
	0: ["A gull lands on your rail and drops a letter. It has a wax seal and smells of lavender.",
		"\"To whom it concerns. The weather over these isles having been a private matter of the late King's, and the King being late, the Redsail home fleet will shortly resume possession. Please leave the beaches as you would wish to find them.\"",
		"\"I remain, etc., I. CRAKE, Admiral.\"\n\nOn the back someone has written, in a different hand: RUN, YOU IDIOT."],
	2: ["Another gull. Another letter.", "\"I am in receipt of two of my own signal flags, returned, with what my clerk describes as jam on them. I do not find this amusing. My clerk does. He has been moved to bilges.\""],
	4: ["This gull looks tired.", "\"Four. I see. One begins to suspect one is being made a fool of. I shall be along presently to attend to you in person. Kindly have your affairs in order. I always do.\""],
}

var main: Node
var on := false
var flags := 0
var held: Array = []
var beaten := false
var squad := {}            # target, t, ships, fought
var timer := 50.0
var meridian: Node3D
var poles := {}
var garrison := {}
var letter_due := -1
var since_letter := 0.0
var warned := false


func build() -> void:
	for n in TARGETS:
		_pole(n)
	for n in held.duplicate():
		_occupy(n, true)
	if on and flags >= FLAGS_NEEDED and not beaten:
		_raise_meridian()


func _isle(n: String) -> Dictionary:
	for isl in main.islands:
		if isl.name == n:
			return isl
	return {}


func _pole(n: String) -> void:
	var p := Node3D.new()
	p.position = _isle(n).pos + TARGETS[n]
	p.visible = false
	add_child(p)
	Toon.add(p, Toon.cyl(0.08, 0.13, 7.0, 8), Color(0.34, 0.24, 0.16), Vector3(0, 3.5, 0))
	Toon.add(p, Toon.sphere(0.16, 10, 5), Color(0.95, 0.74, 0.34), Vector3(0, 7.1, 0), Vector3.ZERO, Vector3.ONE, false)
	var f := Toon.flag(p, Vector2(2.6, 1.5), Color(0.74, 0.13, 0.13), Vector3(0, 6.0, 0.06), -60.0, Color(0.95, 0.93, 0.87), 1, Color(0.74, 0.13, 0.13), 0.0, 0.25)
	f.visibility_range_end = 0.0
	poles[n] = p
	main.add_interactable(p.position, 3.0, "E  Haul down the red flag", _haul.bind(n), func(): return held.has(n) and _left(n) == 0)
	main.add_interactable(p.position, 3.0, "E  Look at the flag", func():
		main.hud.show_message("The garrison won't let you near it. %d still standing." % _left(n), 2.0), func(): return held.has(n) and _left(n) > 0)


func _left(n: String) -> int:
	var c := 0
	for f in garrison.get(n, []):
		if is_instance_valid(f) and not f.dead:
			c += 1
	return c


func _occupy(n: String, quiet := false) -> void:
	if not held.has(n):
		held.append(n)
	poles[n].visible = true
	var c: Vector3 = _isle(n).pos
	var men: Array = []
	for k in 4:
		var a := k * TAU / 4.0 + 0.6
		var p: Node3D = main.spawn_pirate(c + TARGETS[n] + Vector3(cos(a) * 2.6, 0.6, sin(a) * 2.6), c + TARGETS[n], 7.0)
		men.append(p)
	garrison[n] = men
	if not quiet:
		main.play_sfx("roar")
		main.hud.show_message("The Redsail have landed on %s!\nBeat the garrison and haul their flag down." % n, 5.0)
		main.save_game()


func _haul(n: String) -> void:
	held.erase(n)
	garrison.erase(n)
	var p: Node3D = poles[n]
	var tw := p.create_tween()
	tw.tween_property(p, "scale:y", 0.05, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		p.visible = false
		p.scale.y = 1.0)
	_flag("%s is free!" % n)


func _flag(line: String) -> void:
	flags += 1
	main.glass += 60
	main.play_sfx("pearl")
	main.hud.show_message("%s  A signal flag for your trouble.  (%d of %d)\n+60 doubloons" % [line, mini(flags, FLAGS_NEEDED), FLAGS_NEEDED], 4.5)
	timer = 90.0
	if LETTERS.has(flags):
		letter_due = flags
	if flags >= FLAGS_NEEDED and not beaten:
		_raise_meridian()
	main.save_game()


func _raise_meridian() -> void:
	if meridian != null:
		return
	meridian = MeridianScript.new()
	meridian.main = main
	add_child(meridian)
	if main.state == "play":
		main.play_sfx("thunder")
		letter_due = 4 if flags == 4 else letter_due


func begin() -> void:
	## Called once the Squall King is beaten; the letter arrives next time you're out.
	if on or beaten:
		return
	on = true
	letter_due = 0
	since_letter = -25.0 if main.state != "title" else 0.0
	timer = 60.0


func active_target() -> String:
	return str(squad.get("target", ""))


func spot() -> Vector3:
	## Where the squadron is on its way over.
	var to: Vector3 = _isle(squad.target).pos
	var dir := (to - FROM)
	return FROM + dir * clampf(float(squad.t) / CROSSING, 0.0, 0.93)


func _process(delta: float) -> void:
	if not on or main.state != "play" or main.player == null or main.in_cave:
		return
	since_letter += delta
	if letter_due >= 0 and since_letter > 6.0 and main.hud.boss_name == "" and get_tree().get_nodes_in_group("sloops").is_empty() \
			and (main.player.in_boat or main.player.is_on_floor()) and get_tree().get_nodes_in_group("boarders").is_empty():
		var l := letter_due
		letter_due = -1
		main.play_sfx("squawk")
		main.open_dialog("", LETTERS[l])
		return
	if beaten or main.race_state != "" or (main.gallery and main.gallery.state != "") or (main.arena and main.arena.active):
		return
	if not squad.is_empty():
		_run_squad(delta)
		return
	if meridian != null or flags >= FLAGS_NEEDED:
		return
	timer -= delta * (1.0 if main.player.in_boat else 0.4)
	if timer <= 0.0 and held.size() < 2:
		timer = 110.0
		var picks: Array = TARGETS.keys().filter(func(n): return not held.has(n) and main.player.global_position.distance_to(_isle(n).pos) > 60.0)
		if picks.is_empty():
			return
		squad = {"target": picks[randi() % picks.size()], "t": 0.0, "ships": [], "won": 0, "size": 0}
		warned = false
		main.play_sfx("squawk")
		main.hud.show_message("Red pennant to the south-east: a Redsail squadron is making for %s.\nCut them off, or free the isle later. (M: sea chart)" % squad.target, 6.0)


func _run_squad(delta: float) -> void:
	var here := spot()
	if squad.ships.is_empty():
		squad.t = float(squad.t) + delta
		var d := Vector2(here.x - main.boat.global_position.x, here.z - main.boat.global_position.z).length()
		if main.player.in_boat and d < 95.0 and main.hud.boss_name == "":
			_deploy(here)
			return
		if float(squad.t) >= CROSSING:
			var n: String = squad.target
			squad = {}
			_occupy(n)
		return
	# Count each ship once, whatever happens to it.
	var live := 0
	for s in squad.ships:
		if s.is_empty():
			continue
		var ship = s.node
		if not is_instance_valid(ship):
			s.fate = s.get("fate", "fled")
		elif ship.dead or ("phase" in ship and ship.phase == "done"):
			s.fate = "beaten"
		if not s.has("fate"):
			live += 1
	if live > 0:
		return
	var won: int = squad.ships.filter(func(s): return s.fate == "beaten").size()
	var n: String = squad.target
	if won >= int(ceil(squad.ships.size() * 0.5)):
		squad = {}
		_flag("The squadron is broken. %s never knew." % n)
	else:
		# They slipped past; pick up the crossing where it left off.
		squad.ships = []
		squad.t = minf(float(squad.t) + 20.0, CROSSING)


func _deploy(at: Vector3) -> void:
	main.hud.show_message("There they are! A cutter and her escort, bound for %s." % squad.target, 3.5)
	main.play_sfx("roar")
	var list: Array = []
	var cut := PrizeScript.new()
	cut.main = main
	cut.tide_ship = true
	cut.position = at
	main.add_child(cut)
	list.append({"node": cut})
	for k in (1 if flags < 2 else 2):
		var s := SloopScript.new()
		s.main = main
		s.tide_ship = true
		s.position = at + Vector3(14.0 * (1 if k == 0 else -1), 0, 10.0)
		main.add_child(s)
		list.append({"node": s})
	squad.ships = list


func on_won(pos: Vector3) -> void:
	beaten = true
	squad = {}
	held.clear()
	for n in poles:
		poles[n].visible = false
		for f in garrison.get(n, []):
			if is_instance_valid(f) and not f.dead:
				f.queue_free()
	garrison.clear()
	main.glass += 500
	if not main.hats_owned.has("Admiral's Bicorne"):
		main.hats_owned.append("Admiral's Bicorne")
	main.hat = "Admiral's Bicorne"
	main.apply_hat()
	main.sail_dye = "White Ensign"
	main.apply_sail()
	main.play_sfx("pearl")
	main.hud.flash(Color(1, 1, 1, 0.6), 1.0)
	for i in 10:
		main.spawn_pickup("glass", 10, pos + Vector3(randf_range(-14, 14), 0.5, randf_range(-26, 26)), false, true)
	main.get_tree().create_timer(2.0).timeout.connect(func():
		main.hud.show_message("The Redsail fleet turns for home.\n+500 doubloons, the ADMIRAL'S BICORNE and the WHITE ENSIGN sail are yours.", 7.0))
	main.save_game()


func draw_on_chart(l: Control, to_map: Callable, font: Font) -> void:
	## Red pennants: where they're going, where they've landed, where she waits.
	var red := Color(0.72, 0.10, 0.12)
	if not squad.is_empty() and squad.ships.is_empty():
		var a: Vector2 = to_map.call(spot())
		var b: Vector2 = to_map.call(_isle(squad.target).pos)
		var n := int(a.distance_to(b) / 9.0)
		for i in range(1, n):
			if i % 2 == 0:
				l.draw_line(a.lerp(b, float(i) / n), a.lerp(b, float(i + 1) / n), Color(red, 0.75), 2.5)
		_pennant(l, a, red, 1.25)
		l.draw_string(font, a + Vector2(-60, 24), "Squadron", HORIZONTAL_ALIGNMENT_CENTER, 120, 14, red)
	for h in held:
		_pennant(l, to_map.call(_isle(h).pos), red, 1.5)
	if is_instance_valid(meridian) and meridian.phase != "won":
		var c: Vector2 = to_map.call(meridian.global_position)
		_pennant(l, c, red, 1.8)
		l.draw_string(font, c + Vector2(-70, 24), "The Red Meridian", HORIZONTAL_ALIGNMENT_CENTER, 140, 14, red)


func _pennant(l: Control, c: Vector2, col: Color, k: float) -> void:
	l.draw_line(c + Vector2(0, 7) * k, c + Vector2(0, -11) * k, Color(0.2, 0.12, 0.08), 2.0 * k)
	l.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -11) * k, c + Vector2(13, -7) * k, c + Vector2(0, -3) * k]), col)


func objective() -> String:
	if not on or beaten:
		return ""
	if meridian != null:
		return "Face the Red Meridian, far to the south-east"
	if not squad.is_empty():
		var left := int(maxf(CROSSING - float(squad.t), 0.0))
		return "Cut off the squadron bound for %s   %d:%02d" % [squad.target, left / 60, left % 60] if squad.ships.is_empty() else "Break the squadron!"
	if not held.is_empty():
		return "Free %s from the Redsail" % held[0]
	return "Watch for the Redsail   (signal flags %d/%d)" % [flags, FLAGS_NEEDED]


func target() -> Array:
	## Where the objective points: [place, name, false], or [].
	if not on or beaten:
		return []
	if is_instance_valid(meridian):
		return [meridian.global_position, "the Red Meridian", false]
	if not squad.is_empty() and squad.ships.is_empty():
		return [spot(), "the squadron", false]
	if not held.is_empty():
		return [_isle(held[0]).pos, held[0], false]
	return []


func pack() -> Dictionary:
	return {"on": on, "flags": flags, "held": held, "beaten": beaten}


func unpack(d: Dictionary) -> void:
	on = bool(d.get("on", false))
	flags = int(d.get("flags", 0))
	held = d.get("held", []).filter(func(n): return TARGETS.has(n))
	beaten = bool(d.get("beaten", false))
