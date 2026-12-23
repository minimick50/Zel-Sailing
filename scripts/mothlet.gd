extends "res://scripts/divebird.gd"
## A small moth. It's about the size of a dog. It isn't cross with you, it just wants your scarf.


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("enemies")
	add_to_group("mothlets")
	add_to_group("always_awake")
	set_meta("danger", 5)
	size = 0.7
	ang = randf() * TAU
	circle_r = randf_range(5.0, 9.0)
	cooldown = randf_range(1.2, 4.0)
	visual = Node3D.new()
	add_child(visual)
	rig = Beasts.make(visual, "mothilda", {0: Color(0.74, 0.66, 0.58), 2: Color(0.86, 0.78, 0.66), 3: Color(0.62, 0.48, 0.42), 9: Color(0.90, 0.72, 0.58), 11: Color(0.74, 0.66, 0.58)})
	rig.scale = Vector3.ONE * 0.62
	mat = rig.mat
	cry = "pop"
	global_position = _circle_pos()


func _pose(_flap: float) -> void:
	# Much faster, and never quite straight.
	flutter(rig, sin(flap_t * 4.2) * (0.35 if mode == "dive" else 0.75), fold, flap_t)
	visual.position = Vector3(sin(flap_t * 1.7), cos(flap_t * 2.3) * 0.6, 0) * 0.22


static func flutter(r: Node3D, beat: float, folded: float, at: float) -> void:
	## beat lifts all four; folded lays them back along the body.
	for side in ["l", "r"]:
		var out := 1.0 if side == "r" else -1.0
		r.joint("fore_" + side).rotation = Vector3(0, -folded * 1.05 * out, (beat + 0.12) * out)
		r.joint("hind_" + side).rotation = Vector3(0, -folded * 0.55 * out, (beat * 0.80 + 0.05) * out)
		r.joint("feel_" + side).rotation = Vector3(0.14 * sin(at * 2.3 + out), 0, 0.12 * sin(at * 1.7) * out)
	r.joint("tail").rotation = Vector3(-0.18 * beat, 0, 0)
	r.joint("head").rotation = Vector3(0.06 * sin(at * 1.3), 0, 0.10 * sin(at * 0.9))
	r.pose()
