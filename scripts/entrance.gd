extends CanvasLayer
## The first time a great foe sees you: everything slows, the camera goes and has a look
## at it, and its name goes up. Once each, two seconds, and any button gets you out of it.

const Kit = preload("res://scripts/hud_kit.gd")
# title on the bar: what kind of thing it is, how far back to stand, how high to look, and what's to be said
const FOES := {
	"The Bogtoad Mother": ["queen", 6.4, 1.5, "She was here first."],
	"The Ironshell": ["ironshell", 6.6, 1.4, "It's a door. It's also what's behind the door."],
	"The Barnacle King": ["barnacle", 8.0, 1.8, "He'd like his room back."],
	"Captain Redmane": ["captain", 4.2, 1.5, "He's been looking forward to this."],
	"The Thunderhawk": ["thunderhawk", 7.5, 0.2, "It was a normal size on Tuesday."],
	"Old Gulper": ["gulper", 8.4, 2.0, "Hold on to something."],
	"The Rime Jarl": ["jarl", 7.0, 2.2, "He came down to complain. He's still complaining."],
	"The Sexton": ["sexton", 6.8, 2.2, "There's a plot with your name on it."],
	"The Laird": ["laird", 7.6, 2.0, "All of this is his."],
	"The Adjudicator": ["adjudicator", 9.6, 3.4, "It's seen better entrants. It says that to everybody."],
	"The Foreman": ["foreman", 7.4, 2.4, "It has not been told."],
	"Air Commodore Loft": ["loft", 4.6, 1.5, "He isn't looking down. Please don't mention down."],
	"Mothilda": ["mothilda", 8.4, 0.6, "She'd like it known that she's cold."],
	"Mr Stoutly": ["manager_stoutly", 6.2, 1.7, "He's let the brake off."],
	"Debit & Credit": ["manager_twin", 5.4, 1.5, "It always balances."],
	"Mr Highmark": ["manager_highmark", 9.4, 4.2, "He'd rather you spoke up."],
	"Mr Approval": ["manager_stamper", 9.0, 3.4, "Kindly stand on the cross."],
	"The Squall King": ["boss", 8.6, 2.0, "All that weather. All of it his."],
	"Admiral Crake": ["crake", 4.4, 1.6, "The whole afternoon's been set aside for you."],
}
const LONG := 2.3              # seconds, by the clock on the wall
const SLOW := 0.28

var main: Node
var enabled := OS.has_feature("template")     # the tests have fights to get on with
var on := false
var title := ""
var foe: Node3D
var cam: Camera3D
var began := 0
var was: Camera3D
var side := 1.0
var seen_title := ""
var board: Control


func great(kind: String) -> bool:
	return FOES.values().any(func(q): return q[0] == kind)


func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	board = Control.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.draw.connect(_draw_board)
	add_child(board)
	visible = false


func _process(_delta: float) -> void:
	if on:
		_play()
		return
	if not enabled:
		return
	var now: String = main.hud.boss_name
	if now == "":
		seen_title = ""
	elif now != seen_title and main.state == "play" and not get_tree().paused and (main.player.is_on_floor() or main.player.in_boat):
		# Feet on the ground first. Nobody wants to be stopped half way through a fall.
		seen_title = now
		if FOES.has(now) and not main.player.in_boat and main.player.health > 0:
			_find(now)


func _find(what: String) -> void:
	var best := 60.0
	foe = null
	for e in get_tree().get_nodes_in_group("enemies") + get_tree().get_nodes_in_group("hittable"):
		if main.might._kind(e) == FOES[what][0]:
			var d: float = e.global_position.distance_to(main.player.global_position)
			if d < best:
				best = d
				foe = e
	if foe != null and main.might.told("met_" + str(FOES[what][0])):
		title = what
		_begin()


