extends CanvasLayer
## The first thing a new sailor sees: the whole of it, from the air, and then the one small isle in
## the middle of it with them on. Any button gets on with it.

const Kit = preload("res://scripts/hud_kit.gd")
# [seconds, from, to, looking at (from), looking at (to), what's said]
var shots := [
	[7.0, Vector3(128, 42, 205), Vector3(66, 24, 172), Vector3(-30, 10, 60), Vector3(-60, 16, 40), "The isles belonged to whoever was stood on them. It had never been written down. Nobody thought it needed to be."],
	[7.0, Vector3(-150, 7, 195), Vector3(-118, 5, 128), Vector3(-90, 16, 120), Vector3(-62, 20, 100), "Then some people in red turned up, with a great many small tables, and a piece of paper for every one."],
	[6.2, Vector3(58, 20, -96), Vector3(34, 11, -128), Vector3(0, 26, -215), Vector3(0, 32, -215), "The papers said that all of it was theirs. The isles, and the sea, and any weather."],
	[6.6, Vector3(46, 40, 52), Vector3.ZERO, Vector3(0, 4, 0), Vector3.ZERO, "And on Home Isle, one morning, somebody looked out of a window, and there was a table outside."],
]
# and what it's like out: [time of day, rain], or as you find it
const SKIES := [[], [0.34, 0.0], [0.70, 0.90], []]
const FLASHES := {2: [1.2, 2.6, 4.3, 4.45]}
const DIP := 0.45              # seconds of dark between one and the next

var main: Node
var on := false
var shot := 0
var t := 0.0
var cam: Camera3D
var board: Control
var last := Transform3D()      # where the game's own camera wants to be
var last_fov := 65.0
var tod := 0.3
var bolt := 0.0


func _ready() -> void:
	layer = 45
	board = Control.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.draw.connect(_draw_board)
	add_child(board)
	visible = false


func begin() -> void:
	on = true
	visible = true
	shot = -1
	t = 0.0
	_find_a_table()
	main.state = "opening"
	main.hud.visible = false
	main.player.controls_enabled = false
	tod = main.tod
	cam = Camera3D.new()
	cam.fov = 58.0
	cam.far = 1500.0
	main.add_child(cam)
	cam.global_transform = Transform3D(Basis.IDENTITY, shots[0][1]).looking_at(shots[0][3], Vector3.UP)
	# The game's camera has a moment to find its place, in the dark, and then it waits.
	main.cam_rig.snap()


func _find_a_table() -> void:
	## One of theirs, with somebody sat at it and nothing in the way.
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for n in ["Hookspire", "Stone Isle", "Ruin Isle", "Lenswick", "Gull Rock", "Clinker's Rock", "Breezy Isle"]:
		var s: Dictionary = main.lease.sites.get(n, {})
		if s.is_empty():
			continue
		var out := Basis(Vector3.UP, s.yaw) * Vector3(0, 0, -1)
		for turn in [1.0, -1.0]:
			var side := out.cross(Vector3.UP) * float(turn)
			var from: Vector3 = s.at + out * 8.0 + side * 4.0 + Vector3.UP * 2.9
			var to: Vector3 = s.at + out * 6.0 + side * 1.5 + Vector3.UP * 2.1
			var mid: Vector3 = s.at + Vector3.UP * 1.4
			var clear := true
			for eye in [from, from.lerp(to, 0.5), to]:
				for aim in [mid, mid + side * 1.4, mid - side * 1.4]:
					clear = clear and space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye.lerp(aim, 0.72), 1)).is_empty()
			if clear:
				shots[1][1] = from
				shots[1][2] = to
				shots[1][3] = mid
				shots[1][4] = mid
				return


