extends CanvasLayer
## The bits where you put the controller down. Each plays once, any button gets on with it, and there's
## a setting for people who'd rather not.
## A shot: t (seconds), from, to, look, look2, and any of: say, who, title, line, top, fov, tod, rain, dip, do, each, flash,
## arc (round something: mid, r, r2, a, a2, y, y2), acts (who does what, from here on), sfx ([when, what, where]), shake, cue (a tune).
## The older ones are in here. The rest are in reels.gd, and the puppets are in puppets.gd.

const Kit = preload("res://scripts/hud_kit.gd")
const Land = preload("res://scripts/land.gd")
const Toon = preload("res://scripts/toon.gd")
const Beasts = preload("res://scripts/beasts.gd")
const Fighter = preload("res://scripts/fighter.gd")
const DressScript = preload("res://scripts/dress.gd")
const Lore = preload("res://scripts/isle_lore.gd")
const PickupScript = preload("res://scripts/pickup.gd")
const ReelsScript = preload("res://scripts/reels.gd")
const Gear = preload("res://scripts/gear.gd")
const CABIN := Vector3(-1700, 240, -1900)
const BREATHER := 70.0        # nobody wants two on the trot
# How to hold a face: brow (height, tilt), mouth (width, smile), lid, squint. Added to whatever they came with.
const MOODS := {
	"happy": {"tilt": -0.10, "smile": 0.75, "lid": 0.0}, "joy": {"tilt": -0.15, "smile": 0.9, "squint": 1.0}, "shock": {"up": 0.009, "tilt": -0.10, "smile": -0.10, "wide": 0.55, "lid": -0.3},
	"cross": {"tilt": 0.55, "smile": -0.55, "lid": 0.08, "slant": 0.35}, "sad": {"tilt": -0.55, "smile": -0.60, "lid": 0.12}, "smug": {"tilt": 0.10, "smile": 0.55, "lid": 0.30}, "asleep": {"lid": 1.0}, "": {}}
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
var won_last := ["", ""]
var waiting: Array = []        # scenes that are due as soon as it's quiet
var calm := 0.0
var rest := 0.0
var kept := {}
var cabin: Node3D
var cast := {}
var props: Array = []
var bolt := 0.0
var look_t := 1.0
var reels: RefCounted
var set_: Node3D               # what's been put up out of doors
var hidden: Array = []         # who's been asked to stand out of shot
var no_hero := false
var lamp: OmniLight3D
var deck := Vector3.ZERO       # where the boat was when everybody took their places on it
var score: AudioStreamPlayer
var cue := ""
var encore := Callable()       # where to put you back, if this is a repeat


func _ready() -> void:
	reels = ReelsScript.new()
	reels.main = main
	reels.s = self
	score = AudioStreamPlayer.new()
	score.bus = "Music"
	score.volume_db = -60.0
	add_child(score)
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
		and not main.in_cave and not main.sea_fight() and main.lease.here() == "" and main.trials.on == "" and not main.theatre.on and (p.is_on_floor() or p.in_boat) and not main.entrance.on and not main.sendoff.on \
		and (main.gallery == null or main.gallery.state == "") and not main.mainland.rent.on and (main.regatta.state == "" or main.regatta.state == "idle") and main.airship.phase != "raid"


func later(id: String) -> void:
	## Play it when there's a minute.
	if not waiting.has(id) and not main.might.lessons.has("scene_" + id):
		waiting.append(id)


func show_(id: String) -> void:
	if has_method("_scene_" + id):
		call("_scene_" + id)
	else:
		reels.call(id)


func _process(delta: float) -> void:
	if main.player == null or main.cam_rig == null:
		return
	_tune_in(delta)
	reels.puss_about(delta)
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
		# It still happened. It's in the picture box, if you change your mind.
		for id in waiting:
			main.might.told("scene_" + id)
		waiting.clear()
		return
	calm = calm + delta if quiet_moment() else 0.0
	if calm > 1.2 and rest <= 0.0:
		var id: String = waiting.pop_front()
		if main.might.told("scene_" + id):
			calm = 0.0
			show_(id)