func _begin() -> void:
	on = true
	began = Time.get_ticks_msec()
	was = get_viewport().get_camera_3d()
	cam = Camera3D.new()
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	cam.fov = was.fov
	cam.far = was.far
	main.add_child(cam)
	cam.global_transform = was.global_transform
	cam.make_current()
	side = 1.0 if randf() < 0.5 else -1.0
	main.player.controls_enabled = false
	main.player.clear_buffers()
	main.player.velocity.x = 0.0
	main.player.velocity.z = 0.0
	main.hud.visible = false
	main.hud._card = {}
	main.hud._cards.clear()
	visible = true
	main.play_sfx("roar")


func _age() -> float:
	return (Time.get_ticks_msec() - began) / 1000.0


func _play() -> void:
	var t := _age()
	var skip: bool = t > 0.35 and ["attack", "jump", "interact", "roll", "pause"].any(func(a): return Input.is_action_just_pressed(a))
	if t >= LONG or skip or not is_instance_valid(foe) or main.player.health <= 0 or main.state != "play":
		_end()
		return
	Engine.time_scale = SLOW
	_turn_to_you()
	main.player.invuln = maxf(main.player.invuln, 1.0)
	var f: Array = FOES[title]
	var at: Vector3 = foe.global_position + Vector3.UP * float(f[2])
	# From your side of it, low, and a step round.
	var out: Vector3 = (main.player.global_position - foe.global_position) * Vector3(1, 0, 1)
	out = (out.normalized() if out.length() > 0.5 else Vector3.BACK).rotated(Vector3.UP, 0.42 * side)
	var back: float = float(f[1]) * lerpf(1.12, 0.92, t / LONG)
	var eye := at + out * back + Vector3.DOWN * float(f[2]) * 0.62
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, eye, 1)) if cam.is_inside_tree() else {}
	if not hit.is_empty():
		eye = hit.position + (at - hit.position).normalized() * 0.5
	var there := Transform3D(Basis.IDENTITY, eye).looking_at(at, Vector3.UP)
	var k := smoothstep(0.0, 0.42, t) * (1.0 - smoothstep(LONG - 0.38, LONG, t))
	cam.global_transform = was.global_transform.interpolate_with(there, k)
	cam.fov = lerpf(was.fov, 52.0, k)
	board.queue_redraw()


func _exit_tree() -> void:
	if on:
		Engine.time_scale = 1.0


func _turn_to_you() -> void:
	## It ought to be looking at you when you look at it.
	var to: Vector3 = (main.player.global_position - foe.global_position) * Vector3(1, 0, 1)
	if to.length() < 0.5:
		return
	to = to.normalized()
	for k in ["face", "facing", "face_dir"]:
		if k in foe and foe.get(k) is Vector3:
			foe.set(k, to)
	if "face_dir" in foe:
		foe.visual.rotation.y = lerp_angle(foe.visual.rotation.y, atan2(-to.x, -to.z), 0.2)


func _end() -> void:
	on = false
	visible = false
	Engine.time_scale = 1.0
	if is_instance_valid(was):
		was.make_current()
	cam.queue_free()
	main.hud.visible = true
	if main.state == "play" and main.player.health > 0:
		main.player.controls_enabled = true
	main.player.invuln = maxf(main.player.invuln, 0.8)
	main.player.input_lock = 0.12


func _draw_board() -> void:
	var s := board.size
	var t := _age()
	var k := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(LONG - 0.32, LONG, t))
	var bar := s.y * 0.115 * k
	board.draw_rect(Rect2(0, 0, s.x, bar), Color(0.02, 0.02, 0.04))
	board.draw_rect(Rect2(0, s.y - bar, s.x, bar), Color(0.02, 0.02, 0.04))
	var a := smoothstep(0.35, 0.7, t) * (1.0 - smoothstep(LONG - 0.45, LONG - 0.1, t))
	if a <= 0.01:
		return
	var y := s.y * 0.805
	Kit.text(board, Vector2(0, y), title, 96, Color(Kit.GOLD, a), HORIZONTAL_ALIGNMENT_CENTER, s.x, Kit.TITLE, 16)
	Kit.text(board, Vector2(0, y + 40), FOES[title][3], 26, Color(Kit.PARCH, a), HORIZONTAL_ALIGNMENT_CENTER, s.x, Kit.BODY, 6)
