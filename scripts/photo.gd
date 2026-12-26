extends CanvasLayer
## Photo mode. Everything stops where it is; you get the camera, the hour, a filter and
## a word with whoever's in the picture. Pictures go in your own Pictures folder.

const Kit = preload("res://scripts/hud_kit.gd")
const Keys = preload("res://scripts/key_names.gd")
const LENS = preload("res://shaders/lens.gdshader")
const REACH := 45.0            # how far from the hero the camera can wander
const FILTERS := ["None", "Late Afternoon", "Storybook", "Old Print", "Pen and Ink", "Half Remembered", "Cold Snap"]
# What the hero can be asked to do. joint: angles, on top of wherever they happened to be.
const POSES := [
	["As you were", {}],
	["Wave", {"chest": Vector3(0.05, 0.10, 0.05), "head": Vector3(0.12, 0.0, 0.10), "arm_l": Vector3(0.12, 0, -0.22), "fore_l": Vector3(0.35, 0, 0), "arm_r": Vector3(2.30, 0, 1.0), "fore_r": Vector3(0.30, 0, 0.35), "hand_r": Vector3.ZERO}],
	["Hands on hips", {"chest": Vector3(0.10, 0, 0), "head": Vector3(0.08, 0.12, 0), "arm_l": Vector3(-0.35, 0, -0.95), "fore_l": Vector3(1.0, 0, 1.45), "arm_r": Vector3(-0.35, 0, 0.95), "fore_r": Vector3(1.0, 0, -1.45), "hand_r": Vector3(-0.4, 0, 0)}],
	["Blade up", {"chest": Vector3(0.12, -0.12, 0), "head": Vector3(0.22, 0.10, 0), "arm_l": Vector3(0.10, 0, -0.45), "fore_l": Vector3(0.70, 0, 0), "arm_r": Vector3(2.35, 0, 0.55), "fore_r": Vector3(0.15, 0, 0), "hand_r": Vector3(-0.05, 0, 0)}],
	["Thinking", {"chest": Vector3(-0.06, 0.12, 0), "head": Vector3(-0.10, -0.18, 0.14), "arm_l": Vector3(0.75, 0.5, -0.05), "fore_l": Vector3(1.45, 0, 0), "arm_r": Vector3(1.05, -0.35, 0.10), "fore_r": Vector3(2.05, 0, 0), "hand_r": Vector3(-0.3, 0, 0)}],
	["Is it over?", {"chest": Vector3(-0.34, 0, 0), "head": Vector3(-0.42, 0, 0), "arm_l": Vector3(0.45, 0, -0.12), "fore_l": Vector3(0.12, 0, 0), "arm_r": Vector3(0.45, 0, 0.12), "fore_r": Vector3(0.12, 0, 0), "hand_r": Vector3(-0.9, 0, 0)}],
]

var main: Node
var on := false
var cam: Camera3D
var was: Camera3D
var veil: ColorRect
var words: Control
var hidden: Array = []         # layers put away while this is up
var filter := 0
var pose := 0
var yaw := 0.0
var pitch := 0.0
var roll := 0.0
var speed := Vector3.ZERO
var hour := 0.0                # the hour it was
var kept := {}                 # the hero's joints as they were
var turned := 0.0
var drawn := []                # was the blade out, and what was on the back
var facing_you := false
var quiet := false             # words put away
var note := ""
var note_t := 0.0
var blink := 0.0
var last := ""                 # where the last one went
var busy := false


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	veil = ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = LENS
	veil.material = m
	veil.visible = false
	add_child(veil)
	words = Control.new()
	words.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.draw.connect(_draw_words)
	add_child(words)
	visible = false


func can_open() -> bool:
	return not on and not main.entrance.on and main.state == "play" and main.player.health > 0 and main.died_timer < 0.0


func open() -> void:
	if not can_open():
		return
	on = true
	was = get_viewport().get_camera_3d()
	cam = Camera3D.new()
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	cam.fov = was.fov
	cam.far = was.far
	cam.near = was.near
	main.add_child(cam)
	cam.global_transform = was.global_transform
	cam.make_current()
	var e := cam.global_basis.get_euler()
	yaw = e.y
	pitch = e.x
	roll = 0.0
	speed = Vector3.ZERO
	hour = main.tod
	filter = 0
	pose = 0
	facing_you = false
	turned = main.player.visual.rotation.y
	kept.clear()
	for k in main.player.j:
		kept[k] = main.player.j[k].quaternion
	var p: Node3D = main.player
	drawn = [p.sword_node.visible, p.sheathed.visible]
	hidden.clear()
	for l in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if l != self and l.visible and l.layer >= 1:
			hidden.append(l)
			l.visible = false
	quiet = false
	visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	main.play_sfx("tick")
	_say("Everybody hold still.")


