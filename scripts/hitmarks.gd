extends Control
## Marks drawn over the picture during a fight: a red arc on the side a blow
## came from, and a row of health pips above whatever you are locked on to.

const Kit = preload("res://scripts/hud_kit.gd")
const HURT_TIME := 0.6
const MAX_PIPS := 12

var main: Node
var hurts: Array = []
var drawn := false
var floats: Array = []      # what blows came to, drifting up and fading


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func hurt(push: Vector3) -> void:
	## `push` is the way the blow shoves you; the mark goes on the other side.
	push.y = 0.0
	if push.length() < 0.01:
		return
	hurts.append([-push.normalized(), HURT_TIME])
	if hurts.size() > 4:
		hurts.pop_front()


func number(n: int, at: Vector3, ratio: float, opened: bool) -> void:
	## What a blow took off. Small and grey when the weapon is too weak, big and gold when it bites.
	var tint := Color(0.98, 0.94, 0.84)
	if opened:
		tint = Color(1.0, 0.80, 0.30)
	elif ratio < 0.72:
		tint = Color(0.70, 0.68, 0.68)
	elif ratio > 1.3:
		tint = Color(1.0, 0.88, 0.52)
	_float(str(n), at, tint, int(clampf(22.0 + 2.2 * n, 22.0, 46.0)) + (8 if opened else 0), 0.75)


func clink(at: Vector3) -> void:
	_float("clink", at, Color(0.66, 0.66, 0.70), 18, 0.5)


func shout(words: String, at: Vector3) -> void:
	_float(words, at, Color(1.0, 0.86, 0.40), 40, 1.3)


func _float(words: String, at: Vector3, tint: Color, fs: int, life: float) -> void:
	if float(main.settings.get("numbers", 1.0)) < 0.5 and life < 1.0:
		return
	floats.append({"say": words, "at": at + Vector3(randf_range(-0.25, 0.25), 0, randf_range(-0.25, 0.25)), "tint": tint, "size": fs, "life": life, "t": 0.0})
	if floats.size() > 14:
		floats.pop_front()


func _draw_floats() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for f in floats:
		if cam.is_position_behind(f.at):
			continue
		var k: float = f.t / f.life
		var p := cam.unproject_position(f.at) + Vector2(0, -34.0 * (1.0 - pow(1.0 - k, 2.0)))
		var pop := 1.0 + 0.45 * maxf(1.0 - f.t / 0.12, 0.0)
		var fs := int(f.size * pop)
		var a := 1.0 - smoothstep(0.55, 1.0, k)
		var w := Kit.width(f.say, fs, Kit.TITLE)
		Kit.text(self, p - Vector2(w * 0.5, 0), f.say, fs, Color(f.tint, a), HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.TITLE, 7)


func _process(delta: float) -> void:
	for f in floats:
		f.t += delta
	floats = floats.filter(func(f): return f.t < f.life)
	for h in hurts:
		h[1] -= delta
	while not hurts.is_empty() and hurts[0][1] <= 0.0:
		hurts.pop_front()
	var on: bool = not hurts.is_empty() or main.struck_t > 0.0 or not floats.is_empty()
	if on or drawn:
		drawn = on
		queue_redraw()


func _draw() -> void:
	for h in hurts:
		_draw_hurt(h[0], clampf(h[1] / HURT_TIME, 0.0, 1.0))
	_draw_floats()
	if main.struck_t > 0.0 and is_instance_valid(main.last_struck) and main.last_struck.is_in_group("enemies") and main.hud.boss_name == "":
		_draw_pips(main.last_struck)


func _draw_hurt(toward: Vector3, life: float) -> void:
	var yaw: float = main.cam_rig.yaw
	var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var mid := atan2(-toward.dot(fwd), toward.dot(right))
	var c := size * 0.5
	var r := Vector2(size.x * 0.40, size.y * 0.40)
	var fade := smoothstep(0.0, 0.7, life)
	var grow := 1.0 + 0.05 * (1.0 - life)
	var steps := 22
	var half := 0.42
	var inner := PackedVector2Array()
	var outer := PackedVector2Array()
	for i in steps + 1:
		var u := float(i) / steps * 2.0 - 1.0
		var dir := Vector2(cos(mid + u * half), sin(mid + u * half))
		var thick := (1.0 - u * u) * size.y * 0.055
		inner.append(c + dir * r * grow)
		outer.append(c + dir * (r * grow + Vector2.ONE * thick))
	outer.reverse()
	var shape := inner + outer
	# The ends taper to a point, where a polygon would have doubled corners.
	shape.remove_at(steps + 1)
	shape.remove_at(shape.size() - 1)
	draw_colored_polygon(shape, Color(0.80, 0.08, 0.06, 0.78 * fade))
	draw_polyline(inner, Color(1.0, 0.55, 0.40, 0.85 * fade), 2.5, true)


func _draw_pips(foe: Node3D) -> void:
	if not "health" in foe or foe.health <= 0:
		return
	var cam := get_viewport().get_camera_3d()
	var sz: float = foe.size if "size" in foe else 1.0
	var at: Vector3 = foe.global_position + Vector3.UP * (float(foe.get_meta("hit_offset", 0.6 * sz)) + 0.9 * sz + 0.6)
	if cam == null or cam.is_position_behind(at):
		return
	var hp := int(foe.health)
	var top := maxi(int(foe.get_meta("hp_max", hp)), hp)
	var p := cam.unproject_position(at) + Vector2(0, -52)
	var n := mini(top, MAX_PIPS)
	var lit := hp if top <= MAX_PIPS else ceili(float(hp) / top * MAX_PIPS)
	var w := 13.0 if n <= 6 else 8.0
	var gap := 3.0
	var full := n * (w + gap) - gap
	draw_rect(Rect2(p - Vector2(full * 0.5 + 4, 4), Vector2(full + 8, 14)), Color(0.05, 0.045, 0.04, 0.8))
	for i in n:
		var box := Rect2(p + Vector2(-full * 0.5 + i * (w + gap), 0), Vector2(w, 6))
		draw_rect(box, Color(0.86, 0.22, 0.16) if i < lit else Color(0.26, 0.13, 0.12))
		if i < lit:
			draw_rect(Rect2(box.position, Vector2(w, 2)), Color(1.0, 0.52, 0.42))
	Kit.flags(self, p + Vector2(0, -20), main.might.danger_of(foe), main.might.ready_for(), 0.8)