func _what_has_happened() -> void:
	var since: Dictionary = reels.due()
	since.merge({"meanwhile1": main.lease.abroad() >= 1, "meanwhile2": main.fort_freed, "meanwhile3": main.flagship_beaten, "meanwhile4": main.loft_beaten, "meanwhile5": main.boss_defeated and not main.lease.beaten})
	if main.might.told("scenes_begun"):
		# Whatever was over and done with before there were any of these stays that way.
		for id in since:
			if since[id]:
				main.might.told("scene_" + id)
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
	cue = ""
	was = get_viewport().get_camera_3d()
	kept = {"tod": main.tod, "last": main.last_tod, "rain": main.rain, "rain_target": main.rain_target, "speed": main.boat.speed}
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
	# Somebody's holding a lamp up, or you'd never see a face after dark.
	lamp = OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.84, 0.62)
	lamp.omni_range = 6.5
	lamp.light_energy = 0.0
	lamp.position = Vector3(0.7, 0.8, 0.2)
	cam.add_child(lamp)
	main.add_child(cam)
	cam.global_transform = was.global_transform
	cam.make_current()
	_cut()


func _cut() -> void:
	var s: Dictionary = shots[shot]
	t = 0.0
	if s.has("tod"):
		main.tod = s.tod if s.tod >= 0.0 else kept.tod
		main.last_tod = main.tod
	if s.has("rain"):
		main.rain = s.rain
		main.rain_target = s.rain
	if s.has("cue"):
		_strike_up(s.cue)
	if s.has("do"):
		s.do.call()
	for who in s.get("acts", {}):
		if cast.has(who):
			(cast[who] as Dictionary).merge(s.acts[who], true)
			if s.acts[who].has("mood"):
				_face(cast[who], s.acts[who].mood)
			if s.acts[who].has("at"):
				cast[who].n.position = s.acts[who].at
	for who in cast:
		if cast[who].has("rig"):
			cast[who].rig.mat.set_shader_parameter("talk", 1.0 if s.get("who", "") == who else 0.0)
	if s.has("say"):
		main.sounds.speak(s.get("who", ""), s.say)
	_aim(0.0)


func _aim(k: float) -> void:
	var s: Dictionary = shots[shot]
	var e := k if s.get("even", false) else smoothstep(0.0, 1.0, k) * 0.35 + k * 0.65
	var eye := Vector3.ZERO
	var at := Vector3.ZERO
	if s.has("arc"):
		var q: Dictionary = s.arc
		var a: float = lerpf(q.a, q.get("a2", q.a), e)
		var r: float = lerpf(q.r, q.get("r2", q.r), e)
		eye = q.mid + Vector3(sin(a) * r, lerpf(q.y, q.get("y2", q.y), e), cos(a) * r)
		at = s.get("look", q.mid)
		at = at.lerp(s.get("look2", at), e)
	elif s.has("from"):
		eye = (s.from as Vector3).lerp(s.get("to", s.from), e)
		at = (s.look as Vector3).lerp(s.get("look2", s.look), e)
	else:
		return
	if s.has("shake"):
		var j: float = s.shake
		eye += Vector3(sin(t * 2.1) + 0.5 * sin(t * 5.3), sin(t * 1.7 + 1.0) + 0.5 * sin(t * 4.1), 0.0) * j
		at += Vector3(sin(t * 1.3 + 2.0), sin(t * 1.9), cos(t * 1.1)) * j * 1.5
	if s.has("aboard"):
		var gone: Vector3 = main.boat.global_position - deck
		if not s.aboard:
			gone.y = 0.0
		eye += gone
		at += gone
	if eye.distance_to(at) > 0.05:
		cam.global_transform = Transform3D(Basis.IDENTITY, eye).looking_at(at, Vector3.UP)
	cam.fov = lerpf(s.get("fov", 55.0), s.get("fov2", s.get("fov", 55.0)), e)
	# The sea and the sky go by where the camera is.
	main.cam_rig.global_position = cam.global_position


