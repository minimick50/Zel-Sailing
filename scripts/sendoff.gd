extends CanvasLayer
## They come in with their name in lights, so it's only polite to see them out. The first time each great
## foe goes down: slow, a step back, and a last word on the matter. Any button and it's over.

const Kit = preload("res://scripts/hud_kit.gd")
const Entrance = preload("res://scripts/entrance.gd")
const LAST := {
	"Mr Stoutly": "He'd like it noted that he never stood up.",
	"Debit & Credit": "It's come out uneven. They'll be at it all night.",
	"Mr Highmark": "He's come down in the world. It's nice down here.",
	"Mr Approval": "Approved.",
	"The Bogtoad Mother": "She's gone to have a word with herself.",
	"The Ironshell": "It's still a door. It's only that it's open now.",
	"The Barnacle King": "The room is available from Monday.",
	"Captain Redmane": "He'd like it known that he slipped.",
	"The Thunderhawk": "It'll be a normal size again by Thursday.",
	"Old Gulper": "You can let go of something now.",
	"The Rime Jarl": "No further complaints have been received.",
	"The Sexton": "He's having a lie down. He's earned it.",
	"The Laird": "Some of this is his.",
	"The Foreman": "It has been told.",
	"The Adjudicator": "The court will take a short recess. It'll be about a century.",
	"Air Commodore Loft": "He'd love to come down, if it's all the same to you.",
	"Mothilda": "Somebody's lent her a blanket.",
	"The Squall King": "The weather's under new management.",
	"Admiral Crake": "Her afternoon's free again.",
}
const LONG := 2.7
const SLOW := 0.30

var main: Node
var enabled := OS.has_feature("template")     # the tests have fights to get on with
var on := false
var title := ""
var foe: Node3D
var at := Vector3.ZERO
var out := Vector3.BACK
var began := 0
var cam: Camera3D
var was: Camera3D
var board: Control
var look_t := 0


func _ready() -> void:
	layer = 41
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
	if not enabled or main.player == null:
		return
	var now: String = main.hud.boss_name
	if LAST.has(now):
		if now != title:
			title = now
			foe = null
		look_t += 1
		if not is_instance_valid(foe) and look_t % 20 == 0:
			foe = null
			for e in get_tree().get_nodes_in_group("enemies"):
				if main.might._kind(e) == Entrance.FOES[now][0] and (foe == null or e.global_position.distance_to(main.player.global_position) < foe.global_position.distance_to(main.player.global_position)):
					foe = e
		if is_instance_valid(foe):
			at = foe.global_position
	elif title != "":
		var beaten: bool = not is_instance_valid(foe) or foe.get("dead") == true
		if main.managers.LIST.any(func(q): return q.name == title):
			# They go back to their desks if you leave them to it. That's not the same thing.
			beaten = is_instance_valid(foe) and foe.get("dead") == true
		if beaten and at != Vector3.ZERO and main.state == "play" and main.player.health > 0 and main.died_timer < 0.0 and not main.player.in_boat and at.distance_to(main.player.global_position) < 45.0 and main.might.told("bye_" + title):
			_begin()
		else:
			title = ""
			at = Vector3.ZERO


func _begin() -> void:
	on = true
	visible = true
	began = Time.get_ticks_msec()
	was = get_viewport().get_camera_3d()
	cam = Camera3D.new()
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	cam.fov = was.fov
	cam.far = was.far
	main.add_child(cam)
	cam.global_transform = was.global_transform
	cam.make_current()
	out = (main.player.global_position - at) * Vector3(1, 0, 1)
	out = out.normalized() if out.length() > 0.5 else Vector3.BACK
	main.player.controls_enabled = false
	main.player.clear_buffers()
	main.player.velocity.x = 0.0
	main.player.velocity.z = 0.0
	main.hud.visible = false
	main.play_sfx("toll")


func _age() -> float:
	return (Time.get_ticks_msec() - began) / 1000.0


func _play() -> void:
	if not is_instance_valid(was):
		was = main.cam_rig.cam
	var t := _age()
	var skip: bool = t > 0.4 and ["attack", "jump", "interact", "roll", "pause"].any(func(a): return Input.is_action_just_pressed(a))
	if t >= LONG or skip or main.player.health <= 0 or main.state != "play":
		_end()
		return
	Engine.time_scale = SLOW
	main.player.invuln = maxf(main.player.invuln, 1.0)
	main.player.visual.visible = true
	# From over your shoulder, and backing off.
	var u := t / LONG
	var mid := at + Vector3.UP * 1.5
	var side := out.rotated(Vector3.UP, lerpf(0.85, 0.45, u))
	var eye := mid + side * lerpf(6.0, 9.5, u) + Vector3.UP * lerpf(0.6, 3.0, u)
	var hit := cam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(mid, eye, 1))
	if not hit.is_empty():
		eye = hit.position + (mid - hit.position).normalized() * 0.5
	var there := Transform3D(Basis.IDENTITY, eye).looking_at(mid.lerp(main.player.global_position + Vector3.UP, 0.25), Vector3.UP)
	var k := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(LONG - 0.42, LONG, t))
	cam.global_transform = was.global_transform.interpolate_with(there, k)
	cam.fov = lerpf(was.fov, 54.0, k)
	board.queue_redraw()


func _end() -> void:
	on = false
	visible = false
	title = ""
	at = Vector3.ZERO
	Engine.time_scale = 1.0
	(was if is_instance_valid(was) else main.cam_rig.cam).make_current()
	cam.queue_free()
	main.hud.visible = true
	if main.state == "play" and main.player.health > 0:
		main.player.controls_enabled = true
	main.player.input_lock = 0.12


func _exit_tree() -> void:
	if on:
		Engine.time_scale = 1.0


func _draw_board() -> void:
	if not on:
		return
	var s := board.size
	var t := _age()
	var k := smoothstep(0.0, 0.35, t) * (1.0 - smoothstep(LONG - 0.34, LONG, t))
	var bar := s.y * 0.115 * k
	board.draw_rect(Rect2(0, 0, s.x, bar), Color(0.02, 0.02, 0.04))
	board.draw_rect(Rect2(0, s.y - bar, s.x, bar), Color(0.02, 0.02, 0.04))
	var a := smoothstep(0.3, 0.7, t) * (1.0 - smoothstep(LONG - 0.5, LONG - 0.12, t))
	if a <= 0.01:
		return
	var y := s.y * 0.805
	Kit.text(board, Vector2(0, y), title, 82, Color(Kit.PARCH, a * 0.9), HORIZONTAL_ALIGNMENT_CENTER, s.x, Kit.TITLE, 16)
	# Crossed off.
	var w := Kit.width(title, 82, Kit.TITLE) * smoothstep(0.7, 1.15, t)
	board.draw_line(Vector2(s.x * 0.5 - Kit.width(title, 82, Kit.TITLE) * 0.5 - 8.0, y - 22), Vector2(s.x * 0.5 - Kit.width(title, 82, Kit.TITLE) * 0.5 - 8.0 + w * 1.02 + 10.0, y - 27), Color(0.80, 0.16, 0.14, a), 7.0, true)
	Kit.text(board, Vector2(0, y + 40), LAST[title], 26, Color(Kit.PARCH, a), HORIZONTAL_ALIGNMENT_CENTER, s.x, Kit.BODY, 6)
