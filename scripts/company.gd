extends Node3D
## Who's come along. Any isle that's its own again will lend you its boat for an ordinary day out, two
## at a time. They keep up, they shoot at what you're shooting at, they do their one thing if you run
## the signal up, and the rest of the time they shout across at each other.

const Leases = preload("res://scripts/leases.gd")
const Land = preload("res://scripts/land.gd")

const MOST := 2
const AGAIN := 80.0            # seconds before the same signal means anything
const SPOTS := [Vector2(-12, 7), Vector2(12, 10)]
const SAYS := {
	"Home Isle": ["I CAN SEE MY HOUSE", "IS THIS THE SEA?", "I'VE ROWED FURTHER THAN THIS FOR AN ARGUMENT", "MIND MY PAINT"],
	"Breezy Isle": ["SHE'S ONLY LEANING", "THAT'S NOT SMOKE, THAT'S FLOUR", "WE'RE GOING ROUND. IT'S THE MILL", "BUN?"],
	"Stone Isle": ["WE'VE BROUGHT THE HILL", "IT'S HEAVIER THIS WAY", "ANYBODY WANT A ROCK?", "SHE FLOATS! SHE FLOATS"],
	"Gull Rock": ["DON'T LOOK UP", "NINE HUNDRED AND ONE", "THEY'VE HAD MY LUNCH", "THAT ONE'S CALLED GERALD"],
	"Clinker's Rock": ["WHAT?", "WHAT?", "I SAID IT'S A NICE DAY", "WHO TURNED THE KETTLE OFF?"],
	"Ruin Isle": ["IT SAYS HERE THIS IS A LAKE", "I'VE LOST THE LETTER M", "TECHNICALLY WE'RE A LIBRARY", "SHH"],
	"Windspire Islet": ["YOU'RE VERY SMALL", "I CAN SEE THE TOP OF YOUR HEAD", "IS THAT A CLOUD OR AM I LOST?", "DROPPED MY SANDWICH. SORRY"],
	"Hookspire": ["WHO'S PULLING?", "THAT'S A GRANNY KNOT", "I'M TIED TO SOMETHING. I HOPE IT'S US", "HOLD THIS"],
	"Emberwick Isle": ["(It crackles.)", "(It's still on fire.)", "(There's nobody aboard. It waves.)", "(Something goes pop.)"],
	"Brawler's Ring": ["STROKE! ...STROKE! ...NO, THAT'S MY FOOT", "ELEVEN OF US, ONE OAR", "ARE WE FIGHTING YET?", "WE COULD CARRY IT"],
	"Lanternmire": ["WHERE ARE YOU?", "WHERE ARE WE?", "FOLLOW MY VOICE. NOT THAT ONE", "IT'S LOVELY AND DAMP"],
	"Lenswick": ["DON'T STAND THERE", "SOMETHING'S SMOKING", "I CAN SEE EVERYTHING. IT'S MOSTLY SEA", "NOBODY TOUCH THE GLASS"],
	"Wreckers' Reach": ["THIS BIT'S OFF A DIFFERENT BOAT", "SHE'S BEEN SUNK TWICE, SHE KNOWS HOW", "THAT NOISE IS NORMAL", "THAT ONE ISN'T"],
	"The Mainland": ["HE'S EATEN THE ROPE", "SIT DOWN, KEVIN", "HE'S LOOKING AT YOU", "DON'T LOOK BACK AT HIM"],
	"Rimehold": ["THIS IS A WARM DAY", "WHY IS IT NOT SNOWING?", "ROW LIKE YOUR SOUP'S GETTING COLD", "WE SING NOW. NO? NO"],
	"Redsail Fort": ["ELEVEN YEARS I WATCHED THIS SEA", "IT'S BETTER FROM THIS SIDE", "GUNS ARE READY. THEY'RE ALWAYS READY", "IS THAT ONE OF THEIRS? SHAME"],
}

var main: Node
var asked: Array = []          # isles whose boats are out with you
var boats := {}                # isle: the boat
var tired := {}                # isle: how long till it'll do its thing again
var next := 20.0
var said := {}
var told := false
var last := ""


func with(n: String) -> bool:
	return asked.has(n)


func out_now() -> bool:
	return not boats.is_empty()