func _play(delta: float) -> void:
	t += delta
	bolt = maxf(bolt - delta * 3.4, 0.0)
	main.player.invuln = maxf(main.player.invuln, 1.0)
	main.player.visual.visible = not no_hero
	# Nothing's in the way of anybody. Leave the scenery alone.
	RenderingServer.global_shader_parameter_set("player_pos", cam.global_position - Vector3.UP)
	board.queue_redraw()
	main.weather_timer = maxf(main.weather_timer, 6.0)
	if main.indoors.inside == "" and cabin == null:
		main.boat.ride(delta)
	var s: Dictionary = shots[shot]
	lamp.light_energy = 0.85 * smoothstep(0.35, 0.9, main.night) if main.indoors.inside == "" and (s.get("who", "") != "" or s.has("lamp")) else 0.0
	lamp.omni_range = s.get("lamp", 6.5)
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
	for q in s.get("sfx", []):
		if t >= q[0] and t - delta < q[0]:
			if q.size() > 2:
				main.sounds.at(q[1], q[2], q[3] if q.size() > 3 else 2.0, 200.0)
			elif main.sfx.has(q[1]):
				main.play_sfx(q[1])
			else:
				main.sounds.here(q[1], 0.0)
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
	rest = BREATHER
	calm = 0.0
	cue = ""
	no_hero = false
	main.indoors.strike()
	main.tod = kept.tod
	main.last_tod = kept.last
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
	for q in hidden:
		if is_instance_valid(q[0]):
			q[0].visible = q[1]
	hidden.clear()
	if is_instance_valid(set_):
		set_.queue_free()
	set_ = null
	if is_instance_valid(cabin):
		cabin.queue_free()
		cabin = null
	main.hud.visible = true
	main.state = "play"
	main.player.controls_enabled = true
	main.player.input_lock = 0.3
	main.player.invuln = 0.0
	main.player.clear_buffers()
	shots = []
	if after.is_valid():
		var f := after
		after = Callable()
		f.call()
	if encore.is_valid():
		var back := encore
		encore = Callable()
		rest = 6.0
		back.call()


func _strike_up(tune: String) -> void:
	cue = tune
	if tune == "":
		return
	score.stream = load("res://audio/%s_theme.wav" % tune)
	score.volume_db = -26.0
	score.play()


func _tune_in(delta: float) -> void:
	## A scene with its own music has everybody else's turned down.
	if cue != "":
		score.volume_db = lerpf(score.volume_db, -9.5, clampf(delta * 2.2, 0.0, 1.0))
		for p in main.get_children():
			if p is AudioStreamPlayer and p.bus == &"Music":
				p.volume_db = minf(p.volume_db, lerpf(p.volume_db, -60.0, clampf(delta * 3.0, 0.0, 1.0)))
	elif score.playing:
		score.volume_db = lerpf(score.volume_db, -60.0, clampf(delta * 1.8, 0.0, 1.0))
		if score.volume_db < -50.0:
			score.stop()


# ---------------------------------------------------------------- who's in it

func stage() -> Node3D:
	if not is_instance_valid(set_):
		set_ = Node3D.new()
		main.add_child(set_)
	return set_


func actor(who: String, person: String, at: Vector3, yaw := 0.0, act := "idle", look := {}, size := 0.96) -> Dictionary:
	## Somebody, somewhere. "to" walks them, and they'll find their own feet.
	var f := Fighter.make(stage(), person, "", look)
	f.scale = Vector3.ONE * size
	f.auto = false
	f.position = at
	f.rotation.y = yaw
	cast[who] = {"n": f, "rig": f.rig, "act": act, "yaw": yaw, "own": true, "face": _face_now(f.rig.mat)}
	return cast[who]


func borrow(who: String, called := "") -> Dictionary:
	## Somebody who lives in the house we're in.
	for one in main.indoors.folk:
		if str(one.get("name", "")) == who:
			var f: Node3D = one.f
			cast[called if called != "" else who] = {"n": f, "rig": f.rig, "act": one.get("act", "idle"), "yaw": f.rotation.y, "lent": one, "face": _face_now(f.rig.mat)}
			return cast[called if called != "" else who]
	return {}


func hero(at: Vector3, yaw: float, act := "idle") -> Dictionary:
	## You, or somebody with your coat on.
	no_hero = true
	var p: Node3D = main.player
	var c := actor("you", "hero", at, yaw, act, {}, 1.0)
	c.rig.mat.set_shader_parameter("pal", p.rig.mat.get_shader_parameter("pal"))
	if p.HAT_MODELS.has(main.hat) and p.hat_node != null and c.rig.joints.has("head"):
		var h := Gear.make(c.rig.joint("head"), p.HAT_MODELS[main.hat], p.HAT_PAINT.get(main.hat, {}))
		h.scale = p.hat_node.scale
		h.position = p.hat_node.position
	return c


