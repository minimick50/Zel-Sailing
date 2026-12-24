extends Node3D
## Where the last trial's held: a floor twice the size, a long way out, with all sixteen stones stood
## round it. They aren't the trial any more. They're the jury.

const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const DressScript = preload("res://scripts/dress.gd")
const JudgeScript = preload("res://scripts/adjudicator.gd")
const Land = preload("res://scripts/land.gd")
const POS := Vector3(20, 0, 280)
const TOP := 1.30
const SIZE := 1.9
const R := 15.2                # as far out as there's floor
const STAND := 13.7            # where the jury stands
const PAINT := {0: Color(0.45, 0.46, 0.52), 1: Color(0.28, 0.30, 0.38), 2: Color(0.32, 0.46, 0.34), 5: Color(0.55, 0.92, 1.0, 1.6)}
const TINTS := [Color(1.0, 0.82, 0.40), Color(0.48, 0.76, 1.0), Color(1.0, 0.46, 0.36), Color(0.56, 1.0, 0.62), Color(0.86, 0.56, 1.0)]
const NOTES := [0.75, 0.891, 1.0, 1.122, 1.335]
const PURSE := 500

var main: Node
var trials: Node3D
var came_by := ""              # which stone you started from
var ground: Node3D
var judge: CharacterBody3D
var jury: Array = []
var up := 0.0
var t := 0.0
var best := 0.0                # quickest you've done it
var tune: Array = []
var at_ := 0
var hear := ""                 # show, answer
var beat := 0.0
var wet_t := 0.0
var going := false


class Juror:
	extends Node3D
	## One of the sixteen. It'll sing if it's asked, and it'll sing if it's hit.
	var court: Node3D
	var i := 0
	var say := -1              # which of the five notes it's got, or it's only here to listen
	var size := 1.2
	var lit := 0.0
	var deaf := 0.0
	var ring_: MeshInstance3D
	var lamp: OmniLight3D

	func hit(_dir: Vector3, _dmg: int) -> void:
		if deaf <= 0.0 and say >= 0:
			deaf = 0.35
			court.sung(self)

	func sing() -> void:
		lit = 1.0
		court.main.sounds.note("chime", global_position + Vector3.UP * 2.0, court.NOTES[say], 6.0)

	func _process(delta: float) -> void:
		deaf -= delta
		lit = maxf(lit - delta * 1.6, 0.0)
		var c: Color = court.TINTS[say] if say >= 0 else Color(0.5, 0.6, 0.7)
		var on: bool = say >= 0 and court.hear != ""
		ring_.visible = on
		if on:
			ring_.material_override.albedo_color = Color(c, 0.45 + 0.55 * lit)
			ring_.scale = Vector3.ONE * (1.0 + 0.35 * lit)
		lamp.light_color = c
		lamp.light_energy = (0.7 + 3.0 * lit) if on else 0.0
		lamp.visible = lamp.light_energy > 0.0


func open_now() -> bool:
	return trials.had.has("court")


func ask(id: String) -> void:
	var pages: Array = ["The new line's cut deeper than the others.\n\"THE LAST TRIAL. The entrant will be judged.\"", "\"By US,\" it says, smaller. Then, smaller still: \"By IT.\""]
	if trials.beaten:
		pages = ["THE LAST TRIAL\n\"By popular request, the ADJUDICATOR will hear the case again.\"\n(Your best is %s.)" % _clock(best)]
	main.open_dialog("", pages + ["Danger 7. There's nothing after this one. Eat something first."], ["Be judged", "Not today"], func(c: int):
		if c == 0:
			begin.call_deferred(id))


func _clock(s: float) -> String:
	return "%d:%02d" % [int(s) / 60, int(s) % 60]


func begin(id: String) -> void:
	trials._clear()
	came_by = id
	trials.on = "court"
	trials.phase = "court"
	going = true
	t = 0.0
	up = 0.0
	main.player.controls_enabled = false
	main.player.clear_buffers()
	if (main.boat.global_position - POS).length() < 24.0:
		main.boat.global_position = Land.afloat(POS + Vector3(30, 0, 0), 5.0)
	_build()
	main.play_sfx("thunder")
	main.hud.blackout(0.0, 0.5)


