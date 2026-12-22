extends Node
## The guard of a great foe. While it holds, plain swings slide off. Finishing spins,
## charged swings, counters, shot and bombs wear it down, and when it goes the foe
## reels for a few seconds and every blow hurts more. Leave it alone and it comes back.

const FX = preload("res://scripts/fx.gd")
const WEAR := {"cut": 1.0, "spin": 3.0, "charged": 5.0, "counter": 7.0, "gun": 3.0, "bomb": 6.0, "boom": 1.5, "ally": 0.7, "cannon": 4.0}
const REST := 6.0          # seconds untouched before it starts to mend

var main: Node
var foe: Node3D
var title := ""            # the name on the big health bar, so the bar can show this too
var most := 20.0
var left := 20.0
var open := 0.0
var open_for := 5.0
var idle := 0.0
var held := false


static func put(game: Node, target: Node3D, name_: String, points: float, seconds := 5.0) -> Node:
	var g := new()
	g.name = "Guard"
	g.main = game
	g.foe = target
	g.title = name_
	g.most = points
	g.left = points
	g.open_for = seconds
	g.add_to_group("guards")
	target.add_child(g)
	return g


func take(how: String, ratio: float) -> float:
	## Called for every blow. Says how much of it gets through.
	idle = 0.0
	if open > 0.0:
		return 1.5
	left -= float(WEAR.get(how, 1.0)) * clampf(ratio, 0.35, 1.6) * main.might.weight
	if left <= 0.0:
		_break()
		return 1.5
	return 0.35 if how in ["cut", "boom", "ally"] else 0.65


func _break() -> void:
	open = open_for
	left = 0.0
	main.play_sfx("clang")
	main.play_sfx("chime")
	main.shake_camera(0.45)
	var sz: float = foe.size if "size" in foe else 1.0
	var at: Vector3 = foe.global_position + Vector3.UP * (0.9 + 0.5 * sz)
	FX.flash(main, at, Color(1.0, 0.95, 0.7), 1.6 + 0.6 * sz)
	main.spawn_burst(at, Color(1.0, 0.92, 0.55), 30, 0.2)
	main.hitmarks.shout("GUARD BROKEN", at + Vector3.UP * 0.6 * sz)
	if "dazed" in foe:
		foe.dazed = open_for
	else:
		held = foe.is_physics_processing()
		foe.set_physics_process(false)
	if main.might.told("guard"):
		main.hud.show_message("Its guard is down! Hit it with everything while it reels.", 3.0)


func _process(delta: float) -> void:
	if not is_instance_valid(foe) or foe.get("dead") == true:
		return
	if open > 0.0:
		open -= delta
		if held:
			# Nothing on it is ticking, so let go of the moment after a blow by hand.
			for k in ["hurt", "hurt_timer"]:
				if k in foe:
					foe.set(k, maxf(float(foe.get(k)) - delta, 0.0))
		if held and (open <= open_for - 2.6 or open <= 0.0):
			held = false
			foe.set_physics_process(true)
		if open <= 0.0:
			left = most
		return
	idle += delta
	if idle > REST:
		left = minf(left + most * delta * 0.12, most)