func beast(who: String, kind: String, at: Vector3, yaw := 0.0, act := "stand", over := {}, size := 1.0) -> Dictionary:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * size
	stage().add_child(n)
	var r := Beasts.make(n, kind, over)
	cast[who] = {"n": n, "beast": kind, "r": r, "act": act, "yaw": yaw, "stand": 0.58 if kind == "goat" else float(main.fauna.KINDS.get(kind, {}).get("stand", 0.0)), "go": 0.0, "u": randf() * 9.0}
	return cast[who]


func aboard(names: Array, list: Array, on_deck := true) -> void:
	## Everybody who's stood on the boat goes up and down with it, and so does whoever's filming.
	## (Or they're keeping alongside, in something steadier.)
	var b: Node3D = main.boat.visual
	deck = main.boat.global_position
	for who in names:
		var c: Dictionary = cast[who]
		c.n.reparent(b)
		c.yaw = c.n.rotation.y
		props.append(c.n)
	for shot_ in list:
		shot_["aboard"] = on_deck


func aside(names: Array) -> void:
	## The real ones, while somebody else is being them.
	for n in main.get_children():
		if "who" in n and n is StaticBody3D and str(n.who) in names:
			hidden.append([n, n.visible])
			n.visible = false


func ground(at: Vector3) -> Vector3:
	var hit := main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 14.0, at - Vector3.UP * 20.0, 1)) as Dictionary
	return at if hit.is_empty() else hit.position


func clear(eye: Vector3, at: Vector3) -> Vector3:
	## As near to where you'd like the camera as there's nothing in the way.
	var ray := PhysicsRayQueryParameters3D.create(at, eye, 1)
	for q in hidden:
		if q[0] is CollisionObject3D:
			ray.exclude += [q[0].get_rid()]
	var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(ray)
	return eye if hit.is_empty() else at.lerp(hit.position, 0.86)


static func _face_now(m: ShaderMaterial) -> Dictionary:
	var or_ := func(what: String, none: Variant) -> Variant:
		var v: Variant = m.get_shader_parameter(what)
		return none if v == null else v
	return {"brow": or_.call("brow_shape", Vector4(0.0370, 0.0, 0.0058, 0.0310)), "mouth": or_.call("mouth_shape", Vector4(-0.1083, 0.0290, 0.25, 0.2)), "lid": or_.call("lid", Vector2(0.1, 0.0))}


func _face(c: Dictionary, mood: String) -> void:
	if not c.has("rig"):
		return
	var q: Dictionary = MOODS.get(mood, {})
	var m: ShaderMaterial = c.rig.mat
	var brow: Vector4 = c.face.brow
	var mouth: Vector4 = c.face.mouth
	var lid: Vector2 = c.face.lid
	m.set_shader_parameter("brow_shape", Vector4(brow.x + q.get("up", 0.0), clampf(brow.y * 0.4 + q.get("tilt", brow.y * 0.6), -0.7, 0.7), brow.z, brow.w))
	m.set_shader_parameter("mouth_shape", Vector4(mouth.x, mouth.y * q.get("wide", 1.0), q.get("smile", mouth.z), mouth.w))
	m.set_shader_parameter("lid", Vector2(clampf(lid.x + q.get("lid", 0.0), 0.0, 1.0), q.get("slant", lid.y)))
	m.set_shader_parameter("squint", q.get("squint", 0.0))


func _walk_on(c: Dictionary, delta: float) -> float:
	## Gets them where they're going. How fast they went, for the legs.
	var n: Node3D = c.n
	var speed := 0.0
	var turn: float = c.yaw
	if c.has("to"):
		var way: Vector3 = (c.to as Vector3) - n.position
		way.y = 0.0
		var pace: float = c.get("pace", 1.5)
		if way.length() > 0.08:
			speed = pace
			n.position += way.normalized() * minf(pace * delta, way.length())
			if c.get("own", false) or c.has("beast"):
				n.position.y = lerpf(n.position.y, ground(n.position).y if not c.get("air", false) else (c.to as Vector3).y, clampf(delta * 14.0, 0.0, 1.0))
			turn = atan2(-way.x, -way.z)
		else:
			c.erase("to")
	n.rotation.y = lerp_angle(n.rotation.y, turn, clampf(delta * 7.0, 0.0, 1.0))
	return speed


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
	landing(isl, note)
	rest = 8.0
	return true


