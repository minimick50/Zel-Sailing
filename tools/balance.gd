extends Node
## Dev-only: prints how long everything takes to put down in matching gear, in plain
## combo swings and in seconds of steady swinging, plus where each kind lives.
var main
func _ready():
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.start_game()
	await get_tree().create_timer(0.3).timeout
	var m = main.might
	var tally := {}
	for e in get_tree().get_nodes_in_group("enemies"):
		var k: String = m._kind(e)
		var d: int = m.danger_of(e)
		var key := "%-12s danger %d  size %.1f" % [k, d, e.size if "size" in e else 1.0]
		if not tally.has(key): tally[key] = [0, int(e.health), d, e]
		tally[key][0] += 1
	var keys := tally.keys()
	keys.sort()
	for key in keys:
		var t: Array = tally[key]
		var hp: float = t[1]
		var par := minf(m.EDGE[mini(t[2] - 1, 6)] / m.EDGE[t[2] - 1], 1.0)
		var n := 0
		while hp > 0.01 and n < 99:
			n += 1
			hp -= (2.0 if n % 3 == 0 else 1.0) * par
		print("%s  x%-3d  health %-3d  swings %d" % [key, t[0], t[1], n])
	get_tree().quit()
