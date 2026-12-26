extends CanvasLayer
## On-screen display: health, doubloons, whose isles they are, wind and sail, messages.
## Slow-changing pieces are painted on `plate`, which is only redrawn when one
## of the numbers on it moves. `draw_layer` holds whatever comes and goes. The
## compass, the sea chart and the pause menu are controls of their own.

const Arms = preload("res://scripts/arms.gd")
const Kit = preload("res://scripts/hud_kit.gd")
const Keys = preload("res://scripts/key_names.gd")
const Controls = preload("res://scripts/controls_list.gd")
const Lore = preload("res://scripts/isle_lore.gd")
const Notes = preload("res://scripts/shop_notes.gd")
const CompassScript = preload("res://scripts/hud_compass.gd")
const ChartScript = preload("res://scripts/hud_chart.gd")
const MenuScript = preload("res://scripts/hud_menu.gd")
const StageScript = preload("res://scripts/title_stage.gd")
const LOGO = preload("res://art/hud/logo.png")
const BRASS := Color(0.84, 0.67, 0.36)
const PARCH := Color(0.96, 0.92, 0.82)
const GOOD := Color(0.62, 0.90, 0.52)
const BODY_FONT = preload("res://fonts/AlegreyaSans-Bold.ttf")
const TITLE_FONT = preload("res://fonts/PirataOne-Regular.ttf")
const LIST_ROWS := 11

var main: Node
var root: Control
var plate: Control
var draw_layer: Control
var compass: Control
var chart: Control
var menu: Control
var stage: Node
var prompt_label: Label
var banner: Label
var title_box: Control
var controls_label: Control
var fade: ColorRect
var banner_time := 0.0
var glass_shown := 0.0
var coin_bump := 0.0

var dialog_panel: PanelContainer
var dialog_text: Label
var dialog_list: Control
var dialog_speaker := ""
var dialog_pages: Array = []
var dialog_page := 0
var dialog_options: Array = []
var dialog_rows: Array = []
var dialog_choice := 0
var dialog_callback: Callable
var dialog_chars := 0.0
var dialog_open := false
var choices_up := false
var choices_at := 0
var _heard := ""

var map_open := false
var boss_name := ""
var boss_frac := 0.0
var _plate_state: Array = []
var _goal: Variant = null
var _objective := ""
var _objective_age := 9.0
var _prompt_age := 0.0
var _prompt_bits: Array = []
var _toasts: Array = []        # on show, two at a time
var _later: Array = []         # waiting till there's room to read them
var _toast_y := 128.0
var _cards: Array = []
var _card: Dictionary = {}
var _lesson := ""
var _lesson_time := 0.0
var _purse_low := 0.0           # how far down the corner with your health and money goes
var _learned := {}
var _listing := false
var _tick := 0.0
var _wind_seen := INF
var _slow_time := 0.0


func _ready() -> void:
	ThemeDB.fallback_font = BODY_FONT
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	th.default_font = BODY_FONT
	root.theme = th
	add_child(root)

	plate = _layer(_draw_plate)
	draw_layer = _layer(_draw_hud)

	compass = CompassScript.new()
	compass.main = main
	compass.hud = self
	compass.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	compass.offset_left = -238
	compass.offset_top = -238
	compass.offset_right = 2
	compass.offset_bottom = 2
	root.add_child(compass)

	prompt_label = Label.new()
	prompt_label.visible = false
	root.add_child(prompt_label)

	banner = _label(24, HORIZONTAL_ALIGNMENT_CENTER)
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.offset_left = -450
	banner.offset_right = 450
	banner.offset_top = 108
	banner.offset_bottom = 330
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.modulate.a = 0.0
	root.add_child(banner)

	controls_label = Control.new()
	controls_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	controls_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls_label.draw.connect(_draw_controls)
	root.add_child(controls_label)

	chart = ChartScript.new()
	chart.main = main
	chart.set_anchors_preset(Control.PRESET_CENTER)
	chart.offset_left = -430
	chart.offset_right = 430
	chart.offset_top = -325
	chart.offset_bottom = 325
	root.add_child(chart)

	fade = ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(1, 1, 1, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)

	_build_title()
	_build_dialog()
	menu = MenuScript.new()
	menu.main = main
	menu.hud = self
	menu.process_mode = Node.PROCESS_MODE_ALWAYS
	root.add_child(menu)


func _layer(painter: Callable) -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(painter)
	root.add_child(c)
	return c


func _label(size: int, align: HorizontalAlignment) -> Label:
	## A label for text that sits on something dark: no outline, so the whole
	## line is drawn in one go.
	var l := Label.new()
	var ls := LabelSettings.new()
	ls.font = BODY_FONT
	ls.font_size = size
	ls.font_color = PARCH
	l.label_settings = ls
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# ---------------------------------------------------------------- title

func _build_title() -> void:
	stage = StageScript.new()
	stage.main = main
	add_child(stage)
	title_box = Control.new()
	title_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(title_box)
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0.05, 0.05, 0.12, 0.62), Color(0.05, 0.05, 0.12, 0.26), Color(0.05, 0.05, 0.12, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 256
	gt.height = 4
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.anchor_right = 0.62
	shade.anchor_bottom = 1.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.add_child(shade)
	var logo := TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	logo.position = Vector2(50, 40)
	logo.size = Vector2(813, 210)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_box.add_child(logo)
	var words := Control.new()
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var version := str(ProjectSettings.get_setting("application/config/version", ""))
	words.draw.connect(func():
		Kit.text(words, Vector2(84, 276), "Raise the sail. Mind the wind. Keep your powder dry.", 23, PARCH, HORIZONTAL_ALIGNMENT_LEFT, -1, BODY_FONT, 5)
		if version != "":
			Kit.text(words, Vector2(84, words.size.y - 26), "Version " + version, 15, Color(PARCH, 0.65), HORIZONTAL_ALIGNMENT_LEFT, -1, BODY_FONT, 3))
	title_box.add_child(words)
	var list := VBoxContainer.new()
	list.name = "Menu"
	list.position = Vector2(50, 330)
	list.custom_minimum_size = Vector2(380, 0)
	list.add_theme_constant_override("separation", 3)
	title_box.add_child(list)


func menu_button(words: String, size := 30) -> Button:
	## A plain word on the scene, with a brass pointer beside it when chosen.
	var b := Button.new()
	b.text = words
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_constant_override("outline_size", 7)
	b.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.03, 0.9))
	for k in ["font_color", "font_disabled_color"]:
		b.add_theme_color_override(k, PARCH)
	for k in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, Kit.GOLD)
	var none := StyleBoxEmpty.new()
	none.content_margin_left = 36
	none.content_margin_right = 12
	none.content_margin_top = 3
	none.content_margin_bottom = 3
	for st in ["normal", "hover", "focus", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, none)
	b.mouse_entered.connect(b.grab_focus)
	b.focus_entered.connect(func():
		if b.has_meta("shown"):
			main.play_sfx("tick")
		b.set_meta("shown", true))
	b.draw.connect(func():
		if b.has_focus():
			Kit.icon(b, "marker", Vector2(18, b.size.y * 0.5 + 1), 1.15))
	return b


func build_title_menu(has_save: bool) -> void:
	var list := title_box.get_node("Menu") as VBoxContainer
	var entries: Array = []
	if has_save:
		entries.append(["Continue Voyage  (%d%%)" % int(floor(main.completion() * 100.0)), func(): main.start_game()])
		entries.append(["New Game", _confirm_new_game])
	else:
		entries.append(["Set Sail", func(): main.start_game()])
	entries.append(["Settings", func(): _open_title_page("settings")])
	entries.append(["Controls", func(): _open_title_page("controls")])
	entries.append(["Quit", func(): get_tree().quit()])
	var first: Button = null
	for e in entries:
		var b := menu_button(e[0])
		b.pressed.connect(e[1])
		list.add_child(b)
		if first == null:
			first = b
	first.grab_focus.call_deferred()