func _process(delta: float) -> void:
	if not on:
		return
	t += delta
	board.queue_redraw()
	if shot < 0:
		if t < 0.7:
			return
		last = main.cam_rig.cam.global_transform
		last_fov = main.cam_rig.cam.fov
		cam.make_current()
		main.cam_rig.set_process(false)
		shot = 0
		t = 0.0
	if t > 0.3 and ["attack", "jump", "interact", "roll", "pause", "ui_accept"].any(func(a): return InputMap.has_action(a) and Input.is_action_just_pressed(a)):
		_end()
		return
	var s: Array = shots[shot]
	if t >= s[0]:
		shot += 1
		t = 0.0
		if shot >= shots.size():
			_end()
			return
		s = shots[shot]
	_sky(delta)
	var k: float = t / s[0]
	if shot < shots.size() - 1:
		var eye: Vector3 = (s[1] as Vector3).lerp(s[2], k)
		cam.global_transform = Transform3D(Basis.IDENTITY, eye).looking_at((s[3] as Vector3).lerp(s[4], k), Vector3.UP)
	else:
		# Round and down, until it's looking over your shoulder.
		var e := smoothstep(0.0, 1.0, k)
		var from := Transform3D(Basis.IDENTITY, s[1]).looking_at(s[3], Vector3.UP)
		var way := from.interpolate_with(last, e)
		way.origin += Vector3(12.0, 3.0, -6.0) * sin(e * PI) * 0.8
		cam.global_transform = way
		cam.fov = lerpf(58.0, last_fov, e)
	# The sea and the sky go by where the camera is.
	main.cam_rig.global_position = cam.global_position


func _sky(delta: float) -> void:
	var is_: Array = SKIES[shot]
	main.tod = tod if is_.is_empty() else is_[0]
	main.rain = 0.0 if is_.is_empty() else is_[1]
	main.rain_target = main.rain
	bolt = maxf(bolt - delta * 3.4, 0.0)
	for at in FLASHES.get(shot, []):
		if t >= at and t - delta < at:
			bolt = 0.8
			main.play_sfx("thunder")


func _end() -> void:
	on = false
	main.tod = tod
	main.rain = 0.0
	main.rain_target = 0.0
	visible = false
	main.cam_rig.set_process(true)
	main.cam_rig.snap()
	main.cam_rig.cam.make_current()
	cam.queue_free()
	main.hud.visible = true
	main.state = "play"
	main.player.controls_enabled = true
	main.player.input_lock = 0.25
	main.player.clear_buffers()
	main.hud.show_message("Welcome to Seaward Trials!\nThat's Captain Brine, behind the barrel. He'd like a word.", 6.0)


func _draw_board() -> void:
	var s := board.get_viewport_rect().size
	if shot < 0:
		board.draw_rect(Rect2(Vector2.ZERO, s), Color(0.01, 0.01, 0.03))
		return
	var whole: float = shots[shot][0]
	var final: bool = shot == shots.size() - 1
	var dark := 1.0 - smoothstep(0.0, DIP, t)
	if not final:
		dark = maxf(dark, smoothstep(whole - DIP, whole, t))
	if dark > 0.0:
		board.draw_rect(Rect2(Vector2.ZERO, s), Color(0.01, 0.01, 0.03, dark))
	if bolt > 0.0:
		board.draw_rect(Rect2(Vector2.ZERO, s), Color(0.86, 0.91, 1.0, bolt * 0.62))
	var bar := s.y * 0.105 * (1.0 - smoothstep(whole - 1.1, whole - 0.1, t) if final else 1.0)
	board.draw_rect(Rect2(0, 0, s.x, bar), Color(0.01, 0.01, 0.03))
	board.draw_rect(Rect2(0, s.y - bar, s.x, bar), Color(0.01, 0.01, 0.03))
	var a := smoothstep(0.5, 1.3, t) * (1.0 - smoothstep(whole - 1.1, whole - 0.4, t))
	var words: String = shots[shot][5]
	var wide := s.x * 0.76
	var at := Vector2(s.x * 0.12, s.y * (0.835 if Kit.width(words, 28, Kit.BODY) < wide else 0.795))
	board.draw_multiline_string_outline(Kit.BODY, at, words, HORIZONTAL_ALIGNMENT_CENTER, wide, 28, 3, 8, Color(0.05, 0.04, 0.07, a))
	board.draw_multiline_string(Kit.BODY, at, words, HORIZONTAL_ALIGNMENT_CENTER, wide, 28, 3, Color(0.98, 0.95, 0.88, a))
	if shot == 0:
		Kit.text(board, Vector2(0, s.y - bar * 0.38), "any button to skip", 16, Color(1, 1, 1, 0.45 * smoothstep(1.5, 2.5, t) * (1.0 - smoothstep(whole - 1.0, whole - 0.4, t))), HORIZONTAL_ALIGNMENT_RIGHT, s.x - 26.0, Kit.PLAIN)
