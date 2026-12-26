extends Node
## Dev-only: plays the beginning as somebody new would (find Brine, do what he says, win Home Isle, put to sea, land on
## Breezy), and writes down every word that turns up and what else was on the screen with it. SHOTS= takes a picture
## whenever there's more than CROWD (4) things to read at once. OLD= starts from that save instead. ISLES=4 carries on
## after Breezy: that many more, whichever the game says is next, going back to see Brine after each.
var main: Node
var p: CharacterBody3D
var hud: Node
var t := 0.0
var was := {}
var crowded := 0.0
var most := 0
var most_what: Array = []
var shot_t := 0.0
var shots := 0
var words := 0
var hits := 0
var health_was := 0
var ring := Vector3.INF      # only fight round here
var had := 99


func _ready() -> void:
	var path := ProjectSettings.globalize_path("user://seaward_trials_save.json")
	DirAccess.remove_absolute(path)
	if OS.get_environment("OLD") != "": DirAccess.copy_absolute(OS.get_environment("OLD"), path)
	main = load("res://main.tscn").instantiate()
	main.set("warming", false)
	add_child(main)
	hud = main.hud
	p = main.player
	while not (main.lease.built and main.places.done): await get_tree().process_frame
	main.scenes.enabled = true
	main.entrance.enabled = true
	main.start_game()
	set_physics_process(true)
	await _play()
	print("[first] over at %.0f s: %d words in all, %.1f s with more than four things to read, most at once %d %s" % [t, words, crowded, most, most_what])
	get_tree().quit()


func showing() -> Dictionary:
	## Everything there is to read, by where it is.
	var out := {}
	if hud.visible:
		if hud.banner_time > 0.0 and hud.banner.text != "" and hud.banner.is_visible_in_tree() and not hud.dialog_open: out["middle"] = hud.banner.text
		for i in (0 if hud.dialog_open else hud._toasts.size()): out["side %d" % i] = hud._toasts[i].text
		if hud.prompt_label.text != "" and not hud.dialog_open: out["prompt"] = hud.prompt_label.text
		if hud.dialog_open: out["talk"] = str(hud.dialog_pages[hud.dialog_page]) if "dialog_pages" in hud and hud.dialog_page < hud.dialog_pages.size() else "(talk)"
		if not hud._card.is_empty() and not hud.dialog_open: out["card"] = "%s / %s" % [hud._card.title, hud._card.line]
		var o: String = main.objective_text()
		if o != "" and main.state == "play": out["job"] = o
	return out


func _physics_process(delta: float) -> void:
	if main == null or main.state == "title": return
	t += delta
	var now := showing()
	var held := was.values()
	for k in now:
		if not now[k] in held:
			words += str(now[k]).split(" ", false).size()
			print("[first] %5.1f  %-7s %s%s" % [t, k, str(now[k]).replace("\n", " / "), "" if now.size() < 5 else "      <-- %d at once" % now.size()])
	was = now
	if p.health < health_was:
		var by: Array = get_tree().get_nodes_in_group("enemies").filter(func(e): return e.global_position.distance_to(p.global_position) < 14.0).map(func(e): return "%s %.0f m" % [main.might._kind(e), e.global_position.distance_to(p.global_position)])
		print("[first] %5.1f  OUCH    %d to %d at %s, near %s" % [t, health_was, p.health, p.global_position.round(), by])
	health_was = p.health
	if now.size() > 4: crowded += delta
	if now.size() > most:
		most = now.size()
		most_what = now.keys()
	shot_t -= delta
	if now.size() > 4 and shot_t <= 0.0 and OS.get_environment("SHOTS") != "" and shots < 8:
		shot_t = 4.0
		shots += 1
		_shoot(shots)


func _shoot(n: int) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/first_%d.png" % [OS.get_environment("SHOTS"), n])


func wait(s: float) -> void:
	var end := t + s
	while t < end: await get_tree().physics_frame


func hear() -> void:
	## Reads what's said at about the speed people do, and says yes.
	await wait(0.3)
	while main.state == "dialog":
		await wait(1.6)
		hud.dialog_chars = 9999.0
		hud.dialog_input(true, 0)
		await get_tree().process_frame


func go(to: Vector3, near := 1.6, secs := 25.0) -> bool:
	var end := t + secs
	var stuck := 0.0
	while t < end:
		var d: Vector3 = (to - p.global_position) * Vector3(1, 0, 1)
		if d.length() < near: return true
		if main.state == "dialog": await hear()
		var was_at := p.global_position
		main.cam_rig.yaw = atan2(-d.x, -d.z)
		Input.action_press("move_forward")
		await get_tree().physics_frame
		stuck = stuck + 1.0 if p.global_position.distance_to(was_at) < 0.02 else 0.0
		if stuck > 20.0:
			Input.action_press("jump")
			await get_tree().physics_frame
			Input.action_release("jump")
			stuck = 0.0
			p.global_position += Vector3(d.z, 0, -d.x).normalized() * 0.4
	Input.action_release("move_forward")
	return false