func close() -> void:
	if not on:
		return
	on = false
	visible = false
	veil.visible = false
	for l in hidden:
		if is_instance_valid(l):
			l.visible = true
	hidden.clear()
	_put_back()
	_set_hour(hour)
	if is_instance_valid(was):
		was.make_current()
	cam.queue_free()
	get_tree().paused = false
	main.player.clear_buffers()
	main.player.input_lock = 0.25


func _put_back() -> void:
	var p: Node3D = main.player
	for k in kept:
		p.j[k].quaternion = kept[k]
	p.visual.rotation.y = turned
	p.sword_node.visible = drawn[0]
	p.sheathed.visible = drawn[1]
	p.rig.pose()


func _set_hour(h: float) -> void:
	main.tod = fposmod(h, 1.0)
	main.last_tod = main.tod      # it's only pretending: no day goes by
	main._update_atmosphere(0.0)


func _say(text: String, secs := 2.6) -> void:
	note = text
	note_t = secs


func _input(event: InputEvent) -> void:
	if not on:
		return
	Keys.note(event)
	if event is InputEventMouseMotion:
		var fine := clampf(cam.fov / 65.0, 0.15, 1.2)
		yaw -= event.relative.x * 0.0035 * main.cam_rig.sensitivity * fine
		pitch = clampf(pitch - event.relative.y * 0.003 * main.cam_rig.sensitivity * fine * (-1.0 if main.cam_rig.invert_y else 1.0), -1.5, 1.5)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: _zoom(-3.0)
			MOUSE_BUTTON_WHEEL_DOWN: _zoom(3.0)
			MOUSE_BUTTON_LEFT: snap()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE, KEY_P: close.call_deferred()
			KEY_F: _next_filter()
			KEY_V: _next_pose()
			KEY_C: _look_here()
			KEY_H: quiet = not quiet
			KEY_X: roll = 0.0
			KEY_ENTER, KEY_J: snap()
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_A: snap()
			JOY_BUTTON_B, JOY_BUTTON_START: close.call_deferred()
			JOY_BUTTON_X: _next_filter()
			JOY_BUTTON_Y: _next_pose()
			JOY_BUTTON_RIGHT_STICK: _look_here()
			JOY_BUTTON_LEFT_STICK: quiet = not quiet
			JOY_BUTTON_DPAD_UP: _zoom(-5.0)
			JOY_BUTTON_DPAD_DOWN: _zoom(5.0)
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not on and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == Keys.code("P") and not get_tree().paused and can_open():
		open()
		get_viewport().set_input_as_handled()


func _zoom(by: float) -> void:
	cam.fov = clampf(cam.fov + by, 12.0, 95.0)


func _next_filter() -> void:
	filter = (filter + 1) % FILTERS.size()
	veil.visible = filter > 0
	veil.material.set_shader_parameter("kind", filter)
	_say(FILTERS[filter] if filter > 0 else "No filter", 1.4)
	main.play_sfx("tick")


func _next_pose() -> void:
	var p: Node3D = main.player
	if p.in_boat or p.swimming or p.diving:
		_say("Not while they're busy keeping afloat.", 1.8)
		return
	pose = (pose + 1) % POSES.size()
	for k in kept:
		p.j[k].quaternion = kept[k]
	for k in POSES[pose][1]:
		p.j[k].quaternion = Quaternion.from_euler(POSES[pose][1][k])
	var armed: bool = POSES[pose][0] == "Blade up"
	p.sword_node.visible = armed or drawn[0]
	p.sheathed.visible = not armed and drawn[1]
	p.rig.pose()
	_say(POSES[pose][0], 1.4)


func _look_here() -> void:
	var p: Node3D = main.player
	facing_you = not facing_you
	if facing_you:
		var d: Vector3 = cam.global_position - p.global_position
		p.visual.rotation.y = atan2(-d.x, -d.z)
	else:
		p.visual.rotation.y = turned
	_say("Over here!" if facing_you else "As you were.", 1.2)


