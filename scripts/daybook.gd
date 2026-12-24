extends Node
## The first daybook: twelve pages, torn out and blown about, that between them say
## what happened here. Professor Nib has the cover, and something else he found in it.

const PAGES := [
	{"isle": "Home Isle", "at": Vector2(-13.5, -4.5), "day": 1, "text": "Arrived. Wind: everywhere. It took the tent, then it took the man holding the tent. We have agreed that this is the problem and that we are the people to fix it."},
	{"isle": "Breezy Isle", "at": Vector2(-9.5, -6.0), "day": 9, "text": "Built a windmill, to use some of it up. The wind has not noticed. We have a great deal of flour."},
	{"isle": "Stone Isle", "at": Vector2(9.5, 6.5), "day": 40, "text": "Moved the workshop into the cave, where it's quiet. There's a toad in here. It likes the tools. Somebody made it a little crown out of a gear and I have never seen anything so pleased."},
	{"isle": "Ruin Isle", "at": Vector2(-13.0, 8.0), "day": 112, "text": "The wind's in the shed. It took eleven of us, and a sack, and then a larger sack. We shut the door and leaned on it. It works. It WORKS. You could hear people hanging out washing."},
	{"isle": "Emberwick Isle", "at": Vector2(12.0, -9.5), "day": 190, "text": "The forge is too hot for people, so we've built a foreman. He is extremely keen. Note: somebody must remember to tell him when we've finished."},
	{"isle": "Lenswick", "at": Vector2(-13.5, -9.0), "day": 230, "text": "Ada has gone south to grind lenses. She says the stars hold still, which is more than can be said for the rest of us. She has taken the good kettle."},
	{"isle": "Hookspire", "at": Vector2(9.0, 8.5), "day": 301, "text": "The rigger has hung brass rings off everything. Nobody asked him to. He swings to breakfast. He has not once used the stairs, and yesterday he took the stairs down."},
	{"isle": "Windspire Islet", "at": Vector2(-8.0, -6.5), "day": 388, "text": "There was a bit left over that wouldn't go in the shed. We've put it on Windspire, in a column, where it can't knock anything over. A hawk has moved in on top. It was a normal size on Tuesday."},
	{"isle": "Lanternmire", "at": Vector2(-13.0, 3.0), "day": 455, "text": "With no wind to stir it the marsh has stopped moving. The lamps down there have started. Morel says it's probably fine. Morel is holding on to a tree."},
	{"isle": "Rimehold", "at": Vector2(14.0, -2.5), "day": 610, "text": "The north's frozen over. It used to blow through, you see, and keep turning. The Jarl came down to complain about it, and while he was complaining, he stopped."},
	{"isle": "Gull Rock", "at": Vector2(-10.0, 7.5), "day": 744, "text": "A Mr Redsail wants to rent the shed for the winter. We said there was something in it. He said he'd take it as seen. He's written it out very neatly: ONE SHED, AND CONTENTS. The rent's an egg. He hasn't got an egg."},
	{"isle": "Wreckers' Reach", "at": Vector2(11.5, -9.0), "day": 745, "text": "He opened the door.\n\nIt came out all at once, and it came out ANGRY. It leaned on the sea, and there's a town gone under, west of the Coilwater. We could hear the bells. Then it went into the first thing it found that was wearing a crown. He only ever wanted to help. Sorry about the toad.\n\nFor the avoidance of doubt: Mr Redsail has a lease on the SHED. The isles belong to anybody who's hung their washing out on them."},
]

var main: Node
var spots: Array = []            # where each one turned out to lie


func _ready() -> void:
	_scatter.call_deferred()


func _scatter() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	for i in PAGES.size():
		var pg: Dictionary = PAGES[i]
		var at := Vector3.ZERO
		for isl in main.islands:
			if isl.name != pg.isle:
				continue
			# Where it was meant to be, or as near as there's clear level ground.
			for k in 260:
				var a := k * 2.39996
				var q: Vector2 = pg.at + Vector2(cos(a), sin(a)) * 0.42 * sqrt(float(k))
				var top := Vector3(isl.pos.x + q.x, 16.0, isl.pos.z + q.y)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 18.0, 1))
				if hit.is_empty() or hit.position.y < 0.7 or hit.position.y > 4.2 or hit.normal.y < 0.86:
					continue
				if hit.collider.get_parent() == main.places:
					continue      # not on anybody's roof
				var near := PhysicsShapeQueryParameters3D.new()
				var ball := SphereShape3D.new()
				ball.radius = 0.55
				near.shape = ball
				near.transform.origin = hit.position + Vector3.UP * 0.85
				near.collision_mask = 1
				if space.intersect_shape(near, 1).is_empty():
					at = hit.position
					break
		spots.append(at)
		if at != Vector3.ZERO and not main.pages.has(i):
			var p: Node3D = main.spawn_pickup("page", 1, at + Vector3(0, 0.75, 0))
			p.tag = str(i)


func found(i: int) -> void:
	if main.pages.has(i):
		return
	main.pages.append(i)
	main.play_sfx("win")
	var n: int = main.pages.size()
	var pg: Dictionary = PAGES[i]
	main.save_game()
	var said := ["DAY %d.\n%s" % [pg.day, pg.text]]
	if n == 1:
		said.append("(It's been torn out of a book. There'll be more of them about. They're in the pause menu, under Daybook.)")
	elif n == PAGES.size():
		said.append("(That's the last one. Professor Nib, on Ruin Isle, ought to see these.)")
	main.open_dialog.call_deferred("The First Daybook  (%d of %d)" % [n, PAGES.size()], said)


func done() -> bool:
	return main.pages.size() >= PAGES.size()


func to_quill() -> bool:
	## Nib gets first look. True if he had something to say about it.
	if not done() or main.has_boots:
		return false
	main.has_boots = true
	main.play_sfx("win")
	main.hud.flash(Color(0.8, 0.95, 1.0, 0.7), 0.9)
	main.save_game()
	main.open_dialog("Professor Nib", ["You've found... no. All TWELVE? Sit down. I'll sit down. One of us should sit down.",
		"...", "A shed. Redsail Isles and Holdings. Four hundred leases, an Admiral, all those little TABLES. And what they've actually got is a SHED.",
		"Somebody's crossed out \"shed\", you see. And then they've crossed out \"one\".",
		"And the Squall King. All that lightning, all that fuss. He's got a gear on his head because somebody was KIND to him.",
		"Hang on to those. The day you meet anybody from their legal department, read them page twelve. Read it slowly. I'd give a great deal to be there.",
		"I've had the cover of this for thirty years, you know. These were wrapped up in it. I took them for bookends.",
		"(The GALE BOOTS are yours. Jump again in the air, and something underneath you gives you a leg up.)"])
	return true
