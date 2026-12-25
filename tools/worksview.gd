extends "res://tools/leaselook.gd"
## Dev-only: pictures of what the isles have built. Args: any work's id, or id:doing for one of them in use; board shut heads.


func _call_all() -> void:
	for a in OS.get_cmdline_user_args():
		var id := a.get_slice(":", 0)
		if main.works.info(id).is_empty():
			await call("_" + a)
		elif a.contains(":"):
			await _have(id)
			await call("_do_" + id)
		else:
			await _show(id)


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
		main.lease.mine[n] = "fought"
		if not main.visited.has(n): main.visited.append(n)
	main.lease.timer = 9999.0
	await _call_all()
	get_tree().quit()


func _have(id: String) -> void:
	main.glass = 5000
	main.planks = 60
	main.might.iron = 60
	if not main.works.has(id):
		main.works.raise_(id)
	var s: Dictionary = main.works.sites[id]
	main._leave_boat() if main.player.in_boat else null
	main._teleport(s.at + main.works._front(s, 1.6) + Vector3.UP * 0.4, s.yaw)
	main.player.facing = Basis(Vector3.UP, s.yaw) * Vector3(0, 0, 1 if s.get("land", true) else -1)
	await wait(12)


func _show(id: String) -> void:
	if id == "market":
		main.tod = 0.93
	await _have(id)
	main.hud.visible = false
	var w: Node3D = main.works.works[id]
	var far: float = {"land": 1.0, "shore": 1.0, "run": 1.8}[w.spec.on] * {"longline": 1.9, "swing": 1.5, "skittles": 1.7, "market": 1.4, "museum": 1.1, "tug": 1.5, "gullpost": 0.65, "bakehouse": 0.75}.get(id, 1.0)
	var mid := Vector3(0, 1.2 if id != "longline" else 5.0, 0 if w.spec.on == "land" else -3.0)
	var front := 1.0 if w.spec.on != "land" else -1.0
	look(w.to_global(mid + Vector3(3.6, 3.0, 6.6 * front) * far), w.to_global(mid), 58.0)
	await snap("wk_%s_a" % id)
	look(w.to_global(mid + Vector3(-7.5, 3.2, 2.0 * front) * far), w.to_global(mid), 58.0)
	await snap("wk_%s_b" % id)
	main.hud.visible = true


func _after(n: int, name_: String) -> void:
	await wait(n)
	main.hud._card = {}
	main.hud._toasts.clear()
	main.works.cam.current = true if main.works.cam != null else false
	await snap("do_" + name_)


func _do_skim() -> void:
	var w: Node3D = main.works.works.skim
	w.begin()
	await _after(8, "skim1")
	Input.action_press("jump")
	await wait(2)
	Input.action_release("jump")
	await _after(12, "skim2")


func _do_baths() -> void:
	main.works.works.baths.get_in()
	await _after(24, "baths")


func _do_swing() -> void:
	var w: Node3D = main.works.works.swing
	w.get_on()
	await wait(8)
	w.a = 1.7
	w.v = 1.2
	await _after(2, "swing")


func _do_tug() -> void:
	var w: Node3D = main.works.works.tug
	w.begin(3)
	await _after(30, "tug1")
	w._field(4)
	await _after(6, "tug2")


func _do_scope() -> void:
	var w: Node3D = main.works.works.scope
	w.look()
	for q in w.ODD:
		if OS.get_environment("ODD") != "" and not q[0] in OS.get_environment("ODD").split(","): continue
		var to: Vector3 = w.odd[q[0]].global_position + Vector3.UP * 1.5 - w.to_global(w.EYE)
		main.cam_rig.yaw = atan2(-to.x, -to.z)
		main.cam_rig.pitch = atan2(to.y, Vector2(to.x, to.z).length())
		if not w.seen().has(q[0]):
			main.works.note("scope")["seen"] = w.seen() + [q[0]]
		await _after(40, "scope_" + q[0])


func _do_claw() -> void:
	var w: Node3D = main.works.works.claw
	w.begin()
	await _after(16, "claw")


