extends Control
## The pause menu, and the settings and controls pages the title screen shares.
## A plain list of words on the left with a brass pointer, a sheet of paper on
## the right.

const Kit = preload("res://scripts/hud_kit.gd")
const Keys = preload("res://scripts/key_names.gd")
const Controls = preload("res://scripts/controls_list.gd")
const Row = preload("res://scripts/hud_row.gd")
const Papers = preload("res://scripts/hud_papers.gd")
const Slots = preload("res://scripts/key_slots.gd")
const FRAMES_SAY := ["As fast as your screen, and no faster.", "Sixty at the most. Quieter, and kinder to a laptop.", "As many as it can. The picture may tear."]
const PAGE := Vector2(860, 650)
const RED := Color(0.50, 0.14, 0.10)
const GFX := ["Low", "Medium", "High"]
const GFX_SAY := ["Low: no shadows, softer picture. For older laptops.",
	"Medium: shadows close by, smooth edges. Right for most computers.",
	"High: long shadows, the smoothest edges, a sharper picture. For a proper graphics card."]

var main: Node
var hud: Node
var page := "log"
var list: VBoxContainer
var sheet: Control
var rows: VBoxContainer
var slots: GridContainer
var slots_say := ""
var papers: Control
var from_title := false
var buttons := {}
var hints: Array = []
var fullscreen_row: Control
var _slide := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	add_child(list)
	sheet = Control.new()
	sheet.size = PAGE
	sheet.mouse_filter = Control.MOUSE_FILTER_PASS
	sheet.draw.connect(_draw_sheet)
	add_child(sheet)
	rows = VBoxContainer.new()
	rows.position = Vector2(76, 119)
	rows.add_theme_constant_override("separation", 2)
	sheet.add_child(rows)
	slots = Slots.new()
	slots.position = Vector2(76, 124)
	slots.visible = false
	slots.said.connect(func(s: String):
		slots_say = s
		sheet.queue_redraw())
	slots.changed.connect(func():
		main.save_settings()
		main.play_sfx("tick"))
	sheet.add_child(slots)
	papers = Papers.new()
	papers.main = main
	sheet.add_child(papers)
	for q in [["Mouse and stick speed", "sens", 0.2, 3.0, [], 1.0], ["Music", "Music", 0.0, 1.0, [], 0.8], ["Sounds", "SFX", 0.0, 1.0, [], 0.8],
			["Look up and down", "invert_y", 0.0, 1.0, ["Normal", "Inverted"], 0.0], ["Blows you take", "toughness", 0.0, 2.0, ["Gentle", "Fair", "Cruel"], 1.0], ["Damage numbers", "numbers", 0.0, 1.0, ["Off", "On"], 1.0], ["Cutscenes", "scenes", 0.0, 1.0, ["Off", "On"], 1.0], ["Voices", "voices", 0.0, 1.0, ["Off", "On"], 1.0], ["Graphics", "gfx", 0.0, 2.0, GFX, 1.0], ["Pictures a second", "frames", 0.0, 2.0, ["Match", "60", "No limit"], 0.0], ["How much you see", "view", 0.0, 2.0, ["Less", "Normal", "More"], 1.0], ["Window", "full", 0.0, 1.0, ["Window", "Full screen"], 0.0]]:
		var r := Row.new(q[0], float(main.settings.get(q[1], q[5])), q[2], q[3], q[4])
		r.percent = q[1] != "sens"
		r.focus_entered.connect(sheet.queue_redraw)
		if q[1] == "full":
			fullscreen_row = r
			r.changed.connect(func(v: float): main.set_fullscreen(v > 0.5))
		else:
			var key: String = q[1]
			r.changed.connect(func(v: float):
				main.set_setting(key, v)
				if key == "SFX":
					main.play_sfx("tick")
				sheet.queue_redraw())
		rows.add_child(r)


func open(title_side: bool, first := "log") -> void:
	from_title = title_side
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	buttons.clear()
	var entries: Array = [["Settings", "settings"], ["Controls", "controls"], ["Back", "back"]] if title_side \
		else [["Resume", "back"], ["The Isles", "isles"], ["Captain's Log", "log"], ["Gear", "gear"], ["Errands", "errands"], ["Trials", "trials"], ["Renown", "renown"], ["Medals", "medals"], ["Take a Picture", "photo"], ["Settings", "settings"], ["Controls", "controls"], ["Save & Quit", "quit"]]
	if not title_side and not main.trials.met:
		entries = entries.filter(func(e): return e[1] != "trials")
	if not title_side and not main.pages.is_empty():
		entries.insert(4, ["Daybook", "daybook"])
	if not title_side and main.mainland.can_call(true):
		entries.insert(entries.size() - 3, ["Get Down Off the Laird" if main.player.riding else "Whistle for the Laird", "whistle"])
	for e in entries:
		var b: Button = hud.menu_button(e[0], 28)
		var what: String = e[1]
		b.pressed.connect(func(): _pick(what))
		b.focus_entered.connect(func():
			if what in ["isles", "log", "gear", "errands", "daybook", "trials", "renown", "medals", "settings", "controls"]:
				show_page(what))
		list.add_child(b)
		buttons[what] = b
	if not title_side:
		hints = main.pause_hints()
	fullscreen_row.value = 1.0 if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else 0.0
	visible = true
	_slide = 1.0
	show_page(first)
	var start: String = first if title_side else "back"
	if first == "renown":
		papers.first().grab_focus.call_deferred()
		return
	buttons[start].grab_focus.call_deferred()


