extends "res://scripts/work.gd"
## The Skimming Stone. You get in the sling, somebody lets go of it, and you hit the sea. What you do
## about that is press Space just as you touch it, and then do it again.

const MARKS := [60.0, 95.0, 130.0]
const PAYS := 90
const PULL := 16.0
const SINKS := 7.0             # any slower than this and you're not a stone, you're a swimmer
const PIVOT := Vector3(0, 2.36, -2.6)
const ARM := 3.15
const AFTER := ["\"Plop,\" says everybody.", "A fair skim. There's a small stone on the beach that's looking at you differently.", "That went on for a while. There's a fish out there with a story.", "They've had to start a new line. There wasn't any more line."]

var phase := ""
var t := 0.0
var power := 0.0
var arm: Node3D
var way := Vector3.FORWARD
var from := Vector3.ZERO
var fast := 0.0
var rise := 0.0
var skips := 0
var tapped := -9.0             # when you last pressed it
var clock := 0.0
var gone := 0.0
var ring: MeshInstance3D
var shrink: MeshInstance3D
var after := 0.0


func build() -> void:
	deck(3.4, 6.2)
	piece("wk_sling", Vector3(0, 0, -2.6), 0.0, 1.0, {})
	arm = Node3D.new()
	arm.position = PIVOT
	add_child(arm)
	piece("wk_slingarm", Vector3.ZERO, 0.0, 1.0, {}, arm)
	arm.rotation.x = 0.60
	solid(Vector3(1.9, 0.5, 3.2), Vector3(0, 0.25, -2.6))
	for s in [-1.0, 1.0]:
		solid(Vector3(0.25, 2.4, 0.5), Vector3(0.7 * s, 1.2, -2.6))
	for d in [25, 50, 75, 100, 125]:
		# Something to go past.
		var b := Node3D.new()
		add_child(b)
		b.position = Vector3(5.0, -position.y, -float(d) - 5.0)
		Toon.add(b, Toon.cyl(0.55, 0.42, 0.7, 12), Color(0.80, 0.24, 0.20) if d % 50 == 0 else Color(0.95, 0.78, 0.34), Vector3(0, 0.1, 0))
		Toon.add(b, Toon.cyl(0.05, 0.06, 1.9, 6), DARK, Vector3(0, 1.2, 0))
		var l := Label3D.new()
		l.text = str(d)
		l.font_size = 64
		l.pixel_size = 0.016
		l.outline_size = 14
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position.y = 2.6
		b.add_child(l)
	for k in 2:
		var r := Toon.add(self, Toon.torus(0.90, 1.0, 28, 6), Color(1.0, 0.95, 0.7) if k == 0 else Color(1.0, 0.70, 0.30))
		r.material_override = Toon.unshaded(Color(1.0, 0.96, 0.78) if k == 0 else Color(1.0, 0.66, 0.26))
		r.top_level = true
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.visible = false
		if k == 0:
			ring = r
		else:
			shrink = r
	who("tamsin", "lookout", Vector3(-1.3, 0, 0.2), 0.3)
	label("YOU ARE THE STONE", Vector3(0, 3.25, -0.6), 0.0055, PARCH, 0.0)
	Toon.add(self, Toon.box(Vector3(2.9, 0.44, 0.06)), DARK, Vector3(0, 3.25, -0.64))
	for s in [-1.0, 1.0]:
		Toon.add(self, Toon.cyl(0.04, 0.05, 3.2, 6), DARK, Vector3(1.35 * s, 1.6, -0.66))
	spot(Vector3(0, 0.6, 0.3), 1.9, "E  Get in the sling", ask)


func ask() -> void:
	var b := float(works.marks.get(id, 0.0))
	main.open_dialog("", ["(There's a cushion. There's a rope going back over your shoulder, and somebody on the end of it.)", "\"When it lets go, it lets go. Press Space just as you touch the water and you'll skip. Leave it late and you'll sink. Your best's %s.\"" % ("nothing yet" if b <= 0.0 else "%d metres" % int(b))], ["Let go of it", "Climb out"], func(c: int):
		if c == 0:
			begin.call_deferred())


func begin() -> void:
	works.begin(self, "sat")
	phase = "wind"
	t = 0.0
	skips = 0
	tapped = -9.0
	way = (global_transform.basis * Vector3(0, 0, -1)).normalized()


func _seat() -> Vector3:
	return arm.to_global(Vector3(0, 0.10, ARM))


func play(delta: float) -> void:
	t += delta
	clock += delta
	var p: CharacterBody3D = main.player
	p.facing = way
	var press := Input.is_action_just_pressed("jump")
	match phase:
		"wind":
			power = 0.5 - 0.5 * cos(t * 3.4)
			arm.rotation.x = 0.60 + 0.05 * power
			p.global_position = _seat() - Vector3(0, 0.45, 0)
			works.view(to_global(Vector3(4.2, 3.4, 3.6)), to_global(Vector3(0, 1.8, -4.0)), delta, 60.0, 4.0)
			if press and t > 0.4:
				phase = "fling"
				t = 0.0
				main.play_sfx("whip")
		"fling":
			var u := clampf(t / 0.34, 0.0, 1.0)
			arm.rotation.x = lerpf(0.62, -2.15, u * u)
			p.global_position = _seat() - Vector3(0, 0.45, 0)
			works.view(to_global(Vector3(4.2, 3.4, 3.6)), p.global_position, delta, 62.0, 6.0)
			if u >= 1.0:
				phase = "air"
				p.posed = "flat"
				from = p.global_position
				fast = 22.0 + 12.0 * power
				rise = 3.4
				gone = 0.0
				main.play_sfx("swing")
				main.shake_camera(0.3)
				_ahead()
		"air":
			if press:
				tapped = clock
			_fly(delta, p)
		"done":
			p.global_position = p.global_position.move_toward(p.global_position + way, fast * delta)
			var h: float = main.wave_height(p.global_position.x, p.global_position.z)
			p.global_position.y = lerpf(p.global_position.y, h - 1.15, clampf(delta * 5.0, 0.0, 1.0))
			fast = move_toward(fast, 0.0, 14.0 * delta)
			works.view(p.global_position - way * 6.0 + Vector3(0, 3.0, 0), p.global_position + Vector3.UP, delta, 56.0, 3.0)
			if t > after:
				_again()
	arm_back(delta)


