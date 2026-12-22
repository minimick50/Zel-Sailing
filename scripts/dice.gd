extends Node3D
## Hook, Line and Sinker: a dice game against Bo, an otter of few words. Roll and
## add, stop when you dare; roll a one (a sinker) and your count drowns.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")

const PIPS := {1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]], 4: [[-1, -1], [-1, 1], [1, -1], [1, 1]], 5: [[-1, -1], [-1, 1], [0, 0], [1, -1], [1, 1]], 6: [[-1, -1], [-1, 0], [-1, 1], [1, -1], [1, 0], [1, 1]]}
const FACES := {1: Vector3.UP, 6: Vector3.DOWN, 2: Vector3.RIGHT, 5: Vector3.LEFT, 3: Vector3.BACK, 4: Vector3.FORWARD}
const STAKES := [10, 25, 60]
const GOAL := 3
const BO := "Bo"

var main: Node
var t := 0.0
var rig: Node3D
var otter: Node3D
var die: Node3D
var stake := 0
var mine := 0
var his := 0
var mood := 0.0
var toss := 0.0
var tapping := 0.0
var roll_from := Basis.IDENTITY
var roll_to := Basis.IDENTITY
var roll_t := 1.0
var cheat: Array = []
var seated := false
var cam_was := 9.0


func _ready() -> void:
	# An upturned barrel for a table, crates to sit on.
	Toon.add(self, Toon.model("barrel_body"), Color(0.5, 0.35, 0.22), Vector3(0, 0.42, 0), Vector3.ZERO, Vector3(1.05, 0.84, 1.05))
	Toon.add(self, Toon.model("barrel_hoops"), Color(0.3, 0.28, 0.28), Vector3(0, 0.42, 0), Vector3.ZERO, Vector3(1.05, 0.84, 1.05), false)
	Toon.add(self, Toon.cyl(0.66, 0.66, 0.07, 24), Color(0.62, 0.46, 0.30), Vector3(0, 0.88, 0), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(self, Toon.cyl(0.52, 0.52, 0.012, 24), Color(0.16, 0.36, 0.30), Vector3(0, 0.922, 0), Vector3.ZERO, Vector3.ONE, false)
	Toon.add(self, Toon.model("crate_frame"), Color(0.62, 0.46, 0.30), Vector3(0, 0.36, -1.05), Vector3.ZERO, Vector3.ONE * 0.64)
	Toon.add(self, Toon.model("crate_frame"), Color(0.55, 0.40, 0.26), Vector3(0, 0.30, 1.15), Vector3(0, 14, 0), Vector3.ONE * 0.54)
	for q in [Vector3(-0.40, 0.95, -0.22), Vector3(-0.43, 0.965, -0.12), Vector3(-0.36, 0.95, -0.10)]:
		Toon.add(self, Toon.model("coin"), Color(0.98, 0.76, 0.28), q, Vector3(90, 0, 0), Vector3.ONE * 0.07, false)
	otter = Node3D.new()
	otter.position = Vector3(0, 0.74, -1.02)
	otter.rotation.y = PI
	add_child(otter)
	rig = Beasts.make(otter, "otter")
	rig.scale = Vector3.ONE * 1.02
	die = Node3D.new()
	die.position = Vector3(0.05, 1.03, 0.05)
	add_child(die)
	Toon.add(die, Toon.box(Vector3.ONE * 0.2), Color(0.95, 0.91, 0.80), Vector3.ZERO, Vector3.ZERO, Vector3.ONE, false)
	for n in FACES:
		var up: Vector3 = FACES[n]
		var a := Vector3(up.y, up.z, up.x)
		var b := up.cross(a)
		for p in PIPS[n]:
			var pip := Toon.add(die, Toon.cyl(0.022, 0.022, 0.006, 8), Color(0.75, 0.16, 0.14) if n == 1 else Color(0.12, 0.10, 0.12), up * 0.101 + a * 0.055 * p[0] + b * 0.055 * p[1], Vector3.ZERO, Vector3.ONE, false)
			pip.basis = Basis(a, up, b)
	main.add_interactable(global_position + Vector3(0, 0.5, 0.9), 2.6, "E  Sit down with Bo", sit)


func _process(delta: float) -> void:
	t += delta
	if main.player.global_position.distance_to(global_position) > 45.0:
		return
	if seated:
		# A view across the table while the game's on.
		main.cam_rig.yaw = lerp_angle(main.cam_rig.yaw, rotation.y + 1.05, clampf(4.0 * delta, 0.0, 1.0))
		main.cam_rig.pitch = lerpf(main.cam_rig.pitch, -0.42, clampf(4.0 * delta, 0.0, 1.0))
		main.cam_rig.distance = lerpf(main.cam_rig.distance, 4.6, clampf(4.0 * delta, 0.0, 1.0))
		if main.state != "dialog":
			seated = false
			main.cam_rig.distance = cam_was
	mood = move_toward(mood, 0.0, delta * 0.35)
	toss = maxf(toss - delta, 0.0)
	tapping = maxf(tapping - delta, 0.0)
	if roll_t < 1.0:
		roll_t = minf(roll_t + delta / 0.65, 1.0)
		var k := 1.0 - pow(1.0 - roll_t, 2.0)
		die.position = Vector3(0.05 + 0.30 * (1.0 - k), 1.03 + absf(sin(k * PI * 2.5)) * 0.42 * (1.0 - k), 0.05 + 0.25 * (1.0 - k))
		die.basis = roll_from.slerp(roll_to, k).orthonormalized() * Basis.from_euler(Vector3(11.0, 7.0, 0.0) * (1.0 - k))
	var glee := maxf(mood, 0.0)
	var gloom := maxf(-mood, 0.0)
	rig.joint("body").rotation = Vector3(0.03 * sin(t * 1.4) - 0.16 * gloom, 0, 0.10 * sin(t * 9.0) * glee)
	rig.joint("head").rotation = Vector3(-0.10 + 0.04 * sin(t * 1.1) - 0.35 * gloom + 0.2 * glee, 0.22 * sin(t * 0.6) * (1.0 - glee), 0.10 * sin(t * 0.8) + 0.15 * sin(t * 9.0) * glee)
	var sw := sin(clampf(toss / 0.5, 0.0, 1.0) * PI)
	rig.joint("arm_r").rotation = Vector3(0.35 * sw + 1.6 * glee * (0.7 + 0.3 * sin(t * 12.0)), 0, 0.4 * glee)
	rig.joint("arm_l").rotation = Vector3(0.12 * maxf(sin(t * 10.0), 0.0) * (1.0 if tapping > 0.0 else 0.0) + 1.6 * glee * (0.7 - 0.3 * sin(t * 12.0)), 0, -0.4 * glee)
	rig.joint("tail").rotation.y = 0.35 * sin(t * (1.6 + 5.0 * glee))
	rig.pose()


func sit() -> void:
	if not seated:
		seated = true
		cam_was = main.cam_rig.distance
	main.player.global_position = Vector3(global_position.x, main.player.global_position.y, global_position.z) + Vector3(0, 0, 1.75)
	main.player.facing = Vector3(0, 0, -1)
	var opts: Array = []
	for s in STAKES:
		opts.append("Play for %d doubloons" % s)
	opts.append("How does this work?")
	opts.append("Not today")
	var line := "The otter looks you over, pushes his hat back and taps the dice."
	if main.dice_wins >= GOAL:
		line = "Bo touches the brim of his hat and slides the dice across."
	main.open_dialog(BO, [line], opts, func(c):
		if c == STAKES.size():
			main.open_dialog(BO, ["(There's a rules card nailed to the barrel.) \"HOOK, LINE AND SINKER. Roll the die and add it up. Stop whenever you like. Roll a ONE and your whole count sinks to nothing.\"",
				"\"Then the otter rolls. Highest count takes the pot. The otter does not give credit.\""], [], func(_x): sit())
		elif c < STAKES.size():
			_start(STAKES[c]))


func _start(s: int) -> void:
	if main.glass < s:
		main.open_dialog(BO, ["Bo turns out his own pocket, looks at yours, and shakes his head sadly."])
		return
	main.glass -= s
	stake = s
	mine = 0
	his = 0
	main.play_sfx("tick")
	_roll_mine()


func _roll() -> int:
	var n: int = cheat.pop_front() if not cheat.is_empty() else randi_range(1, 6)
	roll_from = Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU))
	var up: Vector3 = FACES[n]
	var b := Basis.IDENTITY
	if up == Vector3.DOWN:
		b = Basis(Vector3.RIGHT, PI)
	elif up != Vector3.UP:
		b = Basis(up.cross(Vector3.UP).normalized(), PI * 0.5)
	roll_to = Basis(Vector3.UP, randf_range(-0.4, 0.4)) * b
	roll_t = 0.0
	main.play_sfx("clang" if n == 1 else "tick")
	return n


