extends "res://scripts/work.gd"
## The Long Swing. Iron bars, so there's nothing to stop you going right over the top except not being
## able to. Lean the way you're going. Nobody's ever done it, says Gran.

const L := 4.6
const TOP := Vector3(0, 5.52, -2.9)
const PULL := 2.75             # what brings it back down, over how long it is
const PUSH := 0.52
const PAYS := 110
const YELLS := {50: "HIGHER", 80: "HIGHER!", 105: "GRAN! LOOK!", 135: "OH NO", 165: "OH NO OH NO"}

var a := 0.0
var v := 0.0
var most := 0.0
var over := 0                  # times right round
var seat: Node3D
var t := 0.0
var flung := 0.0
var yelled := {}
var kids: Array = []
var turned := 0.0


func build() -> void:
	deck(4.4, 7.6)
	piece("wk_swing", Vector3(0, 0, -2.9))
	seat = Node3D.new()
	seat.position = TOP
	add_child(seat)
	piece("wk_swingseat", Vector3.ZERO, 0.0, 1.0, {}, seat)
	for s in [-1.0, 1.0]:
		for z in [-1.7, 1.7]:
			round_(0.18, 2.4, Vector3(1.68 * s, 1.2, -2.9 + z))
	kids.append(who("ollie", "wave", Vector3(-1.75, 0, 0.3), 0.2))
	kids[0].scale = Vector3.ONE * 0.66
	kids.append(who("bex", "wave", Vector3(1.75, 0, 0.1), -0.2))
	kids[1].scale = Vector3.ONE * 0.62
	who("wren", "knit", Vector3(2.7, _down(Vector3(2.7, 0, 1.6)), 1.6), 0.2)
	spot(Vector3(0, 0.6, -2.0), 1.7, "E  Get on", get_on)


func _down(at: Vector3) -> float:
	return works._ground(to_global(at)) - global_position.y


func get_on() -> void:
	works.begin(self, "sat")
	a = 0.0
	v = 0.45
	most = 0.0
	over = 0
	turned = 0.0
	flung = 0.0
	t = 0.0
	yelled = {}
	main.play_sfx("tick")


func _out() -> Vector3:
	return (global_transform.basis * Vector3(0, 0, -1)).normalized()


func play(delta: float) -> void:
	t += delta
	var p: CharacterBody3D = main.player
	if flung > 0.0:
		_flying(delta, p)
		return
	var lean := Input.get_axis("move_back", "move_forward")
	v += (-PULL * sin(a) + PUSH * lean) * delta
	v *= 1.0 - 0.06 * delta
	a += v * delta
	turned = maxf(turned, absf(a))
	if absf(a) > PI:
		# Right over. It's the same view, but it's yours.
		a = wrapf(a, -PI, PI)
		over += 1
		if over == 1:
			main.hitmarks.shout("RIGHT OVER", seat.global_position + Vector3.UP * 5.0)
			main.sounds.at("cheer", global_position, 6.0, 90.0)
			FX.shock_ring(main, seat.global_position, 1.6)
	seat.rotation.x = -a
	var at := seat.to_global(Vector3(0, -L + 0.12, 0))
	p.global_position = at - seat.global_transform.basis.y * 0.46
	p.facing = _out()
	p.tumble = a
	most = maxf(most, rad_to_deg(turned))
	for d in YELLS:
		if most > d and not yelled.has(d):
			yelled[d] = true
			main.hitmarks.shout(YELLS[d], kids[yelled.size() % 2].global_position + Vector3.UP * 1.9)
			main.play_sfx("whip")
	if absf(v) > 1.6 and absf(a) < absf(v) * delta:
		main.play_sfx("gust" if absf(v) > 2.6 else "swing")
	var side := _out().cross(Vector3.UP)
	works.view(to_global(Vector3(0, 3.4, -2.9)) + side * (9.5 + 1.5 * clampf(absf(a) - 1.0, 0.0, 1.0)) - _out() * 3.6 + Vector3.UP * 0.8, to_global(Vector3(0, 3.8, -2.9)).lerp(at, 0.25), delta, 58.0, 3.0)
	if t > 0.5 and Input.is_action_just_pressed("jump"):
		_let_go(p)
	elif t > 0.5 and Input.is_action_just_pressed("interact") and absf(a) < 0.5:
		_off(p)


func _let_go(p: CharacterBody3D) -> void:
	flung = 0.01
	var along := (_out() * cos(a) + Vector3.UP * sin(a)) * v * L
	p.velocity = along * 1.15
	p.posed = "flat"
	main.play_sfx("whip")


func _flying(delta: float, p: CharacterBody3D) -> void:
	flung += delta
	v = move_toward(v, 0.0, delta)
	a = lerpf(a, 0.0, clampf(delta * 1.5, 0.0, 1.0))
	seat.rotation.x = -a
	p.velocity.y -= 18.0 * delta
	p.move_and_slide()
	if p.velocity.length() > 1.0:
		var flat := p.velocity * Vector3(1, 0, 1)
		if flat.length() > 0.5:
			p.facing = flat.normalized()
	p.tumble += delta * 5.0
	works.view(p.global_position - _out() * 7.0 + Vector3.UP * 3.0 + _out().cross(Vector3.UP) * 3.0, p.global_position, delta, 62.0, 5.0)
	var h: float = main.wave_height(p.global_position.x, p.global_position.z)
	if p.global_position.y < h - 0.4 or p.is_on_floor() or flung > 6.0:
		if not p.is_on_floor():
			main.spawn_burst(Vector3(p.global_position.x, h, p.global_position.z), Color(0.9, 0.97, 1.0), 30, 0.26)
			main.play_sfx("splash")
		_score()
		works.finish()


func _off(p: CharacterBody3D) -> void:
	_score()
	works.finish(to_global(Vector3(0, 0.2, -0.6)), rotation.y)
	p.velocity = Vector3.ZERO


func _score() -> void:
	var m := 3 if over > 0 else 2 if most >= 120.0 else 1 if most >= 75.0 else 0
	works.record(id, most)
	works.medal(self, m, ["Gran's seen higher. Gran's BEEN higher.", "Up where the bar is. The bar looked surprised.", "You were mostly upside down. Your pockets are empty.", "All the way over the top. Gran's gone very quiet, and then she's said \"Again.\""][m],
		"Right over, %d time%s" % [over, "" if over == 1 else "s"] if over > 0 else "%d degrees" % int(most), PAYS)


func idle(delta: float) -> void:
	if works.game != self:
		a = move_toward(a, 0.10 * sin(main.time * 1.1), delta * 0.6)
		seat.rotation.x = -a


func stop() -> void:
	flung = 0.0


func paint(ci: Control) -> void:
	if flung > 0.0:
		return
	says(ci, "W/S  Lean the way you're going      Space  Let go      E  Get off" if t < 14.0 or absf(a) < 0.4 else "Space  Let go")
	Kit.text(ci, Vector2(0, 92), "%d°" % int(absf(rad_to_deg(a))), 40, PARCH if most < 120.0 else Color(1.0, 0.80, 0.36), HORIZONTAL_ALIGNMENT_CENTER, ci.size.x)


func line() -> String:
	return "The Long Swing      Highest  %d degrees" % int(most) if over == 0 else "Right over!"