func arm_back(delta: float) -> void:
	if phase in ["air", "done"]:
		arm.rotation.x = lerpf(arm.rotation.x, 0.60, clampf(delta * 1.2, 0.0, 1.0))


func _surface(at: Vector3) -> float:
	return main.wave_height(at.x, at.z) + 0.10


func _fly(delta: float, p: CharacterBody3D) -> void:
	rise -= PULL * delta
	var at := p.global_position + way * fast * delta + Vector3.UP * rise * delta
	gone += fast * delta
	p.tumble = sin(clock * 6.0) * 0.10 - rise * 0.02
	var side := way.cross(Vector3.UP)
	var land := main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p.global_position + Vector3.UP * 0.6, at + way * 0.8 + Vector3.UP * 0.6, 1)) as Dictionary
	p.global_position = at
	works.view(at - way * 7.5 + side * 2.6 + Vector3.UP * (3.0 + 0.10 * maxf(at.y, 0.0)), at + way * 6.0, delta, 66.0, 9.0)
	if not land.is_empty():
		main.hitmarks.shout("OW", at + Vector3.UP)
		main.play_sfx("hurt")
		_sink(p)
		return
	if at.y <= _surface(at) and rise < 0.0:
		_touch(p)


func _touch(p: CharacterBody3D) -> void:
	var off := clock - tapped
	var good := off < 0.17
	p.global_position.y = _surface(p.global_position)
	main.spawn_burst(p.global_position, Color(0.9, 0.97, 1.0), 14 + int(fast * 0.6), 0.2)
	main.play_sfx("splash")
	if good:
		skips += 1
		var spot_on := off < 0.075
		fast = fast * (0.96 if spot_on else 0.91) - 1.4
		main.hitmarks.shout("LOVELY" if spot_on else "SKIP", p.global_position + Vector3.UP * 0.8)
		main.play_sfx("chime" if spot_on else "pop")
		FX.shock_ring(main, p.global_position, 0.7)
	else:
		fast = fast * 0.60 - 1.0
		if off < 0.6:
			main.hitmarks.shout("EARLY", p.global_position + Vector3.UP * 0.8)
	if fast < SINKS:
		_sink(p)
		return
	rise = 1.6 + fast * 0.11
	tapped = -9.0
	_ahead()


func _ahead() -> void:
	## Where you'll come down, near enough.
	var at: Vector3 = main.player.global_position
	var secs := (rise + sqrt(maxf(rise * rise + 2.0 * PULL * maxf(at.y, 0.0), 0.01))) / PULL
	var to := at + way * fast * secs
	to.y = 0.0
	ring.global_position = to
	shrink.set_meta("secs", secs)
	shrink.set_meta("at", clock)
	ring.visible = true
	shrink.visible = true


func _process(_delta: float) -> void:
	if phase != "air":
		if ring != null and ring.visible:
			ring.visible = false
			shrink.visible = false
		return
	var left := 1.0 - (clock - float(shrink.get_meta("at"))) / float(shrink.get_meta("secs"))
	ring.global_position.y = _surface(ring.global_position) + 0.05
	shrink.global_position = ring.global_position
	shrink.scale = Vector3.ONE * (1.0 + 2.6 * clampf(left, 0.0, 1.0))


func _sink(p: CharacterBody3D) -> void:
	phase = "done"
	t = 0.0
	p.posed = ""
	p.tumble = 0.0
	main.play_sfx("glug")
	var m := 0
	for k in 3:
		if gone >= MARKS[k]:
			m = k + 1
	var new: bool = works.record(id, gone)
	var was := int(works.best.get(id, 0))
	after = 3.6 if m > was else 2.2
	works.medal(self, m, AFTER[m], "%d metres, %d skips%s" % [int(gone), skips, ".  Your best" if new and skips > 0 else ""], PAYS)


func _again() -> void:
	phase = "ask"
	main.open_dialog("", ["(Somebody rows out, gets you by the collar, and rows back.)"], ["Again", "That'll do"], func(c: int):
		main.hud.flash(Color(0, 0, 0, 1), 0.4)
		if c == 0 and works.game == self:
			begin()
		else:
			works.finish(to_global(Vector3(0, 0.3, 0.6)), rotation.y))


func stop() -> void:
	phase = ""


func paint(ci: Control) -> void:
	match phase:
		"wind":
			gauge(ci, power, Vector2(0.90, 1.0), "How hard?")
			says(ci, "Space  Let go")
		"air":
			var words := "%d m" % int(gone)
			Kit.text(ci, Vector2(0, 96), words, 44, PARCH, HORIZONTAL_ALIGNMENT_CENTER, ci.size.x)
			if skips < 2:
				says(ci, "Space  as you touch the water")


func line() -> String:
	return "%d skips" % skips if phase == "air" else "The Skimming Stone"
