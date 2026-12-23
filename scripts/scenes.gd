extends CanvasLayer
## The bits where you put the controller down. Each plays once, any button gets on with it, and there's
## a setting for people who'd rather not.
## A shot: t (seconds), from, to, look, look2, and any of: say, who, title, line, fov, tod, rain, dip, do, each, talk.

const Kit = preload("res://scripts/hud_kit.gd")
const Land = preload("res://scripts/land.gd")
const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Fighter = preload("res://scripts/fighter.gd")
const DressScript = preload("res://scripts/dress.gd")
const Lore = preload("res://scripts/isle_lore.gd")
const PickupScript = preload("res://scripts/pickup.gd")
const CABIN := Vector3(-1700, 240, -1900)
const DIP := 0.40
const NO_ARRIVAL := ["Home Isle", "The Lodger", "Storm Isle", "The Kettle"]

var main: Node
var enabled := OS.has_feature("template")     # the tests have things to be getting on with
var on := false
var shots: Array = []
var shot := 0
var t := 0.0
var cam: Camera3D
var was: Camera3D
var after := Callable()
var board: Control
var waiting: Array = []        # scenes that are due as soon as it's quiet
var calm := 0.0
var rest := 0.0
var kept := {}
var cabin: Node3D
var cast := {}
var props: Array = []
var bolt := 0.0
var look_t := 1.0


func _ready() -> void:
	layer = 45
	process_priority = 20      # after everybody's struck their pose
	board = Control.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.draw.connect(_draw_board)
	add_child(board)
	visible = false


func wanted() -> bool:
	return enabled and float(main.settings.get("scenes", 1.0)) > 0.5


func quiet_moment() -> bool:
	var p: Node3D = main.player
	return main.state == "play" and not get_tree().paused and p.health > 0 and main.hud.boss_name == "" and main.race_state == "" and main.died_timer < 0.0 and p.cart == null and not p.riding \
		and not main.in_cave and not main.sea_fight() and main.raid_state != "on" and not main.theatre.on and (p.is_on_floor() or p.in_boat) and main.lock_target == null and not main.entrance.on and not main.sendoff.on \
		and (main.gallery == null or main.gallery.state == "") and not main.mainland.rent.on and (main.regatta.state == "" or main.regatta.state == "idle") and main.airship.phase != "raid"


func later(id: String) -> void:
	## Play it when there's a minute.
	if not waiting.has(id) and not main.might.lessons.has("scene_" + id):
		waiting.append(id)


func _process(delta: float) -> void:
	if main.player == null or main.cam_rig == null:
		return
	if on:
		_play(delta)
		return
	rest = maxf(rest - delta, 0.0)
	look_t -= delta
	if look_t <= 0.0 and main.state == "play":
		look_t = 1.0
		_what_has_happened()
	if waiting.is_empty():
		calm = 0.0
		return
	if not wanted():
		waiting.clear()
		return
	calm = calm + delta if quiet_moment() else 0.0
	if calm > 1.2 and rest <= 0.0:
		var id: String = waiting.pop_front()
		if main.might.told("scene_" + id):
			calm = 0.0
			call("_scene_" + id)


func _what_has_happened() -> void:
	var since := {"meanwhile2": main.fort_freed, "meanwhile3": main.flagship_beaten, "meanwhile4": main.loft_beaten, "meanwhile5": main.boss_defeated and main.credits_shown}
	if main.might.told("scenes_begun"):
		# Whatever was over and done with before there were any of these stays that way.
		for id in since:
			if since[id]:
				main.might.told("scene_" + id)
		if main.pearls > 0:
			for i in main.pearls:
				main.might.told("scene_stone%d" % (i + 1))
			main.might.told("scene_meanwhile1")
		return
	for id in since:
		if since[id]:
			later(id)


# ---------------------------------------------------------------- the machinery

func play(list: Array, done := Callable()) -> void:
	shots = list
	after = done
	on = true
	visible = true
	shot = 0
	t = 0.0
	bolt = 0.0
	was = get_viewport().get_camera_3d()
	kept = {"tod": main.tod, "rain": main.rain, "rain_target": main.rain_target, "speed": main.boat.speed}
	main.state = "opening"
	main.hud.visible = false
	main.player.controls_enabled = false
	main.player.clear_buffers()
	main.player.velocity = Vector3(0, minf(main.player.velocity.y, 0.0), 0)
	main.boat.set_physics_process(false)
	main.boat.speed = 0.0
	main.cam_rig.set_process(false)
	cam = Camera3D.new()
	cam.far = 1500.0
	main.add_child(cam)
	cam.global_transform = was.global_transform
	cam.make_current()
	_cut()