func landing(isl: Dictionary, note := "") -> void:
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
	# Not from behind a tower. Round a bit, or up a bit, until you can see the place.
	var mid := c + Vector3.UP * high * 0.47
	var best := 999
	var turn := 0.0
	var lift := 0.0
	for q in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9]:
		for more in [0.0, 4.0, 9.0]:
			var ea: Vector3 = c + a.rotated(Vector3.UP, q) * far_a + Vector3.UP * (up + more)
			var eb: Vector3 = c + b.rotated(Vector3.UP, q) * far_b + Vector3.UP * (up * 0.62 + 1.0 + more)
			var hits := 0
			for e in [0.0, 0.25, 0.5, 0.75, 1.0]:
				hits += _too_close(ea.lerp(eb, e), mid)
			if hits < best:
				best = hits
				turn = q
				lift = more
	a = a.rotated(Vector3.UP, turn)
	b = b.rotated(Vector3.UP, turn)
	up += lift
	var low := up * 0.62 + 1.0 + lift * 0.38
	play([{"t": 5.2, "from": c + a * far_a + Vector3.UP * up, "to": c + b * far_b + Vector3.UP * low, "look": c + Vector3.UP * high * 0.45, "look2": c + Vector3.UP * high * 0.50,
		"title": isl.name, "line": Lore.LINES.get(isl.name, ""), "fov": 58.0, "fov2": 50.0}] + _second_look(isl.name), func():
			if note != "":
				main.hud.toast(note, "flag", 5.0))


func _too_close(eye: Vector3, at: Vector3) -> int:
	## How much of the view has something in the first stretch of it.
	var n := 0
	for x in [-0.25, 0.0, 0.25]:
		var to := eye + (at - eye).rotated(Vector3.UP, x)
		var hit: Dictionary = main.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, to, 1))
		if not hit.is_empty() and (hit.position as Vector3).distance_to(eye) < 13.0:
			n += 1
	return n


func _second_look(n: String) -> Array:
	var more: Array = reels.gag(n)
	if not more.is_empty():
		more[0]["dip"] = true
	return more


# ---------------------------------------------------------------- whose isle it is

func isle_won(n: String, how: String, first: bool) -> void:
	won_last = [n, how]
	if first:
		later("isle_home" if n == "Home Isle" else "isle1")
	elif main.lease.abroad() == 1:
		later("isle1")
	elif main.lease.count() == 4:
		later("isle4")
	elif main.lease.count() == main.lease.ENOUGH:
		later("isle8")
	elif main.lease.count() == main.lease.Leases.ISLES.size():
		later("isle_all")


func _flag_shot(n: String, words: String, secs := 5.0) -> Dictionary:
	## Round the pole, looking up it.
	var s: Dictionary = main.lease.sites.get(n, {})
	if s.is_empty():
		return _back(0.4)
	var at: Vector3 = s.pole
	var out: Vector3 = Basis(Vector3.UP, s.yaw) * Vector3(0, 0, -1)
	return {"t": secs, "from": at + out.rotated(Vector3.UP, 0.7) * 8.0 + Vector3.UP * 1.2, "to": at + out.rotated(Vector3.UP, 0.1) * 6.6 + Vector3.UP * 2.6, "look": at + Vector3.UP * 3.0, "look2": at + Vector3.UP * 5.8, "fov": 52.0, "say": words}


func _clerk_shot(n: String, words: String, secs := 5.0) -> Dictionary:
	var s: Dictionary = main.lease.sites.get(n, {})
	if s.is_empty():
		return _back(0.4)
	var out: Vector3 = Basis(Vector3.UP, s.yaw) * Vector3(0, 0, -1)
	return {"t": secs, "dip": true, "from": s.at + out.rotated(Vector3.UP, -0.5) * 4.4 + Vector3.UP * 1.7, "to": s.at + out.rotated(Vector3.UP, -0.2) * 3.2 + Vector3.UP * 1.6, "look": s.at + Vector3.UP * 1.25, "fov": 46.0, "say": words}


func _back(secs := 0.5) -> Dictionary:
	return {"t": secs, "tod": -1.0, "rain": 0.0, "dip": true, "from": main.player.global_position + Vector3(0, 6, 7), "look": main.player.global_position}


