extends Node3D
## Whirlpool: drags boats toward its heart and spins them. Getting sucked in hurts.
## Sail hard with the wind behind you to break free.

const WhirlpoolLook = preload("res://scripts/whirlpool_look.gd")

var main: Node
var radius := 18.0
var depth := 6.5
var strength := 6.5
var spin := 0.0
var bite_cd := 0.0


func _ready() -> void:
	add_to_group("whirlpools")
	main.add_whirl(global_position, radius, depth)
	var look := WhirlpoolLook.new()
	look.main = main
	look.pool = self
	add_child(look)


func _process(delta: float) -> void:
	spin += delta * 2.2
	global_position.y = main.wave_height(global_position.x, global_position.z)
	bite_cd = maxf(bite_cd - delta, 0.0)


## Called by the boat each physics frame: returns the drift this whirlpool adds.
func pull_on(pos: Vector3) -> Vector3:
	var d := global_position - pos
	d.y = 0.0
	var dist := d.length()
	if dist > radius or dist < 0.01:
		return Vector3.ZERO
	var inward := d / dist
	var tangent := Vector3(-inward.z, 0, inward.x)
	var k := 1.0 - dist / radius
	return inward * strength * (0.15 + 0.7 * k) + tangent * strength * 1.1 * (0.4 + k)


func check_bite(boat: Node3D) -> void:
	var d := boat.global_position - global_position
	d.y = 0.0
	if d.length() < 3.0 and bite_cd <= 0.0:
		bite_cd = 2.0
		var out := d.normalized() if d.length() > 0.1 else Vector3.RIGHT
		main.sea_bite(out)
		main.play_sfx("splash")
		boat.global_position += out * 9.0
		main.hud.show_message("Caught in the whirlpool!\nRaise full sail (W) and run with the wind to break free.", 2.5)
