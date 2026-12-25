extends Node3D
## A buoy with a bell in it, to say you'd be better off somewhere else. It nods, the bell swings a bit behind it, and on
## a rough day you hear it before you see it. Somebody's painted what the matter is on both sides. One side's been bitten.

const Toon = preload("res://scripts/toon.gd")
const FONT = preload("res://fonts/AlegreyaSansSC-ExtraBold.ttf")
# How high each plank is, how far out, where its middle is, and how much of it there is. Then the same for the bitten side.
const PLANKS := [[2.28, 0.372, 0.04, 1.70], [1.95, 0.414, -0.03, 1.80], [1.62, 0.456, 0.02, 1.72]]
const BITTEN := [0.46, 0.20, 0.0]

var main: Node
var says := ""
var paint := Color(0.80, 0.20, 0.17)
var bell: Node3D
var lamp: StandardMaterial3D
var t := randf() * 9.0
var rung := 0.0
var swing := 0.0
var push := 0.0


static func paints(coat: Color) -> ShaderMaterial:
	var pal: Array = []
	for i in 16:
		pal.append({0: Color(0.30, 0.31, 0.35, 1.35), 1: coat, 2: Color(0.90, 0.87, 0.79), 3: Color(0.24, 0.36, 0.20), 4: Color(0.60, 0.46, 0.31),
			5: Color(1.0, 0.86, 0.46, 1.0), 6: Color(0.86, 0.64, 0.26, 1.8), 9: Color(0.76, 0.66, 0.46), 12: Color(0.82, 0.80, 0.73)}.get(i, coat))
	return Toon.mat_pal(pal)


static func sculpt(to: Node3D, coat: Color) -> Node3D:
	## Just the look of it. Gives you the bell.
	var pal := paints(coat)
	var mi := Toon.add(to, Toon.model("warn_buoy"), coat, Vector3.ZERO)
	mi.material_override = pal
	var b := Toon.add(to, Toon.model("warn_bell"), coat, Vector3(0, 2.84, 0))
	b.material_override = pal
	return b


static func small(to: Node3D, coat: Color) -> void:
	## The sort that says there's a harbour, or that this is where it goes. It's got a stick, for a flag or a lamp.
	Toon.add(to, Toon.model("mark_buoy"), coat, Vector3.ZERO).material_override = paints(coat)


func _ready() -> void:
	bell = sculpt(self, paint)
	# The lamp comes on by itself.
	var glass := Toon.add(self, Toon.sphere(0.15, 14, 8), Color(1.0, 0.86, 0.46), Vector3(0, 3.15, 0))
	lamp = Toon.unshaded(Color(1.0, 0.86, 0.46)).duplicate()
	glass.material_override = lamp
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lines := says.split("\n")
	for side in [1.0, -1.0]:
		for i in mini(lines.size(), 3):
			var p: Array = PLANKS[i]
			var room: float = p[3] - 0.16
			var l := Label3D.new()
			l.text = lines[i]
			l.font = FONT
			l.font_size = 64
			l.outline_size = 0
			l.modulate = Color(0.95, 0.90, 0.78) if i == 0 else Color(0.90, 0.80, 0.62)
			var wide := FONT.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
			l.pixel_size = minf(room / wide, 0.0042)
			if side > 0.0 and BITTEN[i] > 0.0:
				# It's eaten that bit.
				var left: float = p[3] * 0.5 - wide * l.pixel_size * 0.5
				var keep := int(floor((p[3] - BITTEN[i] - left) / (wide * l.pixel_size) * l.text.length()))
				var was := l.text
				l.text = l.text.left(maxi(keep, 1))
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
				l.position = Vector3(p[2] - FONT.get_string_size(was, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * l.pixel_size * 0.5, p[0], p[1])
			else:
				l.position = Vector3(p[2] * side, p[0], p[1] * side)
			l.rotation.y = 0.0 if side > 0.0 else PI
			l.visibility_range_end = 70.0
			l.double_sided = false
			add_child(l)


func _process(delta: float) -> void:
	t += delta
	var far := global_position.distance_to(main.cam_rig.global_position) if main.cam_rig else 0.0
	if far > 260.0:
		return
	var at := global_position
	var sea: float = main.wave_height(at.x, at.z)
	position.y = sea * 0.85 + 0.12
	var lean_x: float = (main.wave_height(at.x, at.z + 1.6) - main.wave_height(at.x, at.z - 1.6)) * 0.42 + 0.035 * sin(t * 0.9)
	var lean_z: float = (main.wave_height(at.x - 1.6, at.z) - main.wave_height(at.x + 1.6, at.z)) * 0.42 + 0.045 * sin(t * 0.73 + 1.0)
	push = lerpf(push, lean_z, clampf(delta * 3.0, 0.0, 1.0))
	rotation.x = lean_x
	rotation.z = lean_z
	# It hangs straight, or it means to.
	swing = lerpf(swing, (push - lean_z) * 5.0 + 0.30 * sin(t * 2.3) * absf(lean_z) * 6.0, clampf(delta * 6.0, 0.0, 1.0))
	bell.rotation = Vector3(-lean_x, 0, -lean_z + clampf(swing, -0.5, 0.5))
	rung -= delta
	if rung <= 0.0 and absf(swing) > 0.13 and far < 70.0:
		rung = randf_range(3.5, 9.0)
		main.sounds.at("buoy", at + Vector3.UP * 2.6, -3.0)
	var dark: float = clampf(main.night * 1.4 + main.rain * 0.4, 0.0, 1.0)
	lamp.albedo_color = Color(1.0, 0.86, 0.46) * lerpf(0.55, 1.0 + 0.5 * maxf(sin(t * 2.1), 0.0), dark)