func _open_title_page(which: String) -> void:
	title_box.visible = false
	menu.open(true, which)


func close_title_page() -> void:
	var was: String = menu.page
	menu.close()
	title_box.visible = true
	for b in title_box.get_node("Menu").get_children():
		if b.text.to_lower() == was:
			b.grab_focus()
	main.save_settings()


var new_game_armed := false


func _confirm_new_game() -> void:
	var b: Button = null
	for c in title_box.get_node("Menu").get_children():
		if c.text == "New Game" or c.text.begins_with("Erase"):
			b = c
	if new_game_armed:
		main.new_game()
		return
	new_game_armed = true
	b.text = "Erase your save? Click again"
	main.play_sfx("tick")
	get_tree().create_timer(3.0).timeout.connect(func():
		new_game_armed = false
		if is_instance_valid(b):
			b.text = "New Game")


func hide_title() -> void:
	var staged: bool = stage.on
	stage.leave()
	if staged:
		flash(Color(0.03, 0.04, 0.08, 1.0), 1.1)
	menu.close()
	var tw := create_tween()
	tw.tween_property(title_box, "modulate:a", 0.0, 0.25 if staged else 0.6)
	tw.tween_callback(func(): title_box.visible = false)
	for b in title_box.get_node("Menu").get_children():
		b.disabled = true
		b.focus_mode = Control.FOCUS_NONE
	if main.has_save and main.visited.size() > 1:
		_learned = {"walk": true, "fight": true, "sail": true}
	else:
		_teach("walk", 30.0)


# ---------------------------------------------------------------- dialog

