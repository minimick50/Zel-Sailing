extends Node
## Dev-only: the Squall King, who can be gone and looked for at any time. Hopeless in starter gear and fair in
## good gear, with a real pair of hands swinging; and gone for good after a reload.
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
			if t > 1.0:
				say("nobody's sent you: objective='%s'" % main.objective_text()); step = 1; t = 0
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
					# Over the edge with him. He's to come back.
					boss.global_position += Vector3(0, -3, 30)
					main.might.dress()
				if int(t) != int(t - d) and int(t) % 4 == 0: say("boss hp=%d dist=%.1f summoned=%d  %s hp %d ctl %s on %s atk %.2f lock %.2f mode %s ts %.2f  active %s him %s you %s from home %.1f of %.1f floor %s/%s daze %.1f hop %.1f leap %.1f hurt %.2f guard %s" % [boss.health, to.length(), boss.summoned, main.state, p.health, p.controls_enabled, main.scenes.on, p.attack_timer, p.input_lock, str(boss.get("mode")), Engine.time_scale, boss.active, (boss.global_position - boss.home).snapped(Vector3.ONE * 0.1), (p.global_position - boss.home).snapped(Vector3.ONE * 0.1), Vector2(p.global_position.x - boss.home.x, p.global_position.z - boss.home.z).length(), boss.home_radius, boss.is_on_floor(), p.is_on_floor(), boss.dazed, boss.hop_timer, boss.leap_timer, boss.hurt_timer, boss.has_node("Guard")])
			if boss and boss.global_position.y < boss.home.y - 60.0: say("FAIL he fell off his own isle"); get_tree().quit(1)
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
				say("reloaded: boss_defeated=%s isles=%d objective='%s'" % [main.boss_defeated, main.lease.count(), main.objective_text()])
				if not main.boss_defeated: say("FAIL he's back")
				get_tree().quit()
