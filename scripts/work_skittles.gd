extends "res://scripts/work.gd"
## Iron Skittles. Ten cast-iron clerks at the end of a pier with nothing behind them but sea. You've a
## ball, and a shoulder. Run at it and it goes harder; what you're facing is where it goes.

const PIN := 0.74
const FIRST := -11.2
const BALL := Vector3(0, 0.55, -2.4)
const MARKS := [14, 20, 25]
const PAYS := 100
const FRAMES := 3
const AFTER := ["\"THEY'RE STILL STOOD THERE. THEY'RE STILL DOING THE ACCOUNTS.\"", "\"THAT'S A DENT IN THEM. THAT'S ALL I ASK OF ANYBODY.\"", "\"LISTEN TO THAT. THAT'S A PENSION GOING IN THE SEA.\"", "\"THERE'S NOBODY LEFT IN THE OFFICE!\" You could hear that on Breezy."]

var show_: Array = []          # the ones who stand there when nobody's playing
var pins: Array = []
var ball: RigidBody3D
var frame := 0
var go := 0
var down := 0
var this_frame := 0
var rolling := false
var t := 0.0
var wait := 0.0
var all_down := 0


func build() -> void:
	deck(3.6, 15.6)
	for s in [-1.0, 1.0]:
		Toon.add(self, Toon.box(Vector3(0.10, 0.12, 8.0)), DARK, Vector3(1.62 * s, 0.05, -6.0))
	Toon.add(self, Toon.box(Vector3(3.3, 0.02, 0.10)), Color(0.93, 0.90, 0.82), Vector3(0, 0.012, -4.6))
	who("clinker", "wave", Vector3(-1.5, 0, 0.1), 0.4)
	Toon.add(self, Toon.box(Vector3(1.3, 0.9, 0.06)), DARK, Vector3(1.5, 1.75, 0.2))
	Toon.add(self, Toon.cyl(0.05, 0.06, 1.9, 6), DARK, Vector3(1.5, 0.9, 0.24))
	label("SKITTLES\nMIND YOUR FEET", Vector3(1.5, 1.78, 0.25), 0.0050, PARCH, 0.0)
	_stand_about()
	spot(Vector3(0, 0.6, 0.1), 1.8, "E  Set them up", ask)


static func places() -> Array:
	var out: Array = []
	for row in 4:
		for k in row + 1:
			out.append(Vector3((k - row * 0.5) * PIN, 0, FIRST - row * PIN * 0.88))
	return out


func _clerk(under: Node3D, at: Vector3, i: int) -> void:
	piece("wk_clerk", at, PI + 0.12 * sin(i * 5.0), 1.0, {14: [Color(0.90, 0.70, 0.56), Color(0.62, 0.42, 0.30), Color(0.94, 0.78, 0.66)][i % 3], 7: Color(0.58, 0.15, 0.14)}, under)


func _stand_about() -> void:
	for i in 10:
		var n := Node3D.new()
		add_child(n)
		_clerk(n, places()[i], i)
		show_.append(n)


func ask() -> void:
	main.open_dialog("Ma Clinker", ["\"THREE FRAMES. TWO BALLS EACH. GET BEHIND IT AND GIVE IT A SHOVE.\"", "\"IT GOES WHERE YOU'RE LOOKING. RUN AT IT IF YOU WANT TO HEAR SOMETHING. BEST SO FAR'S %d OF THIRTY.\"" % int(works.marks.get(id, 0.0))], ["Set them up", "Later"], func(c: int):
		if c == 0:
			begin())


func begin() -> void:
	works.game = self
	frame = 0
	down = 0
	all_down = 0
	_next_frame()


func _next_frame() -> void:
	frame += 1
	go = 1
	this_frame = 0
	_clear()
	for n in show_:
		n.visible = false
	for i in 10:
		var b := RigidBody3D.new()
		b.mass = 3.2
		b.collision_layer = 1
		b.collision_mask = 1
		b.can_sleep = true
		b.sleeping = true
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.205
		sh.height = 1.10
		cs.shape = sh
		b.add_child(cs)
		add_child(b)
		b.position = places()[i] + Vector3(0, 0.555, 0)
		_clerk(b, Vector3(0, -0.55, 0), i)
		b.set_meta("up", true)
		pins.append(b)
	_ball()
	main.hud.show_message("Frame %d" % frame, 1.2)