func _build_dialog() -> void:
	dialog_panel = PanelContainer.new()
	var pad := StyleBoxEmpty.new()
	pad.content_margin_left = 34
	pad.content_margin_right = 34
	pad.content_margin_top = 30
	pad.content_margin_bottom = 22
	dialog_panel.add_theme_stylebox_override("panel", pad)
	dialog_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dialog_panel.offset_left = -440
	dialog_panel.offset_right = 440
	dialog_panel.offset_top = -152
	dialog_panel.offset_bottom = -26
	dialog_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dialog_panel.visible = false
	dialog_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog_panel.draw.connect(_draw_dialog)
	root.add_child(dialog_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog_panel.add_child(vb)
	dialog_text = _label(23, HORIZONTAL_ALIGNMENT_LEFT)
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_text.custom_minimum_size = Vector2(812, 58)
	vb.add_child(dialog_text)
	dialog_list = Control.new()
	dialog_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dialog_list.draw.connect(_draw_choices)
	vb.add_child(dialog_list)


func _input(event: InputEvent) -> void:
	if Keys.note(event):
		_plate_state.clear()
		controls_label.queue_redraw()
		menu.sheet.queue_redraw()
	if not event.is_action_pressed("ui_cancel"):
		return
	if menu.visible and menu.from_title:
		close_title_page()
		get_viewport().set_input_as_handled()
	elif dialog_open and not get_tree().paused and _choosing():
		# Backing out of a list is the same as picking its last line.
		dialog_choice = dialog_options.size() - 1
		dialog_input(true, 0)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F1 and main.state != "title":
		_toggle_controls()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
		main.set_fullscreen(DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if event.is_action_pressed("papers") and main.state != "title" and not (dialog_open and not get_tree().paused):
		main.set_paused(not get_tree().paused, "renown")
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause") and main.state != "title":
		main.set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()


func open_dialog(speaker: String, pages: Array, options: Array = [], callback := Callable()) -> void:
	dialog_pages = pages
	dialog_page = 0
	dialog_rows = []
	dialog_options = []
	for o in options:
		var row := _read_option(o, speaker)
		dialog_rows.append(row)
		dialog_options.append(row.full)
	dialog_choice = 0
	dialog_callback = callback
	dialog_chars = 0.0
	dialog_speaker = speaker
	choices_up = false
	dialog_open = true
	dialog_panel.visible = true
	_refresh_dialog()


var _price_words: RegEx


func _read_option(o: Variant, speaker: String) -> Dictionary:
	## Splits "Jib Sail  (120 doubloons): turns much sharper" into a name, a
	## price and a note. An option can also be a dictionary with those in it.
	var row := {"text": "", "full": "", "price": 0, "extra": "", "note": "", "can": true}
	if o is Dictionary:
		row.merge(o, true)
		if row.full == "":
			row.full = row.text + ("  (%d doubloons)" % row.price if row.price > 0 else "")
	else:
		row.full = str(o)
		row.text = row.full
		if _price_words == null:
			_price_words = RegEx.new()
			_price_words.compile("^(.*?) +\\((?:([^()]*?), )?(\\d+) doubloons(?:, (?:you have )?([^()]*))?\\)(?:: (.*))?$")
		var m := _price_words.search(row.full)
		if m:
			row.text = m.get_string(1)
			row.price = int(m.get_string(3))
			row.extra = m.get_string(2) if m.get_string(2) != "" else m.get_string(4)
			if m.get_string(5) != "":
				row.note = m.get_string(5).capitalize().substr(0, 1) + m.get_string(5).substr(1) + "."
	if row.note == "":
		row.note = Notes.note(row.text)
	if row.price > 0:
		row.can = row.can and (main.glass >= row.price or speaker == "Wanted Posters")
	return row


func _choosing() -> bool:
	return dialog_page == dialog_pages.size() - 1 and dialog_rows.size() > 0 and dialog_chars >= dialog_text.text.length()


func _refresh_dialog() -> void:
	var raw: String = dialog_pages[dialog_page]
	dialog_text.text = Keys.line(raw, main.player.in_boat)
	dialog_text.visible_characters = int(dialog_chars)
	if raw != _heard and main.has_method("hear"):
		_heard = raw
		main.sounds.speak(dialog_speaker, raw)
		main.hear(raw)
	var tall := 0.0
	if _choosing():
		if not choices_up:
			choices_up = true
			choices_at = Time.get_ticks_msec()
		tall = mini(dialog_rows.size(), LIST_ROWS) * 31.0 + _note_room()
	if dialog_list.custom_minimum_size.y != tall:
		dialog_list.custom_minimum_size.y = tall
		dialog_panel.offset_left = -440
		dialog_panel.offset_right = 440
		dialog_panel.offset_top = -152
	dialog_list.queue_redraw()
	dialog_panel.queue_redraw()


func _note_lines(note: String) -> PackedStringArray:
	## What's said about a row, broken up to fit under the list.
	return broken_up(note, (dialog_list.size.x if dialog_list.size.x > 300.0 else 820.0) - 48.0, 19, Kit.PLAIN)


static func broken_up(note: String, room: float, big: int, font: Font) -> PackedStringArray:
	var out := PackedStringArray()
	for part in note.split("\n", false):
		var line := ""
		for word in part.split(" ", false):
			var longer := word if line == "" else line + " " + word
			if line != "" and Kit.width(longer, big, font) > room:
				out.append(line)
				line = word
			else:
				line = longer
		if line != "":
			out.append(line)
	return out


func _note_room() -> float:
	## Enough for the longest of them, so the box doesn't jump about as you go down the list.
	var most := 0
	for r in dialog_rows:
		most = maxi(most, _note_lines(r.note).size())
	return 6.0 + 24.0 * most if most > 0 else 0.0


func dialog_input(advance: bool, move: int) -> void:
	# Called by main while a dialog is open.
	var full: int = dialog_text.text.length()
	if move != 0 and dialog_options.size() > 0:
		dialog_choice = wrapi(dialog_choice + move, 0, dialog_options.size())
		main.play_sfx("tick")
	if advance:
		main.sounds.words = 0
		if dialog_chars < full:
			dialog_chars = full
		elif dialog_page < dialog_pages.size() - 1:
			dialog_page += 1
			dialog_chars = 0.0
			main.play_sfx("tick")
		else:
			dialog_open = false
			dialog_panel.visible = false
			_heard = ""
			var choice := dialog_choice if dialog_options.size() > 0 else -1
			if dialog_callback.is_valid():
				dialog_callback.call(choice)
			return
	_refresh_dialog()


func _draw_dialog() -> void:
	var p := dialog_panel
	Kit.panel(p, "plaque", Rect2(Vector2.ZERO, p.size))
	var prices := dialog_rows.any(func(r): return r.price > 0) and dialog_speaker != "Wanted Posters"
	if dialog_speaker != "":
		var w := maxf(Kit.width(dialog_speaker, 32, TITLE_FONT) + 48.0, 120.0)
		Kit.panel(p, "plaque", Rect2(26, -26, w, 50))
		Kit.text(p, Vector2(26, 9), dialog_speaker, 32, Kit.GOLD, HORIZONTAL_ALIGNMENT_CENTER, w, TITLE_FONT)
	if prices:
		var s := str(main.glass)
		var w2 := Kit.width(s, 22) + 62.0
		Kit.panel(p, "plaque", Rect2(p.size.x - 26 - w2, -22, w2, 44))
		Kit.icon(p, "coin", Vector2(p.size.x - w2 - 2, 0), 0.82)
		Kit.text(p, Vector2(p.size.x - w2 + 16, 8), s, 22, PARCH)
	if dialog_chars >= dialog_text.text.length() and not _choosing():
		var bob := 2.0 * sin(Time.get_ticks_msec() * 0.006)
		Kit.icon(p, "marker", Vector2(p.size.x - 34, p.size.y - 26 + bob), 1.0, Color.WHITE, PI * 0.5)


func _draw_choices() -> void:
	if not _choosing():
		return
	var c := dialog_list
	var n := dialog_rows.size()
	var shown := mini(n, LIST_ROWS)
	var top := clampi(dialog_choice - LIST_ROWS / 2, 0, n - shown)
	for i in shown:
		var r: Dictionary = dialog_rows[top + i]
		var y := i * 31.0
		var on := top + i == dialog_choice
		if on:
			Kit.panel(c, "row", Rect2(0, y, c.size.x, 30))
			Kit.icon(c, "marker", Vector2(17, y + 15), 0.92)
		var col: Color = (Kit.GOLD if on else PARCH) if r.can else Color(0.62, 0.57, 0.50)
		Kit.text(c, Vector2(36, y + 22), r.text, 22, col)
		if r.extra != "":
			Kit.text(c, Vector2(36 + Kit.width(r.text, 22) + 16, y + 21), r.extra, 17, Kit.DIM)
		if r.price > 0:
			Kit.icon(c, "coin", Vector2(c.size.x - 20, y + 15), 0.62, Color.WHITE if r.can else Color(0.7, 0.62, 0.6))
			Kit.text(c, Vector2(c.size.x - 140, y + 22), str(r.price), 22, col if r.can else Color(0.95, 0.42, 0.34), HORIZONTAL_ALIGNMENT_RIGHT, 104)
	if top > 0:
		Kit.icon(c, "marker", Vector2(c.size.x * 0.5, 0), 0.7, Color.WHITE, -PI * 0.5)
	if top + shown < n:
		Kit.icon(c, "marker", Vector2(c.size.x * 0.5, shown * 31.0), 0.7, Color.WHITE, PI * 0.5)
	var said := _note_lines(dialog_rows[dialog_choice].note)
	for i in said.size():
		Kit.text(c, Vector2(36, shown * 31.0 + 24 + i * 24.0), said[i], 19, Color(0.86, 0.80, 0.68), HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)


# ---------------------------------------------------------------- pause and controls

func show_pause(on: bool, page := "log") -> void:
	if on:
		menu.open(false, page)
	else:
		menu.close()


func _toggle_controls() -> void:
	controls_label.modulate.a = 1.0
	_lesson_time = 0.0
	_listing = not _listing
	controls_label.queue_redraw()


func _teach(what: String, secs: float) -> void:
	## Shows a few controls the first time they matter.
	if _learned.has(what):
		return
	_learned[what] = true
	_lesson = what
	_lesson_time = secs


func _lesson_rows() -> Array:
	var aboard: bool = main.player.in_boat
	if _listing:
		return Controls.rows(main, aboard)
	match _lesson:
		"walk":
			return [[["WASD"], "Move"], [["Mouse"], "Look"], [["Space"], "Jump"], [["E"], "Talk, read, board"]]
		"fight":
			return [[["Click"], "Sword"], [["Shift"], "Roll"], [["F"], "Shield (hold)"], [["Q"], "Shove"]]
		"sail":
			return [[["W", "S"], "Raise, lower the sail"], [["A", "D"], "Turn the wheel"], [["R"], "Anchor"], [["M"], "Sea chart"]]
	return []


func _draw_controls() -> void:
	var rows := _lesson_rows()
	if rows.is_empty():
		return
	var aboard: bool = main.player.in_boat
	var cols := 2 if rows.size() > 6 else 1
	var per := int(ceil(rows.size() / float(cols)))
	var col_w := 262.0
	var h := per * 32.0 + 50.0
	var w := cols * col_w + 24.0
	var top := Vector2(20, -20 - h)
	var a := minf(1.0, _lesson_time * 1.5) if not _listing else 1.0
	var tint := Color(1, 1, 1, a)
	var c := controls_label
	Kit.panel(c, "card", Rect2(top, Vector2(w, h)), tint)
	var at := func(i: int) -> Vector2: return top + Vector2(14 + (i / per) * col_w, 12 + (i % per) * 32.0)
	for i in rows.size():
		var p: Vector2 = at.call(i)
		for k in Controls.caps(rows[i][0], aboard):
			p.x += Kit.key(c, p, k, tint, Keys.pad) + 4.0
	for i in rows.size():
		var p: Vector2 = at.call(i)
		var x0 := p.x
		for k in Controls.caps(rows[i][0], aboard):
			Kit.key_text(c, p, k, a)
			p.x += Kit.key_width(k) + 4.0
		Kit.text(c, Vector2(maxf(p.x + 5.0, x0 + 80.0), p.y + 19.5), rows[i][1], 18, Color(PARCH, a))
	var foot := "F1 hides this" if _listing else "F1 lists every control"
	if Keys.pad:
		foot = "The pause menu lists every control"
	if _lesson == "sail" and not _listing:
		foot = "Side-on to the wind is fastest."
	Kit.text(c, top + Vector2(14, h - 13), foot, 15, Color(Kit.DIM, a))


# ---------------------------------------------------------------- messages

func set_boss(boss_title: String, frac: float) -> void:
	if boss_title != "" and boss_name == "" and not _card.is_empty() and not _card.has("brisk"):
		# Whatever that was about, you can hear about it afterwards.
		_card["t"] = 0.0
		_cards.push_front(_card)
		_card = {}
	boss_name = boss_title
	boss_frac = frac


func show_message(text: String, duration := 3.5) -> void:
	if Lore.arrival(text):
		return
	banner.text = Keys.line(text, main.player.in_boat)
	banner_time = duration


func set_prompt(text: String) -> void:
	if text == prompt_label.text:
		return
	prompt_label.text = text
	_prompt_bits = Keys.split_prompt(text)
	_prompt_age = 0.0


func toast(text: String, piece := "quest", secs := 5.0) -> void:
	## A quiet line at the side, for things worth knowing but not worth stopping for.
	## Two at once is as many as anybody reads. The rest wait, and nobody's told the same thing twice running.
	for q in _toasts + _later:
		if q.text == text:
			return
	# A short one's about this minute, and it's no good in the next one.
	var line := {"text": text, "icon": piece, "t": secs, "in": 0.0, "wait": 0.0, "keep": 26.0 if secs > 5.0 else 6.0, "now": piece == "c_foe" or secs <= 3.0}
	if piece == "coin":
		# Money that's just gone, or just come. It goes to the front, and it doesn't turn up a week later.
		line.keep = 12.0
		_later.push_front(line)
	else:
		_later.append(line)


func _pace(delta: float) -> void:
	var busy: bool = dialog_open or not visible or main.state in ["title", "opening", "dialog"] or main.theatre.on      # no talking in the stalls
	for q in _later:
		q.wait += 0.0 if busy or main.lease.here() != "" and q.keep > 20.0 else delta
	# Something with a cutlass can't wait its turn. Everything else can, but not till it's no use to anybody.
	_later = _later.filter(func(q): return q.wait < q.keep)
	var scrap: bool = main.lease.here() != "" or boss_name != ""
	for q in _later.filter(func(w): return w.now and not busy):
		_later.erase(q)
		_toasts.append(q)
		if _toasts.size() > 3:
			_toasts.pop_front()
	if busy or not _card.is_empty():
		return
	while not scrap and not _later.is_empty() and _toasts.size() < 2 and (_toasts.is_empty() or _toasts[-1]["in"] >= 1.0):
		_toasts.append(_later.pop_front())
	for q in _toasts:
		q.t -= delta
		q["in"] = minf(q["in"] + delta * 4.0, 1.0)
	_toasts = _toasts.filter(func(q): return q.t > 0.0)


func show_boss_card(title: String, line: String, count: String) -> void:
	## A great foe's name. It can't wait its turn, and it can't hang about: you're about to be hit.
	banner_time = 0.0
	_cards.clear()
	_card = {"title": title, "line": line, "count": count, "t": 0.0, "brisk": true}


func show_card(title: String, line: String, count := "") -> void:
	## The big name of a place, the first time you set foot on it.
	_cards.append({"title": title, "line": line, "count": count, "t": 0.0})


func mark_fresh(isle: String) -> void:
	chart.fresh[isle] = 9.0


func flash(color: Color, time := 0.5) -> void:
	fade.color = color
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, time)


func blackout(delay: float, time: float) -> void:
	## Fades the picture to black after a moment. flash() with black brings it back.
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func(): fade.color = Color(0, 0, 0, 0))
	tw.tween_property(fade, "color:a", 1.0, time)


