extends "res://tools/leaselook.gd"
## Dev-only: pictures of the Regional Managers. Args: stoutly twins highmark approval.


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	cam = Camera3D.new()
	add_child(cam)
	cam.far = 1500.0
	main.start_game()
	while not main.lease.built:
		await get_tree().process_frame
	main.lease.letter_due = -1
	main.brine_heard = 3
	main.tod = 0.40
	for n in main.lease.sites:
		if main.lease.mine.size() < 12: main.lease.mine[n] = "fought"
	main.lease.timer = 9999.0
	main.lease.supper_t = 9999.0
	main.towage.rent_t = 9999.0
	main.towage.look_t = 9999.0
	main._board_boat()
	for a in OS.get_cmdline_user_args():
		await _one(a)
	get_tree().quit()


func _one(id: String) -> void:
	var w: Node3D = main.managers
	w.met = ["stoutly", "twins", "highmark", "approval"]
	var q: Dictionary = w.info(id)
	var at: Vector3 = w.spot(q)
	main.boat.global_position = at + Vector3(4, 0, 17)
	for i in 60:
		await wait(1)
		if w.offices.has(id): break
	var o: Node3D = w.offices[id]
	o.board()
	main.hud.visible = false
	look(o.global_position + Vector3(17, 11, 19), o.global_position + Vector3(0, 1, 0), 58.0)
	await wait(3)
	await snap("mg_%s_deck" % id)
	o.start()
	main.player.global_position = o.global_position + Vector3(1.4, o.TOP + 0.1, 4.6)
	main.player.facing = Vector3(-0.2, 0, -1)
	await wait(16)
	var b: Node3D = o.boss
	var m: Vector3 = b.global_position
	match id:
		"stoutly": b._wind()
		"highmark": b._serve(4)
	await wait(4)
	m = b.global_position
	var tall: float = {"highmark": 3.2, "approval": 2.6}.get(id, 1.3)
	var away: float = {"highmark": 9.0, "approval": 9.5}.get(id, 6.0)
	look(m + Vector3(0.75, 0.32, 0.9).normalized() * away + Vector3.UP * tall * 0.4, m + Vector3.UP * tall, 56.0)
	await snap("mg_%s_a" % id)
	match id:
		"stoutly": b._go(Vector3(1, 0, -1), 1.0)
		"twins": b.bound(_line_between(b, o.second))
		"highmark": b.tripped()
		"approval": b.torn(b.rings[0])
	await wait(12 if id != "highmark" else 16)
	m = b.global_position
	look(m + Vector3(0.6, 0.5, 0.9).normalized() * (away * 0.85) + Vector3.UP * 0.8, m + Vector3.UP * minf(tall, 1.6), 56.0)
	await snap("mg_%s_b" % id)
	main.hud.visible = true


func _line_between(a: Node3D, b: Node3D) -> Node3D:
	main.rope._landed({"kind": "thing", "node": a})
	main.rope.held.b = main.rope._keep({"kind": "thing", "node": b})
	var l: Node3D = main.rope.held
	return l