func _roll_mine() -> void:
	var n := _roll()
	tapping = 2.0
	if n == 1:
		mine = 0
		mood = 0.8
		main.open_dialog(BO, ["A ONE. Sinker! Your count goes to the bottom.\nBo drums on the table."], [], func(_c): _bo_turn())
		return
	mine += n
	main.open_dialog(BO, ["You roll a %d. That makes %d." % [n, mine]], ["Roll again", "Stop at %d" % mine], func(c):
		if c == 0:
			_roll_mine()
		else:
			_bo_turn())


func _bo_turn() -> void:
	## Bo keeps rolling until he beats you, but he gets nervous past fifteen or so.
	his = 0
	var said: Array = []
	var goal := maxi(mine + 1, 6) if mine > 0 else 2
	var nerve := 15 + randi() % 7
	while his < goal:
		if his >= nerve and his > 0 and mine > his + 6:
			break
		var n := _roll()
		toss = 0.5
		if n == 1:
			his = 0
			said.append("ONE")
			break
		his += n
		said.append(str(n))
	var tale := "Bo rolls: %s." % ", ".join(said)
	if said[-1] == "ONE":
		tale += "\nSinker! His whiskers droop."
	else:
		tale += "\nHe stops at %d." % his
	var end := ""
	if his > mine:
		mood = 1.0
		end = "Bo sweeps up the pot and pats your hand."
		main.play_sfx("hurt")
	elif his == mine:
		main.glass += stake
		end = "All square. Bo pushes your %d doubloons back." % stake
	else:
		mood = -1.0
		main.glass += stake * 2
		main.dice_wins += 1
		end = "You win! %d doubloons slide across the table." % (stake * 2)
		main.play_sfx("pearl")
	main.save_game()
	main.open_dialog(BO, [tale, end], ["Another round", "Enough for now"], func(c):
		if main.dice_wins >= GOAL and not main.hats_owned.has("Bo's Bowler"):
			_give_hat()
		elif c == 0:
			sit())


func _give_hat() -> void:
	main.hats_owned.append("Bo's Bowler")
	main.hat = "Bo's Bowler"
	main.apply_hat()
	main.play_sfx("heart")
	main.save_game()
	main.open_dialog(BO, ["Bo holds up a paw. He reaches under the table, rummages, and sets something on your head.",
		"You got BO'S BOWLER! He nods, as one gentleman to another. (Change hats at Pell's shop.)"])