func _cut() -> void:
	var s: Dictionary = shots[shot]
	t = 0.0
	if s.has("tod"):
		main.tod = s.tod if s.tod >= 0.0 else kept.tod
	if s.has("rain"):
		main.rain = s.rain
		main.rain_target = s.rain
	if s.has("do"):
		s.do.call()
	if s.has("say"):
		main.sounds.speak(s.get("who", ""), s.say)
	_aim(0.0)


func _aim(k: float) -> void:
	var s: Dictionary = shots[shot]
	if not s.has("from"):
		return
	var e := k if s.get("even", false) else smoothstep(0.0, 1.0, k) * 0.35 + k * 0.65
	var eye: Vector3 = (s.from as Vector3).lerp(s.get("to", s.from), e)
	var at: Vector3 = (s.look as Vector3).lerp(s.get("look2", s.look), e)
	if eye.distance_to(at) > 0.05:
		cam.global_transform = Transform3D(Basis.IDENTITY, eye).looking_at(at, Vector3.UP)
	cam.fov = lerpf(s.get("fov", 55.0), s.get("fov2", s.get("fov", 55.0)), e)
	# The sea and the sky go by where the camera is.
	main.cam_rig.global_position = cam.global_position


func _play(delta: float) -> void:
	t += delta
	bolt = maxf(bolt - delta * 3.4, 0.0)
	main.player.invuln = maxf(main.player.invuln, 1.0)
	main.player.visual.visible = true
	# Nothing's in the way of anybody. Leave the scenery alone.
	RenderingServer.global_shader_parameter_set("player_pos", cam.global_position - Vector3.UP)
	board.queue_redraw()
	var s: Dictionary = shots[shot]
	if t > 0.3 and ["roll", "pause"].any(func(a): return InputMap.has_action(a) and Input.is_action_just_pressed(a)):
		_end()
		return
	var on_with_it: bool = t > 0.3 and ["attack", "jump", "interact", "ui_accept"].any(func(a): return InputMap.has_action(a) and Input.is_action_just_pressed(a))
	if t >= s.t or on_with_it:
		shot += 1
		if shot >= shots.size():
			_end()
			return
		_cut()
		s = shots[shot]
	_aim(clampf(t / s.t, 0.0, 1.0))
	if s.has("each"):
		s.each.call(t, delta)
	if s.has("flash"):
		for at in s.flash:
			if t >= at and t - delta < at:
				bolt = 0.8
				main.play_sfx("thunder")
	for who in cast:
		_act(who, s, delta)


func _end() -> void:
	on = false
	visible = false
	rest = 25.0
	calm = 0.0
	main.tod = kept.tod
	main.rain = kept.rain
	main.rain_target = kept.rain_target
	main.sounds.words = 0
	main.boat.set_physics_process(true)
	main.boat.speed = kept.speed
	main.cam_rig.set_process(true)
	main.cam_rig.snap()
	main.cam_rig.cam.make_current()
	cam.queue_free()
	cam = null
	for p in props:
		if is_instance_valid(p):
			p.queue_free()
	props.clear()
	cast.clear()
	if is_instance_valid(cabin):
		cabin.queue_free()
		cabin = null
	main.hud.visible = true
	main.state = "play"
	main.player.controls_enabled = true
	main.player.input_lock = 0.3
	main.player.clear_buffers()
	shots = []
	if after.is_valid():
		var f := after
		after = Callable()
		f.call()