func ask(n: String) -> void:
	if asked.has(n):
		return
	while asked.size() >= MOST:
		send_home(asked[0], true)
	asked.append(n)
	main.play_sfx("horn")
	main.renown.count("company")
	main.hud.show_message("%s is coming with you: %s.%s" % [main.lease.info(n).ship[0], main.lease.info(n).ship[1], "" if told else "\nIn a fight, T runs their signal up."], 5.0)
	told = true
	main.save_game()


func send_home(n: String, quiet := false) -> void:
	asked.erase(n)
	_gone(n)
	if not quiet:
		main.hud.show_message("%s has gone home for tea." % main.lease.info(n).ship[0], 3.0)
	main.save_game()


func _gone(n: String) -> void:
	if boats.has(n):
		var f: Variant = boats[n]
		boats.erase(n)
		if is_instance_valid(f):
			main.battle.friends.erase(f)
			f.queue_free()


func wanted() -> bool:
	return main.state in ["play", "dialog", "fish"] and not main.battle.on() and not main.regatta.on() and main.race_state == "" and not main.in_cave


func fighting() -> bool:
	return out_now() and not main.battle.foes().is_empty()


func can_signal() -> bool:
	return main.player.in_boat and fighting() and not main.battle.left().is_empty()


func _process(delta: float) -> void:
	if main.state == "title" or main.boat == null or main.battle == null:
		return
	for n in tired.keys():
		tired[n] -= delta
		if tired[n] <= 0.0:
			tired.erase(n)
			main.battle.called.erase(n)
	for n in asked.duplicate():
		if not main.lease.ours(n):
			main.hud.toast("%s has had to turn round. They're back on %s." % [main.lease.info(n).ship[0], n], "c_foe", 5.0)
			asked.erase(n)
			_gone(n)
	if not wanted():
		for n in boats.keys():
			_gone(n)
		return
	var b: Node3D = main.boat
	for i in asked.size():
		var n: String = asked[i]
		var f: Variant = boats.get(n)
		if f != null and not is_instance_valid(f):
			boats.erase(n)
			f = null
		if f == null:
			if main.player.in_boat and not main.scenes.on:
				boats[n] = _launch(n, i)
			continue
		f.spot = SPOTS[i]
		var off := Vector2(f.global_position.x - b.global_position.x, f.global_position.z - b.global_position.z).length()
		if off > 120.0:
			# They took a wrong turning. They'll say it was a short cut.
			f.global_position = _behind(i, 46.0)
			f.heading = b.heading
	if main.state != "play" or boats.is_empty():
		return
	if can_signal() and Input.is_action_just_pressed("warp"):
		main.battle._book()
	for n in main.battle.called:
		if not tired.has(n):
			tired[n] = AGAIN
	next -= delta * (0.35 if fighting() else 1.0)
	if next <= 0.0 and main.player.in_boat:
		next = randf_range(16.0, 34.0)
		_chat()


func _behind(i: int, far: float) -> Vector3:
	var b: Node3D = main.boat
	var fwd: Vector3 = b.forward()
	var at: Vector3 = b.global_position - fwd * far + fwd.cross(Vector3.UP).normalized() * SPOTS[i].x
	return Land.afloat(at, 7.0)


func _launch(n: String, i: int) -> Node3D:
	var f: Node3D = main.battle._come(n, "", i)
	f.spot = SPOTS[i]
	f.global_position = _behind(i, 30.0)
	return f


func _chat() -> void:
	var some: Array = boats.keys().filter(func(n): return is_instance_valid(boats[n]) and boats[n].global_position.distance_to(main.boat.global_position) < 40.0)
	if some.is_empty():
		return
	# Turn about, if there's two of them.
	if some.size() > 1:
		some.erase(last)
	var n: String = some[0]
	last = n
	var k := int(said.get(n, 0))
	said[n] = k + 1
	var f: Node3D = boats[n]
	main.hitmarks.shout(SAYS[n][k % SAYS[n].size()], f.global_position + Vector3.UP * (4.0 + f.lift))
	if some.size() == 1 and asked.size() > 1:
		next = randf_range(2.6, 4.0) if randf() < 0.45 else next


func pack() -> Dictionary:
	return {"asked": asked, "told": told}


func unpack(d: Dictionary) -> void:
	for n in boats.keys():
		_gone(n)
	asked = Array(d.get("asked", [])).map(func(v): return str(v)).filter(func(n): return Leases.ISLES.has(n)).slice(0, MOST)
	told = bool(d.get("told", false))