func _scene_isle_home() -> void:
	play([_flag_shot("Home Isle", "One flag down, one flag up. It's a small isle. It's a start."),
		_clerk_shot("Home Isle", "The clerk's asked if he can stay. He's brought his own cup."),
		{"t": 5.6, "dip": true, "from": Vector3(150, 26, -120), "to": Vector3(166, 18, -136), "look": Vector3(main.FORT_C) + Vector3(0, 6, 0), "fov": 48.0, "say": "And in a fort a long way to the north-east, somebody takes a pin out of a map, and looks for the other pins."},
		_back()])


func _scene_isle1() -> void:
	var n: String = won_last[0]
	play([_flag_shot(n, {"bought": "Nobody's ever bought one before. They've had to look up what happens next.", "starved": "They went at first light. They'd eaten the last biscuit, and then they'd eaten the tin.", "locals": "It turns out there's a lot of people in a village, once they're all pointing the same way."}.get(won_last[1], "They've gone. They've left a hat.")),
		_clerk_shot(n, "Everybody's had a go at sitting at the table. It's a bit low."), _back()], func(): later("meanwhile1"))


func _scene_isle4() -> void:
	play([_flag_shot(won_last[0], "Four, now. You can see one from another, on a clear day, if you know which flag to look for."),
		{"t": 5.4, "dip": true, "from": Vector3(38, 12, 28), "to": Vector3(27, 7, 20), "look": Vector3(4, 5, 0), "fov": 52.0, "say": "People have started waving. Isle to isle. It takes both arms."},
		_back()])


func _scene_isle8() -> void:
	play([{"t": 6.0, "from": Vector3(262, 34, 244), "to": Vector3(282, 18, 268), "look": Vector3(322, 6, 304), "fov": 50.0, "tod": 0.72, "say": "Off the south-east, where there's nothing on the chart, there's something on the water."},
		{"t": 5.4, "dip": true, "from": Vector3(34, 9, 24), "to": Vector3(23, 5.5, 13), "look": Vector3(10, 3, -3), "tod": 0.30, "say": "Captain Brine has painted his rowing boat. He's put a number on it. The number's one."},
		_back()])


func _scene_isle_all() -> void:
	play([_flag_shot(won_last[0], "That's all of them. Every one. There isn't a red flag left to take down."),
		{"t": 5.4, "dip": true, "from": Vector3(142, 19, -18), "to": Vector3(126, 12, -28), "look": Vector3(105, 10, -50), "fov": 54.0, "say": "There's just the one with a boat under it."},
		_back()])


func _north(words: String, secs := 5.6) -> Dictionary:
	return {"t": secs, "from": Vector3(58, 20, -96), "to": Vector3(36, 12, -124), "look": Vector3(0, 26, -215), "look2": Vector3(0, 32, -215), "tod": 0.70, "rain": 0.9, "dip": true, "say": words, "flash": [1.4, 2.0, 4.1]}


func _scene_storm() -> void:
	play([_north("There's a storm up here that's been in the same place for as long as anybody's had weather.", 5.0),
		{"t": 5.2, "from": Vector3(-30, 9, -150), "to": Vector3(-14, 7, -172), "look": Vector3(0, 12, -215), "look2": Vector3(0, 9, -215), "tod": 0.70, "rain": 0.6, "say": "The Redsails don't collect from it. They sent a man once. It sent back his hat.", "flash": [0.8, 3.4]},
		{"t": 4.2, "from": Vector3(9, 4.6, -196), "to": Vector3(6, 3.8, -202), "look": Vector3(0, 4.0, -215), "tod": 0.70, "rain": 0.6, "say": "There's an isle in the middle, and there's somebody on it with a crown, and he's not expecting company.", "flash": [1.9]},
		_back()])