func _draw_board() -> void:
	if not on:
		return
	var z := board.get_viewport_rect().size
	var s: Dictionary = shots[shot]
	var whole: float = s.t
	var first := shot == 0
	var final := shot == shots.size() - 1
	var dark := 0.0
	if first or s.get("dip", false):
		dark = 1.0 - smoothstep(0.0, DIP, t)
	if final or shots[shot + 1].get("dip", false):
		dark = maxf(dark, smoothstep(whole - DIP, whole, t))
	if dark > 0.0:
		board.draw_rect(Rect2(Vector2.ZERO, z), Color(0.01, 0.01, 0.03, dark))
	if bolt > 0.0:
		board.draw_rect(Rect2(Vector2.ZERO, z), Color(0.86, 0.91, 1.0, bolt * 0.62))
	var bar := z.y * 0.095
	var low := z.y * 0.175       # room underneath for what's being said
	board.draw_rect(Rect2(0, 0, z.x, bar), Color(0.01, 0.01, 0.03))
	board.draw_rect(Rect2(0, z.y - low, z.x, low), Color(0.01, 0.01, 0.03))
	var a := smoothstep(0.15, 0.6, t) * (1.0 - smoothstep(whole - 0.5, whole - 0.1, t))
	if s.has("title"):
		var y := z.y * 0.70
		Kit.text(board, Vector2(z.x * 0.07, y), s.title, 78, Color(1.0, 0.86, 0.48, a), HORIZONTAL_ALIGNMENT_LEFT, z.x * 0.86, Kit.TITLE, 14)
		Kit.text(board, Vector2(z.x * 0.073, y + 44), s.get("line", ""), 27, Color(0.98, 0.95, 0.88, a), HORIZONTAL_ALIGNMENT_LEFT, z.x * 0.86, Kit.BODY, 8)
	if s.has("top"):
		Kit.text(board, Vector2(0, bar + 44), s.top, 30, Color(1.0, 0.86, 0.48, a), HORIZONTAL_ALIGNMENT_CENTER, z.x, Kit.TITLE, 10)
	if s.has("say"):
		var y := z.y * 0.915
		var big := 30
		while big > 18 and Kit.width(s.say, big, Kit.BODY) > z.x * 0.92:
			big -= 1
		if s.get("who", "") != "":
			y = z.y * 0.930
			Kit.text(board, Vector2(0, y - 36), s.who, 28, Color(1.0, 0.83, 0.42, a), HORIZONTAL_ALIGNMENT_CENTER, z.x, Kit.TITLE)
		Kit.text(board, Vector2(0, y), s.say, big, Color(0.98, 0.95, 0.88, a), HORIZONTAL_ALIGNMENT_CENTER, z.x, Kit.BODY)
	if shot == 0 and whole > 3.0:
		Kit.text(board, Vector2(0, z.y - 12.0), "any button to get on with it" if shots.size() == 1 else "any button for the next bit,  roll to skip", 16, Color(1, 1, 1, 0.45 * smoothstep(0.8, 1.6, t)), HORIZONTAL_ALIGNMENT_RIGHT, z.x - 26.0, Kit.PLAIN)


# ---------------------------------------------------------------- coming to a place for the first time

func arrive(isl: Dictionary, note: String) -> bool:
	## True if it's seen to the name of the place, so that nobody else has to.
	if not wanted() or not quiet_moment() or isl.name in NO_ARRIVAL or rest > 0.0:
		return false
	if get_tree().get_nodes_in_group("enemies").any(func(e): return e.global_position.distance_to(main.player.global_position) < 11.0):
		return false
	var p: Vector3 = main.player.global_position
	var c: Vector3 = isl.pos
	var high := 4.0
	var land: Dictionary = isl.get("land", {})
	if not land.is_empty():
		for i in range(-8, 9, 2):
			for k in range(-8, 9, 2):
				high = maxf(high, Land.y_at(land, i * isl.r * 0.14, k * isl.r * 0.14))
	var out := ((p - c) * Vector3(1, 0, 1)).normalized()
	if out.length() < 0.5:
		out = Vector3.BACK
	var side := 1.0 if hash(isl.name) % 2 == 0 else -1.0
	var a := out.rotated(Vector3.UP, 0.75 * side)
	var b := out.rotated(Vector3.UP, 0.15 * side)
	var far_a := Land.reach(isl, c + a * 50.0) + 24.0
	var far_b := Land.reach(isl, c + b * 50.0) + 15.0
	var up := clampf(high * 0.75, 6.0, 26.0)
	main.might.told("arrived_" + isl.name)
	play([{"t": 5.2, "from": c + a * far_a + Vector3.UP * up, "to": c + b * far_b + Vector3.UP * (up * 0.62 + 1.0), "look": c + Vector3.UP * high * 0.45, "look2": c + Vector3.UP * high * 0.50,
		"title": isl.name, "line": Lore.LINES.get(isl.name, ""), "fov": 58.0, "fov2": 50.0}], func():
			if note != "":
				main.hud.toast(note, "flag", 5.0))
	rest = 8.0
	return true


# ---------------------------------------------------------------- the Lodestones