func _ball() -> void:
	if is_instance_valid(ball):
		ball.queue_free()
	ball = preload("res://scripts/skittle_ball.gd").new()
	ball.main = main
	ball.alley = self
	add_child(ball)
	ball.position = BALL
	ball.freeze = true
	rolling = false
	t = 0.0


func bowled(b: RigidBody3D, dir: Vector3, hard: float) -> void:
	if b != ball or rolling:
		return
	var run := maxf((main.player.velocity * Vector3(1, 0, 1)).dot(dir), 0.0)
	# It isn't quite round. The harder you go at it, the less round it is.
	var way := (dir * Vector3(1, 0, 1)).normalized().rotated(Vector3.UP, randf_range(-1.0, 1.0) * (0.010 + 0.005 * run))
	rolling = true
	t = 0.0
	ball.freeze = false
	ball.linear_velocity = way * (8.5 + run * 0.75) * minf(hard, 1.5)
	ball.angular_velocity = Vector3.UP.cross(way) * ball.linear_velocity.length() / 0.52
	main.play_sfx("boom")
	main.shake_camera(0.25)


func play(delta: float) -> void:
	var p: CharacterBody3D = main.player
	if p.global_position.distance_to(global_position) > 34.0:
		main.hud.toast("They've put the skittles away.", "quest", 3.0)
		stop()
		works.finish()
		return
	t += delta
	if wait > 0.0:
		wait -= delta
		if wait <= 0.0:
			_carry_on()
		return
	if not rolling:
		return
	var fell := 0
	for b in pins:
		if not b.get_meta("up"):
			continue
		if b.position.y < 0.2 or b.transform.basis.y.y < 0.72:
			b.set_meta("up", false)
			fell += 1
			main.play_sfx("clang")
	if fell > 0:
		down += fell
		this_frame += fell
		t = minf(t, 4.2)
	var out: bool = ball.position.y < -1.4 or ball.linear_velocity.length() < 0.25 and t > 1.0
	if ball.position.y < -0.8 and not ball.has_meta("wet"):
		ball.set_meta("wet", true)
		main.play_sfx("splash")
		main.spawn_burst(ball.global_position, Color(0.9, 0.97, 1.0), 30, 0.3)
	if (out and t > 2.4) or t > 8.0:
		_count()


func _count() -> void:
	rolling = false
	if this_frame >= 10:
		if go == 1:
			all_down += 1
			main.hud.show_card("NOBODY LEFT", "All ten, in one.", "%d so far" % down)
			main.play_sfx("win")
			main.sounds.at("cheer", global_position, 4.0, 90.0)
			go = 2
		else:
			main.hud.show_message("That's the lot of them. %d so far." % down, 2.0)
			main.play_sfx("chime")
	elif go == 1:
		main.hud.show_message("%s. %d still stood there." % ["%d down" % this_frame if this_frame > 0 else "Nobody so much as looked up", 10 - this_frame], 1.8)
	else:
		main.hud.show_message("%d in the frame. %d so far." % [this_frame, down], 1.8)
	wait = 1.4


func _carry_on() -> void:
	if go == 1:
		go = 2
		for b in pins:
			if not b.get_meta("up"):
				b.visible = false
				b.collision_layer = 0
				b.collision_mask = 0
				b.freeze = true
		_ball()
		return
	if frame < FRAMES:
		_next_frame()
		return
	var m := 0
	for k in 3:
		if down >= MARKS[k]:
			m = k + 1
	works.record(id, down)
	works.medal(self, m, AFTER[m], "%d of 30" % down, PAYS)
	stop()
	works.finish()


func _clear() -> void:
	for b in pins:
		if is_instance_valid(b):
			b.queue_free()
	pins = []


func stop() -> void:
	_clear()
	if is_instance_valid(ball):
		ball.queue_free()
	ball = null
	rolling = false
	wait = 0.0
	for n in show_:
		n.visible = true


func paint(ci: Control) -> void:
	if not rolling and wait <= 0.0:
		says(ci, "Q  Shove the ball, facing where it's going")


func line() -> String:
	return "Frame %d of %d      Ball %d      %d down" % [frame, FRAMES, go, down]