func _build() -> void:
	ground = Node3D.new()
	add_child(ground)
	ground.global_position = POS + Vector3(0, TOP - 7.0, 0)
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.collision_mask = 0
	ground.add_child(b)
	main._collider(b, Vector3(0, -1.5, 0), main._cyl_shape(8.35 * SIZE, 3.0))
	for i in 8:
		Beasts._scenery(ground, "isle", DressScript.BASE, "sw_wedge", Vector3.ZERO, i * TAU / 8.0, SIZE, PAINT)
	Beasts._scenery(ground, "isle", DressScript.BASE, "sw_boss", Vector3.ZERO, 0.0, SIZE, PAINT)
	Toon.add(ground, Toon.cyl(8.0 * SIZE, 7.2 * SIZE, 5.0, 40), PAINT[1], Vector3(0, -3.0, 0))
	jury.clear()
	for i in 16:
		var a := i * TAU / 16.0 + TAU / 32.0
		var j := Juror.new()
		j.court = self
		j.i = i
		j.say = i / 3 if i % 3 == 1 and i < 15 else -1
		ground.add_child(j)
		j.position = Vector3(sin(a), 0, cos(a)) * STAND
		j.rotation.y = a
		j.add_to_group("hittable")
		j.set_meta("hit_offset", 1.4)
		var c: Color = TINTS[j.say] if j.say >= 0 else Color(0.55, 0.75, 0.9)
		Beasts._scenery(j, "isle", DressScript.BASE, "sw_stone", Vector3.ZERO, 0.0, 0.96, {0: Color(0.54, 0.55, 0.59), 1: Color(0.33, 0.35, 0.42), 2: Color(0.32, 0.46, 0.34), 5: Color(c, 1.6 if j.say >= 0 else 0.5)})
		var medal: Dictionary = trials.LIST[i]
		var m := int(trials.best.get(medal.id, 0))
		if m > 0:
			Beasts._scenery(j, "isle", DressScript.BASE, "sw_medal", Vector3(0, 2.15, 0), 0.0, 1.1, {8: Color(trials.TINTS[m], 0.4), 7: Color(0.78, 0.24, 0.20), 9: Color(0.94, 0.90, 0.80)})
		j.ring_ = Toon.add(j, Toon.torus(0.36, 0.52, 28, 6), c, Vector3(0, 2.25, -0.34), Vector3(90, 0, 0))
		j.ring_.material_override = Toon.unshaded(Color(c, 0.6), true)
		j.ring_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		j.lamp = OmniLight3D.new()
		j.lamp.omni_range = 6.5
		j.lamp.position = Vector3(0, 2.2, -1.0)
		j.add_child(j.lamp)
		main._collider(b, j.position + Vector3(0, 1.4, 0), main._box_shape(Vector3(1.15, 2.8, 0.6)), Vector3(0, rad_to_deg(a), 0))
		jury.append(j)


func _physics_process(delta: float) -> void:
	if not going:
		return
	var p: CharacterBody3D = main.player
	if p.health <= 0 or main.in_cave or main.state == "title" or p.in_boat:
		if main.died_timer >= 0.0 and p.health <= 0 and main.died_timer > 0.3:
			return                      # let them see how it ended
		rest()
		return
	if up >= 1.0 and (p.global_position - POS).length() > 45.0:
		rest()                          # you've woken up somewhere else
		return
	if main.state != "play":
		return
	t += delta
	if up < 1.0:
		p.controls_enabled = false
		var was := up
		up = minf(up + delta / 3.4, 1.0)
		if was < 0.18 and up >= 0.18:
			main._teleport(POS + Vector3(0, 9.0, 0), 0.0)
			p.visible = false
			main.hud.flash(Color(0, 0, 0, 1), 0.6)
		if up >= 0.18:
			# You're stood on it when it comes up.
			ground.global_position.y = POS.y + lerpf(TOP - 7.0, TOP, smoothstep(0.18, 0.9, up))
			p.global_position = ground.global_position + Vector3(0, 0.05, 9.5)
			p.velocity = Vector3.ZERO
			p.visible = true
			main.cam_rig.yaw = 0.0
			p.facing = Vector3.FORWARD
			if fmod(t, 0.14) < delta:
				var a := randf() * TAU
				main.spawn_burst(POS + Vector3(cos(a) * 16.5, 0.2, sin(a) * 16.5), Color(0.9, 0.97, 1.0), 12, 0.35)
				main.shake_camera(0.12)
		if up >= 1.0:
			ground.global_position.y = POS.y + TOP
			p.controls_enabled = true
			_enter()
		return
	if p.swimming or p.global_position.y < -0.3:
		wet_t += delta
		if wet_t > 0.25:
			wet_t = 0.0
			_fish_out(p)
	else:
		wet_t = 0.0
	if hear != "":
		_hum(delta)


func _enter() -> void:
	t = 0.0
	judge = JudgeScript.new()
	judge.main = main
	judge.den = self
	judge.home = POS + Vector3(0, TOP, 0)
	judge.position = judge.home + Vector3(0, 0.05, -5.0)
	main.add_child(judge)
	main.hud.show_boss_card("The Adjudicator", "It has kept every score there's ever been.", "Danger %d" % main.might.danger_of(judge))


