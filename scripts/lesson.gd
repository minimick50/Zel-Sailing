extends Node
## Teaches sailing on the first voyage by watching the boat and rewording its
## prompt: raise the sail, steer for Breezy Isle, drop anchor, and later on how
## to tack. Progress lives in main.sail_lesson so it is saved.

const DONE := 5
const CLOSE_HAULED := 1.12   # how far off the wind's eye a full sail sits
const IN_IRONS := 0.35

var main: Node
var line := ""
var tack := 0          # 0 idle, 1 head to wind, 2 filled again, 3 swing across
var tacked := false
var irons_t := 0.0
var good_t := 0.0
var hold_t := 0.0
var tack_side := 0.0
var swing := 0.0
var from_isle := "Home Isle"


func holds_wind() -> bool:
	## The breeze stays put until the lesson is over, or six minutes at most.
	return main.sail_lesson < DONE and main.playtime < 360.0


func _process(delta: float) -> void:
	if main.sail_lesson >= DONE:
		line = ""
		return
	if main.state == "title" or not main.player.in_boat:
		line = ""
		tack = 0
		irons_t = 0.0
		if main.sail_lesson == 3 and main.state == "play" and _isle_near(main.boat.global_position, 25.0) != from_isle:
			_reach(4)
		return
	if main.state != "play":
		return
	var b: Node3D = main.boat
	if b.anchored and main.sail_lesson < 2:
		var here := _isle_near(b.global_position, 25.0)
		if here != "":
			from_isle = here
	match main.sail_lesson:
		0:
			if b.sail_level > 0:
				_reach(1)
		1:
			if b.sail_level == 2 and b.speed > 8.0:
				_reach(2)
		2:
			var isle := _isle_near(b.global_position, 25.0)
			if isle != "" and isle != from_isle:
				if b.anchored:
					_reach(4)
				elif b.speed > 6.0:
					_reach(3)
		3:
			if b.anchored:
				_reach(4)
			elif _isle_near(b.global_position, 40.0) == "":
				_reach(2)
		4:
			if tacked:
				_finish()
	_watch_wind(b, delta)
	line = _tack_line(b) if tack > 0 else _voyage_line(b)


func _reach(stage: int) -> void:
	main.sail_lesson = stage


func _finish() -> void:
	main.sail_lesson = DONE
	tack = 0
	main.save_game()


func _isle_near(p: Vector3, off: float) -> String:
	## The isle whose shore is within that many metres.
	for isl in main.islands:
		if isl.name != "" and Vector2(isl.pos.x - p.x, isl.pos.z - p.z).length() < main.Land.reach(isl, p) + off:
			return isl.name
	return ""


func _voyage_line(b: Node3D) -> String:
	if main.sail_lesson >= 4:
		return ""
	if (b.sail_level == 0 or b.anchored) and main.sail_lesson < 3:
		return "W  Raise the sail      E  Leave boat"
	match main.sail_lesson:
		1:
			return "W  again for full sail      A / D  Turn the wheel" if b.sail_level == 1 else "Off we go!      A / D  Turn the wheel"
		2:
			var goal = main.objective_target()
			var place: String = main.objective_place()
			if goal == null or place == from_isle:
				# Wherever you're meant to be, you're at sea now, and it's the sea you're learning.
				place = "Breezy Isle" if from_isle != "Breezy Isle" else "Home Isle"
				goal = main.lease._isle(place).pos
			var off := _turn_to(b, goal)
			if absf(off) > 0.45:
				return ("A  Turn left" if off > 0.0 else "D  Turn right") + (" for %s" % place if place != "" else "")
			return "Steer for %s" % place if place != "" else ""
		3:
			return "R  Drop anchor to stop"
	return ""


func _turn_to(b: Node3D, at: Vector3) -> float:
	var d := at - b.global_position
	return wrapf(atan2(-d.x, -d.z) - b.heading, -PI, PI)


func _wind_side(b: Node3D) -> float:
	var f: Vector3 = b.forward()
	return signf(main.wind_dir.dot(Vector3(-f.z, 0, f.x)))


func _eye_of_wind() -> float:
	## The heading that points straight into the wind.
	return atan2(main.wind_dir.x, main.wind_dir.z)


func _watch_wind(b: Node3D, delta: float) -> void:
	var eff: float = b.sail_efficiency()
	var stuck: bool = b.sail_level > 0 and not b.anchored and eff < IN_IRONS
	irons_t = irons_t + delta if stuck else 0.0
	good_t = good_t + delta if b.sail_level > 0 and not b.anchored and eff > 0.6 else 0.0
	if b.sail_level == 0 or b.anchored:
		if tack > 0:
			tack = 0
		return
	match tack:
		0:
			if irons_t > 2.0 and not tacked:
				tack = 1
				main.play_sfx("wind")
		1:
			if good_t > 0.3:
				tack = 2
				tack_side = _wind_side(b)
				hold_t = 3.0
				main.play_sfx("chime")
		2:
			hold_t -= delta
			if _crossed(b):
				_learnt()
			elif stuck and irons_t > 2.0:
				tack = 1
			elif hold_t <= 0.0:
				tack = 3 if _goal_upwind(b) else 0
				# Fixed now, so it doesn't change its mind halfway through the wind.
				swing = wrapf(_eye_of_wind() - b.heading, -PI, PI)
		3:
			if _crossed(b):
				_learnt()
			elif irons_t > 9.0:
				tack = 1
			elif irons_t <= 0.0 and good_t > 2.0 and not _goal_upwind(b):
				tack = 0


func _crossed(b: Node3D) -> bool:
	return good_t > 0.5 and _wind_side(b) != tack_side


func _goal_upwind(b: Node3D) -> bool:
	var goal = main.objective_target()
	if goal == null:
		return true
	var d: Vector3 = goal - b.global_position
	d.y = 0.0
	return d.length() > 25.0 and d.normalized().dot(main.wind_dir) < -0.45


func _learnt() -> void:
	tack = 0
	tacked = true
	main.play_sfx("chime")
	main.hud.show_message("That's tacking! Zig-zag like that and you can sail anywhere.", 4.0)
	if main.sail_lesson >= 3:
		_finish()


func _tack_line(b: Node3D) -> String:
	var up := _eye_of_wind()
	match tack:
		1:
			var l := wrapf(up + CLOSE_HAULED - b.heading, -PI, PI)
			var r := wrapf(up - CLOSE_HAULED - b.heading, -PI, PI)
			return "The wind's in your face!      %s until the sail fills" % ("A  Turn left" if absf(l) < absf(r) else "D  Turn right")
		2:
			return "That's it, she's moving! Hold this course a while"
		3:
			return "Now zig-zag:      %s through the wind until the sail fills again" % ("A  Turn left" if swing > 0.0 else "D  Turn right")
	return ""


func prompt() -> String:
	## The line under the boat: the lesson while it lasts, then the usual keys.
	if line != "":
		return line
	var b: Node3D = main.boat
	if b.sail_level == 0:
		return "W  Raise sail      E  Leave boat" + ("" if b.anchored else "      R  Drop anchor") + "      Click  Fire swivel gun"
	return ("W  Set sail      E  Leave boat" if b.anchored else "E  Leave boat      R  Drop anchor") + "      Click  Fire swivel gun"
