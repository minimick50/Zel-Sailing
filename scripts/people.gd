extends RefCounted
## Colours and faces for the sculpted cast (models from tools/blender/make_people.py).
## Slots: 0 skin, 1 hair, 2 coat, 3 trim, 4 shirt, 5 trousers, 6 boots, 7 leather,
## 8 brass, 9 accent, 10 dark, 11 steel, 12 top hair, 13 extra, 14 extra 2, 15 white.

const Rig = preload("res://scripts/rig.gd")

# What each slot's made of, unless they say otherwise (see worn_by in shaders/toon_core.gdshaderinc).
enum {SKIN, HAIR, WOOL, LINEN, LEATHER, METAL, STRAW, FUR, PLAIN}
const STUFF := [SKIN, HAIR, WOOL, WOOL, LINEN, WOOL, LEATHER, LEATHER, METAL, LINEN, LEATHER, METAL, HAIR, LEATHER, HAIR, LINEN]
# How big a hat has to be, next to the ones in the shop.
const HAT := Vector3(0.536, 0.677, 0.592)

const LOOKS := {
	"hero": {
		"stuff": {13: LEATHER, 12: HAIR},
		"colors": [Color(0.90, 0.67, 0.52), Color(0.34, 0.18, 0.10), Color(0.09, 0.32, 0.39), Color(0.72, 0.51, 0.27),
			Color(0.95, 0.90, 0.79), Color(0.33, 0.27, 0.24), Color(0.32, 0.19, 0.12), Color(0.50, 0.31, 0.17),
			Color(0.95, 0.74, 0.34), Color(0.80, 0.19, 0.16), Color(0.13, 0.10, 0.11), Color(0.78, 0.81, 0.85), Color(0.34, 0.18, 0.10),
			Color(0.42, 0.30, 0.22), Color(0.34, 0.18, 0.10, 0.0)],
		"face": {"iris_color": Color(0.20, 0.42, 0.44), "brow_color": Color(0.24, 0.12, 0.07), "face_seed": 0.13},
	},
	"brine": {
		"stuff": {12: LINEN, 13: PLAIN},
		"colors": [Color(0.90, 0.62, 0.50), Color(0.93, 0.91, 0.87), Color(0.11, 0.19, 0.36), Color(0.84, 0.62, 0.28),
			Color(0.94, 0.90, 0.80), Color(0.68, 0.61, 0.50), Color(0.19, 0.13, 0.11), Color(0.42, 0.26, 0.16),
			Color(0.96, 0.75, 0.34), Color(0.60, 0.17, 0.17), Color(0.10, 0.08, 0.10), Color(0.7, 0.7, 0.7), Color(0.95, 0.94, 0.91),
			Color(0.58, 0.37, 0.21), Color(0.5, 0.5, 0.5), Color(0.95, 0.94, 0.91)],
		"face": {"iris_color": Color(0.26, 0.47, 0.60), "brow_shape": Vector4(0.037, 0.0, 0.0, 0.0268), "mouth_shape": Vector4(-0.1083, 0.0, 0.0, 0.12),
			"blush_color": Color(0.90, 0.36, 0.28, 0.72), "lid": Vector2(0.2, 0.0), "age": 1.0, "face_seed": 0.31},
	},
	"pell": {
		"stuff": {13: PLAIN, 14: LEATHER},
		"colors": [Color(0.95, 0.74, 0.60), Color(0.80, 0.36, 0.13), Color(0.80, 0.58, 0.20), Color(0.93, 0.84, 0.62),
			Color(0.94, 0.91, 0.82), Color(0.31, 0.29, 0.34), Color(0.36, 0.21, 0.13), Color(0.47, 0.28, 0.17),
			Color(0.96, 0.75, 0.34), Color(0.14, 0.42, 0.42), Color(0.12, 0.09, 0.10), Color(0.7, 0.7, 0.7), Color(0.80, 0.36, 0.13),
			Color(0.30, 0.52, 0.72), Color(0.42, 0.24, 0.40), Color(0.95, 0.91, 0.80)],
		"face": {"iris_color": Color(0.25, 0.52, 0.24), "brow_color": Color(0.56, 0.24, 0.09), "mouth_shape": Vector4(-0.1083, 0.036, 0.44, 0.2975),
			"lashes": 0.7, "freckles": 1.0, "blush_color": Color(0.93, 0.42, 0.33, 0.55), "face_seed": 0.57},
	},
	"wren": {
		"stuff": {12: WOOL, 13: FUR, 14: PLAIN, 15: FUR, 11: FUR},
		"colors": [Color(0.90, 0.69, 0.57), Color(0.92, 0.92, 0.94), Color(0.46, 0.32, 0.40), Color(0.92, 0.84, 0.64),
			Color(0.88, 0.82, 0.70), Color(0.4, 0.3, 0.3), Color(0.40, 0.24, 0.16), Color(0.42, 0.26, 0.16),
			Color(0.96, 0.75, 0.34), Color(0.80, 0.34, 0.20), Color(0.10, 0.08, 0.10), Color(0.98, 0.78, 0.24), Color(0.33, 0.52, 0.32),
			Color(0.16, 0.47, 0.55), Color(0.48, 0.32, 0.20), Color(0.96, 0.95, 0.92)],
		"face": {"iris_color": Color(0.38, 0.33, 0.52), "brow_color": Color(0.74, 0.72, 0.74), "brow_shape": Vector4(0.0394, -0.25, 0.0042, 0.0246),
			"eye_shape": Vector4(0.0615, -0.002, 0.0263, 0.0175), "mouth_shape": Vector4(-0.1083, 0.0276, 0.4, 0.12), "age": 1.0, "lashes": 0.35,
			"blush_color": Color(0.93, 0.42, 0.36, 0.6), "face_seed": 0.79},
	},
	"quill": {
		"stuff": {12: WOOL, 15: FUR},
		"colors": [Color(0.91, 0.72, 0.60), Color(0.66, 0.66, 0.70), Color(0.36, 0.21, 0.42), Color(0.16, 0.17, 0.34),
			Color(0.92, 0.88, 0.78), Color(0.3, 0.25, 0.3), Color(0.30, 0.19, 0.14), Color(0.46, 0.29, 0.18),
			Color(0.96, 0.76, 0.36), Color(0.58, 0.16, 0.16), Color(0.12, 0.10, 0.14), Color(0.7, 0.7, 0.7), Color(0.44, 0.25, 0.50),
			Color(0.5, 0.5, 0.5), Color(0.5, 0.5, 0.5), Color(0.96, 0.92, 0.82)],
		"face": {"iris_color": Color(0.42, 0.36, 0.20), "brow_color": Color(0.46, 0.46, 0.50), "brow_shape": Vector4(0.043, -0.2, 0.0056, 0.0278),
			"eye_shape": Vector4(0.0615, -0.002, 0.0269, 0.0182), "mouth_shape": Vector4(-0.1083, 0.018, 0.24, 0.12), "age": 0.7, "lid": Vector2(0.16, -0.1), "face_seed": 0.45},
	},
	"tess": {
		"stuff": {2: LEATHER, 13: WOOL, 11: METAL},
		"colors": [Color(0.86, 0.62, 0.45), Color(0.27, 0.15, 0.11), Color(0.90, 0.42, 0.17), Color(0.96, 0.92, 0.82),
			Color(0.95, 0.93, 0.87), Color(0.90, 0.85, 0.74), Color(0.24, 0.16, 0.13), Color(0.40, 0.25, 0.16),
			Color(0.96, 0.75, 0.34), Color(0.14, 0.24, 0.42), Color(0.10, 0.09, 0.13), Color(0.55, 0.85, 0.92), Color(0.27, 0.15, 0.11),
			Color(0.16, 0.46, 0.58), Color(0.5, 0.5, 0.5), Color(0.96, 0.95, 0.92)],
		"face": {"iris_color": Color(0.46, 0.30, 0.12), "brow_color": Color(0.18, 0.10, 0.08), "brow_shape": Vector4(0.0382, 0.22, 0.0054, 0.0289),
			"mouth_shape": Vector4(-0.1083, 0.0312, 0.36, 0.255), "lashes": 0.9, "lid": Vector2(0.14, 0.12), "face_seed": 0.22},
	},
	"tamsin": {
		"stuff": {2: WOOL, 12: LINEN, 13: PLAIN, 14: LINEN},
		"colors": [Color(0.52, 0.33, 0.23), Color(0.13, 0.09, 0.09), Color(0.22, 0.36, 0.30), Color(0.8, 0.7, 0.5),
			Color(0.92, 0.86, 0.72), Color(0.22, 0.36, 0.30), Color(0.33, 0.20, 0.13), Color(0.48, 0.30, 0.18),
			Color(0.96, 0.75, 0.34), Color(0.76, 0.34, 0.18), Color(0.10, 0.08, 0.10), Color(0.66, 0.70, 0.76), Color(0.93, 0.60, 0.18),
			Color(0.62, 0.41, 0.24), Color(0.74, 0.28, 0.18), Color(0.95, 0.92, 0.86)],
		"face": {"iris_color": Color(0.36, 0.22, 0.10), "brow_color": Color(0.10, 0.07, 0.07), "brow_shape": Vector4(0.0382, 0.08, 0.0063, 0.03),
			"mouth_shape": Vector4(-0.1083, 0.0336, 0.336, 0.51), "lip_color": Color(0.50, 0.20, 0.19), "blush_color": Color(0.72, 0.28, 0.20, 0.4), "lashes": 0.8, "face_seed": 0.66},
	},
	"nyx": {
		"stuff": {0: PLAIN, 13: METAL, 14: PLAIN, 11: METAL, 15: PLAIN},
		"colors": [Color(0.13, 0.11, 0.22), Color(0.1, 0.1, 0.1), Color(0.20, 0.19, 0.44), Color(0.45, 0.26, 0.52),
			Color(0.20, 0.17, 0.28), Color(0.15, 0.13, 0.22), Color(0.20, 0.14, 0.20), Color(0.40, 0.25, 0.20),
			Color(1.0, 0.86, 0.45, 1.7), Color(0.85, 0.30, 0.55, 1.4), Color(0.12, 0.10, 0.18), Color(0.34, 0.27, 0.24), Color(0.3, 0.3, 0.3),
			Color(0.35, 0.85, 0.75, 1.5), Color(1.0, 0.78, 0.36, 2.6), Color(0.95, 0.95, 0.95)],
		"face": {"iris_color": Color(1.0, 0.78, 0.18), "brow_shape": Vector4(0.037, 0.0, 0.0, 0.0268), "mouth_shape": Vector4(-0.1083, 0.0, 0.0, 0.12),
			"line_color": Color(0.05, 0.04, 0.09), "blush_color": Color(0.3, 0.2, 0.5, 0.25), "lid": Vector2(0.18, 0.10), "eye_glow": 1.0, "face_seed": 0.91},
	},
	"marlo": {
		"stuff": {13: PLAIN, 12: METAL},
		"colors": [Color(0.80, 0.54, 0.38), Color(0.20, 0.12, 0.09), Color(0.7, 0.3, 0.2), Color(0.9, 0.7, 0.3),
			Color(0.9, 0.9, 0.85), Color(0.26, 0.24, 0.40), Color(0.52, 0.17, 0.14), Color(0.36, 0.21, 0.13),
			Color(0.98, 0.77, 0.32), Color(0.80, 0.22, 0.16), Color(0.12, 0.09, 0.10), Color(0.7, 0.7, 0.7), Color(0.86, 0.76, 0.50),
			Color(0.16, 0.30, 0.44), Color(0.5, 0.5, 0.5), Color(0.95, 0.92, 0.85)],
		"face": {"iris_color": Color(0.32, 0.22, 0.12), "brow_shape": Vector4(0.037, 0.0, 0.0, 0.0268), "eye_shape": Vector4(0.0615, -0.002, 0.0263, 0.0172),
			"mouth_shape": Vector4(-0.1083, 0.0264, 0.28, 0.12), "lid": Vector2(0.18, 0.2), "stubble": 0.5, "face_seed": 0.08},
	},
	"redsail": {
		"stuff": {12: LINEN, 13: LEATHER, 14: HAIR},
		"colors": [Color(0.88, 0.64, 0.48), Color(0.20, 0.13, 0.10), Color(0.33, 0.17, 0.15), Color(0.9, 0.8, 0.6),
			Color(0.93, 0.89, 0.78), Color(0.27, 0.25, 0.33), Color(0.22, 0.14, 0.11), Color(0.40, 0.25, 0.15),
			Color(0.95, 0.73, 0.33), Color(0.76, 0.17, 0.15), Color(0.10, 0.08, 0.10), Color(0.7, 0.7, 0.7), Color(0.76, 0.17, 0.15),
			Color(0.10, 0.08, 0.10), Color(0.24, 0.16, 0.12), Color(0.94, 0.91, 0.84)],
		"face": {"iris_color": Color(0.35, 0.28, 0.14), "brow_color": Color(0.16, 0.10, 0.08), "brow_shape": Vector4(0.0298, 0.42, 0.0075, 0.0321),
			"eye_shape": Vector4(0.0615, -0.002, 0.0263, 0.0172), "mouth_shape": Vector4(-0.1083, 0.03, -0.24, 0.12), "lid": Vector2(0.18, 0.4), "stubble": 0.9},
	},
	"raider_b": {
		"stuff": {12: LINEN, 13: LEATHER, 14: HAIR},
		"colors": [Color(0.88, 0.64, 0.48), Color(0.20, 0.13, 0.10), Color(0.33, 0.17, 0.15), Color(0.9, 0.8, 0.6),
			Color(0.93, 0.89, 0.78), Color(0.27, 0.25, 0.33), Color(0.22, 0.14, 0.11), Color(0.40, 0.25, 0.15),
			Color(0.95, 0.73, 0.33), Color(0.76, 0.17, 0.15), Color(0.10, 0.08, 0.10), Color(0.7, 0.7, 0.7), Color(0.76, 0.17, 0.15),
			Color(0.10, 0.08, 0.10), Color(0.24, 0.16, 0.12), Color(0.94, 0.91, 0.84)],
		"face": {"iris_color": Color(0.30, 0.42, 0.26), "brow_color": Color(0.14, 0.09, 0.08), "brow_shape": Vector4(0.0360, 0.28, 0.0050, 0.0290),
			"mouth_shape": Vector4(-0.1083, 0.0270, -0.12, 0.35), "lid": Vector2(0.20, 0.24), "lashes": 0.6},
	},
	"raider_c": {
		"stuff": {12: LINEN, 13: LEATHER, 14: HAIR},
		"colors": [Color(0.88, 0.64, 0.48), Color(0.20, 0.13, 0.10), Color(0.33, 0.17, 0.15), Color(0.9, 0.8, 0.6),
			Color(0.93, 0.89, 0.78), Color(0.27, 0.25, 0.33), Color(0.22, 0.14, 0.11), Color(0.40, 0.25, 0.15),
			Color(0.95, 0.73, 0.33), Color(0.76, 0.17, 0.15), Color(0.10, 0.08, 0.10), Color(0.7, 0.7, 0.7), Color(0.76, 0.17, 0.15),
			Color(0.10, 0.08, 0.10), Color(0.24, 0.16, 0.12), Color(0.94, 0.91, 0.84)],
		"face": {"iris_color": Color(0.34, 0.26, 0.16), "brow_color": Color(0.16, 0.10, 0.08), "brow_shape": Vector4(0.0290, 0.36, 0.0082, 0.0330),
			"eye_shape": Vector4(0.0615, -0.002, 0.0265, 0.0165), "mouth_shape": Vector4(-0.1083, 0.0300, -0.30, 0.15), "lid": Vector2(0.20, 0.36), "stubble": 1.0},
	},
	"wrecker": {
		"stuff": {2: LEATHER, 12: LEATHER},
		"colors": [Color(0.80, 0.66, 0.54), Color(0.36, 0.34, 0.32), Color(0.27, 0.32, 0.26), Color(0.88, 0.80, 0.62),
			Color(0.55, 0.50, 0.40), Color(0.28, 0.24, 0.22), Color(0.20, 0.15, 0.12), Color(0.38, 0.26, 0.17),
			Color(0.80, 0.62, 0.30), Color(0.62, 0.44, 0.16), Color(0.13, 0.11, 0.12), Color(0.7, 0.7, 0.7), Color(0.23, 0.21, 0.19),
			Color(0.5, 0.5, 0.5), Color(0.5, 0.5, 0.5), Color(0.9, 0.9, 0.85)],
		"face": {"iris_color": Color(0.55, 0.52, 0.30), "brow_color": Color(0.24, 0.22, 0.21), "brow_shape": Vector4(0.0286, 0.48, 0.0061, 0.03),
			"eye_shape": Vector4(0.0615, -0.002, 0.0269, 0.0161), "mouth_shape": Vector4(-0.1083, 0.0, 0.0, 0.12), "lid": Vector2(0.26, 0.45), "age": 0.6},
	},
	"redmane": {
		"stuff": {13: PLAIN},
		"colors": [Color(0.86, 0.60, 0.46), Color(0.72, 0.19, 0.08), Color(0.58, 0.10, 0.13), Color(0.88, 0.66, 0.30),
			Color(0.17, 0.14, 0.18), Color(0.20, 0.17, 0.22), Color(0.15, 0.11, 0.12), Color(0.34, 0.21, 0.14),
			Color(0.98, 0.76, 0.34), Color(0.16, 0.14, 0.18), Color(0.12, 0.07, 0.09), Color(0.7, 0.7, 0.7), Color(0.72, 0.19, 0.08),
			Color(0.45, 0.26, 0.15), Color(0.5, 0.5, 0.5), Color(0.95, 0.92, 0.85)],
		"face": {"iris_color": Color(0.62, 0.44, 0.10), "brow_shape": Vector4(0.037, 0.0, 0.0, 0.0268), "eye_shape": Vector4(0.0615, -0.002, 0.0281, 0.0175),
			"mouth_shape": Vector4(-0.1083, 0.0, 0.0, 0.12), "lid": Vector2(0.20, 0.5), "age": 0.7, "blush_color": Color(0.88, 0.36, 0.26, 0.5), "face_seed": 0.37},
	},
	"ollie": {
		"stuff": {12: WOOL, 13: PLAIN},
		"colors": [Color(0.80, 0.57, 0.41), Color(0.30, 0.17, 0.10), Color(0.20, 0.36, 0.52), Color(0.94, 0.90, 0.78),
			Color(0.9, 0.9, 0.85), Color(0.42, 0.34, 0.25), Color(0.24, 0.16, 0.12), Color(0.45, 0.28, 0.17),
			Color(0.95, 0.73, 0.33), Color(0.76, 0.27, 0.16), Color(0.11, 0.09, 0.10), Color(0.62, 0.66, 0.72), Color(0.80, 0.30, 0.17),
			Color(0.60, 0.40, 0.23), Color(0.5, 0.5, 0.5), Color(0.95, 0.92, 0.85)],
		"face": {"iris_color": Color(0.36, 0.22, 0.10), "brow_color": Color(0.22, 0.12, 0.08), "brow_shape": Vector4(0.0406, -0.15, 0.0061, 0.0268),
			"mouth_shape": Vector4(-0.1083, 0.0372, 0.48, 0.12), "blush_color": Color(0.90, 0.36, 0.28, 0.65), "face_seed": 0.51},
	},
	"halla": {
		"stuff": {12: FUR, 13: PLAIN, 14: PLAIN},
		"colors": [Color(0.94, 0.73, 0.61), Color(0.88, 0.70, 0.40), Color(0.27, 0.36, 0.44), Color(0.90, 0.86, 0.74),
			Color(0.72, 0.66, 0.54), Color(0.36, 0.29, 0.25), Color(0.30, 0.20, 0.14), Color(0.42, 0.26, 0.16),
			Color(0.95, 0.74, 0.34), Color(0.70, 0.20, 0.17), Color(0.11, 0.09, 0.11), Color(0.62, 0.66, 0.72), Color(0.62, 0.60, 0.60),
			Color(0.16, 0.34, 0.56), Color(0.50, 0.34, 0.21), Color(0.95, 0.93, 0.87)],
		"face": {"iris_color": Color(0.24, 0.50, 0.66), "brow_color": Color(0.62, 0.45, 0.22), "brow_shape": Vector4(0.0358, 0.2, 0.0059, 0.03),
			"mouth_shape": Vector4(-0.1083, 0.03, 0.2, 0.2975), "lashes": 0.8, "lid": Vector2(0.14, 0.14), "freckles": 0.5, "face_seed": 0.63},
	},
	"jarl": {
		"stuff": {2: FUR, 12: FUR, 13: PLAIN},
		"colors": [Color(0.42, 0.56, 0.66), Color(0.76, 0.86, 0.92), Color(0.19, 0.27, 0.40), Color(0.6, 0.6, 0.6),
			Color(0.3, 0.3, 0.35), Color(0.20, 0.20, 0.26), Color(0.20, 0.17, 0.18), Color(0.28, 0.21, 0.19),
			Color(0.78, 0.60, 0.30), Color(0.5, 0.2, 0.2), Color(0.11, 0.11, 0.16), Color(0.40, 0.46, 0.54), Color(0.36, 0.38, 0.45),
			Color(0.58, 0.86, 0.98, 1.25), Color(0.5, 0.5, 0.5), Color(0.90, 0.88, 0.80)],
		"face": {"iris_color": Color(0.35, 0.92, 1.0), "line_color": Color(0.06, 0.09, 0.16), "brow_shape": Vector4(0.037, 0.0, 0.0, 0.0268), "eye_shape": Vector4(0.0615, -0.002, 0.0263, 0.0161),
			"mouth_shape": Vector4(-0.1083, 0.0, 0.0, 0.12), "lid": Vector2(0.24, 0.6), "eye_glow": 1.1, "blush_color": Color(0.24, 0.38, 0.55, 0.5), "age": 0.6, "face_seed": 0.2},
	},
	"clinker": {
		"stuff": {3: LEATHER, 13: LEATHER},
		"colors": [Color(0.86, 0.62, 0.50), Color(0.88, 0.87, 0.84), Color(0.40, 0.44, 0.48), Color(0.72, 0.62, 0.46),
			Color(0.62, 0.56, 0.46), Color(0.26, 0.25, 0.28), Color(0.20, 0.16, 0.14), Color(0.46, 0.27, 0.16),
			Color(0.92, 0.68, 0.32), Color(0.74, 0.22, 0.16), Color(0.14, 0.11, 0.11), Color(0.62, 0.66, 0.72), Color(0.80, 0.80, 0.78),
			Color(0.42, 0.74, 0.80, 1.15), Color(0.5, 0.5, 0.5), Color(0.95, 0.93, 0.88)],
		"face": {"iris_color": Color(0.24, 0.38, 0.44), "brow_shape": Vector4(0.037, 0.0, 0.0, 0.0268), "eye_shape": Vector4(0.0615, -0.002, 0.0245, 0.0165),
			"mouth_shape": Vector4(-0.1083, 0.0, 0.0, 0.12), "age": 1.0, "lid": Vector2(0.20, 0.10), "blush_color": Color(0.90, 0.40, 0.30, 0.8), "face_seed": 0.61},
	},
	"morel": {
		"stuff": {1: FUR, 12: PLAIN, 14: PLAIN, 4: PLAIN, 15: PLAIN},
		"colors": [Color(0.86, 0.66, 0.54), Color(0.55, 0.64, 0.38), Color(0.36, 0.30, 0.40), Color(0.72, 0.60, 0.36),
			Color(0.90, 0.80, 0.66), Color(0.3, 0.3, 0.3), Color(0.32, 0.21, 0.16), Color(0.43, 0.27, 0.17),
			Color(1.0, 0.80, 0.40, 1.5), Color(0.74, 0.36, 0.22), Color(0.10, 0.08, 0.10), Color(0.28, 0.26, 0.30), Color(0.70, 0.27, 0.24),
			Color(0.35, 0.80, 0.70, 1.3), Color(0.44, 0.31, 0.22), Color(0.97, 0.93, 0.85)],
		"face": {"iris_color": Color(0.32, 0.44, 0.20), "brow_shape": Vector4(0.037, 0.0, 0.0, 0.0268), "eye_shape": Vector4(0.0615, -0.002, 0.0257, 0.0172),
			"mouth_shape": Vector4(-0.1083, 0.0, 0.0, 0.12), "age": 1.0, "lid": Vector2(0.18, -0.08), "blush_color": Color(0.92, 0.40, 0.32, 0.7), "face_seed": 0.17},
	},
	"grett": {
		"stuff": {2: LEATHER, 12: LEATHER, 13: PLAIN, 11: PLAIN},
		"colors": [Color(0.90, 0.64, 0.52), Color(0.62, 0.60, 0.60), Color(0.34, 0.45, 0.60), Color(0.92, 0.88, 0.76),
			Color(0.92, 0.88, 0.78), Color(0.27, 0.27, 0.33), Color(0.34, 0.30, 0.26), Color(0.32, 0.20, 0.14),
			Color(0.96, 0.75, 0.34), Color(0.78, 0.25, 0.22), Color(0.10, 0.08, 0.10), Color(0.62, 0.74, 0.82), Color(0.94, 0.74, 0.26),
			Color(0.36, 0.50, 0.64), Color(0.5, 0.5, 0.5), Color(0.96, 0.94, 0.88)],
		"face": {"iris_color": Color(0.24, 0.42, 0.56), "brow_color": Color(0.46, 0.44, 0.45), "brow_shape": Vector4(0.0382, 0.1, 0.0056, 0.0278),
			"mouth_shape": Vector4(-0.1083, 0.0384, 0.36, 0.2125), "lashes": 0.3, "age": 0.55, "blush_color": Color(0.93, 0.34, 0.30, 0.8), "face_seed": 0.41},
	},
	"fitch": {
		"stuff": {13: PLAIN, 14: PLAIN},
		"colors": [Color(0.94, 0.78, 0.66), Color(0.93, 0.76, 0.46), Color(0.42, 0.50, 0.40), Color(0.85, 0.75, 0.55),
			Color(0.90, 0.86, 0.76), Color(0.40, 0.34, 0.36), Color(0.28, 0.18, 0.13), Color(0.54, 0.34, 0.20),
			Color(0.96, 0.75, 0.34), Color(0.76, 0.28, 0.20), Color(0.10, 0.08, 0.10), Color(0.76, 0.80, 0.84), Color(0.93, 0.76, 0.46),
			Color(0.24, 0.46, 0.50), Color(0.66, 0.46, 0.28), Color(0.96, 0.94, 0.88)],
		"face": {"iris_color": Color(0.36, 0.40, 0.26), "brow_color": Color(0.70, 0.52, 0.28), "brow_shape": Vector4(0.0478, -0.2, 0.0038, 0.0235),
			"eye_shape": Vector4(0.0615, -0.002, 0.0245, 0.0168), "mouth_shape": Vector4(-0.1083, 0.0264, 0.28, 0.12), "blush_color": Color(0.93, 0.46, 0.36, 0.45), "face_seed": 0.66},
	},
	"zuzu": {
		"stuff": {12: PLAIN, 13: HAIR},
		"colors": [Color(0.70, 0.47, 0.33), Color(0.86, 0.24, 0.40), Color(0.24, 0.24, 0.42), Color(0.96, 0.62, 0.24),
			Color(0.94, 0.90, 0.80), Color(0.46, 0.38, 0.34), Color(0.26, 0.18, 0.16), Color(0.44, 0.28, 0.18),
			Color(0.96, 0.75, 0.34), Color(0.90, 0.28, 0.22), Color(0.10, 0.08, 0.10), Color(0.7, 0.72, 0.76), Color(0.98, 0.80, 0.30),
			Color(0.22, 0.66, 0.68), Color(0.5, 0.5, 0.5), Color(0.96, 0.94, 0.88)],
		"face": {"iris_color": Color(0.52, 0.30, 0.10), "brow_color": Color(0.52, 0.12, 0.22), "eye_shape": Vector4(0.0615, -0.002, 0.0306, 0.0189),
			"mouth_shape": Vector4(-0.1083, 0.042, 0.52, 0.51), "lashes": 0.6, "freckles": 1.0, "face_seed": 0.91},
	},
	"bex": {
		"stuff": {2: LEATHER, 14: METAL},
		"colors": [Color(0.78, 0.55, 0.42), Color(0.13, 0.11, 0.14), Color(0.44, 0.27, 0.20), Color(0.82, 0.70, 0.50),
			Color(0.88, 0.84, 0.74), Color(0.30, 0.31, 0.38), Color(0.24, 0.17, 0.14), Color(0.36, 0.22, 0.14),
			Color(0.96, 0.75, 0.34), Color(0.78, 0.17, 0.16), Color(0.16, 0.14, 0.17), Color(0.7, 0.72, 0.76), Color(0.13, 0.11, 0.14),
			Color(0.5, 0.5, 0.5), Color(0.86, 0.78, 0.62), Color(0.95, 0.92, 0.84)],
		"face": {"iris_color": Color(0.34, 0.44, 0.30), "brow_color": Color(0.10, 0.08, 0.10), "brow_shape": Vector4(0.0358, 0.26, 0.0056, 0.0278),
			"mouth_shape": Vector4(-0.1083, 0.0264, 0.2, 0.085), "lashes": 0.6, "lid": Vector2(0.18, 0.10), "freckles": 0.6, "face_seed": 0.36},
	},
	"pike": {
		"stuff": {12: HAIR},
		"colors": [Color(0.92, 0.72, 0.60), Color(0.72, 0.70, 0.68), Color(0.17, 0.27, 0.42), Color(0.9, 0.86, 0.76),
			Color(0.93, 0.90, 0.82), Color(0.42, 0.38, 0.32), Color(0.34, 0.22, 0.16), Color(0.34, 0.21, 0.14),
			Color(0.93, 0.70, 0.32), Color(0.8, 0.3, 0.2), Color(0.10, 0.09, 0.12), Color(0.7, 0.72, 0.76), Color(0.80, 0.36, 0.20),
			Color(0.5, 0.5, 0.5), Color(0.5, 0.5, 0.5), Color(0.96, 0.94, 0.88)],
		"face": {"iris_color": Color(0.36, 0.50, 0.62), "brow_shape": Vector4(0.043, -0.34, 0.0038, 0.0257), "eye_shape": Vector4(0.0615, -0.002, 0.0288, 0.0182),
			"mouth_shape": Vector4(-0.1083, 0.0204, -0.12, 0.12), "age": 0.9, "blush_color": Color(0.93, 0.40, 0.34, 0.7), "face_seed": 0.12},
	},
	"mags": {
		"stuff": {13: LINEN, 11: METAL},
		"colors": [Color(0.86, 0.60, 0.46), Color(0.76, 0.46, 0.30), Color(0.18, 0.30, 0.42), Color(0.92, 0.80, 0.52),
			Color(0.92, 0.88, 0.80), Color(0.34, 0.30, 0.30), Color(0.22, 0.17, 0.16), Color(0.36, 0.22, 0.14),
			Color(0.96, 0.75, 0.34), Color(0.78, 0.25, 0.22), Color(0.10, 0.09, 0.12), Color(0.76, 0.79, 0.84), Color(0.76, 0.46, 0.30),
			Color(0.24, 0.42, 0.52), Color(0.5, 0.5, 0.5), Color(0.96, 0.94, 0.88)],
		"face": {"iris_color": Color(0.24, 0.46, 0.34), "brow_color": Color(0.58, 0.32, 0.20), "brow_shape": Vector4(0.0382, 0.05, 0.0056, 0.0278),
			"mouth_shape": Vector4(-0.1083, 0.0432, 0.48, 0.425), "age": 1.0, "lashes": 0.3, "freckles": 0.8, "blush_color": Color(0.93, 0.36, 0.30, 0.85), "face_seed": 0.74},
	},
	"pudding": {
		"stuff": {12: LINEN, 14: LEATHER},
		"colors": [Color(0.50, 0.33, 0.24), Color(0.14, 0.10, 0.10), Color(0.78, 0.34, 0.26), Color(0.9, 0.86, 0.76),
			Color(0.93, 0.90, 0.82), Color(0.28, 0.30, 0.38), Color(0.22, 0.17, 0.15), Color(0.36, 0.22, 0.14),
			Color(0.96, 0.75, 0.34), Color(0.93, 0.70, 0.28), Color(0.10, 0.09, 0.12), Color(0.66, 0.68, 0.74), Color(0.94, 0.92, 0.86),
			Color(0.5, 0.5, 0.5), Color(0.72, 0.46, 0.26), Color(0.97, 0.95, 0.90)],
		"face": {"iris_color": Color(0.36, 0.22, 0.12), "brow_shape": Vector4(0.0442, -0.22, 0.0047, 0.0246), "eye_shape": Vector4(0.0615, -0.002, 0.0232, 0.0165),
			"mouth_shape": Vector4(-0.1083, 0.0312, 0.44, 0.085), "blush_color": Color(0.80, 0.34, 0.28, 0.6), "face_seed": 0.48},
	},
	"ines": {
		"stuff": {11: METAL},
		"colors": [Color(0.60, 0.40, 0.29), Color(0.15, 0.10, 0.10), Color(0.16, 0.42, 0.44), Color(0.88, 0.72, 0.44),
			Color(0.94, 0.92, 0.86), Color(0.24, 0.24, 0.30), Color(0.30, 0.19, 0.14), Color(0.42, 0.26, 0.17),
			Color(0.90, 0.52, 0.30), Color(0.82, 0.30, 0.26), Color(0.12, 0.10, 0.13), Color(0.95, 0.80, 0.46), Color(0.15, 0.10, 0.10),
			Color(0.5, 0.5, 0.5), Color(0.5, 0.5, 0.5), Color(0.97, 0.95, 0.90)],
		"face": {"iris_color": Color(0.40, 0.26, 0.12), "brow_shape": Vector4(0.0406, 0.02, 0.0038, 0.0268), "mouth_shape": Vector4(-0.1083, 0.024, 0.24, 0.085),
			"lashes": 0.8, "lid": Vector2(0.10, 0.06), "face_seed": 0.29},
	},
	"crake": {
		"stuff": {12: WOOL, 13: WOOL},
		"colors": [Color(0.94, 0.80, 0.72), Color(0.86, 0.87, 0.90), Color(0.93, 0.91, 0.87), Color(0.95, 0.76, 0.36),
			Color(0.95, 0.93, 0.88), Color(0.90, 0.88, 0.84), Color(0.14, 0.12, 0.14), Color(0.3, 0.2, 0.15),
			Color(0.97, 0.78, 0.38), Color(0.70, 0.12, 0.14), Color(0.10, 0.08, 0.11), Color(0.8, 0.82, 0.86), Color(0.13, 0.12, 0.17),
			Color(0.24, 0.30, 0.52), Color(0.5, 0.5, 0.5), Color(0.97, 0.96, 0.93)],
		"face": {"iris_color": Color(0.36, 0.42, 0.52), "brow_color": Color(0.45, 0.45, 0.50), "brow_shape": Vector4(0.0466, 0.24, 0.0033, 0.0268), "eye_shape": Vector4(0.0615, -0.002, 0.0232, 0.0175),
			"mouth_shape": Vector4(-0.1083, 0.024, -0.08, 0.12), "age": 0.85, "lashes": 0.5, "lid": Vector2(0.22, 0.10), "blush_color": Color(0.90, 0.42, 0.40, 0.25), "face_seed": 0.05},
	},
	"loft": {
		"stuff": {2: LEATHER, 12: LEATHER, 13: PLAIN},
		"colors": [Color(0.92, 0.70, 0.58), Color(0.78, 0.44, 0.20), Color(0.46, 0.27, 0.17), Color(0.95, 0.90, 0.78),
			Color(0.93, 0.90, 0.82), Color(0.34, 0.36, 0.30), Color(0.24, 0.17, 0.14), Color(0.30, 0.19, 0.13),
			Color(0.95, 0.76, 0.36), Color(0.92, 0.66, 0.22), Color(0.16, 0.11, 0.10), Color(0.72, 0.74, 0.80), Color(0.38, 0.22, 0.14),
			Color(0.46, 0.78, 0.84), Color(0.5, 0.5, 0.5), Color(0.97, 0.96, 0.93)],
		"face": {"iris_color": Color(0.42, 0.52, 0.30), "brow_color": Color(0.66, 0.36, 0.16), "brow_shape": Vector4(0.0454, -0.36, 0.0066, 0.0321), "eye_shape": Vector4(0.0615, -0.002, 0.0281, 0.0182),
			"mouth_shape": Vector4(-0.1083, 0.018, -0.24, 0.12), "age": 0.7, "lashes": 0.0, "blush_color": Color(0.62, 0.78, 0.46, 0.55), "face_seed": 0.62},
	},
}


static func features(who: String) -> Dictionary:
	## Their face, and what they've got on.
	var look: Dictionary = LOOKS[who]
	var face: Dictionary = look.get("face", {}).duplicate()
	var made: Array = STUFF.duplicate()
	for k in look.get("stuff", {}):
		made[k] = look.stuff[k]
	face["cast"] = true
	face["stuff"] = PackedInt32Array(made)
	return face


static func make(parent: Node3D, who: String) -> Node3D:
	return Rig.make(parent, LOOKS[who].get("model", who), LOOKS[who]["colors"], features(who))


static func paint(m: ShaderMaterial, colors: Array) -> void:
	## Swap a sculpted model's palette.
	var list := PackedColorArray()
	for c in colors:
		list.append(c)
	while list.size() < 16:
		list.append(Color(1, 0, 1))
	m.set_shader_parameter("pal", list)