func _stone(at: Vector3) -> Node3D:
	var n := Node3D.new()
	main.add_child(n)
	n.global_position = at
	props.append(n)
	Toon.add(n, Toon.sphere(0.36, 7, 4), Color(0.2, 0.22, 0.26), Vector3.ZERO, Vector3(12, 30, 8), Vector3(0.85, 1.15, 0.8))
	for k in 3:
		var band := TorusMesh.new()
		band.inner_radius = 0.31 - absf(k - 1) * 0.07
		band.outer_radius = band.inner_radius + 0.036
		Toon.add(n, band, Color(0.4, 1.0, 0.85), Vector3(0, (k - 1) * 0.20, 0), Vector3(0, k * 40, 0), Vector3(1, 1, 0.9)).material_override = Toon.unshaded(Color(0.45, 1.0, 0.85))
	var l := OmniLight3D.new()
	l.light_color = Color(0.5, 1.0, 0.88)
	l.omni_range = 5.0
	l.light_energy = 0.7
	n.add_child(l)
	return n


func stone(n: int) -> void:
	if not wanted():
		return
	later("stone%d" % n)


func _hero_shot(n: int, words: String) -> Dictionary:
	var p: Node3D = main.player
	var f: Vector3 = p.facing
	var at: Vector3 = p.global_position
	# Over an open hand, more or less, and not in front of anybody's face.
	var st := _stone(at + f * 0.55 + f.cross(Vector3.UP) * 0.62 + Vector3.UP * 1.25)
	st.scale = Vector3.ONE * 0.5
	return {"t": 4.6, "from": at + f.rotated(Vector3.UP, 0.7) * 3.0 + Vector3.UP * 0.9, "to": at + f.rotated(Vector3.UP, 0.15) * 2.5 + Vector3.UP * 1.3, "look": at + Vector3.UP * 1.25, "look2": at + Vector3.UP * 1.6, "fov": 46.0, "say": words,
		"do": func(): main.play_sfx("pearl"),
		"each": func(u: float, delta: float):
			st.rotation.y += delta * 1.6
			st.position.y += delta * 0.10
			if fmod(u, 0.35) < delta:
				main.spawn_burst(st.global_position, Color(0.6, 1.0, 0.9), 3, 0.06)}


func _north(words: String, secs := 5.6) -> Dictionary:
	return {"t": secs, "from": Vector3(58, 20, -96), "to": Vector3(36, 12, -124), "look": Vector3(0, 26, -215), "look2": Vector3(0, 32, -215), "tod": 0.70, "rain": 0.9, "dip": true, "say": words, "flash": [1.4, 2.0, 4.1]}


func _scene_stone1() -> void:
	play([_hero_shot(1, "It hums. You can feel it in your teeth."),
		{"t": 5.4, "dip": true, "from": Vector3(140, 22, -20), "to": Vector3(124, 13, -28), "look": Vector3(105, 10, -50), "fov": 55.0, "say": "Over Breezy, the wind remembers which way it was going. Somebody's washing leaves.", "do": func(): main.play_sfx("wind")},
		_north("And a long way north, something that had been asleep turns over."),
		{"t": 0.5, "tod": -1.0, "rain": 0.0, "dip": true, "from": main.player.global_position + Vector3(0, 6, 7), "look": main.player.global_position}], func(): later("meanwhile1"))


func _scene_stone2() -> void:
	play([_hero_shot(2, "Two. They know about each other. You can tell by the humming."),
		{"t": 5.4, "dip": true, "from": Vector3(38, 12, 28), "to": Vector3(27, 7, 20), "look": Vector3(4, 5, 0), "fov": 52.0, "say": "All over the Isles, weathercocks are going round looking embarrassed.", "do": func(): main.play_sfx("wind")},
		{"t": 0.5, "tod": -1.0, "dip": true, "from": main.player.global_position + Vector3(0, 6, 7), "look": main.player.global_position}])


func _scene_stone3() -> void:
	play([_hero_shot(3, "Three. It stops humming. It's a very loud sort of quiet."),
		_north("The storm in the north has heard it as well." if not main.might.storm_open() else "The storm in the north hears it, and flinches.", 6.2),
		{"t": 0.5, "tod": -1.0, "rain": 0.0, "dip": true, "from": main.player.global_position + Vector3(0, 6, 7), "look": main.player.global_position}])


