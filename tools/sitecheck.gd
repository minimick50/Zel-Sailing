extends Node
## Does every isle get its office, every time? Prints what didn't fit.
func _ready() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.start_game()
	while not main.lease.built:
		await get_tree().process_frame
	var none: Array = main.lease.Leases.ids().filter(func(n): return not main.lease.sites.has(n))
	var short: Array = []
	for n in main.lease.sites:
		for k in ["board", "bell", "stop"]:
			if not main.lease.sites[n].has(k):
				short.append(n + " " + k)
		if main.lease.sites[n].guns.size() < 2:
			short.append(n + " guns %d" % main.lease.sites[n].guns.size())
	print("[sites] missing ", none, " short ", short, " dropped ", main.places.dropped.filter(func(d): return str(d[1]).begins_with("ls_")))
	if main.lease.sites.has("Breezy Isle"):
		print("[sites] breezy ", main.lease.sites["Breezy Isle"].at - Vector3(105, 0, -50), " ", main.lease.sites["Breezy Isle"].get("why", ""))
	get_tree().quit()
