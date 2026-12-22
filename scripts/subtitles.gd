extends CanvasLayer
## What people say while you're busy: a name and a line, low on the screen, gone in a few seconds.

const BODY := preload("res://fonts/AlegreyaSans-Medium.ttf")

var label: RichTextLabel
var left := 0.0


func _ready() -> void:
	layer = 1
	label = RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	label.offset_left = -330
	label.offset_right = 330
	label.offset_top = -276
	label.offset_bottom = -210
	label.add_theme_font_override("normal_font", BODY)
	label.add_theme_font_size_override("normal_font_size", 21)
	label.add_theme_color_override("default_color", Color(0.98, 0.95, 0.86))
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.06, 0.9))
	label.add_theme_constant_override("outline_size", 7)
	label.modulate.a = 0.0
	add_child(label)


func line(who: String, text: String, hold := 0.0) -> void:
	label.text = "[center]%s%s[/center]" % ["[color=#f2c063]%s:[/color] " % who if who != "" else "", text]
	left = hold if hold > 0.0 else 2.4 + text.length() * 0.045


func _process(delta: float) -> void:
	left = maxf(left - delta, 0.0)
	label.modulate.a = move_toward(label.modulate.a, 1.0 if left > 0.0 else 0.0, delta * 5.0)
