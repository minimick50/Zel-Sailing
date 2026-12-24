extends Node
## Your crew, on dry land. Whoever's got a berth comes ashore with you, keeps close, and fights when
## you fight. C tells them what to do: look at somebody and they'll go for him; look at nothing and
## they'll wait where they are, or stop waiting.

const AllyScript = preload("res://scripts/ally.gd")
const SAY := {
	"go": {"mags": "Him? With pleasure.", "pike": "Oh no. All right.", "bex": "On it.", "pudding": "Excuse me! Sorry! Excuse me!", "ines": "This won't hurt. Me."},
	"stay": {"mags": "I'll be here, then. Standing.", "pike": "Staying! I'm very good at staying!", "bex": "I've got the door.", "pudding": "I'll put the kettle on.", "ines": "I'll count to a thousand."},
	"come": {"mags": "Right behind you. Mind my marlinspike.", "pike": "Coming! Wait! Coming!", "bex": "About time.", "pudding": "Coming! I've brought biscuits.", "ines": "Four hundred and six. Good."},
}

var main: Node
var hands: Array = []
var stay := false
var told := 0.0


func ashore() -> bool:
	return not hands.is_empty()


func land() -> void:
	## Off the boat.
	if not hands.is_empty() or main.crew == null or main.crew.aboard.is_empty() or main.indoors.inside != "":
		return
	stay = false
	var p: Node3D = main.player
	var i := 0
	for id in main.crew.aboard:
		var a := AllyScript.new()
		a.main = main
		a.who = id
		a.mate = true
		a.gear = {"pudding": "pan", "ines": "oar", "pike": "broom"}.get(id, "cutlass")
		a.leash = p.global_position
		a.position = p.global_position + p.facing.rotated(Vector3.UP, 2.4 - i * 1.7) * 1.5 + Vector3.UP * 0.4
		a.slot = i
		main.add_child(a)
		hands.append(a)
		if main.crew.deck.has(id) and is_instance_valid(main.crew.deck[id]):
			main.crew.deck[id].visible = false
		i += 1
	if main.might.told("shore"):
		main.hud.toast("Your crew have come ashore with you. Press C to point them at somebody, or to have them wait.", "quest", 8.0)


func board() -> void:
	for a in hands:
		if is_instance_valid(a):
			a.queue_free()
	hands.clear()
	if main.crew != null:
		for id in main.crew.deck:
			if is_instance_valid(main.crew.deck[id]):
				main.crew.deck[id].visible = true


func follow_to(at: Vector3) -> void:
	## Through a door, or down a hole.
	for i in hands.size():
		if is_instance_valid(hands[i]):
			hands[i].global_position = at + Vector3(cos(i * PI) * 1.1, 0.3, 0.8)
			hands[i].velocity = Vector3.ZERO
			hands[i].foe = null
	stay = false


func order() -> void:
	## C.
	hands = hands.filter(func(a): return is_instance_valid(a))
	if hands.is_empty():
		main.hud.show_message("There's nobody ashore to tell." if main.crew.hired.is_empty() else "They're on the boat.", 1.6)
		return
	var foe: Node3D = main.looking_at_foe()
	var what := "go"
	if foe != null:
		stay = false
		for a in hands:
			a.foe = foe
			a.told_to = 6.0
		main.hitmarks.shout("THAT ONE", foe.global_position + Vector3.UP * 2.6)
	else:
		stay = not stay
		what = "stay" if stay else "come"
		for a in hands:
			a.foe = null
			a.leash = a.global_position
	main.play_sfx("tick")
	var one: Node3D = hands[randi() % hands.size()]
	main.crew.subs.line(str(main.crew.HANDS[one.who].name).split(" ")[0], SAY[what][one.who])


func _physics_process(delta: float) -> void:
	if hands.is_empty() or main.player == null:
		return
	told = maxf(told - delta, 0.0)
	var p: CharacterBody3D = main.player
	if p.in_boat:
		board()
		return
	for a in hands:
		if not is_instance_valid(a):
			continue
		if not stay:
			a.leash = p.global_position + p.facing.rotated(Vector3.UP, 2.5 - a.slot * 1.9) * 1.7
		var d: float = a.global_position.distance_to(p.global_position)
		if d > 17.0 and not stay or a.global_position.y < -0.8 or d > 60.0:
			# Nobody saw how they got there. It's best not to ask.
			a.global_position = p.global_position - p.facing * 1.8 + Vector3(0, 0.5, 0)
			a.velocity = Vector3.ZERO