func _process(delta: float) -> void:
	if not on:
		return
	note_t = maxf(note_t - delta, 0.0)
	blink = maxf(blink - delta * 3.0, 0.0)
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	yaw -= stick.x * 1.8 * delta * clampf(cam.fov / 65.0, 0.2, 1.0)
	pitch = clampf(pitch - stick.y * 1.4 * delta * clampf(cam.fov / 65.0, 0.2, 1.0) * (-1.0 if main.cam_rig.invert_y else 1.0), -1.5, 1.5)
	var go := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var lift := 0.0
	var lean := 0.0
	var clock := 0.0
	if Input.is_physical_key_pressed(KEY_SPACE): lift += 1.0
	if Input.is_physical_key_pressed(KEY_CTRL): lift -= 1.0
	if Input.is_physical_key_pressed(KEY_Q): lean += 1.0
	if Input.is_physical_key_pressed(KEY_E): lean -= 1.0
	if Input.is_physical_key_pressed(KEY_2): clock += 1.0
	if Input.is_physical_key_pressed(KEY_1): clock -= 1.0
	for pad in Input.get_connected_joypads():
		lift += Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT)
		lean += float(Input.is_joy_button_pressed(pad, JOY_BUTTON_LEFT_SHOULDER)) - float(Input.is_joy_button_pressed(pad, JOY_BUTTON_RIGHT_SHOULDER))
		clock += float(Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(pad, JOY_BUTTON_DPAD_LEFT))
	roll = clampf(roll + lean * 0.7 * delta, -0.8, 0.8)
	if clock != 0.0 and not main.in_cave:
		_set_hour(main.tod + clock * 0.06 * delta)
	elif clock != 0.0:
		_say("There's no hour down here." if main.indoors.inside == "" else "You can't hurry the sun from indoors.", 1.0)
	cam.global_basis = Basis.from_euler(Vector3(pitch, yaw, roll))
	var pace := (14.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 4.5)
	var want: Vector3 = (Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Vector3(go.x, 0, go.y) + Vector3.UP * lift) * pace
	speed = speed.lerp(want, clampf(9.0 * delta, 0.0, 1.0))
	var at := cam.global_position + speed * delta
	var from: Vector3 = main.player.global_position if not main.player.in_boat else main.boat.global_position
	at = from + (at - from).limit_length(REACH)
	if not main.in_cave:
		at.y = maxf(at.y, main.wave_height(at.x, at.z) + 0.25)
	cam.global_position = at
	if main.indoors.inside != "":
		main.indoors._see()
	words.queue_redraw()


func folder() -> String:
	## Your own Pictures folder, or beside the saves if there isn't one we may write to.
	var pics := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if pics != "":
		var mine := pics.path_join("Seaward Trials")
		if DirAccess.dir_exists_absolute(mine) or DirAccess.make_dir_recursive_absolute(mine) == OK:
			return mine
	var own := ProjectSettings.globalize_path("user://pictures")
	DirAccess.make_dir_recursive_absolute(own)
	return own


func snap() -> void:
	if busy:
		return
	busy = true
	words.visible = false
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else Image.create(16, 9, false, Image.FORMAT_RGB8)
	words.visible = true
	busy = false
	var d := Time.get_datetime_dict_from_system()
	var file := "seaward-trials-%04d-%02d-%02d-%02d%02d%02d.png" % [d.year, d.month, d.day, d.hour, d.minute, d.second]
	last = folder().path_join(file)
	var err := img.save_png(last)
	if err != OK:
		last = ProjectSettings.globalize_path("user://").path_join(file)
		err = img.save_png(last)
	blink = 1.0
	main.play_sfx("clang" if err != OK else "tick")
	_say("Couldn't save that one." if err != OK else "Got it.  %s" % last, 5.0)
	if err == OK:
		main.renown.count("pictures")


func _draw_words() -> void:
	var s := words.size
	if blink > 0.0:
		words.draw_rect(Rect2(Vector2.ZERO, s), Color(1, 1, 1, blink * 0.85))
	if note_t > 0.0:
		var a := clampf(note_t * 2.0, 0.0, 1.0)
		Kit.text(words, Vector2(0, 74), note, 20 if note.length() > 40 else 30, Color(Kit.GOLD, a), HORIZONTAL_ALIGNMENT_CENTER, s.x, Kit.TITLE if note.length() <= 40 else Kit.PLAIN, 8)
	if quiet:
		return
	# Thirds, faintly, to help with the framing.
	for k in [1.0 / 3.0, 2.0 / 3.0]:
		words.draw_line(Vector2(s.x * k, 0), Vector2(s.x * k, s.y), Color(1, 1, 1, 0.10), 1.0)
		words.draw_line(Vector2(0, s.y * k), Vector2(s.x, s.y * k), Color(1, 1, 1, 0.10), 1.0)
	var list: Array = [["Left stick", "Move"], ["LT RT", "Down, up"], ["LB RB", "Tilt"], ["D-pad", "Zoom, time of day"], ["X", "Filter"], ["Y", "Pose"], ["R3", "Look here"], ["L3", "Hide this"], ["A", "Take it"], ["B", "Done"]] if Keys.pad \
		else [["WASD", "Move  (Shift: quicker)"], ["Space Ctrl", "Up, down"], ["Q E", "Tilt  (X: straighten)"], ["Wheel", "Zoom"], ["1 2", "Time of day"], ["F", "Filter"], ["V", "Pose"], ["C", "Look here"], ["H", "Hide this"], ["Click", "Take it"], ["P", "Done"]]
	var h := 26.0 * list.size() + 28.0
	var box := Rect2(Vector2(24, s.y - h - 24), Vector2(312, h))
	words.draw_rect(box, Color(0.05, 0.04, 0.05, 0.62))
	words.draw_rect(box, Color(Kit.GOLD, 0.45), false, 1.5)
	var y := box.position.y + 30.0
	for q in list:
		Kit.text(words, Vector2(box.position.x + 16, y), q[0], 16, Kit.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
		Kit.text(words, Vector2(box.position.x + 122, y), q[1], 16, Color(0.96, 0.93, 0.86), HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
		y += 26.0
