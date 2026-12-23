extends Node3D
## People who aren't anything to do with you: walking about, sat down, or being seven.

const Fighter = preload("res://scripts/fighter.gd")

var main: Node
var folk: Array = []
var indoors := Callable()      # when they've the sense to be
var near := 70.0


func add(who: Dictionary) -> void:
	## person, look, size; either at/yaw/act, or path (points, walked round) and pace, or round
	## (middle, how far out), unless (when they're somewhere else), pace and how the ground lies; and, if they've anything to say, name and says.
	var f = Fighter.make(self, who.person, "", who.get("look", {}))
	f.scale = Vector3.ONE * float(who.get("size", 0.96))
	f.auto = false
	var one := who.duplicate()
	one["f"] = f
	one["leg"] = 0
	one["wait"] = 0.0
	one["a"] = float(who.get("from", 0.0))
	one["pace"] = float(who.get("pace", 1.35))
	f.position = who.path[0] if who.has("path") else (who.round + Vector3(sin(one.a), 0, cos(one.a)) * float(who.out) if who.has("round") else who.at)
	f.rotation.y = float(who.get("yaw", 0.0))
	folk.append(one)
	if who.has("says"):
		main.add_interactable(f.global_position, 2.1, "E  Talk to " + str(who.name), _chat.bind(one), func(): return f.visible)
		one["ask"] = main.interactables.back()


func _chat(one: Dictionary) -> void:
	var says: Array = one.says
	one["said"] = (int(one.get("said", randi())) + 1) % says.size()
	one.wait = 4.0
	main.open_dialog(one.name, [says[one.said]])


func _process(delta: float) -> void:
	if main.cam_rig == null or main.player == null:
		return
	var away: float = main.cam_rig.global_position.distance_to(global_position)
	var out: bool = away < near + 40.0 and not (indoors.is_valid() and indoors.call())
	for one in folk:
		var f: Node3D = one.f
		var about: bool = out and not (one.has("unless") and one.unless.call())
		if f.visible != about:
			f.visible = about
		if not about or away > near:
			continue
		_go_about(one, f, delta)


func _go_about(one: Dictionary, f: Node3D, delta: float) -> void:
	var you: Vector3 = main.player.global_position - f.global_position
	var close: bool = Vector2(you.x, you.z).length() < 1.7 and absf(you.y) < 1.6
	one.wait = maxf(one.wait - delta, 0.0)
	if one.has("round"):
		# Round and round, as fast as they'll go, and then the other way.
		var way: float = 1.0 if fmod(main.time * 0.11, 1.0) < 0.62 else -1.0
		one.a += way * one.pace / float(one.out) * delta
		f.position = one.round + Vector3(sin(one.a), 0, cos(one.a)) * float(one.out)
		if one.has("ground"):
			f.position.y = one.ground.call(f.position)
		f.rotation.y = lerp_angle(f.rotation.y, one.a - PI * 0.5 * way, clampf(9.0 * delta, 0.0, 1.0))
		f.animate(delta, "idle", one.pace)
		return
	if not one.has("path"):
		if close:
			f.rotation.y = lerp_angle(f.rotation.y, atan2(-you.x, -you.z) if one.get("act", "idle") != "sit" else float(one.yaw), clampf(3.0 * delta, 0.0, 1.0))
		else:
			f.rotation.y = lerp_angle(f.rotation.y, float(one.get("yaw", 0.0)), clampf(2.0 * delta, 0.0, 1.0))
		f.animate(delta, one.get("act", "idle") if not close or one.get("act", "idle") == "sit" else "idle", 0.0)
		return
	var path: Array = one.path
	var to: Vector3 = path[(one.leg + 1) % path.size()] - f.position
	to.y = 0.0
	if close:
		# After you. No, after you.
		f.rotation.y = lerp_angle(f.rotation.y, atan2(-you.x, -you.z), clampf(4.0 * delta, 0.0, 1.0))
		f.animate(delta, "idle", 0.0)
		_tell(one, f)
		return
	if one.wait > 0.0:
		f.animate(delta, "idle", 0.0)
		return
	if to.length() < 0.15:
		one.leg = (one.leg + 1) % path.size()
		one.wait = randf_range(0.0, 4.5) if randf() < 0.6 else 0.0
		return
	var step := to.normalized() * minf(one.pace * delta, to.length())
	f.position += step
	f.position.y = move_toward(f.position.y, path[(one.leg + 1) % path.size()].y, 0.8 * delta)
	f.rotation.y = lerp_angle(f.rotation.y, atan2(-to.x, -to.z), clampf(6.0 * delta, 0.0, 1.0))
	f.animate(delta, "idle", one.pace)
	_tell(one, f)


func _tell(one: Dictionary, f: Node3D) -> void:
	if one.has("ask"):
		one.ask.pos = f.global_position