func close() -> void:
	visible = false


func _pick(what: String) -> void:
	match what:
		"back":
			if from_title:
				hud.close_title_page()
			else:
				main.set_paused(false)
		"quit":
			main.save_and_quit()
		"whistle":
			main.set_paused(false)
			main.mainland.whistle.call_deferred()
		"photo":
			main.set_paused(false)
			if main.photo.can_open():
				main.photo.open.call_deferred()
			else:
				hud.show_message("Not just now.", 1.5)
		"settings":
			show_page(what)
			rows.get_child(0).grab_focus()
		"controls":
			slots_say = "Pick one, then press the key you'd like it on."
			show_page("keys")
			slots.get_child(0).grab_focus()
		"renown":
			show_page(what)
			papers.first().grab_focus()
		"medals":
			show_page(what)
			papers.turner.grab_focus()
		_:
			show_page(what)


func show_page(p: String) -> void:
	page = p
	rows.visible = p == "settings"
	slots.visible = p == "keys"
	if p != "keys":
		slots.stop()
	papers.show_page(p)
	sheet.queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_slide = move_toward(_slide, 0.0, delta * 4.0)
	var left := floorf((size.x - 1160.0) * 0.5)
	sheet.position = Vector2(left + 300.0 + 40.0 * _slide * _slide, floorf((size.y - PAGE.y) * 0.5))
	sheet.modulate.a = 1.0 - _slide
	list.position = Vector2(left, sheet.position.y + 150.0)
	list.size.x = 290.0
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.035, 0.06, 0.62))
	Kit.text(self, Vector2(list.position.x + 34, list.position.y - 40), "Seaward Trials" if from_title else "Paused", 64, Kit.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE, 10)


# ---------------------------------------------------------------- the sheet

func _draw_sheet() -> void:
	sheet.draw_texture_rect(Kit.parchment, Rect2(Vector2.ZERO, PAGE), false)
	match page:
		"log":
			_draw_log()
		"settings":
			_heading("Settings")
			var g := clampi(int(main.settings.get("gfx", 1.0)), 0, 2)
			var on := get_viewport().gui_get_focus_owner()
			var say: String = FRAMES_SAY[clampi(int(main.settings.get("frames", 0.0)), 0, 2)] if on is Row and on.label == "Pictures a second" else GFX_SAY[g]
			Kit.text(sheet, Vector2(114, 610), say, 17, Kit.FADED)
		"controls":
			_draw_controls()
		"keys":
			_heading("Your Keys")
			Kit.text(sheet, Vector2(84, 594), slots_say, 18, Kit.SEPIA)


func _heading(s: String) -> void:
	Kit.text(sheet, Vector2(76, 96), s, 48, RED, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE)
	sheet.draw_line(Vector2(76, 110), Vector2(784, 110), Color(Kit.SEPIA, 0.45), 1.2)


func _draw_controls() -> void:
	_heading("Controls")
	if not Keys.pad:
		Kit.text(sheet, Vector2(484, 96), "Press it to choose your own", 18, Kit.FADED, HORIZONTAL_ALIGNMENT_RIGHT, 300)
	for side in 2:
		var x := 76.0 + side * 366.0
		var y := 122.0
		Kit.text(sheet, Vector2(x, y + 18), ["On foot", "At the helm"][side], 26, Kit.SEPIA, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE)
		y += 28.0
		# There's a good many of them these days. They budge up.
		var list: Array = Controls.rows(main, side == 1, true)
		var each: float = minf((584.0 - y) / maxi(list.size(), Controls.rows(main, side == 0, true).size()), 33.0)
		var k := minf((each - 1.5) / 27.0, 1.0)
		for i in list.size():
			Kit.lay(sheet, Vector2(x, y + each * i), k)
			_control_line(Vector2.ZERO, Controls.caps(list[i][0], side == 1), list[i][1])
		Kit.lay(sheet)
	var y2 := 592.0
	var x2 := 76.0
	for r in [["M", "Sea chart"], ["K", "Renown"], ["Esc", "Pause"], ["F1", "Controls while you play"]]:
		var k := Keys.one(r[0])
		Kit.key(sheet, Vector2(x2, y2), k, Color.WHITE, Keys.pad and k != r[0])
		Kit.key_text(sheet, Vector2(x2, y2), k)
		x2 += Kit.key_width(k) + 9.0
		Kit.text(sheet, Vector2(x2, y2 + 19), r[1], 17, Kit.SEPIA)
		x2 += Kit.width(r[1], 17) + 30.0


