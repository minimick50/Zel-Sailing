extends Node3D
## One stroke of lightning: a forked ribbon that always faces the camera, white
## at the core and blue at the edges, with a flash of light where it lands.
## Bolt.strike(parent, from, to) and it cleans up after itself.

const SHADER = preload("res://shaders/skybolt.gdshader")
const LIFE := 0.42

var mat: ShaderMaterial
var light: OmniLight3D
var t := 0.0


static func strike(parent: Node, from: Vector3, to: Vector3, width := 2.4) -> Node3D:
	var b: Node3D = load("res://scripts/skybolt.gd").new()
	parent.add_child(b)
	b.global_position = to
	b._build(from - to, width)
	return b


func _build(top: Vector3, width: float) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var idx := PackedInt32Array()
	var main_line := _wander(top, Vector3.ZERO, 11, top.length() * 0.07)
	var lines: Array = [[main_line, 0.0, 1.0, width]]
	for k in randi_range(3, 4):
		# Forks leave the trunk part way down and die in the air.
		var at := randi_range(2, 7)
		var start: Vector3 = main_line[at]
		var side := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		var stop := start + side * top.length() * randf_range(0.16, 0.32) + Vector3.DOWN * start.y * randf_range(0.35, 0.75)
		var fork := _wander(start, stop, 6, top.length() * 0.035)
		lines.append([fork, at / 11.0, minf(at / 11.0 + 0.4, 1.0), width * 0.55])
	for l in lines:
		var pts: PackedVector3Array = l[0]
		for i in pts.size():
			var dir := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
			var k := float(i) / (pts.size() - 1)
			for s in 2:
				verts.append(pts[i])
				norms.append(dir)
				uvs.append(Vector2(s, lerpf(l[1], l[2], k)))
				uv2s.append(Vector2(l[3] * (1.0 - k * (0.35 if l[3] == width else 0.85)), 0))
			if i > 0:
				var n := verts.size()
				idx.append_array([n - 4, n - 3, n - 2, n - 3, n - 1, n - 2])
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2s
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mat = ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("seed", randf() * 10.0)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 4.0
	add_child(mi)
	light = OmniLight3D.new()
	light.light_color = Color(0.72, 0.84, 1.0)
	light.omni_range = 55.0
	light.position.y = 7.0
	light.light_specular = 0.0
	add_child(light)
	_show()


func _wander(a: Vector3, b: Vector3, steps: int, amount: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in steps + 1:
		var k := float(i) / steps
		var p := a.lerp(b, k)
		if i > 0 and i < steps:
			p += Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * amount
		out.append(p)
	return out


func _show() -> void:
	var k := t / LIFE
	# Races down, flickers, then fades.
	var bright := (1.0 - smoothstep(0.45, 1.0, k)) * (0.72 + 0.28 * signf(sin(k * 38.0)))
	mat.set_shader_parameter("grow", clampf(0.35 + t / 0.07, 0.0, 1.05))
	mat.set_shader_parameter("bright", bright)
	light.light_energy = bright * 5.0


func _process(delta: float) -> void:
	t += delta
	if t > LIFE:
		queue_free()
		return
	_show()
