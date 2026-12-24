extends Node
## Dev-only: plays the main story start to finish and checks the save. The storm must
## stay shut until enough great foes are beaten, and the Squall King must be hopeless
## in starter gear and fair in good gear, with a real pair of hands swinging.
var main
var t := 0.0
var step := 0
var weak_took := 0
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	_load()
func _load():
	main = load("res://main.tscn").instantiate()
	add_child(main)
	main.start_game()
	if OS.get_environment("SCENES") != "":
		main.scenes.enabled = true
		main.sendoff.enabled = true
		main.entrance.enabled = true
func say(s): print("[e2e] ", s)
func _physics_process(d):
	t += d
	var p = main.player if is_instance_valid(main) else null
	match step:
		0:
			# grab each pearl by teleporting onto it
			for pe in get_tree().get_nodes_in_group("pearls"):
				p.global_position = pe.global_position
				break
			if main.pearls >= 3:
				say("all pearls: pearls=%d storm=%s objective='%s'" % [main.pearls, main.storm_spawned, main.objective_text()]); step = 10; t = 0
			elif t > 8: say("FAIL pearls=%d" % main.pearls); get_tree().quit(1)
		10:
			if t > 1.0:
				if main.storm_spawned: say("FAIL the storm opened with nobody beaten"); get_tree().quit(1)
				for k in ["cave_cleared", "vault_cleared", "hold_cleared", "flagship_beaten"]: main.set(k, true)
				step = 11; t = 0
		11:
			if t > 1.0:
				say("four great foes: storm=%s objective='%s'" % [main.storm_spawned, main.objective_text()])
				if main.storm_spawned: say("FAIL four was enough"); get_tree().quit(1)
				main.sky_cleared = true
				step = 12; t = 0
		12:
			if main.storm_spawned:
				say("five: the storm opens by itself, objective='%s'" % main.objective_text()); step = 1; t = 0
			elif t > 4.0: say("FAIL the storm never opened"); get_tree().quit(1)
		1:
			p.global_position = main.STORM_CENTER + Vector3(0, 3, 6)
			step = 2; t = 0
		2:
			p.invuln = 1.0
			var boss = null
			for e in get_tree().get_nodes_in_group("enemies"):
				if e.get_script().resource_path.ends_with("/boss.gd"): boss = e
			if boss:
				var to = boss.global_position - p.global_position; to.y = 0
				p.facing = to.normalized()
				if to.length() > 3.0:
					p.velocity.x = to.normalized().x * 7; p.velocity.z = to.normalized().z * 7
				if p.attack_timer <= 0.0 and to.length() < 4.5: p._attack()
				if t > 14.0 and weak_took == 0:
					weak_took = maxi(boss.MAX_HP - boss.health, 1)
					say("fourteen seconds in starter gear took %d off him" % weak_took)
					if weak_took > 12: say("FAIL he's too soft"); get_tree().quit(1)
					for k in main.might.TRACKS: main.might.grades[k] = 5
					main.might.dress()
				if int(t) != int(t - d) and int(t) % 4 == 0: say("boss hp=%d dist=%.1f summoned=%d" % [boss.health, to.length(), boss.summoned])
			if main.boss_defeated:
				say("boss defeated in %.1f s of good gear" % (t - 14.0)); step = 3; t = 0
			elif t > 130: say("FAIL boss not defeated"); get_tree().quit(1)
		3:
			if t > 1.0:
				var f = FileAccess.open("user://seaward_trials_save.json", FileAccess.READ)
				say("save: " + f.get_as_text())
				main.queue_free(); step = 4; t = 0
		4:
			if t > 0.5:
				_load(); step = 5; t = 0
		5:
			if t > 1.0:
				say("reloaded: pearls=%d boss_defeated=%s storm=%s pearl_nodes=%d objective='%s'" % [main.pearls, main.boss_defeated, main.storm_spawned, get_tree().get_nodes_in_group("pearls").size(), main.objective_text()])
				get_tree().quit()
