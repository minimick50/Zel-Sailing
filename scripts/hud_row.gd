extends Control
## One line of the settings page: a slider or a short list of choices. Works
## with the mouse, the arrow keys and a gamepad.

signal changed(value: float)

const Kit = preload("res://scripts/hud_kit.gd")

var label := ""
var value := 0.0
var low := 0.0
var high := 1.0
var step := 0.05
var percent := true
var choices: Array = []
var _dragging := false


func _init(what := "", now := 0.0, lo := 0.0, hi := 1.0, words: Array = []) -> void:
	label = what
	value = now
	low = lo
	high = hi
	choices = words
	custom_minimum_size = Vector2(700, 41)
	focus_mode = Control.FOCUS_ALL
	mouse_entered.connect(grab_focus)
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func set_value(v: float, tell := true) -> void:
	v = clampf(roundf(v) if not choices.is_empty() else snappedf(v, 0.01), low, high)
	if is_equal_approx(v, value):
		return
	value = v
	queue_redraw()
	if tell:
		changed.emit(v)


func _track() -> Rect2:
	return Rect2(300, 0, 300, size.y)


func _choice_at(x: float) -> int:
	var w := (size.x - 300.0 - 16.0) / choices.size()
	return clampi(int((x - 300.0) / w), 0, choices.size() - 1)


func _gui_input(event: InputEvent) -> void:
	var by := 0
	if event.is_action_pressed("ui_left", true):
		by = -1
	elif event.is_action_pressed("ui_right", true):
		by = 1
	if by != 0:
		set_value(value + by * (1.0 if not choices.is_empty() else step))
		accept_event()
	elif event.is_action_pressed("ui_accept") and not event is InputEventMouseButton and not choices.is_empty():
		set_value(0.0 if value >= high else value + 1.0)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			_point(event.position.x)
		accept_event()
	elif event is InputEventMouseMotion and _dragging and choices.is_empty():
		_point(event.position.x)


func _point(x: float) -> void:
	if x < 290.0:
		return
	if choices.is_empty():
		var t := _track()
		set_value(lerpf(low, high, clampf((x - t.position.x) / t.size.x, 0.0, 1.0)))
	else:
		set_value(_choice_at(x))


func _draw() -> void:
	if has_focus():
		Kit.panel(self, "inkrow", Rect2(Vector2.ZERO, size))
		Kit.icon(self, "marker", Vector2(18, size.y * 0.5))
	Kit.text(self, Vector2(38, size.y * 0.5 + 7), label, 21, Kit.SEPIA)
	if choices.is_empty():
		var t := _track()
		var y := size.y * 0.5
		var f := (value - low) / (high - low)
		Kit.panel(self, "frame", Rect2(t.position.x - 8, y - 9, t.size.x + 16, 18))
		Kit.bar(self, Rect2(t.position.x, y - 4, maxf(t.size.x * f, 0.0), 8), Color(0.86, 0.62, 0.26))
		Kit.icon(self, "coin", Vector2(t.position.x + t.size.x * f, y), 0.86)
		Kit.text(self, Vector2(t.end.x + 18, y + 7), "%d%%" % int(round(value * 100.0)) if percent else "%.1f" % value, 20, Kit.SEPIA)
	else:
		var w := (size.x - 300.0 - 16.0) / choices.size()
		for i in choices.size():
			var on := i == int(round(value))
			var r := Rect2(300.0 + i * w + 4, 6, w - 8, size.y - 12)
			if on:
				Kit.panel(self, "card", r)
			Kit.text(self, Vector2(r.position.x, size.y * 0.5 + 7), choices[i], 19, Kit.GOLD if on else Kit.FADED, HORIZONTAL_ALIGNMENT_CENTER, r.size.x)