func _fish_out(p: CharacterBody3D) -> void:
	## Out of bounds. It's in the rules, and the rules are in the water.
	var away: Vector3 = (judge.global_position - POS) * Vector3(1, 0, 1) if is_instance_valid(judge) else Vector3.FORWARD
	away = -away.normalized() if away.length() > 0.5 else Vector3.BACK
	p.take_damage(2, -away, true)
	if p.health > 0:
		main._teleport(POS + away * 10.0 + Vector3.UP * (TOP + 0.2), main.cam_rig.yaw)
		p.invuln = 1.6
		main.play_sfx("splash")
		main.hitmarks.shout("OUT OF BOUNDS", p.global_position + Vector3.UP * 2.3)


# ---------------------------------------------------------------- the jury

func call_jury(n: int) -> void:
	tune.clear()
	for i in n:
		var k := randi() % 5
		if not tune.is_empty() and tune[-1] == k:
			k = (k + 1 + randi() % 3) % 5
		tune.append(k)
	hear = "show"
	at_ = 0
	beat = 1.0


func _juror(k: int) -> Juror:
	for j in jury:
		if j.say == k:
			return j
	return null


func _hum(delta: float) -> void:
	beat -= delta
	if hear == "show" and beat <= 0.0:
		if at_ < tune.size():
			_juror(tune[at_]).sing()
			at_ += 1
			beat = 0.62
		else:
			hear = "answer"
			at_ = 0
			beat = 9.0 + 3.2 * tune.size()
			main.hud.show_message("Your turn. Hit them in the same order.", 2.2)
	elif hear == "answer" and beat <= 0.0:
		_verdict(false)


func sung(j: Juror) -> void:
	if hear != "answer":
		return
	j.sing()
	if tune[at_] != j.say:
		_verdict(false)
		return
	at_ += 1
	main.spawn_burst(j.global_position + Vector3.UP * 2.2, TINTS[j.say], 14, 0.14)
	if at_ >= tune.size():
		_verdict(true)


func _verdict(good: bool) -> void:
	hear = ""
	if is_instance_valid(judge):
		judge.verdict(good)


func line() -> String:
	if hear == "show":
		return "Listen to the jury"
	if hear == "answer":
		return "Play it back  %d of %d      %d s" % [at_, tune.size(), int(ceil(beat))]
	return "The Last Trial      %s" % _clock(t) if is_instance_valid(judge) else "The Last Trial"


# ---------------------------------------------------------------- afterwards

func rest() -> void:
	## You've gone, one way or another. It all goes back down.
	going = false
	hear = ""
	if is_instance_valid(judge):
		judge.set_physics_process(false)      # or it'll put its name back up on the way out
		judge.queue_free()
	judge = null
	main.hud.set_boss("", 0.0)
	if is_instance_valid(ground):
		ground.queue_free()
	ground = null
	jury.clear()
	if trials.on == "court":
		trials.on = ""
		trials.phase = ""


func on_judged(_at: Vector3) -> void:
	var first: bool = not trials.beaten
	var quick: bool = best <= 0.0 or t < best
	if quick:
		best = t
	trials.beaten = true
	main.judge_beaten = true
	main.glass += PURSE if first else PURSE / 5
	main.play_sfx("pearl")
	if first:
		for h in ["Judge's Wig"]:
			if not main.hats_owned.has(h):
				main.hats_owned.append(h)
		main.open_dialog("The Adjudicator", ["IT IS THE FINDING OF THIS COURT.", "It looks at its slate for a long time. It rubs something out. It writes something else.\nIt turns it round. It says TEN.", "NOBODY HAS HAD A TEN. I DID NOT KNOW HOW TO DO THE ZERO.",
			"It takes off the wig. There's a much smaller wig underneath. It gives you the big one, and then it looks at the gavel, and gives you that as well.\nI HAVE BEEN DOING THIS FOR A VERY LONG TIME. I HAVE NEVER ONCE HAD A GO.",
			"(THE GAVEL is yours: slow, and it knocks things flat. JUDGE'S WIG: it's in your wardrobe. It's a bit big. +%d doubloons)" % PURSE], [], func(_c: int):
				main.might.give_arm("The Gavel")
				_away())
	else:
		main.open_dialog("The Adjudicator", ["ELEVEN.", "THAT IS NOT A SCORE. I WANTED TO SEE WHAT IT FELT LIKE.\n(%s%s. +%d doubloons)" % [_clock(t), ", your quickest" if quick else "", PURSE / 5]], [], func(_c: int): _away())
	main.save_game()


func _away() -> void:
	var id := came_by
	rest()
	main._teleport(trials.beside(id), trials.stones[id].yaw + PI)
	main.hud.flash(Color(0, 0, 0, 1), 0.7)
	main.save_game()