func choice_ready(pressed: bool) -> bool:
	## False for a moment after a list of choices comes up, so a run of quick
	## presses can't pick one unread. Pressing too soon starts the wait again.
	if dialog_options.is_empty() or dialog_page < dialog_pages.size() - 1 or dialog_chars < dialog_text.text.length():
		return true
	var now := Time.get_ticks_msec()
	var ok := now - choices_at >= 300
	if pressed and not ok:
		choices_at = now
	return ok


func goal_point() -> Variant:
	return _goal


func _find_goal() -> Variant:
	if main.in_cave or main.state == "title" or main.trials.on != "" or main.works.on():
		return null
	if main.has_method("objective_target"):
		var g: Variant = main.call("objective_target")
		if g is Vector3 and g.is_finite():
			return g
		if g is Node3D and is_instance_valid(g) and g.is_inside_tree():
			return g.global_position
		return null
	if main.race_state != "" and main.race_index < main.race_rings.size():
		return main.race_rings[main.race_index].global_position
	if main.cargo and main.cargo.active():
		return main.cargo.target_pos()
	if main.castaways and main.castaways.active():
		return main.castaways.target_pos()
	return main.objective_target()


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	var playing: bool = main.state != "title"
	dialog_open = dialog_open and dialog_panel.visible
	var shut: bool = map_open or get_tree().paused or not playing
	if not dialog_open:
		banner_time -= delta
	banner.modulate.a = clampf(banner_time * 2.0, 0.0, 1.0) if banner_time < 0.5 else minf(banner.modulate.a + delta * 4.0, 1.0)
	if shut or dialog_open:
		banner.modulate.a = 0.0
	if main.glass > glass_shown + 0.5 and playing:
		coin_bump = 1.0
	coin_bump = move_toward(coin_bump, 0.0, delta * 3.0)
	glass_shown = move_toward(glass_shown, main.glass, maxf(30.0 * delta, absf(main.glass - glass_shown) * 4.0 * delta))
	if dialog_open:
		if dialog_chars < dialog_text.text.length():
			dialog_chars += delta * 55.0
			_refresh_dialog()
		elif dialog_text.visible_characters < dialog_text.text.length():
			_refresh_dialog()
		else:
			dialog_panel.queue_redraw()
	_goal = _find_goal() if playing else null
	chart.refresh(delta, map_open and playing)
	# Nobody goes to a play to look at a compass.
	var bare: bool = main.theatre != null and main.theatre.on
	var held: bool = main.works != null and main.works.game != null
	plate.visible = not shut and not bare and not held
	draw_layer.visible = not shut
	compass.visible = not shut and not dialog_open and not bare and main.indoors.inside == ""
	if compass.visible:
		compass.refresh(delta)
	if playing and not get_tree().paused:
		_watch(delta)
	# Nor do you want telling how to walk when you're sat in something, or down the wrong end of a telescope.
	controls_label.visible = not shut and not bare and not dialog_open and controls_label.modulate.a > 0.0 and (_listing or (_lesson_time > 0.0 and not held and (_lesson == "sail") == main.player.in_boat))
	if controls_label.visible and _lesson_time > 0.0 and _lesson_time < 1.0:
		controls_label.queue_redraw()
	_refresh_plate()
	draw_layer.queue_redraw()


func _watch(delta: float) -> void:
	## Notices things worth a word: a new objective, a turning wind, a first fight.
	var obj: String = main.objective_text()
	_objective_age += delta
	if obj != _objective:
		# Clocks and counts tick inside the same line; only a new line is news.
		if obj.substr(0, 12) != _objective.substr(0, 12):
			_objective_age = 0.0
		_objective = obj
	_prompt_age += delta
	if not dialog_open:
		_lesson_time = maxf(_lesson_time - delta, 0.0)
	_pace(delta)
	if _card.is_empty() and not _cards.is_empty() and not dialog_open and not main.theatre.on and banner_time < 0.6 and boss_name == "" and main.lease.here() == "":
		_card = _cards.pop_front()
		main.play_sfx("chime")
	if not _card.is_empty() and not dialog_open and not main.theatre.on:
		_card.t += delta * (1.9 if _card.has("brisk") else 1.0)
		if _card.t > 5.0:
			_card = {}
	var aboard: bool = main.player.in_boat
	if main.wind_target != _wind_seen:
		if _wind_seen != INF and aboard and not main.regatta.on() and absf(main.wind_target - _wind_seen) > 0.3:
			var to := Vector3(sin(main.wind_target), 0, cos(main.wind_target))
			toast("The wind is shifting. It will blow from the %s." % ChartScript.compass_word(-to), "drop" if main.rain > 0.3 else "sail_on", 6.0)
			main.play_sfx("wind")
		_wind_seen = main.wind_target
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.5
	if aboard:
		_teach("sail", 26.0)
	elif not _learned.has("fight") and _lesson_time <= 0.0:
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.global_position.distance_to(main.player.global_position) < 11.0:
				_teach("fight", 16.0)
				break
		if main.player.global_position.distance_to(Vector3(-5.0, 1.9, 5.0)) < 3.5:
			_teach("fight", 16.0)
	controls_label.queue_redraw()
	# Offer an easier picture once if this machine is clearly struggling.
	if get_parent() != null and main.get_parent() == get_tree().root and not main.settings.has("gfx_offered") and float(main.settings.get("gfx", 1.0)) > 0.5:
		_slow_time = _slow_time + 0.5 if Engine.get_frames_per_second() < 40 else maxf(_slow_time - 1.0, 0.0)
		if _slow_time > 20.0:
			main.settings["gfx_offered"] = 1.0
			toast("Running slowly? Turn Graphics down a step in Settings.", "sail_off", 9.0)


