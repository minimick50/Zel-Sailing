extends Node3D
## The wasps themselves, for the purposes of being hit. They look after their own business in committee.gd.

var owner_: Node3D
var size := 1.0
var dead := false
var health := 1


func _ready() -> void:
	add_to_group("hittable")
	set_meta("hit_offset", 0.5)


func hit(_dir: Vector3, dmg: int) -> void:
	if owner_ != null and not owner_.dead and owner_.alive > 0 and owner_.mode == "out":
		owner_.swat(dmg)
