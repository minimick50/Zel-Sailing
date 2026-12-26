extends GridContainer
## The page where you say which key does what. Pick one, press the key you'd like it on. If that was doing something else,
## they change places, so nothing's ever left without one.

signal said(what: String)
signal changed

const Kit = preload("res://scripts/hud_kit.gd")
const Keys = preload("res://scripts/key_names.gd")

var waiting: Slot


class Slot extends Control:
	## One key. The one with no label puts them all back.
	var page: GridContainer
	var label := ""
	var what := ""

	func _init(p: GridContainer, l: String, w: String) -> void:
		page = p
		label = l
		what = w
		custom_minimum_size = Vector2(350, 36)
		focus_mode = Control.FOCUS_ALL
		mouse_entered.connect(func():
			if page.waiting == null: grab_focus())
		focus_entered.connect(queue_redraw)
		focus_exited.connect(func():
			if page.waiting == self: page.stop()
			queue_redraw())

	func _gui_input(event: InputEvent) -> void:
		if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event.is_action_pressed("ui_accept") and not event is InputEventMouseButton):
			accept_event()
			page.pick(self)

	func _draw() -> void:
		var asking: bool = page.waiting == self
		if has_focus():
			Kit.panel(self, "inkrow", Rect2(Vector2.ZERO, size))
		if label == "":
			Kit.text(self, Vector2(14, 24), what, 19, Kit.SEPIA if not Keys.own.is_empty() else Kit.FADED)
			return
		var k := "?" if asking else Keys.printed(Keys.code(label))
		var moved: bool = Keys.own.has(label)
		Kit.key(self, Vector2(8, 4.5), k, Color(1.0, 0.86, 0.56) if asking or moved else Color.WHITE)
		Kit.key_text(self, Vector2(8, 4.5), k)
		Kit.text(self, Vector2(maxf(Kit.key_width(k) + 18.0, 76.0), 24), "Press a key" if asking else what, 18, Kit.SEPIA)


func _ready() -> void:
	columns = 2
	add_theme_constant_override("h_separation", 8)
	add_theme_constant_override("v_separation", 0)
	# Down one side and then the other, the way you'd read it.
	var all: Array = Keys.SLOTS.map(func(s): return [s[0], s[2]]) + [["", "Put them all back"]]
	var half := ceili(all.size() / 2.0)
	for i in half:
		for q in [i, i + half]:
			if q < all.size():
				add_child(Slot.new(self, all[q][0], all[q][1]))


func pick(s: Slot) -> void:
	if s.label == "":
		Keys.put_back()
		said.emit("They're all back where they started.")
		changed.emit()
		_again()
		return
	waiting = s
	said.emit("Which key would you like it on? Esc leaves it as it is.")
	_again()


func stop() -> void:
	waiting = null
	_again()


func _again() -> void:
	for c in get_children():
		c.queue_redraw()


func _input(event: InputEvent) -> void:
	if waiting == null or not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.physical_keycode == KEY_ESCAPE:
			said.emit("Left where it was.")
			stop()
			return
		var had := ""
		for s in Keys.SLOTS:
			if s[0] != waiting.label and Keys.code(s[0]) == event.physical_keycode:
				had = s[2]
		var wrong := Keys.move(waiting.label, event.physical_keycode)
		if wrong != "":
			said.emit(wrong + " Try another.")
			return
		said.emit("Done." if had == "" else "Done. \"%s\" was on that one, so they've changed places." % had)
		stop()
		changed.emit()
	elif event is InputEventMouseButton and event.pressed and not waiting.get_global_rect().has_point(event.position):
		stop()
