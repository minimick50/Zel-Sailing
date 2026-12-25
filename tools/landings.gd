extends Node
## Dev-only: what's waiting for you where you get off the boat. For every isle: who's within NEAR metres of the ferry stop,
## of where a boat ties up, and of the table, with how far off each one is.
var main: Node

func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	for i in 20: await get_tree().physics_frame
	var near: float = float(OS.get_environment("NEAR")) if OS.get_environment("NEAR") != "" else 14.0
	for isle in main.lease.sites:
		var s: Dictionary = main.lease.sites[isle]
		print("[land] %-18s danger %d" % [isle, main.lease.danger(isle)])
		for spot in [["stop", s.stop], ["berth", main.lease.berth(isle)], ["pole", s.pole]]:
			var who: Array = []
			for e in get_tree().get_nodes_in_group("enemies"):
				var h: Vector3 = e.home if "home" in e and e.home is Vector3 else e.global_position
				var d: float = Vector2(h.x - spot[1].x, h.z - spot[1].z).length()
				if d < near: who.append([d, main.might._kind(e)])
			who.sort_custom(func(a, b): return a[0] < b[0])
			print("[land]    %-6s %s  %s" % [spot[0], spot[1].round(), who.map(func(w): return "%s %.0f" % [w[1], w[0]])])
	for id in main.camps.sites:
		var c: Dictionary = main.camps.sites[id]
		var n: String = c.isl.name
		if main.lease.sites.has(n):
			var s: Dictionary = main.lease.sites[n]
			var far := func(q: Vector3) -> int: return int(Vector2(c.at.x - q.x, c.at.z - q.z).length())
			print("[land] camp %-9s on %-16s stop %d m, berth %d m, flag %d m, danger %d, isle %s r %.0f, camp %s stop %s flag %s" % [id, n, far.call(s.stop), far.call(main.lease.berth(n)), far.call(s.pole), main.camps.danger(c.camp),
				c.isl.pos.round(), c.isl.r, (c.at - c.isl.pos).round(), (s.stop - c.isl.pos).round(), (s.pole - c.isl.pos).round()])
	get_tree().quit()
