extends Node
## Dev-only: the Regional Managers. ONLY= any of open stoutly twins highmark approval lose save (all if it isn't set).
var main: Node
var w: Node3D
var p: CharacterBody3D
var ok_n := 0
var bad := 0


func ok(what: String, yes: bool, more := "") -> void:
	print("[mg] %s  %s  %s" % ["ok   " if yes else "FAIL ", what, more])
	if yes: ok_n += 1
	else: bad += 1


func wait(n: int) -> void:
	for i in n: await get_tree().physics_frame


func shut_up(pick := 0) -> void:
	for i in 200:
		if main.state != "dialog": return
		main.hud.dialog_chars = 9999.0
		if main.hud._choosing(): main.hud.dialog_choice = pick
		main.hud.dialog_input(true, 0)
		await get_tree().process_frame


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	main.scenes.enabled = false
	main.start_game()
	while not main.lease.built: await get_tree().process_frame
	await wait(20)
	w = main.managers
	p = main.player
	main.lease.letter_due = -1
	main.brine_heard = 3
	for n in main.lease.sites:
		if main.lease.mine.size() < 13: main.lease.mine[n] = "fought"
	main.lease.timer = 9999.0
	main.lease.supper_t = 9999.0
	main.towage.rent_t = 9999.0
	for k in ["blade", "coat"]: main.might.grades[k] = 4
	main._board_boat()
	await wait(5)
	var only := OS.get_environment("ONLY")
	for part in ["open", "stoutly", "twins", "highmark", "approval", "lose", "fair", "pomp", "letter", "save"]:
		if only == "" or part in only.split(","):
			await call("_" + part)
	print("[mg] done ok=%d fail=%d" % [ok_n, bad])
	if bad: print("%d FAILED" % bad)
	get_tree().quit(1 if bad else 0)


func _open() -> void:
	for i in 700:
		await wait(1)
		w.gap = 0.0
		if w.met.size() == 4: break
	ok("four offices, with thirteen isles", w.met.size() == 4 and w.open_now() == 4, str(w.met))
	var at: Array = w.LIST.map(func(q): return w.spot(q))
	for i in 4:
		var near := 999.0
		for isl in main.islands: near = minf(near, Vector2(at[i].x - isl.pos.x, at[i].z - isl.pos.z).length())
		for k in 4:
			if k != i: near = minf(near, at[i].distance_to(at[k]))
		ok("%s: room to swing" % w.LIST[i].name, near > 34.0, "%s, %.0f m from anything" % [at[i].snapped(Vector3.ONE), near])
	# The ferry goes round them, wherever it's off to.
	var names: Array = main.lease.sites.keys()
	var worst := 999.0
	var which := ""
	for i in names.size():
		for k in range(i + 1, names.size()):
			var path: PackedVector3Array = main.ferry.way(main.lease.berth(names[i]), main.lease.berth(names[k]), w.shoals())
			for j in range(2, path.size() - 3):
				for c in at:
					var d := Geometry2D.get_closest_point_to_segment(Vector2(c.x, c.z), Vector2(path[j].x, path[j].z), Vector2(path[j + 1].x, path[j + 1].z)).distance_to(Vector2(c.x, c.z))
					if d < worst:
						worst = d
						which = "%s to %s" % [names[i], names[k]]
	ok("the ferry goes round", worst > 19.0, "%.0f m, %s" % [worst, which])
	ok("squadrons are worse for it", main.lease.threat() == 1 + main.lease.abroad() / 4 + 4)
	main.hud.map_open = true
	await wait(10)
	main.hud.map_open = false


func aboard(id: String) -> Node3D:
	if not w.met.has(id): w.met.append(id)
	var q: Dictionary = w.info(id)
	var at: Vector3 = w.spot(q)
	main._board_boat() if not p.in_boat else null
	main.boat.global_position = at + Vector3(0, 0, 17)
	main.boat.speed = 0.0
	for i in 150:
		await wait(1)
		if w.offices.has(id): break
	await wait(10)
	var o: Node3D = w.offices.get(id)
	ok("%s: there's an office" % id, o != null)
	ok("%s: and you can go aboard" % id, w.near_by() == o)
	o.board()
	await wait(40)
	ok("%s: feet on the deck" % id, p.is_on_floor() and not p.in_boat and absf(p.global_position.y - o.global_position.y - o.TOP) < 0.4, str((p.global_position - o.global_position).snapped(Vector3.ONE * 0.1)))
	o.start()
	await wait(5)
	ok("%s: it's on" % id, o.on and main.hud.boss_name == q.name, main.hud.boss_name)
	return o


