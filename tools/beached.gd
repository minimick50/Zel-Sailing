extends Node
## Things on tow, put against every shore, pulled straight out to sea: do they come?
const Land = preload("res://scripts/land.gd")
const Tows = preload("res://scripts/tows.gd")
var main
func _ready():
	main = load("res://main.tscn").instantiate()
	main.warming = false
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	main.towage.set_process(false)
	var kinds := {"head": Tows.Head, "piano": Tows.Piano, "house": Tows.House, "rockets": Tows.Rockets, "pub": Tows.Pub, "berg": Tows.Berg}
	var tried := 0
	var stuck := 0
	for isl in main.islands:
		if isl.name == "" or not isl.has("land") or isl.land.is_empty(): continue
		var things := []
		var from := []
		var n := 0
		for i in 24:
			var a := i * TAU / 24.0
			var d := Vector3(cos(a), 0, sin(a))
			var id: String = kinds.keys()[i % kinds.size()]
			var th = kinds[id].new()
			th.main = main
			th.job = {"id": id}
			main.add_child(th)
			th.global_position = isl.pos * Vector3(1, 0, 1) + d * (Land.reach(isl, isl.pos + d * 60.0) + 14.0)
			th.vel = -d * 6.0
			things.append([th, d, id])
		for f in 240: await get_tree().physics_frame
		for e in things: from.append(e[0].global_position)
		for f in 480:
			for e in things: e[0].towed(e[1], 1.6, 1.0 / 60.0)
			await get_tree().physics_frame
		for k in things.size():
			var e = things[k]
			var went: float = (e[0].global_position - from[k]).dot(e[1])
			tried += 1
			if went < 4.0:
				stuck += 1
				n += 1
				print("[beach] %s: %s pulled off %s came %.1f m, at %s (%s from the middle) vel %.2f knocks %d dry %.2f" % [isl.name, e[2], e[1].snappedf(0.1), went, e[0].global_position.snappedf(0.1), (e[0].global_position - isl.pos).snappedf(0.1), e[0].vel.length(), e[0].knocks, Land.afloat(e[0].global_position, e[0].wide * 0.9).distance_to(e[0].global_position)])
			e[0].queue_free()
		if n == 0: print("[beach] %s: fine" % isl.name)
		await get_tree().physics_frame
	print("[beach] %d of %d stuck" % [stuck, tried])
	get_tree().quit()
