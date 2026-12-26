extends Node
## Dev-only: is there always something it can tell you to do next? Up the whole ladder, one isle and one bit of gear at a time.
var main: Node
var bad := 0


func ok(what: String, yes: bool, more := "") -> void:
	if not yes: bad += 1
	print("[rung] %s  %s  %s" % ["ok  " if yes else "FAIL", what, more])


func _ready() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://seaward_trials_save.json"))
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	var m = main.might
	var l = main.lease
	main.brine_heard = 5
	main.glass = 0
	ok("nothing to get tougher for on the first morning", l.tougher().is_empty())
	for n in ["Home Isle", "Breezy Isle"]: l.mine[n] = "fought"
	ok("the first few let you off", l.tougher().is_empty(), l.objective())
	for n in ["Stone Isle", "Gull Rock", "Clinker's Rock"]: l.mine[n] = "fought"
	m.grades.blade = 1
	m.grades.coat = 1
	m.iron = 4
	main.glass = 500
	ok("then it wants a great foe, and says which", str(l.objective()).contains("Bogtoad Mother"), l.objective())
	var at: Array = l.target()
	ok("and the arrow's on the door", main.interactables.any(func(i): return str(i.prompt).contains("Counting House") and i.pos.distance_to(at[0]) < 3.0), str(at))
	l.watching = "Ruin Isle"
	ok("unless you've read a lease, and that's what you're doing", l.objective().contains("Ruin Isle"), l.objective())
	main.last_shore = {}
	main._wake_ashore({"isle": Vector3(25, 0, 140), "player": Vector3(25, 3, 170), "boat": Vector3(25, 0, 180), "heading": 0.0, "dry": false, "name": "Ruin Isle"})
	ok("till it's thrown you off", l.watching == "" and l.objective().contains("Bogtoad"), l.objective())
	main.cave_cleared = true
	m.iron = 1
	ok("then iron", l.objective().contains("2 more storm iron"), l.objective())
	m.iron = 8
	main.glass = 5
	ok("then money", l.objective().contains("doubloons"), l.objective())
	main.glass = 900
	ok("then the smith", l.objective().contains("Ma Clinker can make you"), l.objective())
	ok("who can", m.forge("blade"))
	ok("then the other half of it", l.objective().contains("Leather"), l.objective())
	ok("who can again", m.forge("coat"))
	ok("and on you go", l.objective().begins_with("Get the isles back") and l.danger(l.next_isle()) <= m.ready_for(), l.objective())
	# All the way up, doing nothing but what it says.
	var did := 0
	var foes := []
	while (l.count() < l.ENOUGH or m.ready_for() < l.READY) and did < 120:
		did += 1
		var up: Dictionary = l.tougher()
		if up.is_empty():
			var n: String = l.next_isle()
			ok("%s next, danger %d, fitted out for %d" % [n, l.danger(n), m.ready_for()], l.danger(n) <= m.ready_for() or l.danger(n) < 3)
			l.mine[n] = "fought"
			m.iron += l.leaves(n)
			main.glass += 60 + 30 * l.danger(n)
			continue
		if up.say.contains("beat "):
			for k in m.GREAT:
				if up.why.contains(str(m.GREAT[k][1]).replace("The ", "the ")) and not m.has_beaten(k):
					ok("beat %s, danger %d" % [m.GREAT[k][1], m.GREAT[k][2]], m.GREAT[k][2] <= m.ready_for() + 1, "fitted out for %d" % m.ready_for())
					main.set(m.GREAT[k][0], true)
					m.iron += 2 + int(m.GREAT[k][2])
					foes.append(k)
					break
		elif up.say.contains("storm iron"): m.iron += 3
		elif up.say.contains("wants"): main.glass += 100
		else: ok("%s" % up.say, m.forge("blade") or m.forge("coat"))
	ok("up to the Admiral, a step at a time", l.count() >= l.ENOUGH and m.ready_for() >= l.READY and l.objective().begins_with("The Admiral"), "%d steps, %s beaten, fitted out for %d" % [did, foes, m.ready_for()])
	print("[rung] %s" % ("all good" if bad == 0 else "%d BAD" % bad))
	get_tree().quit(1 if bad else 0)
