extends RefCounted
## Colours and faces for the sculpted cast (models from tools/blender/make_people.py).
## Slots: 0 skin, 1 hair, 2 coat, 3 trim, 4 shirt, 5 trousers, 6 boots, 7 leather,
## 8 brass, 9 accent, 10 dark, 11 steel, 12 top hair, 13 extra, 14 extra 2, 15 white.

const Rig = preload("res://scripts/rig.gd")

const LOOKS := {
	"hero": {
		"colors": [Color(0.93, 0.70, 0.54), Color(0.34, 0.18, 0.10), Color(0.09, 0.34, 0.41), Color(0.82, 0.58, 0.27),
			Color(0.95, 0.90, 0.79), Color(0.33, 0.27, 0.24), Color(0.32, 0.19, 0.12), Color(0.50, 0.31, 0.17),
			Color(0.95, 0.74, 0.34), Color(0.80, 0.19, 0.16), Color(0.13, 0.10, 0.11), Color(0.78, 0.81, 0.85), Color(0.34, 0.18, 0.10),
			Color(1, 1, 1), Color(0.34, 0.18, 0.10, 0.0)],
		"face": {"iris_color": Color(0.15, 0.43, 0.49), "brow_color": Color(0.24, 0.12, 0.07), "face_seed": 0.13},
	},
	"brine": {
		"colors": [Color(0.90, 0.62, 0.50), Color(0.93, 0.91, 0.87), Color(0.11, 0.19, 0.36), Color(0.84, 0.62, 0.28),
			Color(0.94, 0.90, 0.80), Color(0.68, 0.61, 0.50), Color(0.19, 0.13, 0.11), Color(0.42, 0.26, 0.16),
			Color(0.96, 0.75, 0.34), Color(0.60, 0.17, 0.17), Color(0.10, 0.08, 0.10), Color(0.7, 0.7, 0.7), Color(0.95, 0.94, 0.91),
			Color(0.58, 0.37, 0.21), Color(0.5, 0.5, 0.5), Color(0.95, 0.94, 0.91)],
		"face": {"iris_color": Color(0.26, 0.47, 0.60), "brow_shape": Vector4(0.094, 0, 0, 0.05), "mouth_shape": Vector4(-0.118, 0, 0, 0),
			"blush_color": Color(0.90, 0.36, 0.28, 0.72), "lid": Vector2(0.2, 0.0), "age": 1.0, "face_seed": 0.31},
	},
	"pell": {
		"colors": [Color(0.95, 0.74, 0.60), Color(0.80, 0.36, 0.13), Color(0.80, 0.58, 0.20), Color(0.93, 0.84, 0.62),
			Color(0.94, 0.91, 0.82), Color(0.31, 0.29, 0.34), Color(0.36, 0.21, 0.13), Color(0.47, 0.28, 0.17),
			Color(0.96, 0.75, 0.34), Color(0.14, 0.42, 0.42), Color(0.12, 0.09, 0.10), Color(0.7, 0.7, 0.7), Color(0.80, 0.36, 0.13),
			Color(0.30, 0.52, 0.72), Color(0.42, 0.24, 0.40), Color(0.95, 0.91, 0.80)],
		"face": {"iris_color": Color(0.25, 0.52, 0.24), "brow_color": Color(0.56, 0.24, 0.09), "mouth_shape": Vector4(-0.116, 0.060, 0.55, 0.35),
			"lashes": 0.7, "freckles": 1.0, "blush_color": Color(0.93, 0.42, 0.33, 0.55), "face_seed": 0.57},
	},
	"wren": {
		"colors": [Color(0.90, 0.69, 0.57), Color(0.92, 0.92, 0.94), Color(0.46, 0.32, 0.40), Color(0.92, 0.84, 0.64),
			Color(0.88, 0.82, 0.70), Color(0.4, 0.3, 0.3), Color(0.40, 0.24, 0.16), Color(0.42, 0.26, 0.16),
			Color(0.96, 0.75, 0.34), Color(0.80, 0.34, 0.20), Color(0.10, 0.08, 0.10), Color(0.98, 0.78, 0.24), Color(0.33, 0.52, 0.32),
			Color(0.16, 0.47, 0.55), Color(0.48, 0.32, 0.20), Color(0.96, 0.95, 0.92)],
		"face": {"iris_color": Color(0.38, 0.33, 0.52), "brow_color": Color(0.74, 0.72, 0.74), "brow_shape": Vector4(0.098, -0.25, 0.009, 0.046),
			"eye_shape": Vector4(0.106, 0.0, 0.043, 0.056), "mouth_shape": Vector4(-0.120, 0.046, 0.5, 0.0), "age": 1.0, "lashes": 0.35,
			"blush_color": Color(0.93, 0.42, 0.36, 0.6), "face_seed": 0.79},
	},
}


static func make(parent: Node3D, who: String) -> Node3D:
	var look: Dictionary = LOOKS[who]
	return Rig.make(parent, look.get("model", who), look["colors"], look.get("face", {}))


static func paint(m: ShaderMaterial, colors: Array) -> void:
	## Swap a sculpted model's palette.
	var list := PackedColorArray()
	for c in colors:
		list.append(c)
	while list.size() < 16:
		list.append(Color(1, 0, 1))
	m.set_shader_parameter("pal", list)