# ---------------------------------------------------------------- the plate

func _refresh_plate() -> void:
	if not plate.visible:
		return
	var p = main.player
	var b = main.boat
	var w = main.weapons
	var low: bool = p.health <= 2
	var now := [plate.size, p.health, p.max_health, int(Time.get_ticks_msec() * 0.012) if low else 0, int(round(glass_shown)), int(coin_bump * 12.0),
		main.bombs if main.has_bombs else -1, main.bottles.size() if not main.bottle_reward else -1, main.lease.count(), main.state, p.in_boat, dialog_open, Keys.pad,
		main.tonics, main.fort_freed, main.rope.in_hand(), main.shore.hands.size(), main.has_harpoon, main.has_broadside, main.might.here, main.might.ready_for(), main.galley.bag.size(), int(main.galley.left), p.in_boat, main.might.arm]
	for it in _items():
		now.append(it[2])
	if p.in_boat:
		now.append_array([b.sail_level, b.anchored, int(b.sail_efficiency() * 40.0), int(round(absf(b.speed) * 1.2)), int(b.water * 60.0), b.holes.size(), main.planks, main.ammo, main.ammo_count(main.ammo)])
		if b.water > 0.6 or not b.holes.is_empty():
			now.append(int(Time.get_ticks_msec() * 0.006))
	else:
		now.append_array([w.current, w.owned.size(), w.upgraded.size(), int(w.reload_frac() * 40.0), p.aiming])
	if now != _plate_state:
		_plate_state = now
		plate.queue_redraw()


func _draw_plate() -> void:
	if main.state == "title":
		return
	var c := plate
	var vp := c.size
	var p = main.player
	var y := _draw_health(p)
	# What is in your pockets, in one row.
	var pockets: Array = [["coin", str(int(round(glass_shown))), PARCH]]
	if main.has_bombs:
		pockets.append(["bomb", str(main.bombs), PARCH if main.bombs > 0 else Color(1.0, 0.5, 0.45)])
	if main.bottles.size() > 0 and not main.bottle_reward:
		pockets.append(["letter", "%d / %d" % [main.bottles.size(), main.BOTTLES_TOTAL], PARCH])
	var x := 38.0
	for q in pockets:
		Kit.icon(c, q[0], Vector2(x, y + 17), 1.0 + (0.16 * coin_bump if q[0] == "coin" else 0.0))
		x += 24.0 + Kit.width(q[1], 25) + 34.0
	x = 38.0
	for q in pockets:
		Kit.text(c, Vector2(x + 22, y + 25), q[1], 25, q[2], HORIZONTAL_ALIGNMENT_LEFT, -1, BODY_FONT, 6)
		x += 24.0 + Kit.width(q[1], 25) + 34.0
	var danger: int = main.might.here
	_purse_low = y + (72.0 if danger > 1 and not p.in_boat else 40.0)
	if danger > 1 and not p.in_boat:
		Kit.text(c, Vector2(28, y + 58), "Danger", 17, PARCH, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.CAPS, 5)
		Kit.flags(c, Vector2(98 + 9.5 * (danger - 1), y + 52), danger, main.might.ready_for())
	_draw_isles(c, vp)
	if main.state != "play":
		return
	_draw_item_bar(p)
	if p.in_boat:
		_draw_helm_board()
	else:
		_draw_gun_card(p)


func _draw_isles(c: Control, vp: Vector2) -> void:
	## A flag for every isle there is, in whichever colour's flying.
	var all: Array = main.lease.Leases.ISLES.keys()
	var got: int = main.lease.count()
	for i in all.size():
		var at := Vector2(vp.x - 190 + (i % 8) * 21, 30 + (i / 8) * 25)
		var ours: bool = main.lease.ours(all[i])
		var tint := Color(0.36, 0.80, 0.84) if ours else Color(0.80, 0.24, 0.20)
		c.draw_line(at + Vector2(0, 9), at + Vector2(0, -10), Color(0.10, 0.07, 0.06, 0.85), 4.4)
		c.draw_line(at + Vector2(0, 8), at + Vector2(0, -9), Color(0.93, 0.86, 0.70), 1.9)
		var flag := PackedVector2Array([at + Vector2(1, -10), at + Vector2(15, -6), at + Vector2(1, -1)])
		c.draw_colored_polygon(PackedVector2Array([flag[0] + Vector2(-1.5, -2.5), flag[1] + Vector2(3.4, 0), flag[2] + Vector2(-1.5, 2.6)]), Color(0.10, 0.07, 0.06, 0.85))
		c.draw_colored_polygon(flag, tint)
	Kit.text(c, Vector2(vp.x - 220, 86), "Isles  %d of %d" % [got, all.size()], 16, PARCH, HORIZONTAL_ALIGNMENT_RIGHT, 198, Kit.CAPS, 5)


func _draw_health(p) -> float:
	## A segmented health bar in a brass case. Each segment is 2 health.
	var segs := int(ceil(p.max_health / 2.0))
	var seg_w := 31.0
	var gap := 3.0
	var per_row := 10
	var rows := int(ceil(segs / float(per_row)))
	var origin := Vector2(28, 25)
	var low: bool = p.health <= 2
	var pulse := absf(sin(Time.get_ticks_msec() * 0.008)) if low else 0.0
	for r in rows:
		var n := mini(per_row, segs - r * per_row)
		Kit.panel(plate, "frame", Rect2(origin.x - 8, origin.y + r * 31.0 - 8, n * (seg_w + gap) - gap + 16, 32))
	for i in segs:
		var at := origin + Vector2((i % per_row) * (seg_w + gap), (i / per_row) * 31.0)
		var hp: int = p.health - i * 2
		Kit.rect(plate, Rect2(at, Vector2(seg_w, 16)), Color(0.24, 0.10, 0.09))
		if hp > 0:
			Kit.bar(plate, Rect2(at, Vector2(seg_w if hp >= 2 else seg_w * 0.5, 16)), Color(0.92, 0.24, 0.19).lerp(Color(1.0, 0.62, 0.50), pulse * 0.7))
	return origin.y + rows * 31.0


