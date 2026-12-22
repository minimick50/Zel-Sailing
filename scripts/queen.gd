extends "res://scripts/enemy.gd"
## Bogtoad Mother: a huge crowned bogtoad. When beaten she bursts into three small bogtoads.

var max_hp := 14
var active := false


func _ready() -> void:
	super._ready()
	health = max_hp
	var crown := Beasts.piece(rig.joint("body"), "toad_crown", {}, Vector3(0, 0.50, 0.06))
	crown.rotation.x = 0.10


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if dead:
		return
	var p_home := player.global_position - home
	p_home.y = 0.0
	var was := active
	active = p_home.length() < home_radius + 2.0 and absf(player.global_position.y - home.y) < 6.0 and player.health > 0
	if active or was:
		main.hud.set_boss("The Bogtoad Mother" if active else "", float(health) / max_hp)


func die(drop: bool) -> void:
	if dead:
		return
	main.hud.set_boss("", 0.0)
	if drop:
		for i in 3:
			var a := i * TAU / 3.0
			main.spawn_enemy(global_position + Vector3(cos(a) * 2.0, 1.5, sin(a) * 2.0), home, home_radius, color.lightened(0.15), 1.1)
		main.shake_camera(0.5)
		main.hud.show_message("The Queen splits apart!", 2.0)
	super.die(drop)