func _scene_storm() -> void:
	play([_north("Somebody's been letting the air out of this storm, one great foe at a time.", 5.0),
		{"t": 5.2, "from": Vector3(-30, 9, -150), "to": Vector3(-14, 7, -172), "look": Vector3(0, 12, -215), "look2": Vector3(0, 9, -215), "tod": 0.70, "rain": 0.6, "say": "There's a door in it now. There's an isle on the other side of the door.", "flash": [0.8, 3.4]},
		{"t": 4.2, "from": Vector3(9, 4.6, -196), "to": Vector3(6, 3.8, -202), "look": Vector3(0, 4.0, -215), "tod": 0.70, "rain": 0.6, "say": "And there's somebody on the isle, and he's put his crown on specially.", "flash": [1.9]},
		{"t": 0.5, "tod": -1.0, "rain": 0.0, "dip": true, "from": main.player.global_position + Vector3(0, 6, 7), "look": main.player.global_position}])


func ending(done: Callable) -> bool:
	## After the Squall King, and before the bit with the numbers in it.
	if not wanted() or not main.might.told("scene_ending"):
		return false
	var b: Node3D = main.boat
	var home: Vector3 = Vector3.ZERO
	play([
		{"t": 5.6, "from": Vector3(34, 13, -184), "to": Vector3(20, 8, -194), "look": Vector3(0, 5, -215), "look2": Vector3(0, 9, -215), "tod": 0.24, "rain": 0.0, "say": "The wind dropped. Nobody could remember it ever having done that before."},
		{"t": 5.6, "dip": true, "from": Vector3(34, 9, 24), "to": Vector3(23, 5.5, 13), "look": Vector3(10, 3, -3), "tod": 0.30, "say": "Captain Brine told everybody. By Thursday you were nine feet tall."},
		{"t": 5.4, "dip": true, "from": Vector3(-196, 12, 178), "to": Vector3(-206, 8, 170), "look": Vector3(-226, 5, 158), "tod": 0.40, "say": "At Driftmarket they named a sail after you. It's not a big sail. It's a good one."},
		{"t": 5.4, "dip": true, "from": Vector3(-176, 20, 330), "to": Vector3(-190, 14, 316), "look": Vector3(-212, 8, 292), "tod": 0.46, "say": "On the Mainland the goats held a meeting about it. They were broadly in favour."},
		{"t": 5.4, "dip": true, "from": Vector3(142, 19, -18), "to": Vector3(126, 12, -28), "look": Vector3(105, 10, -50), "tod": 0.56, "say": "Breezy Isle got its breeze back, and four of its hats."},
		{"t": 5.4, "dip": true, "from": Vector3(-130, 10, -30), "to": Vector3(-140, 6, -20), "look": Vector3(-205, 12, 35), "tod": 0.72, "say": "And in the evenings, if you listened, you could hear absolutely nothing going wrong."},
		{"t": 6.6, "dip": true, "from": home + Vector3(46, 7, 26), "to": home + Vector3(56, 13, 40), "look": home + Vector3(28, 2, 3), "look2": home + Vector3(10, 3, -2), "tod": 0.27, "title": "Gale Isles", "line": "And then, because it was a nice day, a small boat went out again.", "do": func(): b.global_position = main.BOAT_DOCK},
	], done)
	return true


# ---------------------------------------------------------------- meanwhile