func _draw_helm_board() -> void:
	## Sail, speed, hull and shot, beside the compass.
	var b = main.boat
	var c := plate
	var o := Vector2(c.size.x - 446, c.size.y - 206)
	var eff: float = b.sail_efficiency()
	var say := "Headwind: turn"
	var col := Color(1.0, 0.48, 0.38)
	if b.anchored:
		say = "Anchored"
		col = PARCH
	elif b.sail_level == 0:
		say = "Sail down"
		col = PARCH
	elif eff > 0.9:
		say = "Full wind"
		col = GOOD
	elif eff > 0.5:
		say = "Good wind"
		col = PARCH
	var under: bool = b.sail_level > 0 and not b.anchored
	var alarm: bool = b.water > 0.6 or not b.holes.is_empty()
	var blink := alarm and int(Time.get_ticks_msec() * 0.006) % 2 == 0
	var inner := o + Vector2(20, 0)
	var shot: Dictionary = {"round": "shot_round", "chain": "shot_chain", "fire": "shot_fire"}
	Kit.panel(c, "plaque", Rect2(o, Vector2(200, 186)))
	Kit.panel(c, "frame", Rect2(inner + Vector2(-1, 44), Vector2(162, 16)))
	Kit.panel(c, "frame", Rect2(inner + Vector2(29, 102), Vector2(132, 19)))
	var hint := Keys.one("R", true) if b.anchored else (Keys.one("W", true) if b.sail_level == 0 else "")
	if hint != "":
		Kit.key(c, inner + Vector2(161 - Kit.key_width(hint), 14), hint, Color.WHITE, Keys.pad)
	var ammo_key: bool = main.chain_shot > 0 or main.fire_shot > 0 or main.ammo != "round"
	var bk := Keys.one("B", true).replace("D-pad ", "D-")
	if ammo_key:
		Kit.key(c, inner + Vector2(161 - Kit.key_width(bk), 147), bk, Color.WHITE, Keys.pad)
	if under:
		Kit.bar(c, Rect2(inner + Vector2(5, 49), Vector2(150.0 * eff, 6)), Color(0.40, 0.80, 0.36) if eff > 0.9 else (Color(0.90, 0.72, 0.34) if eff > 0.5 else Color(0.92, 0.28, 0.20)))
	Kit.bar(c, Rect2(inner + Vector2(35, 107), Vector2(120.0 * b.water, 9)), Color(0.36, 0.78, 0.98) if not (b.water > 0.6 and blink) else Color(1.0, 0.30, 0.22))
	for k in 2:
		Kit.icon(c, "sail_on" if b.sail_level > k else "sail_off", inner + Vector2(13 + k * 32, 80), 0.84)
	Kit.icon(c, "drop", inner + Vector2(12, 111), 0.72)
	Kit.icon(c, "hole", inner + Vector2(13, 136), 0.70, Color(1.5, 1.0, 0.9) if blink and not b.holes.is_empty() else Color.WHITE)
	Kit.icon(c, "plank", inner + Vector2(97, 136), 0.68)
	Kit.icon(c, shot[main.ammo], inner + Vector2(13, 161), 0.72)
	Kit.text(c, inner + Vector2(0, 34), say, 20 if hint == "" or say.length() < 10 else 18, col)
	Kit.text(c, inner + Vector2(60, 88), "%d kn" % int(round(absf(b.speed) * 1.2)), 25, PARCH, HORIZONTAL_ALIGNMENT_RIGHT, 101)
	Kit.text(c, inner + Vector2(33, 142), "%d hole%s" % [b.holes.size(), "" if b.holes.size() == 1 else "s"], 16, Color(1.0, 0.55, 0.45) if b.holes.size() > 0 else Kit.DIM)
	Kit.text(c, inner + Vector2(113, 142), "%d left" % main.planks, 16, PARCH if main.planks > 0 else Color(1.0, 0.55, 0.45))
	Kit.text(c, inner + Vector2(33, 167), str(main.ammo_label()).capitalize(), 16, PARCH if main.ammo == "round" else (Color(1.0, 0.68, 0.36) if main.ammo == "fire" else Color(0.80, 0.90, 1.0)))
	if hint != "":
		Kit.key_text(c, inner + Vector2(161 - Kit.key_width(hint), 14), hint)
	if ammo_key:
		Kit.key_text(c, inner + Vector2(161 - Kit.key_width(bk), 147), bk)


func _draw_gun_card(p) -> void:
	var w = main.weapons
	if not w.has_any():
		return
	var c := plate
	var frac: float = w.reload_frac()
	var o := Vector2(c.size.x - 446, c.size.y - 82)
	Kit.panel(c, "plaque", Rect2(o, Vector2(200, 62)))
	Kit.panel(c, "frame", Rect2(o + Vector2(17, 37), Vector2(166, 15)))
	var k := str(w.ORDER.find(w.current) + 1)
	var several: bool = w.owned.size() > 1
	Kit.bar(c, Rect2(o + Vector2(23, 42), Vector2(154.0 * frac, 5)), Color(0.94, 0.72, 0.34) if frac >= 1.0 else Color(0.90, 0.46, 0.24))
	Kit.text(c, o + Vector2(20, 29), w.label(w.current), 21, PARCH if frac >= 1.0 else Color(PARCH, 0.65))
	if several:
		Kit.text(c, o + Vector2(80, 29), "D-pad" if Keys.pad else k, 17, Kit.BRASS, HORIZONTAL_ALIGNMENT_RIGHT, 100)
	if not p.aiming and w.owned.size() < 2:
		var rc := Keys.one("Right click")
		Kit.text(c, o + Vector2(0, -8), rc + ": aim", 15, Color(PARCH, 0.75), HORIZONTAL_ALIGNMENT_CENTER, 200, BODY_FONT, 4)


func _items() -> Array:
	var p = main.player
	var items: Array = []
	if p.in_boat:
		if main.has_harpoon:
			items.append(["i_harpoon", "G", not main.harpoon.busy()])
		if main.has_broadside:
			items.append(["i_broadside", "Q", main.broadside_cool <= 0.0])
	else:
		if main.might.arms.size() > 1:
			items.append([Arms.of(main.might.arm).icon, "R", true])
		items.append(["i_rope", "X", main.rope.can_use()])
	if main.fort_freed:
		items.append(["i_spyglass", "Z", true])
	if main.tonics > 0:
		items.append(["i_tonic", "x%d" % main.tonics, true])
	if main.galley.eaten != "" or not main.galley.bag.is_empty() and not p.in_boat:
		items.append(["i_meal", "T" if not main.galley.bag.is_empty() and not p.in_boat else "x", true])
	return items


func _draw_item_bar(p) -> void:
	## Your gear, up the right-hand side above the compass.
	var items := _items()
	var at := Vector2(plate.size.x - 44, plate.size.y - 262)
	for i in items.size():
		var q := at - Vector2(0, i * 59.0)
		Kit.icon(plate, "slot", q)
		Kit.icon(plate, items[i][0], q, 0.86, Color(1, 1, 1, 1.0 if items[i][2] else 0.35))
		if items[i][0] == "i_meal" and main.galley.eaten != "":
			# How much good it has left in it, going round the rim.
			var d: Dictionary = main.galley.dish(main.galley.eaten)
			plate.draw_arc(q, 25.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(main.galley.left / (d.mins * 60.0), 0.0, 1.0), 40, Kit.GOLD, 3.4, true)
	for i in items.size():
		var k: String = items[i][1]
		if k.begins_with("x"):
			continue
		k = Keys.one(k, p.in_boat).replace("D-pad ", "D-")
		Kit.key(plate, at + Vector2(-27.0 - Kit.key_width(k), -14 - i * 59.0), k, Color.WHITE, Keys.pad)
	for i in items.size():
		var k: String = items[i][1]
		if k.begins_with("x"):
			Kit.text(plate, at + Vector2(-60, 7 - i * 59.0), k.replace("x", "\u00d7"), 19, PARCH, HORIZONTAL_ALIGNMENT_RIGHT, 32, BODY_FONT, 5)
			continue
		k = Keys.one(k, p.in_boat).replace("D-pad ", "D-")
		Kit.key_text(plate, at + Vector2(-27.0 - Kit.key_width(k), -14 - i * 59.0), k)


# ---------------------------------------------------------------- things that come and go

