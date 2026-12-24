extends Node
## Runs Marlo's Gauntlet: every wave spawns, fights, and pays out.
var main
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	get_viewport().scaling_3d_scale = 0.35
	await get_tree().create_timer(0.8).timeout
	var a = main.arena
	var p = main.player
	main.arena_won = true
	p.global_position = a.CENTER + Vector3(0, 2.3, 0)
	a.talk()
	var g := 0
	while main.state == "dialog" and g < 40:
		main.hud.dialog_chars = 9999.0
		if main.hud.dialog_text.text.contains("GAUNTLET") and g % 3 == 0:
			main.hud.dialog_input(false, 1)
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame
		g += 1
	print("[gauntlet] chosen hard=", a.hard, " active=", a.active)
	if not a.hard or not a.active:
		a.hard = true
		a.start()
	var gold: int = main.glass
	var last := 0
	var t := 0.0
	while a.active and t < 90.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		p.health = p.max_health
		p.invuln = 0.0
		p.global_position = a.CENTER + Vector3(sin(t) * 2.0, 2.0, cos(t) * 2.0)
		if a.wave != last:
			last = a.wave
			print("[gauntlet] wave ", last, " foes ", a.foes.size())
			for k in 70:
				await get_tree().physics_frame
				p.health = p.max_health
			for f in a.foes:
				if not is_instance_valid(f): continue
				if f.has_method("_die"): f._die(false)
				elif f.has_method("die"): f.die(false)
				else:
					for h in 40:
						if not is_instance_valid(f) or f.dead: break
						if "hurt" in f: f.hurt = 0.0
						if "hurt_timer" in f: f.hurt_timer = 0.0
						f.hit(Vector3.FORWARD, 9)
	var ok: bool = main.gauntlet_won and main.hat == "Wolf Hood" and main.glass >= gold + 200 and last == 7
	print("[%s] won=%s hat=%s gold=%d waves=%d" % ["ok" if ok else "FAIL", main.gauntlet_won, main.hat, main.glass - gold, last])
	get_tree().quit(0 if ok else 1)