func fleet(b: Node) -> void:
	## Everybody who came, and what they came in.
	if not wanted():
		return
	var list: Array = b.friends
	var at: Vector3 = main.boat.global_position
	var f: Vector3 = main.boat.forward()
	var side := f.cross(Vector3.UP).normalized()
	var shots_: Array = [{"t": 4.6, "from": at - f * 34.0 + Vector3.UP * 15.0 + side * 22.0, "to": at - f * 22.0 + Vector3.UP * 9.0 + side * 16.0, "look": at + f * 6.0, "tod": 0.30, "rain": 0.0, "say": "They came. It has to be said that they came in all sorts."}]
	var odd := ["The Damp Squib", "Up and Over", "The Flock", "The Undercard", "Self-Raising", "The Paperweight", "Nobody Aboard"]
	var picks := list.filter(func(o): return o.called in odd).slice(0, 3)
	for o in picks:
		var p: Vector3 = o.global_position + Vector3.UP * (1.4 + o.lift)
		shots_.append({"t": 2.7, "from": p + side * 9.0 + f * 5.0 + Vector3.UP * 2.6, "to": p + side * 7.4 + f * 5.4 + Vector3.UP * 2.0, "look": p, "fov": 46.0, "say": "%s: %s." % [o.called, main.lease.Leases.ISLES[o.isle].ship[1]]})
	var her: Vector3 = main.battle.MeridianScript.POS
	shots_.append({"t": 4.8, "dip": true, "from": her - f * 58.0 + Vector3.UP * 16.0 - side * 18.0, "to": her - f * 46.0 + Vector3.UP * 11.0 - side * 10.0, "look": her + Vector3.UP * 7.0, "fov": 48.0, "say": "And at the other end of the water, all in a row, and all exactly the same distance apart, there was the Admiral."})
	play(shots_)
	_strike_up("sea")


func ending(done: Callable) -> bool:
	## After the Admiral, and before the bit with the numbers in it.
	if not wanted() or not main.might.told("scene_ending"):
		return false
	_scene_ending(done)
	return true


func _scene_ending(done := Callable()) -> void:
	var b: Node3D = main.boat
	var moored: Vector3 = b.global_position
	var home: Vector3 = Vector3.ZERO
	play([
		{"t": 5.6, "from": Vector3(296, 34, 264), "to": Vector3(282, 26, 254), "look": Vector3(386, 4, 330), "look2": Vector3(416, 4, 344), "tod": 0.24, "rain": 0.0, "say": "They went home. It took a while. They'd brought a lot of tables."},
		{"t": 5.6, "dip": true, "from": Vector3(34, 9, 24), "to": Vector3(23, 5.5, 13), "look": Vector3(10, 3, -3), "tod": 0.30, "say": "Captain Brine told everybody. By Thursday you were nine feet tall."},
		{"t": 5.4, "dip": true, "from": Vector3(-196, 12, 178), "to": Vector3(-206, 8, 170), "look": Vector3(-226, 5, 158), "tod": 0.40, "say": "At Driftmarket they named a sail after you. It's not a big sail. It's a good one."},
		{"t": 5.4, "dip": true, "from": Vector3(-176, 20, 330), "to": Vector3(-190, 14, 316), "look": Vector3(-212, 8, 292), "tod": 0.46, "say": "On the Mainland the goats held a meeting about who owned it. It was the goats."},
		{"t": 5.4, "dip": true, "from": Vector3(142, 19, -18), "to": Vector3(126, 12, -28), "look": Vector3(105, 10, -50), "tod": 0.56, "say": "On Breezy Isle they made kites out of the leases. The small print flew best."},
		{"t": 5.4, "dip": true, "from": Vector3(-130, 10, -30), "to": Vector3(-140, 6, -20), "look": Vector3(-205, 12, 35), "tod": 0.72, "say": "And in the evenings, if you listened, you could hear absolutely nothing going wrong."},
		{"t": 6.6, "dip": true, "from": home + Vector3(46, 7, 26), "to": home + Vector3(56, 13, 40), "look": home + Vector3(28, 2, 3), "look2": home + Vector3(10, 3, -2), "tod": 0.27, "title": "Seaward Trials", "line": "And then, because it was a nice day, a small boat went out again.", "do": func(): b.global_position = main.BOAT_DOCK},
	], func():
		if encore.is_valid():
			b.global_position = moored
		if done.is_valid():
			done.call())
	_strike_up("after")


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
	if not is_instance_valid(c.n):
		return
	if c.has("beast"):
		_animal(c, _delta)
		return
	if c.get("own", false):
		var fast := _walk_on(c, _delta)
		c.n.animate(_delta, c.act if fast < 0.05 else "idle", fast)
		if fast > 0.05:
			return
	elif c.has("lent"):
		c.lent["act"] = c.act
		c.lent["yaw0"] = c.yaw
	if c.has("cat"):
		var r: Node3D = c.n
		r.joint("tail").rotation = Vector3(0, 0.6 * sin(main.time * 1.7), 0)
		r.joint("head").rotation.y = 0.5 * sin(main.time * 0.5)
		r.pose()
		return
	var f: Node3D = c.n
	if c.act in ["sleep", "lie"]:
		return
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