func _draw_hud() -> void:
	if main.state == "title":
		return
	var c := draw_layer
	var vp := c.size
	var z: float = main.cam_rig.zoom
	if z > 0.01:
		var r := minf(vp.x, vp.y) * lerpf(0.9, 0.46, z)
		var w := vp.length()
		c.draw_arc(vp * 0.5, r + w * 0.5, 0.0, TAU, 96, Color(0.02, 0.02, 0.04, z), w)
		c.draw_arc(vp * 0.5, r, 0.0, TAU, 96, Color(0.55, 0.4, 0.2, z), 10.0)
		c.draw_line(vp * 0.5 - Vector2(14, 0), vp * 0.5 + Vector2(14, 0), Color(1, 1, 1, 0.5 * z), 2.0)
		c.draw_line(vp * 0.5 - Vector2(0, 14), vp * 0.5 + Vector2(0, 14), Color(1, 1, 1, 0.5 * z), 2.0)
	_draw_banner()
	if boss_name != "":
		_draw_boss()
	elif not main.theatre.on:
		_draw_objective()
	if main.theatre.on:
		return
	_draw_toasts()
	if dialog_open:
		return
	if not _card.is_empty():
		_draw_card()
	if main.state == "play":
		main.works.paint(c)
		_draw_line_gauge()
		if main.player.in_boat:
			_draw_hull_work()
		elif main.player.aiming:
			_draw_crosshair()
	_draw_prompt()


func _middle() -> Array:
	## What's written across the middle just now, so the notes at the side can keep out from under it.
	var out: Array = []
	if banner.modulate.a > 0.05 and banner.text.strip_edges() != "":
		var ts: Vector2 = BODY_FONT.get_multiline_string_size(banner.text, HORIZONTAL_ALIGNMENT_CENTER, banner.size.x, 24)
		out.append(Rect2(banner.position + Vector2((banner.size.x - ts.x) * 0.5 - 60, -9), ts + Vector2(120, 18)))
	if not _card.is_empty() and not _card.has("brisk"):
		var w := maxf(Kit.width(_card.title, 84, TITLE_FONT), Kit.width(_card.line, 25)) + 220.0
		out.append(Rect2(draw_layer.size.x * 0.5 - w * 0.5, 148, w, 186 if _card.count != "" else 160))
	return out


func _draw_banner() -> void:
	## The dark strip behind a message.
	if banner.modulate.a <= 0.01 or banner.text.strip_edges() == "":
		return
	var w := banner.size.x
	var ts: Vector2 = BODY_FONT.get_multiline_string_size(banner.text, HORIZONTAL_ALIGNMENT_CENTER, w, 24)
	Kit.strip(draw_layer, Rect2(banner.position + Vector2((w - ts.x) * 0.5 - 60, -9), ts + Vector2(120, 18)), Color(1, 1, 1, banner.modulate.a))


func _draw_objective() -> void:
	if _objective == "":
		return
	var c := draw_layer
	var fresh := clampf(1.0 - (_objective_age - 2.0) * 0.5, 0.0, 1.0)
	var words := _objective
	var tail := ""
	if _goal != null:
		var from: Vector3 = main.boat.global_position if main.player.in_boat else main.player.global_position
		var d: Vector3 = _goal - from
		tail = "%d m" % (int(round(Vector2(d.x, d.z).length() / 5.0)) * 5)
	var w := Kit.width(words, 19)
	var tw := Kit.width(tail, 17) + 16.0 if tail != "" else 0.0
	var x := (c.size.x - w - tw - 26.0) * 0.5
	Kit.strip(c, Rect2(x - 54, 13, w + tw + 26 + 108, 34))
	Kit.icon(c, "quest", Vector2(x + 9, 30), 0.78 + 0.22 * fresh * absf(sin(_objective_age * 5.0)))
	Kit.text(c, Vector2(x + 26, 36.5), words, 19, PARCH.lerp(Kit.GOLD, 0.35 + 0.65 * fresh))
	if tail != "":
		Kit.text(c, Vector2(x + 26 + w + 16, 36.5), tail, 17, Color(PARCH, 0.75))


func _draw_boss() -> void:
	var c := draw_layer
	var bw := 480.0          # ten segments of your own health come this close to it
	var pos := Vector2((c.size.x - bw) * 0.5, 60)
	Kit.panel(c, "frame", Rect2(pos - Vector2(9, 9), Vector2(bw + 18, 32)))
	Kit.rect(c, Rect2(pos, Vector2(bw, 14)), Color(0.22, 0.09, 0.08))
	Kit.bar(c, Rect2(pos, Vector2(bw * clampf(boss_frac, 0.0, 1.0), 14)), Color(0.90, 0.22, 0.17))
	for k in range(1, 4):
		Kit.rect(c, Rect2(pos + Vector2(bw * k / 4.0 - 1.0, 0), Vector2(2, 14)), Color(0.05, 0.03, 0.03, 0.7))
	Kit.text(c, pos + Vector2(0, -17), boss_name, 34, PARCH, HORIZONTAL_ALIGNMENT_CENTER, bw, TITLE_FONT, 9)
	for g in main.get_tree().get_nodes_in_group("guards"):
		if g.title == boss_name:
			var gp := pos + Vector2(60, 25)
			var gw := bw - 120.0
			var broke: bool = g.open > 0.0
			var full: float = 1.0 - g.open / g.open_for if broke else g.left / g.most
			Kit.rect(c, Rect2(gp - Vector2(2, 2), Vector2(gw + 4, 10)), Color(0.05, 0.05, 0.06, 0.85))
			Kit.rect(c, Rect2(gp, Vector2(gw * clampf(full, 0.0, 1.0), 6)), Color(1.0, 0.82, 0.36, 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.012)) if broke else Color(0.56, 0.74, 0.86))
			break


func _draw_toasts() -> void:
	if dialog_open:
		return
	var c := draw_layer
	var want := maxf(128.0, _purse_low + 10.0)
	for r in _middle():
		for t in _toasts:
			if Kit.width(t.text, 18) + 98.0 > r.position.x:
				want = maxf(want, r.end.y + 10.0)
	_toast_y = lerpf(_toast_y, want, clampf(get_process_delta_time() * 12.0, 0.0, 1.0))
	var y := roundf(_toast_y)
	for t in _toasts:
		var k: float = t["in"]
		var a := minf(k, t.t * 2.0)
		var x := 24.0 - 40.0 * (1.0 - k) * (1.0 - k)
		var w := Kit.width(t.text, 18) + 66.0
		Kit.panel(c, "card", Rect2(x, y, w, 38), Color(1, 1, 1, a))
		Kit.icon(c, t.icon, Vector2(x + 22, y + 19), 0.8, Color(1, 1, 1, a))
		Kit.text(c, Vector2(x + 44, y + 25), t.text, 18, Color(PARCH, a))
		y += 44.0


func _draw_card() -> void:
	var c := draw_layer
	var t: float = _card.t
	var a := smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(4.2, 5.0, t))
	var grow := smoothstep(0.1, 0.9, t)
	# (A foe's goes underneath. It's no use having its name written across it.)
	var foe: bool = _card.has("brisk")
	var mid := Vector2(c.size.x * 0.5, c.size.y - 184.0 if foe else 226.0)
	var big := 60 if foe else 84
	var w := maxf(Kit.width(_card.title, big, TITLE_FONT), Kit.width(_card.line, 25))
	var high := 58.0 if foe else 78.0
	Kit.strip(c, Rect2(mid.x - w * 0.5 - 110, mid.y - high, w + 220, high + (108 if _card.count != "" else 82)), Color(1, 1, 1, a * 0.72))
	Kit.text(c, Vector2(0, mid.y), _card.title, big, Color(Kit.GOLD, a), HORIZONTAL_ALIGNMENT_CENTER, c.size.x, TITLE_FONT, 14)
	var src: Rect2 = Kit.Atlas.R["rule"]
	var rw := 380.0 * grow
	c.draw_texture_rect_region(Kit.TEX, Rect2(mid.x - rw * 0.5, mid.y + 15, rw, 18), src, Color(1, 1, 1, a))
	Kit.text(c, Vector2(0, mid.y + 62), _card.line, 25, Color(PARCH, a * smoothstep(0.4, 1.0, t)), HORIZONTAL_ALIGNMENT_CENTER, c.size.x, BODY_FONT, 5)
	if _card.count != "":
		Kit.text(c, Vector2(0, mid.y + 90), _card.count, 18, Color(Kit.BRASS, a * smoothstep(0.7, 1.3, t)), HORIZONTAL_ALIGNMENT_CENTER, c.size.x, Kit.CAPS, 4)