func stand(at: Vector3, look: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	p.facing = ((look - at) * Vector3(1, 0, 1)).normalized()
	p.input_lock = 0.0


func lay_into(o: Node3D, b: Node3D) -> void:
	## A few good ones, while there's a few to be had.
	for i in 40:
		if not is_instance_valid(b) or b.dead or b.open <= 0.0: break
		var out := ((p.global_position - b.global_position) * Vector3(1, 0, 1)).normalized()
		if out.length() < 0.1: out = Vector3.BACK
		stand(Vector3(b.global_position.x, o.global_position.y + o.TOP + 0.05, b.global_position.z) + out * 1.5, b.global_position)
		p._attack()
		p.health = p.max_health
		await wait(22)


func done_with(id: String, o: Node3D) -> void:
	for i in 500:
		await wait(1)
		p.health = p.max_health
		if w.done.has(id): break
	ok("%s: seen to" % id, w.done.has(id) and o.over and main.hud.boss_name == "", str(w.done))
	await wait(30)
	ok("%s: and he's gone" % id, not is_instance_valid(o.boss) or o.boss.is_queued_for_deletion())


func _stoutly() -> void:
	var o := await aboard("stoutly")
	var b: Node3D = o.boss
	var was: int = b.health
	stand(b.global_position + Vector3(0, 0, 1.6), b.global_position)
	for i in 3:
		p._attack()
		await wait(20)
	ok("swords don't do it", b.health == was)
	b.mode = "sit"
	b.shoved(Vector3.RIGHT, 1.0)
	ok("nor does a shove, with the brake on", b.mode == "sit")
	var rounds := 0
	for i in 60 * 80:
		if b.dead: break
		p.health = p.max_health
		p.invuln = 0.3
		if b.open > 0.0:
			rounds += 1
			await lay_into(o, b)
		elif b.mode in ["wind", "roll"]:
			# Into the nearest cabinet.
			var to := Vector3.INF
			for c in o.get_children():
				if c.has_method("rattle") and (to == Vector3.INF or c.global_position.distance_to(b.global_position) < to.distance_to(b.global_position)): to = c.global_position
			var way: Vector3 = ((to - b.global_position) * Vector3(1, 0, 1)).normalized()
			stand(Vector3(b.global_position.x, o.global_position.y + o.TOP + 0.05, b.global_position.z) - way * 1.7, b.global_position)
			main.shover.cool = 0.0
			main.shover.press()
			await wait(10)
		await wait(1)
	ok("three shoves and he's out of it", b.dead and rounds in [3, 4, 5], "%d times down" % rounds)
	await done_with("stoutly", o)
	ok("people go further when shoved", main.works.shove() > 1.2)


func _twins() -> void:
	var o := await aboard("twins")
	var a: Node3D = o.boss
	var b: Node3D = o.second
	var was: int = a.health
	for i in 3:
		stand(b.global_position + Vector3(0, 0, 1.4), b.global_position)
		p._attack()
		p.health = p.max_health
		await wait(24)
	ok("it balances", a.health == was)
	var rounds := 0
	for i in 60 * 60:
		if a.dead: break
		p.health = p.max_health
		p.invuln = 0.3
		if a.open > 0.0:
			rounds += 1
			await wait(24)
			ok("tied, back to back", a.mode == "tied" and b.mode == "tied" and a.global_position.distance_to(b.global_position) < 1.2, "%.1f" % a.global_position.distance_to(b.global_position)) if rounds == 1 else null
			await lay_into(o, b if rounds == 2 else a)
		elif a.mode in ["ready", "wind"] and i % 50 == 0 and not main.rope.busy():
			main.rope._landed({"kind": "thing", "node": a})
			await wait(3)
			if main.rope.held != null: main.rope._landed({"kind": "thing", "node": b})
		await wait(1)
	ok("three knots", a.dead and rounds in [3, 4, 5], "%d" % rounds)
	await done_with("twins", o)


func _highmark() -> void:
	var o := await aboard("highmark")
	var b: Node3D = o.boss
	var was: int = b.health
	stand(b.global_position + Vector3(0, 0, 1.4), b.global_position)
	p._attack()
	await wait(24)
	ok("he's a long way up", b.health == was)
	var posts: Array = o.get_children().filter(func(c): return c.is_in_group("cleats") and absf(c.position.z) < 0.5)
	ok("two bollards in the middle", posts.size() == 2)
	var rounds := 0
	for i in 60 * 80:
		if b.dead: break
		p.health = p.max_health
		p.invuln = 0.3
		if b.open > 0.0:
			rounds += 1
			ok("he's come down in the world", absf(b.global_position.y - o.global_position.y - o.TOP) < 0.6) if rounds == 1 else null
			await wait(6)
			await lay_into(o, b)
		elif b.mode == "stride":
			var side := -1.0 if b.position.z > 0.0 else 1.0
			if main.rope.lines.is_empty():
				stand(o.to_global(Vector3(0, o.TOP + 0.05, side * 3.0)), b.global_position)
				main.rope._landed({"kind": "thing", "node": posts[0]})
				await wait(2)
				if main.rope.held != null: main.rope._landed({"kind": "thing", "node": posts[1]})
			else:
				stand(o.to_global(Vector3(0, o.TOP + 0.05, side * 5.0)), b.global_position)
		await wait(1)
	ok("three ropes", b.dead and rounds in [3, 4, 5], "%d" % rounds)
	var r: float = main.rope.reach()
	await done_with("highmark", o)
	ok("six metres more of it", main.rope.reach() == r + 6.0)


func _approval() -> void:
	var o := await aboard("approval")
	var b: Node3D = o.boss
	var was: int = b.health
	stand(b.global_position + Vector3(0, 0, 1.6), b.global_position)
	p._attack()
	await wait(24)
	ok("he's too high up", b.health == was)
	ok("no rope on it while it's up", not b.rings[0].can_rope())
	var rounds := 0
	var stamps := 0
	var before := ""
	for i in 60 * 90:
		if b.dead: break
		p.health = p.max_health
		p.invuln = 0.3
		if b.mode == "slam" and before != "slam": stamps += 1
		before = b.mode
		if b.open > 0.0:
			rounds += 1
			await lay_into(o, b)
		elif b.mode == "stuck" and main.rope.lines.is_empty():
			var post: Node3D = null
			for c in o.get_children():
				if c.is_in_group("cleats") and (post == null or c.global_position.distance_to(b.global_position) < post.global_position.distance_to(b.global_position)): post = c
			stand(post.global_position + (b.global_position - post.global_position).normalized() * 1.4, b.global_position)
			main.rope._landed({"kind": "thing", "node": b.rings[0 if b.rings[0].global_position.distance_to(post.global_position) < b.rings[1].global_position.distance_to(post.global_position) else 1]})
			await wait(2)
			if main.rope.held != null: main.rope._landed({"kind": "thing", "node": post})
		elif b.mode in ["roll", "aim", "hop"]:
			stand(o.to_global(Vector3(3.0 * sin(i * 0.004), o.TOP + 0.05, 3.0 * cos(i * 0.004))), b.global_position)
		await wait(1)
	ok("three rings' worth", b.dead and rounds in [3, 4, 5], "%d down, %d stamps" % [rounds, stamps])
	var cost: int = main.works.coin(main.works.info("baths"))
	await done_with("approval", o)
	ok("things cost less", main.works.coin(main.works.info("baths")) < cost)


func _lose() -> void:
	for id in ["stoutly", "twins", "highmark", "approval"]:
		w.done.erase(id)
		if w.offices.has(id) and is_instance_valid(w.offices[id]): w.offices[id].queue_free()
		w.offices.erase(id)
		await wait(3)
		main.hud.set_boss("", 0.0)
		main.died_timer = -1.0
		p.health = p.max_health
		var o := await aboard(id)
		var hit := false
		for i in 60 * 14:
			await wait(1)
			if p.health < p.max_health:
				hit = true
				break
			if not o.on: break
		ok("%s: stood about, and it hurt" % id, hit)
		main._teleport(o.global_position + Vector3(60, 0, 0), 0.0)
		await wait(12)
		ok("%s: swim off and it's over" % id, not o.on and main.hud.boss_name == "" and is_instance_valid(o.boss) and o.boss.mode == "sat")


func _save() -> void:
	w.done = ["stoutly"]
	w.met = ["stoutly", "twins"]
	var d: Dictionary = JSON.parse_string(JSON.stringify(w.pack()))
	w.unpack({})
	ok("nobody", w.done.is_empty() and w.met.is_empty())
	w.unpack(d)
	ok("one gone, one waiting", w.done == ["stoutly"] and w.met == ["stoutly", "twins"], str(w.pack()))
	if not p.in_boat: main._board_boat()
	main.boat.global_position = w.spot(w.info("stoutly")) + Vector3(0, 0, 30)
	await wait(150)
	ok("the empty office is empty", w.offices.has("stoutly") and w.offices.stoutly.over and w.offices.stoutly.boss == null)


func _fair() -> void:
	## With gear that's a match for them and nobody cheating: how long you'd last standing still, and how much of a
	## round's worth a cutlass gets through while they're down.
	for id in ["stoutly", "twins", "highmark", "approval"]:
		var q: Dictionary = w.info(id)
		for k in ["blade", "coat"]: main.might.grades[k] = int(q.danger) - 1
		p.max_health = 12 + 2 * int(q.danger)
		p.health = p.max_health
		main.died_timer = -1.0
		var o := await aboard(id)
		var b: Node3D = o.boss
		b.get("down").call(6.0) if id != "highmark" else b.tripped()
		if id == "twins":
			b.open = 0.0
			main.rope._landed({"kind": "thing", "node": b})
			main.rope._landed({"kind": "thing", "node": o.second})
		for i in 90:
			await wait(1)
			if b.open > 0.0: break
		await wait(25)
		var was: int = b.health
		var cuts := 0
		var left: float = b.open
		for i in 60:
			if b.open <= 0.0 or b.health <= b.most * 2 / 3: break
			var out := Vector3(0, 0, 1.6) if i % 2 == 0 else Vector3(1.6, 0, 0)
			stand(Vector3(b.global_position.x, o.global_position.y + o.TOP + 0.05, b.global_position.z) + out, b.global_position)
			p._attack()
			cuts += 1
			await wait(26)
		ok("%s: a round's worth while he's down" % id, b.health <= b.most * 2 / 3 + 6, "%d of %d in %d cuts, %.1f of %.1f s left" % [was - b.health, b.most / 3, cuts, b.open, left])
		await wait(60)
		p.invuln = 0.0
		p.health = p.max_health
		var secs := 0.0
		var blows := 0
		var now: int = p.health
		for i in 60 * 55:
			await wait(1)
			secs += 1.0 / 60.0
			if p.health < now: blows += 1
			now = p.health
			if p.health <= 6 or not o.on: break
		ok("%s: he can beat you, but not at once" % id, secs > 6.0 and secs < 52.0, "%d health, %d blows, %.0f s" % [p.max_health, blows, secs])
		p.health = p.max_health
		o.reset()
		await wait(10)
		w.offices.erase(id)
		o.queue_free()
		main._board_boat()
		await wait(10)


func _pomp() -> void:
	## Everybody gets a proper entrance and a proper exit, and you get your controls back after both.
	main.player.max_health = 24
	for id in ["stoutly", "twins", "highmark", "approval"]:
		main.entrance.enabled = true
		main.sendoff.enabled = true
		p.health = p.max_health
		var o := await aboard(id)
		var came := false
		var eye := 99.0
		var end := Time.get_ticks_msec() + 9000
		while Time.get_ticks_msec() < end:
			await get_tree().process_frame
			p.health = p.max_health
			if main.entrance.on:
				came = true
				if is_instance_valid(main.entrance.foe): eye = minf(eye, main.entrance.cam.global_position.distance_to(main.entrance.foe.global_position))
			elif came: break
		ok("%s: an entrance" % id, came and not main.entrance.on and main.player.controls_enabled and main.hud.visible and eye < 14.0, "%.1f m" % eye)
		if id == "stoutly":
			main._teleport(o.global_position + Vector3(22, 0, 0), 0.0)
			for i in 620:
				await wait(1)
				if not o.on: break
			await wait(30)
			ok("leaving isn't winning", not o.on and not main.sendoff.on)
			main.sendoff.title = ""
			main._board_boat()
			await wait(5)
			o.board()
			await wait(30)
			o.start()
			await wait(30)
		o.boss.round_ = 3
		o.boss.health = 1
		o.boss.open = 3.0
		o.boss.hurt = 0.0
		o.boss.hit(Vector3.FORWARD, 5)
		var went := false
		end = Time.get_ticks_msec() + 9000
		while Time.get_ticks_msec() < end:
			await get_tree().process_frame
			if main.sendoff.on: went = true
			elif went: break
		ok("%s: and an exit" % id, went and not main.sendoff.on and main.player.controls_enabled and Engine.time_scale == 1.0)
		for i in 500:
			await wait(1)
			if w.done.has(id): break
		ok("%s: that's him done" % id, w.done.has(id))
	main.entrance.enabled = false
	main.sendoff.enabled = false


func _letter() -> void:
	## A business card, by gull, one at a time, and it doesn't turn up while you're busy.
	if not p.in_boat: main._board_boat()
	main.boat.global_position = Vector3(60, 0, 60)
	p.health = p.max_health
	w.unpack({})
	await wait(2)
	main.scenes.enabled = true
	main.state = "menu"
	await wait(90)
	ok("not while you're in a menu", w.met.is_empty())
	main.state = "play"
	for i in 400:
		await wait(1)
		if main.state == "dialog" and w.met.size() == 1: break
	ok("one card", main.state == "dialog" and w.met == ["stoutly"], "%s %s" % [main.state, w.met])
	await wait(90)
	ok("and only one till you've read it", w.met.size() == 1)
	await shut_up()
	main.scenes.enabled = false
	ok("and back to the sailing", main.state == "play", main.state)
	await wait(200)
	ok("but not on the heels of the first", w.met.size() == 1 and w.gap > 100.0, str(w.met))
	for i in 300:
		await wait(1)
		w.gap = 0.0
		if w.met.size() == 4: break
	ok("the rest of them follow", w.met.size() == 4, str(w.met))
