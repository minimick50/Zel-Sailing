extends "res://scripts/work.gd"
## The Baths. Hot water, a wall, a step, and a toad. Get in, and hear what everybody's saying. Get out
## when you're done, and you go on being warm for a while.

const WARM := 420.0            # seconds of it, afterwards
const DONE_IN := 7.0
const TALK := [
	["Mr Singe", "\"I resigned in here. I just thought it, quite loud, and got further down.\""],
	["Pudding", "\"I come for my knees. My knees are the size of your head. It takes a while.\""],
	["Ines", "\"Nobody's to mention the volcano. It's relaxing if nobody mentions the volcano.\""],
	["Mr Singe", "\"They'll go for Lenswick next. They always go for whoever's just cleaned.\""],
	["Pudding", "\"If you get one of them near an edge, don't HIT him. You're wasting the edge.\""],
	["Ines", "\"The toad's not a spout, you know. He just turned up. We put the pipe through after.\""],
	["Mr Singe", "\"There's a second safe inside the safe. I'm not supposed to say that. I don't work there! There's a SECOND SAFE!\""],
	["Pudding", "\"I was thrown over a rail once. Lovely view. I'd do it again.\""],
	["Ines", "\"Rope won't burn if it's wet. Neither will you. That's most of what I know.\""],
	["Mr Singe", "\"I had nine pairs of shoes when I came here. I've got these.\"\n(He holds up his feet.)"],
	["Pudding", "\"The horn-blower's always the one stood nearest the table. He likes to feel he's in the office.\""],
	["Ines", "\"You've gone pink. That's correct.\""],
	["Pudding", "\"Somebody's foot's on my foot.\"\nNobody says anything."],
	["Mr Singe", "\"Do you know what I miss? Nothing. I've thought about it for a week.\""],
]

var t := 0.0
var next := 2.0
var said := 0
var hp := 0
var seat := Vector3(0.0, -0.34, -1.55)
var water: MeshInstance3D
var warm := false


func build() -> void:
	piece("wk_bath", Vector3.ZERO, 0.0, 1.0, {0: Color(0.44, 0.40, 0.42), 1: Color(0.24, 0.30, 0.33), 2: Color(0.44, 0.52, 0.28)})
	for i in 16:
		var a := i * TAU / 16.0
		solid(Vector3(1.05, 0.86, 0.62), Vector3(sin(a) * 2.45, 0.43, cos(a) * 2.45), a)
	solid(Vector3(1.7, 0.4, 1.0), Vector3(0, 0.12, -2.85))
	solid(Vector3(0.9, 0.9, 0.8), Vector3(0, 1.3, 2.42))
	water = MeshInstance3D.new()
	water.mesh = Toon.cyl(2.18, 2.18, 0.04, 40)
	water.material_override = Toon.unshaded(Color(0.26, 0.66, 0.70, 0.78), true)
	water.position.y = 0.60
	add_child(water)
	for q in [[Vector3(1.55, 0.0, 0.35), "ines"], [Vector3(-1.35, 0.0, 0.85), "ollie"], [Vector3(0.35, 0.0, 1.55), "pudding"]]:
		var f := who(q[1], "sit", q[0] + Vector3(0, -0.26, 0), atan2(q[0].x, q[0].z), {0: Color(0.80, 0.50, 0.38), 1: Color(0.18, 0.12, 0.10)} if q[1] == "ollie" else {})
		f.scale = Vector3.ONE * 0.92
	smoke(Vector3(0, 0.7, 0), Color(0.95, 0.96, 0.96, 0.30), 16, 1.6)
	smoke(Vector3(0.9, 0.7, -0.6), Color(0.95, 0.96, 0.96, 0.26), 10, 1.2)
	# What the toad's for.
	var fall := CPUParticles3D.new()
	fall.position = Vector3(0, 1.40, 1.92)
	fall.direction = Vector3(0, 0.1, -1)
	fall.spread = 4.0
	fall.initial_velocity_min = 1.2
	fall.initial_velocity_max = 1.5
	fall.gravity = Vector3(0, -9.0, 0)
	fall.amount = 26
	fall.lifetime = 0.42
	fall.mesh = Toon.sphere(0.045, 6, 4)
	fall.material_override = Toon.unshaded(Color(0.78, 0.96, 0.96))
	fall.visibility_range_end = 60.0
	add_child(fall)
	spot(Vector3(0, 0.7, -3.0), 1.9, "E  Get in", get_in)


func get_in() -> void:
	works.begin(self, "sat")
	t = 0.0
	next = 1.4
	said = randi() % TALK.size()
	warm = false
	hp = main.player.health
	main.play_sfx("splash")
	main.player.global_position = to_global(seat)
	main.player.facing = global_transform.basis * Vector3(0, 0, 1)
	main.hud.visible = true


func play(delta: float) -> void:
	t += delta
	var p: CharacterBody3D = main.player
	p.global_position = to_global(seat + Vector3(0, 0.02 * sin(t * 1.4), 0))
	var a := rotation.y + 1.05 + 0.25 * sin(t * 0.12)
	works.view(to_global(Vector3(0, 1.0, 0)) + Vector3(sin(a) * 4.4, 2.5, cos(a) * 4.4), to_global(Vector3(0, 0.85, 0.1)), delta, 50.0, 2.2)
	if fmod(t, 0.7) < delta and p.health < p.max_health:
		p.heal(1)
	next -= delta
	if next <= 0.0 and not warm or next <= 0.0 and t > DONE_IN + 2.0:
		next = 5.0
		var q: Array = TALK[said % TALK.size()]
		said += 1
		main.hud.show_message("%s: %s" % [q[0], q[1]], 4.6)
	if not warm and t > DONE_IN:
		warm = true
		works.kept["baths"] = {"left": WARM}
		main.play_sfx("heart")
		main.hud.toast("You're warm right through. It'll keep mending you for seven minutes.", "quest", 6.0)
	if t > 0.6 and ["interact", "jump", "roll", "move_back"].any(func(k): return Input.is_action_just_pressed(k)):
		works.finish(to_global(Vector3(0, 0.5, -3.5)), rotation.y)
		main.play_sfx("splash")
		main.save_game()


func paint(ci: Control) -> void:
	says(ci, "E  Get out")


func soak(delta: float) -> void:
	## Still warm.
	var left := float(works.note(id).get("left", 0.0))
	if left <= 0.0:
		return
	works.note(id)["left"] = left - delta
	if left - delta <= 0.0:
		main.hud.toast("You've cooled down. There's always the bath.", "quest", 4.0)
	var p: CharacterBody3D = main.player
	if fmod(left, 9.0) < delta and p.health > 0 and p.health < p.max_health:
		p.heal(1)