func use(what: String, secs := 25.0) -> bool:
	var near: Array = main.interactables.filter(func(q): return str(q.prompt).to_lower().contains(what.to_lower()) and (not q.has("valid") or q.valid.call()))
	near.sort_custom(func(a, b): return a.pos.distance_to(p.global_position) < b.pos.distance_to(p.global_position))
	for q in near:
		if q.pos.distance_to(p.global_position) < 60.0:
			var ok := await go(q.pos, minf(q.r * 0.7, 1.5), secs)
			Input.action_release("move_forward")
			if not ok: p.global_position = q.pos + Vector3(0.6, 0.3, 0.6)
			await wait(0.5)
			Input.action_press("interact")
			await get_tree().physics_frame
			await get_tree().physics_frame
			Input.action_release("interact")
			await wait(0.2)
			return true
	print("[first] !!    nothing to do called '%s'" % what)
	return false


func fight(secs := 60.0) -> void:
	var end := t + secs
	while t < end:
		var foe: Node3D = null
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.get("dead") != true and e.global_position.distance_to(p.global_position) < 26.0 and (ring == Vector3.INF or e.global_position.distance_to(ring) < 17.0) and (foe == null or e.global_position.distance_to(p.global_position) < foe.global_position.distance_to(p.global_position)): foe = e
		if foe == null: break
		if main.state == "dialog": await hear()
		if foe.global_position.distance_to(p.global_position) > 1.9: await go(foe.global_position, 1.7, 3.0)
		if not is_instance_valid(foe): continue      # gone for a swim
		Input.action_release("move_forward")
		p.facing = ((foe.global_position - p.global_position) * Vector3(1, 0, 1)).normalized()
		p._attack()
		if p.health < had: hits += had - p.health
		p.health = maxi(p.health, 3)
		had = p.health
		await wait(0.42)


func _play() -> void:
	await wait(3.0)
	await hear()
	await use("Talk to Captain Brine")
	await hear()
	await wait(2.0)
	var home: Dictionary = main.lease.sites["Home Isle"]
	await use(main.lease.info("Home Isle").clerk[0])
	await hear()
	await wait(2.0)
	await use("flag")
	await hear()
	await fight()
	await wait(2.0)
	await use("flag")
	await hear()
	await wait(6.0)
	await hear()
	await go(main.BOAT_DOCK + Vector3(-3, 0, 0), 2.0)
	Input.action_release("move_forward")
	if not p.in_boat: main._board_boat()
	await wait(3.0)
	await hear()
	main.boat.anchored = false
	main.boat.sail_level = 2
	var to: Vector3 = main.lease.berth("Breezy Isle")
	var end := t + 60.0
	while t < end and main.boat.global_position.distance_to(to) > 12.0:
		var d: Vector3 = to - main.boat.global_position
		main.boat.heading = lerp_angle(main.boat.heading, atan2(-d.x, -d.z), 0.03)
		main.wind_angle = main.boat.heading + PI
		main.wind_target = main.wind_angle
		if main.state == "dialog": await hear()
		await get_tree().physics_frame
	main.boat.sail_level = 0
	await wait(3.0)
	if p.in_boat: main._leave_boat()
	p.global_position = main.lease.sites["Breezy Isle"].stop + Vector3.UP
	await wait(12.0)
	await hear()
	for i in int(OS.get_environment("ISLES")):
		if i > 0 or not main.lease.ours("Breezy Isle"): await _win("Breezy Isle" if i == 0 else main.lease.next_isle())
		await _brine()


func _brine() -> void:
	print("[first] ----- %.0f s: back to Brine. The job says: %s" % [t, main.objective_text()])
	p.global_position = main.BRINE_AT + Vector3(-3, 1, 0)
	await wait(1.5)
	await hear()
	await use("Talk to Captain Brine")
	await hear()
	await wait(3.0)
	await hear()
	# If it says to go and beat something dreadful, take it as done. (It can't do a cellar. It can hardly do a door.)
	var up: Dictionary = main.lease.tougher()
	if up.get("say", "").contains("beat "):
		for k in main.might.GREAT:
			if up.why.contains(str(main.might.GREAT[k][1]).replace("The ", "the ")) and not main.might.has_beaten(k):
				main.set(main.might.GREAT[k][0], true)
				main.might.iron += 2 + int(main.might.GREAT[k][2])
				print("[first] ----- went and beat %s" % main.might.GREAT[k][1])
				break
	elif up.get("say", "").contains("more storm iron"):
		main.might.iron += 3
		print("[first] ----- did a hunt")
	# And whatever Ma Clinker'll do for what's in your pockets.
	for track in ["blade", "coat", "blade", "coat"]:
		if main.might.forge(track): print("[first] ----- bought: %s. %d iron and %d doubloons left" % [main.might.title(track, main.might.grade(track)), main.might.iron, main.glass])
	print("[first] ----- the job now says: %s" % main.objective_text())


func _win(isle: String) -> void:
	var from := t
	hits = 0
	had = p.health
	ring = main.lease.sites[isle].pole
	print("[first] ===== %.0f s: off to %s (danger %d). The job says: %s" % [t, isle, main.lease.danger(isle), main.objective_text()])
	p.global_position = main.lease.sites[isle].stop + Vector3.UP
	await wait(9.0)
	await hear()
	print("[first] ----- landed. The job says: %s" % main.objective_text())
	await use(main.lease.info(isle).clerk[0])
	await hear()
	await wait(3.0)
	for go_ in 6:
		await use("flag")
		await hear()
		await wait(1.0)
		await fight(90.0)
		await wait(2.0)
		if main.lease.ours(isle): break
	await wait(8.0)
	await hear()
	print("[first] ===== %s %s in %.0f s, hit for %d, %d doubloons, %d planks" % [isle, "won" if main.lease.ours(isle) else "NOT WON", t - from, hits, main.glass, main.planks])
