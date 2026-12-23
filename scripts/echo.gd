extends Node3D
## Your own best race, sailed again beside you by nobody. It goes exactly where you went,
## when you went there, and it can't be bumped, raced off or reasoned with.

const Toon = preload("res://scripts/toon.gd")
const SKIN = preload("res://shaders/echo.gdshader")
const STEP := 0.5              # seconds between notes of where you were
const FINE := 50.0             # to the nearest two centimetres
const TURN := 5000.0

var main: Node
var fleet: Node3D
var path := PackedInt32Array() # x, z and heading, over and over
var skin: ShaderMaterial
var says: Label3D
var strength := 0.0


static func note(to: PackedInt32Array, at: Vector3, heading: float) -> void:
	to.append(roundi(clampf(at.x * FINE, -32000.0, 32000.0)))
	to.append(roundi(clampf(at.z * FINE, -32000.0, 32000.0)))
	to.append(roundi(wrapf(heading, -PI, PI) * TURN))


static func squash(list: PackedInt32Array) -> String:
	## Small enough to keep in the save: two bytes a number.
	var b := PackedByteArray()
	b.resize(list.size() * 2)
	for i in list.size():
		b.encode_s16(i * 2, list[i])
	return Marshalls.raw_to_base64(b)


static func unsquash(text: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	var b := Marshalls.base64_to_raw(text) if text != "" else PackedByteArray()
	for i in b.size() / 6 * 3:
		out.append(b.decode_s16(i * 2))
	return out


func _ready() -> void:
	skin = ShaderMaterial.new()
	skin.shader = SKIN
	var white := Color.WHITE
	Toon.ship_parts(self, 1.9, 0.95, 6.6, Vector3(0, 0.3, -0.5), white, white, white)
	Toon.add(self, Toon.cyl(0.07, 0.12, 6.2, 8), white, Vector3(0, 3.7, -0.5))
	var sm := MeshInstance3D.new()
	sm.mesh = Toon.sail_mesh()
	sm.scale = Vector3(2.9, 3.3, 2.0)
	sm.position = Vector3(0, 3.7, -0.45)
	add_child(sm)
	for m in find_children("*", "MeshInstance3D", true, false):
		m.material_override = skin
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	says = Label3D.new()
	says.text = "You, on a good day"
	says.font = preload("res://fonts/PirataOne-Regular.ttf")
	says.font_size = 56
	says.pixel_size = 0.012
	says.outline_size = 14
	says.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	says.position = Vector3(0, 7.8, 0)
	says.visibility_range_end = 90.0
	add_child(says)
	_be(0.0)


func length() -> float:
	return maxf((path.size() / 3 - 1) * STEP, 0.0)


func _be(at: float) -> void:
	## Where you were at that moment.
	var last := path.size() / 3 - 1
	if last < 0:
		return
	var f := clampf(at / STEP, 0.0, float(last))
	var i := mini(int(f), maxi(last - 1, 0))
	var j := mini(i + 1, last)
	var k := f - i
	var a := Vector3(path[i * 3], 0, path[i * 3 + 1]) / FINE
	var b := Vector3(path[j * 3], 0, path[j * 3 + 1]) / FINE
	var p := a.lerp(b, k)
	p.y = main.wave_height(p.x, p.z) - 0.3
	global_position = p
	rotation.y = lerp_angle(path[i * 3 + 2] / TURN, path[j * 3 + 2] / TURN, k)


func _process(delta: float) -> void:
	_be(fleet.clock)
	# It thins out when it's on top of you, so you can see where you're going.
	var d: float = global_position.distance_to(main.boat.global_position)
	var want := smoothstep(3.0, 11.0, d) if fleet.state == "race" and fleet.clock < length() else 0.0
	strength = move_toward(strength, want, delta * 1.6)
	visible = strength > 0.01
	skin.set_shader_parameter("strength", strength)
	says.modulate = Color(0.80, 0.98, 1.0, 0.85 * strength)
	says.outline_modulate = Color(0.06, 0.12, 0.18, 0.8 * strength)