func _do_slide() -> void:
	var w: Node3D = main.works.works.slide
	w.begin()
	await _after(40, "slide1")
	await _after(14, "slide2")


func _do_audrey() -> void:
	var w: Node3D = main.works.works.audrey
	w.fire("Emberwick Isle")
	await _after(10, "audrey1")
	await _after(26, "audrey2")
	while w.phase == "fly" and w.t < w.secs * 0.72:
		await wait(1)
	await _after(1, "audrey3")


func _do_longline() -> void:
	var w: Node3D = main.works.works.longline
	w.ride(w.lines.keys()[0])
	await _after(50, "line")


func _do_skittles() -> void:
	var w: Node3D = main.works.works.skittles
	w.begin()
	main.player.global_position = w.to_global(Vector3(0, 0.1, -0.7))
	main.player.facing = w.global_transform.basis * Vector3(0, 0, -1)
	main.cam_rig.yaw = w.rotation.y
	main.cam_rig.snap()
	await wait(8)
	await snap("do_skittles1")
	w.bowled(w.ball, w.global_transform.basis * Vector3(0.02, 0, -1), 1.2)
	await wait(13)
	look(w.to_global(Vector3(2.6, 2.2, -7.0)), w.to_global(Vector3(0, 0.5, -12.0)), 60.0)
	await snap("do_skittles2")


func _board() -> void:
	main.works.look_round()
	for id in ["museum", "baths"]:
		var s: Dictionary = main.works.sites[id]
		main._teleport(s.at + main.works._front(s, 2.2) + Vector3.UP * 0.4, s.yaw)
		await wait(12)
		var at: Vector3 = s.at + (main.works._front(s, 5.0) if s.get("land", true) else main.works._front(s) * 6.0)
		look(at + Vector3.UP * 3.0, s.at + Vector3.UP, 60.0)
		await snap("board_" + id)
	main.works._read("baths")
	await wait(10)
	main.hud.dialog_chars = 9999.0
	main.hud.dialog_input(true, 0)
	main.hud.dialog_chars = 9999.0
	await wait(10)
	await snap("board_ask")


func _heads() -> void:
	main.works.today["law"] = "heads"
	main.hud.visible = false
	main._teleport(Vector3(10.6, 2.4, -0.6), 0.4)
	await wait(24)
	look(Vector3(8.6, 3.6, 1.6), Vector3(12.0, 2.9, -2.2), 50.0)
	await snap("heads")
	main.hud.visible = true


func _poses() -> void:
	## Each way it can have hold of you, from the side.
	var p: CharacterBody3D = main.player
	main._teleport(Vector3(6, 2.4, 6), 0.0)
	await wait(10)
	main.hud.visible = false
	main.works.begin(main.works, "flat") if false else null
	main.works.carry = true
	p.facing = Vector3(0, 0, -1)
	for q in ["sat", "flat", "lean", "stand"]:
		p.posed = q
		p.global_position = Vector3(6, 3.4, 6)
		await wait(8)
		p.global_position = Vector3(6, 3.4, 6)
		look(p.global_position + Vector3(3.4, 1.4, -0.8), p.global_position + Vector3(0, 0.9, 0), 50.0)
		await snap("pose_" + q)
	main.works.carry = false


func _company() -> void:
	## Two of your isles' boats along with you, from where you'd be stood.
	main._board_boat()
	main.boat.global_position = Vector3(60, 0, 60)
	main.boat.heading = 0.6
	main.boat.anchored = false
	main.boat.sail_level = 2
	main.boat.speed = 9.0
	for n in ["Gull Rock", "Windspire Islet"]: main.company.ask(n)
	cam.current = false
	main.cam_rig.find_children("*", "Camera3D", true, false)[0].current = true
	await wait(80)
	main.hud._card = {}
	await snap("co_a")
	var b: Node3D = main.boat
	for x in main.company.boats:
		var q: Node3D = main.company.boats[x] if main.company.boats is Dictionary else x
		look(q.global_position + (b.global_position - q.global_position).normalized() * 7.0 + Vector3(0, 3.4, 0), q.global_position + Vector3(0, 2.2, 0), 60.0)
		await snap("co_%d" % q.get_instance_id())