func _build_cabin() -> void:
	## The Admiral's. It's high up and a long way off, so there's nothing out of the windows but weather.
	cabin = Node3D.new()
	cabin.position = CABIN
	main.add_child(cabin)
	var wood := Color(0.34, 0.20, 0.13)
	var dark := Color(0.22, 0.13, 0.10)
	var red := Color(0.55, 0.10, 0.12)
	var gold := Color(0.92, 0.70, 0.32)
	var put := func(size: Vector3, c: Color, at: Vector3, tilt := Vector3.ZERO) -> void:
		Toon.add(cabin, Toon.box(size), c, at, tilt).material_override = Toon.mat_surface(c, 4)
	for i in 12:
		put.call(Vector3(0.72, 0.1, 8.6), wood.lightened(0.05 * (i % 3)), Vector3(-3.96 + i * 0.72, -0.05, 0))
	Toon.add(cabin, Toon.box(Vector3(3.4, 0.02, 5.0)), red, Vector3(0, 0.02, 0.2))
	Toon.add(cabin, Toon.box(Vector3(3.7, 0.015, 5.3)), gold, Vector3(0, 0.012, 0.2))
	for s in [-1.0, 1.0]:
		put.call(Vector3(0.16, 3.7, 8.8), wood, Vector3(4.3 * s, 1.8, 0))
		for k in 5:
			put.call(Vector3(0.22, 3.4, 0.22), dark, Vector3(4.18 * s, 1.7, -4.0 + k * 2.0))
		put.call(Vector3(0.24, 0.9, 8.6), dark, Vector3(4.20 * s, 0.45, 0))
	for k in 6:
		put.call(Vector3(8.6, 0.26, 0.24), dark, Vector3(0, 3.36, -4.1 + k * 1.65))
	put.call(Vector3(8.8, 0.12, 8.8), wood.darkened(0.25), Vector3(0, 3.52, 0))
	# Stern windows, three, with the sky in them.
	put.call(Vector3(8.6, 0.95, 0.24), dark, Vector3(0, 0.47, 4.2))
	put.call(Vector3(8.6, 0.75, 0.24), dark, Vector3(0, 3.25, 4.2))
	for x in [-3.9, -1.35, 1.35, 3.9]:
		put.call(Vector3(0.62, 2.1, 0.26), dark, Vector3(x, 1.95, 4.2))
	for x in [-2.62, 0.0, 2.62]:
		for d in [-0.62, 0.0, 0.62]:
			Toon.add(cabin, Toon.box(Vector3(0.045, 2.0, 0.05)), gold, Vector3(x + d, 1.9, 4.2))
		for y in [1.42, 1.98, 2.52]:
			Toon.add(cabin, Toon.box(Vector3(1.95, 0.045, 0.05)), gold, Vector3(x, y, 4.2))
		for s in [-1.0, 1.0]:
			Toon.add(cabin, Toon.box(Vector3(0.34, 2.25, 0.16)), red, Vector3(x + 0.98 * s, 1.90, 4.02), Vector3(0, 0, 2.5 * s))
	# The door they come in by.
	put.call(Vector3(8.8, 3.7, 0.16), wood, Vector3(0, 1.8, -4.3))
	put.call(Vector3(1.3, 2.5, 0.12), dark, Vector3(-1.9, 1.25, -4.2))
	Toon.add(cabin, Toon.sphere(0.06, 10, 6), gold, Vector3(-1.42, 1.2, -4.10))
	var chart := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.3, 1.5)
	chart.mesh = q
	var cm := StandardMaterial3D.new()
	cm.albedo_texture = Kit.parchment
	cm.roughness = 1.0
	chart.material_override = cm
	chart.position = Vector3(1.6, 1.9, -4.20)
	cabin.add_child(chart)
	for k in 7:
		Toon.add(cabin, Toon.sphere(0.035, 8, 5), Color(0.86, 0.16, 0.14), Vector3(0.75 + 0.27 * k, 1.55 + 0.55 * absf(sin(k * 2.1)), -4.17))
	Beasts._scenery(cabin, "isle", DressScript.BASE, "captains_table", Vector3(0, 0, 1.25), PI, 1.25, {})
	for q2 in [[Vector3(-2.5, 2.75, 0.4), 0.75], [Vector3(2.4, 2.75, -1.2), 0.65]]:
		Toon.add(cabin, Toon.cyl(0.012, 0.012, 0.5, 5), dark, q2[0] + Vector3.UP * 0.40)
		Toon.add(cabin, Toon.cyl(0.11, 0.13, 0.28, 8), gold, q2[0])
		Toon.add(cabin, Toon.sphere(0.09, 10, 6), Color.WHITE, q2[0]).material_override = Toon.unshaded(Color(1.0, 0.88, 0.58))
		var l := OmniLight3D.new()
		l.position = q2[0] - Vector3.UP * 0.2
		l.light_color = Color(1.0, 0.80, 0.52)
		l.omni_range = 9.0
		l.light_energy = q2[1]
		cabin.add_child(l)
	var day := OmniLight3D.new()
	day.position = Vector3(0, 2.2, 3.2)
	day.light_color = Color(0.72, 0.86, 1.0)
	day.omni_range = 8.0
	day.light_energy = 0.45
	cabin.add_child(day)
	var puss := Beasts.make(cabin, "cat", {0: Color(0.95, 0.93, 0.88), 2: Color(0.45, 0.72, 0.95)})
	puss.position = Vector3(1.05, 1.02, 1.25)
	puss.rotation.y = 0.5
	puss.scale = Vector3.ONE * 1.25
	for s in ["r", "l"]:
		puss.joint("hind_" + s).rotation.x = -1.2
		puss.joint("hock_" + s).rotation.x = 1.6
	puss.joint("body").rotation.x = 0.55
	puss.joint("head").rotation.x = -0.5
	cast["cat"] = {"n": puss, "cat": true}