func _control_line(at: Vector2, caps: Array, say: String) -> void:
	var x := at.x
	for k in caps:
		Kit.key(sheet, Vector2(x, at.y), k, Color.WHITE, Keys.pad)
		Kit.key_text(sheet, Vector2(x, at.y), k)
		x += Kit.key_width(k) + 4.0
	Kit.text(sheet, Vector2(maxf(x + 6.0, at.x + 104.0), at.y + 19.5), say, 18, Kit.SEPIA)


static func _columns(lines: Array, per: int) -> int:
	var col := 1
	var i := 0
	for l in lines:
		if i >= per or (l.size() == 1 and i >= per - 1):
			col += 1
			i = 0
		i += 1
	return col


func _draw_log() -> void:
	_heading("Captain's Log")
	var all: Array = main.progress_rows()
	Kit.text(sheet, Vector2(484, 96), all[-1][2] + " at sea", 18, Kit.FADED, HORIZONTAL_ALIGNMENT_RIGHT, 300)
	var y := 144.0
	Kit.text(sheet, Vector2(76, y), "Where to next?", 28, Kit.SEPIA, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE)
	y += 10.0
	var tips: Array = hints if not hints.is_empty() else ["You've done it all, sailor. Sail wherever the wind takes you."]
	var met: Array = all.filter(func(r): return r[3] and r[0] != "")
	if met.size() > 24:
		tips = tips.slice(0, 1)
	for h in tips:
		var s: String = Keys.line(h)
		var box: Vector2 = Kit.PLAIN.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, 676, 19)
		Kit.icon(sheet, "marker", Vector2(88, y + 15), 0.8)
		sheet.draw_multiline_string(Kit.PLAIN, Vector2(106, y + 21), s, HORIZONTAL_ALIGNMENT_LEFT, 676, 19, -1, Kit.SEPIA)
		y += box.y + 9.0
	y += 5.0
	sheet.draw_line(Vector2(76, y), Vector2(784, y), Color(Kit.SEPIA, 0.45), 1.2)
	y += 14.0
	# The voyage so far, big; then only what has been met, in columns.
	var done: float = main.completion()
	Kit.panel(sheet, "frame", Rect2(76, y, 426, 24))
	Kit.bar(sheet, Rect2(82, y + 6, 414.0 * done, 12), Color(0.90, 0.66, 0.28))
	Kit.text(sheet, Vector2(516, y + 19), "%d%% of everything there is" % int(floor(done * 100.0)), 19, Kit.SEPIA)
	y += 34.0
	var lines: Array = []
	for r in all:
		if r[0] == "" and r[3] and r[1] != "Completion" and r[1] != "Time played":
			lines.append(r)
	for g in ["Voyage", "Foes", "Collections"]:
		var mine: Array = met.filter(func(r): return r[0] == g)
		if not mine.is_empty():
			lines.append([g])
			lines.append_array(mine)
	var hidden: int = all.filter(func(r): return not r[3]).size()
	var bottom := 588.0 if hidden > 0 else 606.0
	var per := maxi(int(ceil(lines.size() / 3.0)), 4)
	var pitch := minf((bottom - y) / (per + 1), 25.0)
	# As short as it can be and still go in three, so they're all about the same.
	var most := int((bottom - y) / pitch)
	per = mini(int(ceil(lines.size() / 3.0)), most)
	while per < most and _columns(lines, per) > 3:
		per += 1
	pitch = minf((bottom - y) / (per + 0.5), 25.0)
	var fs := clampi(int(pitch * 0.76), 13, 17)
	var col := 0
	var i := 0
	for l in lines:
		if i >= per or (l.size() == 1 and i >= per - 1):
			col += 1
			i = 0
		var at := Vector2(76.0 + col * 242.0, y + 16.0 + i * pitch)
		if l.size() == 1:
			Kit.text(sheet, at + Vector2(0, 1), l[0], fs + 6, RED, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE)
		else:
			var lw := Kit.width(l[1], fs, Kit.PLAIN)
			var vw := Kit.width(l[2], fs)
			Kit.text(sheet, at, l[1], fs, Kit.SEPIA, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.PLAIN)
			Kit.text(sheet, at, l[2], fs, Kit.SEPIA, HORIZONTAL_ALIGNMENT_RIGHT, 222)
			if lw + vw < 208.0:
				sheet.draw_dashed_line(at + Vector2(lw + 5, -2), at + Vector2(217.0 - vw, -2), Color(Kit.SEPIA, 0.35), 1.0, 2.0)
		i += 1
	if hidden > 0:
		Kit.text(sheet, Vector2(76, 612), "And %d thing%s not yet found." % [hidden, "" if hidden == 1 else "s"], 17, Kit.FADED)