func _animal(c: Dictionary, delta: float) -> void:
	## Near enough. They've not got long, and nobody's looking at their feet.
	c.u += delta
	var u: float = c.u
	var r: Node3D = c.r
	var fast := _walk_on(c, delta)
	c.go = lerpf(c.go, minf(fast / 1.6, 1.0), clampf(delta * 8.0, 0.0, 1.0))
	var go: float = c.go
	var js: Dictionary = r.joints
	var set_to := func(j: String, v: Vector3) -> void:
		if js.has(j):
			js[j].rotation = v
	if js.has("fore_l") and js.has("hind_l"):
		var lie := 1.0 if c.act == "lie" else 0.0
		var sat: bool = c.act == "sit"
		for q in ["l", "r"]:
			var ph := u * 9.0 + (0.0 if q == "l" else PI)
			set_to.call("fore_" + q, Vector3(-0.45 if sat else lerpf(0.6 * sin(ph) * go, 1.25, lie), 0, 0))
			set_to.call("paw_" + q, Vector3(0.0 if sat else lerpf(-0.8 * maxf(cos(ph), 0.0) * go, -2.2, lie), 0, 0))
			set_to.call("hind_" + q, Vector3(-1.2 if sat else lerpf(-0.6 * sin(ph) * go, -1.15, lie), 0, 0))
			set_to.call("hock_" + q, Vector3(1.6 if sat else lerpf(0.7 * maxf(-cos(ph), 0.0) * go, 2.1, lie), 0, 0))
		js["body"].rotation.x = 0.55 if sat else 0.0
		if c.stand > 0.0 and not sat:
			js["body"].position.y = c.stand * lerpf(1.0, 0.42, lie) + 0.02 * absf(sin(u * 9.0)) * go
		set_to.call("head", Vector3((-0.50 if sat else -0.45 * lie) + 0.05 * sin(u * 1.1), 0.45 * sin(u * 0.5) + c.get("turn", 0.0), 0))
		set_to.call("tail", Vector3(-0.9 if sat else 0.0, 0.6 * sin(u * 1.5), 0))
		set_to.call("jaw", Vector3(-0.10 - 0.12 * absf(sin(u * 5.0)) if c.beast == "goat" else 0.0, 0, 0))
	else:
		set_to.call("head", Vector3(0.10 * sin(u * 1.3) - 0.45 * smoothstep(0.75, 0.95, sin(u * 0.7)), 0.6 * snappedf(sin(u * 0.8), 0.5) + c.get("turn", 0.0), 0))
		for q in ["l", "r"]:
			var ph := u * 11.0 + (0.0 if q == "l" else PI)
			set_to.call("leg_" + q, Vector3(0.6 * sin(ph) * go, 0, 0))
			if c.act == "fly":
				set_to.call("wing_" + q, Vector3(0, 0, (0.35 + 0.75 * sin(u * c.get("beat", 9.0))) * (1.0 if q == "r" else -1.0)))
	r.pose()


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
	pimm.set_shader_parameter("brow_shape", Vector4(0.0440, -0.34, 0.0048, 0.0260))
	pimm.set_shader_parameter("mouth_shape", Vector4(-0.1083, 0.0215, -0.10, 0.12))
	pimm.set_shader_parameter("lid", Vector2(0.0, 0.0))
	pimm.set_shader_parameter("stubble", 0.0)
	pimm.set_shader_parameter("brow_color", Color(0.62, 0.36, 0.16))
	for o in others:
		_put(o[0], o[1], Vector3(1.75, 0, -0.85), PI + 0.45, {}, o[2] if o.size() > 2 else "idle")
	var first := _view("all")
	first.merge({"t": 3.6, "top": "Meanwhile, aboard the Red Meridian", "cue": "meridian", "rain": 0.0, "tod": 0.36})
	bits.push_front(first)
	play(bits)


func _scene_meanwhile1() -> void:
	_meanwhile([
		_says("Pimm", "Admiral? Somebody's won one of the isles back, ma'am. They shoved the clerk.", "door"),
		_says("Admiral Crake", "\"Somebody.\""),
		_says("Pimm", "A sailor. In a small boat. We thought it was a bath, at first."),
		_says("Admiral Crake", "Then somebody had better go and ask for it back. With a table. Nicely."),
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
