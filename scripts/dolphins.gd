extends Node3D
## A pod of dolphins that now and then races alongside the boat, leaping over the waves.

const Beasts = preload("res://scripts/beasts.gd")

var main: Node
var cooldown := 40.0
var active := 0.0
var pod: Array = []


func _ready() -> void:
	for i in 3:
		var d := Node3D.new()
		var rig := Beasts.make(d, "dolphin")
		rig.scale = Vector3.ONE * [1.05, 0.95, 0.85][i]
		d.visible = false
		add_child(d)
		pod.append({"node": d, "rig": rig, "side": [-1.0, 1.0, 1.0][i] * [4.5, 5.0, 7.5][i], "lead": [2.0, 4.0, -1.0][i],
			"phase": i * 1.3, "was_up": false})


func _process(delta: float) -> void:
	var boat: Node3D = main.boat
	var sailing: bool = main.player.in_boat and absf(boat.speed) > 10.0 and main.state == "play"
	if active <= 0.0:
		for p in pod:
			p.node.visible = false
		cooldown -= delta * (1.0 if sailing else 0.3)
		if cooldown <= 0.0 and sailing:
			active = 16.0
			cooldown = randf_range(70.0, 120.0)
			main.hud.show_message("Dolphins!", 1.5)
		return
	active -= delta
	var f: Vector3 = boat.forward()
	var r := f.cross(Vector3.UP)
	for p in pod:
		var n: Node3D = p.node
		n.visible = true
		p.phase += delta * 2.6
		var cyc := fmod(p.phase, TAU)
		var up := cyc < PI * 0.9
		var h := sin(cyc / 0.9) * 1.6 if up else -2.5
		var base: Vector3 = boat.global_position + r * float(p.side) + f * float(p.lead)
		var sea: float = main.wave_height(base.x, base.z)
		if active < 2.0:
			h -= (2.0 - active) * 2.0
		n.global_position = Vector3(base.x, sea + h - 0.3, base.z)
		n.rotation.y = boat.rotation.y
		n.rotation.x = cos(cyc / 0.9) * 0.7 if up else 0.0
		var rig: Node3D = p.rig
		var kick := sin(p.phase * 2.6)
		rig.joint("tail").rotation.x = 0.30 * kick + (-0.25 if up else 0.0)
		rig.joint("fluke").rotation.x = 0.45 * sin(p.phase * 2.6 - 0.8)
		rig.joint("jaw").rotation.x = -0.28 * maxf(sin(p.phase * 1.7), 0.0)
		for side in ["l", "r"]:
			rig.joint("flip_" + side).rotation.z = (0.25 + 0.15 * kick) * (1.0 if side == "l" else -1.0)
		rig.pose()
		if up != p.was_up and active > 1.0:
			main.spawn_burst(Vector3(base.x, sea, base.z), Color(0.9, 0.97, 1.0), 10, 0.15)
		p.was_up = up