func _draw_prompt() -> void:
	if _prompt_bits.is_empty():
		return
	var aboard: bool = main.player.in_boat
	# Under way, the standing list of boat keys bows out until it changes.
	var a := 1.0
	if aboard and _prompt_bits.size() > 1 and absf(main.boat.speed) > 3.0:
		a = clampf(6.0 - _prompt_age, 0.0, 1.0)
		if a <= 0.0:
			return
	var c := draw_layer
	var bits: Array = []
	var total := 0.0
	for b in _prompt_bits:
		var caps: Array = []
		for k in b[0]:
			var n := Keys.one(k, aboard)
			if not caps.has(n):
				caps.append(n)
		var say: String = Keys.line(b[1], aboard)
		var w := Kit.width(say, 21)
		for k in caps:
			w += Kit.key_width(k) + (5.0 if k != caps[-1] else 9.0)
		bits.append([caps, say, w])
		total += w
	total += 30.0 * (bits.size() - 1)
	# There's a card in the corner on the right, and there might be one on the left. Between those, or not at all.
	var room := Vector2(330.0 if controls_label.visible else 40.0, c.size.x - 478.0)
	while bits.size() > 1 and total > room.y - room.x:
		total -= bits.pop_back()[2] + 30.0
	var size_y := 42.0
	var top := c.size.y - 78.0
	var x := minf((c.size.x - total) * 0.5, room.y - total)
	var hot := prompt_label.text.begins_with("!!")
	var tint := Color(1, 1, 1, a)
	if hot:
		tint = tint.lerp(Color(1.9, 1.4, 0.8, a), 0.5 + 0.5 * sin(_prompt_age * 14.0))
	Kit.strip(c, Rect2(x - 56, top, total + 112, size_y), tint)
	var px := x
	for b in bits:
		var qx := px
		for k in b[0]:
			qx += Kit.key(c, Vector2(qx, top + 7), k, Color(1, 1, 1, a), Keys.pad) + 5.0
		px += b[2] + 30.0
	px = x
	for b in bits:
		var qx := px
		for k in b[0]:
			Kit.key_text(c, Vector2(qx, top + 7), k, a)
			qx += Kit.key_width(k) + 5.0
		px += b[2] + 30.0
	px = x
	for b in bits:
		Kit.text(c, Vector2(px + b[2] - Kit.width(b[1], 21), top + 28), b[1], 21, Color(PARCH, a))
		px += b[2] + 30.0


func _draw_crosshair() -> void:
	var c := draw_layer
	var w = main.weapons
	if not w.has_any():
		return
	var frac: float = w.reload_frac()
	var mid := c.size * 0.5
	var col := Color(1, 1, 1, 0.9) if frac >= 1.0 else Color(1, 0.75, 0.5, 0.7)
	var gap: float = 7.0 + (1.0 - frac) * 8.0 + w.flash * 40.0
	for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		c.draw_line(mid + d * gap, mid + d * (gap + 12.0), Color(0, 0, 0, 0.55), 5.0)
		c.draw_line(mid + d * gap, mid + d * (gap + 12.0), col, 2.5)
	c.draw_circle(mid, 2.0, col)
	if frac < 1.0:
		c.draw_arc(mid, 22.0, -PI * 0.5, -PI * 0.5 + TAU * frac, 24, Color(1.0, 0.8, 0.45, 0.8), 3.0)


func _draw_hull_work() -> void:
	## Patching and bailing, said just under the boat.
	var c := draw_layer
	var b = main.boat
	var mid := c.size * 0.5
	if main.patch_timer >= 0.0:
		c.draw_arc(mid, 30, 0.0, TAU, 40, Color(0, 0, 0, 0.5), 9.0)
		c.draw_arc(mid, 30, -PI * 0.5, -PI * 0.5 + TAU * clampf(main.patch_timer / 1.1, 0.0, 1.0), 40, BRASS, 5.0)
		Kit.icon(c, "plank", mid, 1.1)
		_strip_line("Patching...", mid.y + 66.0, PARCH)
	elif b.bailing:
		_strip_line("Bailing..." if main.planks == 0 and not b.holes.is_empty() else "Bailing out the water...", mid.y + 166.0, PARCH)
	elif not b.holes.is_empty():
		var blink := fmod(Time.get_ticks_msec() * 0.003, 1.0) < 0.5
		_strip_line(Keys.line("Hold H to patch a hole" if main.planks > 0 else "No planks! Hold H to bail"), mid.y + 166.0, PARCH if blink else Color(1.0, 0.62, 0.48))


func _strip_line(s: String, y: float, col: Color) -> void:
	var w := Kit.width(s, 21)
	Kit.strip(draw_layer, Rect2((draw_layer.size.x - w) * 0.5 - 50, y - 24, w + 100, 34))
	Kit.text(draw_layer, Vector2(0, y), s, 21, col, HORIZONTAL_ALIGNMENT_CENTER, draw_layer.size.x)


func _draw_line_gauge() -> void:
	## How close the harpoon line is to parting, and how the fight is going.
	var h = main.harpoon
	if h == null or h.mode != "hooked" or h.kind == "reel":
		return
	var ci := draw_layer
	var c := Vector2(ci.size.x * 0.5, ci.size.y - 132.0)
	var w := 280.0
	Kit.panel(ci, "plaque", Rect2(c - Vector2(w * 0.5 + 20, 44), Vector2(w + 40, 84)))
	var say := "It's running! Ease off!" if h.running else ("Heave!" if h.kind == "tear" else "It's tiring. Reel it in!")
	var k := Keys.one("X", true)
	Kit.key(ci, c + Vector2(w * 0.5 - Kit.key_width(k), -33), k, Color.WHITE, Keys.pad)
	Kit.panel(ci, "frame", Rect2(c + Vector2(-w * 0.5 - 6, -5), Vector2(w + 12, 20)))
	Kit.bar(ci, Rect2(c + Vector2(-w * 0.5, 1), Vector2(w * clampf(h.strain, 0.0, 1.0), 8)), Color(0.45, 0.82, 0.45).lerp(Color(1.0, 0.30, 0.22), clampf(h.strain * 1.2, 0.0, 1.0)))
	var done: float = h.tear if h.kind == "tear" else 1.0 - clampf((h.dist - 5.0) / 45.0, 0.0, 1.0)
	Kit.rect(ci, Rect2(c + Vector2(-w * 0.5, 21), Vector2(w, 6)), Color(0.10, 0.08, 0.07))
	Kit.bar(ci, Rect2(c + Vector2(-w * 0.5, 21), Vector2(w * done, 6)), Color(0.94, 0.72, 0.34))
	Kit.text(ci, c + Vector2(-w * 0.5, -14), say, 18, Color(1.0, 0.55, 0.40) if h.running else PARCH)
	Kit.key_text(ci, c + Vector2(w * 0.5 - Kit.key_width(k), -33), k)
