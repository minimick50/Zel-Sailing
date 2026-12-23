extends Node3D
## The Laird, with somebody on him.

const Beasts = preload("res://scripts/beasts.gd")
const GoatScript = preload("res://scripts/goat.gd")
const SCALE := 1.32

var stride := 0.0
var t := 0.0
var low := 0.0
var rig: Node3D


func _ready() -> void:
	rig = Beasts.make(self, "laird")
	rig.scale = Vector3.ONE * SCALE


func ride(delta: float, pace: float, down: bool, butting: bool) -> void:
	t += delta
	GoatScript.pose(rig, delta, self, pace * 0.72, down, 0.60)
	low = move_toward(low, 1.0 if butting else 0.0, delta * 8.0)
	if low > 0.0:
		rig.joint("head").rotation.x -= 0.95 * low
		rig.pose()


func bob() -> float:
	## How far up he's got you, this instant.
	return 0.07 * absf(sin(stride))