func _put(who: String, person: String, at: Vector3, yaw: float, look := {}, act := "idle") -> void:
	var f := Fighter.crew(cabin, person, act, at, yaw, 0.98, look)
	cast[who] = {"n": f, "act": act, "yaw": yaw}


func _act(who: String, s: Dictionary, _delta: float) -> void:
	## Whoever's talking nods while they do it. Everybody else looks at them, more or less.
	var c: Dictionary = cast[who]
	if c.has("cat"):
		var r: Node3D = c.n
		r.joint("tail").rotation = Vector3(0, 0.6 * sin(main.time * 1.7), 0)
		r.joint("head").rotation.y = 0.5 * sin(main.time * 0.5)
		r.pose()
		return
	var f: Node3D = c.n
	var j: Dictionary = f.rig.joints
	if s.get("who", "") == who and t < s.t - 0.6:
		j["head"].rotation += Vector3(0.07 * sin(t * 9.0) - 0.03, 0.10 * sin(t * 2.3), 0.04 * sin(t * 3.7))
		j["chest"].rotation += Vector3(0.02 * sin(t * 4.0), 0.05 * sin(t * 1.9), 0)
		if j.has("arm_r") and c.act == "idle":
			j["arm_r"].rotation += Vector3(0.35 + 0.22 * sin(t * 2.6), 0, 0.10)
			j["fore_r"].rotation += Vector3(0.55 + 0.25 * sin(t * 3.1), 0, 0)
		f.rig.pose()
	elif cast.has(s.get("who", "")):
		var to: Vector3 = f.to_local(cast[s.who].n.global_position)
		j["head"].rotation.y += clampf(atan2(-to.x, -to.z), -0.9, 0.9) * 0.8
		f.rig.pose()


func _view(which: String) -> Dictionary:
	## Where to stand to look at somebody.
	match which:
		"all": return {"from": CABIN + Vector3(0.75, 2.45, -3.9), "to": CABIN + Vector3(0.35, 2.25, -3.3), "look": CABIN + Vector3(0.05, 1.35, 1.6), "fov": 60.0}
		"door": return {"from": CABIN + Vector3(-1.75, 1.95, 3.1), "to": CABIN + Vector3(-1.45, 1.80, 2.5), "look": CABIN + Vector3(-1.05, 1.35, -1.3), "fov": 50.0}
		"Admiral Crake": return {"from": CABIN + Vector3(0.62, 1.58, -0.55), "to": CABIN + Vector3(0.44, 1.60, -0.28), "look": CABIN + Vector3(0.0, 1.52, 2.35), "fov": 38.0}
		"Pimm": return {"from": CABIN + Vector3(-0.35, 1.62, 1.35), "to": CABIN + Vector3(-0.50, 1.60, 1.10), "look": CABIN + Vector3(-1.5, 1.42, -1.1), "fov": 38.0}
		"Captain Redmane", "Air Commodore Loft": return {"from": CABIN + Vector3(-0.25, 1.62, 0.95), "to": CABIN + Vector3(-0.10, 1.62, 0.75), "look": CABIN + Vector3(1.75, 1.50, -0.85), "fov": 40.0}
		"the cat": return {"from": CABIN + Vector3(0.75, 1.55, 0.15), "to": CABIN + Vector3(0.80, 1.52, 0.30), "look": CABIN + Vector3(1.05, 1.32, 1.25), "fov": 34.0}
	return {}


func _says(who: String, words: String, view := "", secs := 0.0) -> Dictionary:
	var s := _view(view if view != "" else who)
	s["who"] = who
	s["say"] = words
	s["t"] = secs if secs > 0.0 else 1.9 + words.length() * 0.052
	return s


