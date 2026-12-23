extends MultiMeshInstance3D
## A crowd of small fish who all want to be in the middle of it. They go round something,
## and round you if you're in the way.

const Toon = preload("res://scripts/toon.gd")
const PAINT := preload("res://shaders/fish.gdshader")
static var _meshes := {}
static var _mat: ShaderMaterial

var level: Node3D
var kind := "rf_fish_a"
var id := ""                   # what it's down as in Nettie's book
var many := 20
var first := Color.WHITE
var second := Color.BLACK
var mid := Vector3.ZERO        # what they go round
var round_ := Vector3(9, 1.6, 7)
var pace := 1.5
var spread := 1.1
var big := 1.0
var t := 0.0
var at := PackedVector3Array()
var going := PackedVector3Array()
var own := PackedVector3Array()
var scare := 0.0


static func body(model: String) -> ArrayMesh:
	## Its two paints and its shading come in the points' colour, and a crowd wants that for something else.
	if not _meshes.has(model):
		var a := Toon.model(model).surface_get_arrays(0)
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var uv := PackedVector2Array()
		uv.resize(c.size())
		for i in c.size():
			uv[i] = Vector2(c[i].r, c[i].g)
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = a[Mesh.ARRAY_VERTEX]
		out[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]
		out[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
		out[Mesh.ARRAY_TEX_UV2] = uv
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
		_meshes[model] = m
	return _meshes[model]


func _ready() -> void:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = PAINT
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = body(kind)
	mm.instance_count = many
	mm.custom_aabb = AABB(Vector3(-30, -8, -30), Vector3(60, 24, 60))
	multimesh = mm
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t = randf() * 60.0
	at.resize(many)
	going.resize(many)
	own.resize(many)
	for i in many:
		own[i] = Vector3(randfn(0, 1), randfn(0, 0.55), randfn(0, 1)) * spread
		at[i] = _lead(t) + own[i]
		going[i] = Vector3.FORWARD
		mm.set_instance_color(i, first.lightened(randf() * 0.12))
		mm.set_instance_custom_data(i, Color(second.r, second.g, second.b, randf()))


func _lead(when: float) -> Vector3:
	var a := when * pace / maxf(round_.x, 1.0)
	return mid + Vector3(cos(a) * round_.x, sin(a * 1.7) * round_.y, sin(a) * round_.z)


func middle() -> Vector3:
	return _lead(t)


func _process(delta: float) -> void:
	if not level.inside or not is_visible_in_tree():
		return
	t += delta
	var lead := _lead(t)
	var ahead := (_lead(t + 0.6) - lead).normalized()
	var you: Vector3 = to_local(level.main.player.global_position + Vector3.UP * 0.9)
	var close := false
	for i in many:
		var want := lead + own[i] + Vector3(sin(t * 0.9 + i * 1.7), sin(t * 1.3 + i * 2.3) * 0.5, cos(t * 0.8 + i * 1.1)) * 0.28 * spread
		var v := (want - at[i]) * 1.6 + ahead * pace * 0.4
		var off := at[i] - you
		var d := off.length()
		if d < 2.6:
			# Not today.
			v += off / maxf(d, 0.2) * (2.6 - d) * 6.5
			close = close or d < 1.4
		at[i] += v.limit_length(7.0) * delta
		going[i] = going[i].slerp(v.normalized(), clampf(delta * 6.0, 0.0, 1.0)).normalized() if v.length() > 0.05 and going[i].dot(v.normalized()) > -0.98 else going[i].rotated(Vector3.UP, 0.2)
		var f := going[i]
		f.y *= 0.5
		f = f.normalized()
		var side := f.cross(Vector3.UP).normalized()
		multimesh.set_instance_transform(i, Transform3D(Basis(side, side.cross(f), -f).scaled(Vector3.ONE * big * (0.86 + 0.28 * fmod(i * 0.618, 1.0))), at[i]))
	scare = 1.0 if close else maxf(scare - delta, 0.0)