func _meanwhile(bits: Array, others: Array) -> void:
	_build_cabin()
	_put("Admiral Crake", "crake", Vector3(0, 0, 2.35), 0.0)
	_put("Pimm", "redsail", Vector3(-1.5, 0, -1.1), PI - 0.35, {0: Color(0.95, 0.76, 0.64), 1: Color(0.80, 0.50, 0.22), 2: Color(0.20, 0.24, 0.36), 5: Color(0.86, 0.82, 0.72), 12: Color(0.76, 0.17, 0.15), 13: Color(0, 0, 0, 0), 14: Color(0, 0, 0, 0)})
	# He's not cross. He's only worried.
	var pimm: ShaderMaterial = cast["Pimm"].n.rig.mat
	pimm.set_shader_parameter("brow_shape", Vector4(0.112, -0.34, 0.010, 0.048))
	pimm.set_shader_parameter("mouth_shape", Vector4(-0.116, 0.034, -0.10, 0.0))
	pimm.set_shader_parameter("lid", Vector2(0.0, 0.0))
	pimm.set_shader_parameter("stubble", 0.0)
	pimm.set_shader_parameter("brow_color", Color(0.62, 0.36, 0.16))
	for o in others:
		_put(o[0], o[1], Vector3(1.75, 0, -0.85), PI + 0.45, {}, o[2] if o.size() > 2 else "idle")
	var first := _view("all")
	first.merge({"t": 3.6, "top": "Meanwhile, aboard the Red Meridian", "rain": 0.0, "tod": 0.36})
	bits.push_front(first)
	play(bits)


func _scene_meanwhile1() -> void:
	_meanwhile([
		_says("Pimm", "Admiral? Somebody's picked up one of the Lodestones, ma'am.", "door"),
		_says("Admiral Crake", "\"Somebody.\""),
		_says("Pimm", "A sailor. In a small boat. We thought it was a bath, at first."),
		_says("Admiral Crake", "Then somebody had better go and ask for it back. Nicely."),
		_says("Captain Redmane", "I'll do it. I can do nicely."),
		_says("Admiral Crake", "You'll do it your way, Redmane, and then you'll tell me it was nicely."),
		_says("Captain Redmane", "...Aye, ma'am. That's what I'll do."),
		_says("", "The cat has heard this sort of thing before.", "the cat", 3.4)], [["Captain Redmane", "redmane"]])


func _scene_meanwhile2() -> void:
	var red: bool = not main.flagship_beaten
	_meanwhile([
		_says("Pimm", "It's about the fort, ma'am. It's... it isn't.", "door"),
		_says("Admiral Crake", "It isn't what, Pimm?"),
		_says("Pimm", "It just isn't, ma'am. Not any more."),
		_says("Captain Redmane" if red else "Admiral Crake", "I said it wanted a door on it." if red else "It had four towers. How does one mislay four towers?"),
		_says("Admiral Crake", "The bath?"),
		_says("Pimm", "The bath, ma'am. It's got a cannon on it now."),
		_says("", "The cat would like to see that.", "the cat", 3.2)], [["Captain Redmane", "redmane"]] if red else [])


func _scene_meanwhile3() -> void:
	_meanwhile([
		_says("Pimm", "Captain Redmane's been fished out, ma'am. He'd like it known that he slipped.", "door"),
		_says("Admiral Crake", "Off his own ship."),
		_says("Pimm", "It was very slippery, ma'am. He was quite definite."),
		_says("Admiral Crake", "Commodore. How are you with heights?"),
		_says("Air Commodore Loft", "Fine! Fine. Why? Who's been talking? What have you heard?"),
		_says("Admiral Crake", "I've had you an airship built."),
		_says("Air Commodore Loft", "...Lovely."),
		_says("", "The cat has gone to look at the floor. It's a good floor.", "the cat", 3.4)], [["Air Commodore Loft", "loft"]])


func _scene_meanwhile4() -> void:
	_meanwhile([
		_says("Pimm", "They've got the airship, ma'am.", "door"),
		_says("Admiral Crake", "And the Commodore?"),
		_says("Pimm", "He's in a cellar, ma'am. He's asked us very nicely not to come and rescue him."),
		_says("Admiral Crake", "A fort. A flagship. An airship. And what does this person want, Pimm?"),
		_says("Pimm", "We asked, ma'am. They said they were looking for somebody's goat."),
		_says("Admiral Crake", "...Is it a code?", "", 3.4),
		_says("Pimm", "I think it's a goat, ma'am.")], [])


func _scene_meanwhile5() -> void:
	_meanwhile([
		_says("Pimm", "The Squall King's gone, ma'am. It's quite nice out, actually.", "door"),
		_says("Admiral Crake", "I had an arrangement with that weather."),
		_says("Pimm", "Yes, ma'am. Shall I set a course for anywhere?"),
		_says("Admiral Crake", "Set out the good rapier. And clear my afternoon."),
		_says("Pimm", "All of it?"),
		_says("Admiral Crake", "ALL of it, Pimm.", "", 3.0),
		_says("", "The cat moves to a safer cushion.", "the cat", 3.4)], [])
