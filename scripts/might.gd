extends Node
## How strong you are, how dangerous everything else is, and what a blow comes to
## when the two meet. Danger runs from 1 upward; the main voyage ends at 7. Each
## thing you carry has a grade from 0 to 6: grade 0 is right for danger 1, grade 1
## for danger 2, and so on. A blade two grades short takes twice the swings, and the
## thing you're swinging at hits you harder too.

const Land = preload("res://scripts/land.gd")
const Arms = preload("res://scripts/arms.gd")
const MAX_GRADE := 6
const EDGE := [1.0, 1.45, 2.1, 3.0, 4.3, 6.2, 9.0]           # what a grade adds, and what a danger takes away
const HURT := [1.0, 1.25, 1.6, 2.1, 2.8, 3.7, 5.0]           # how hard each danger hits
const SOAK := [1.0, 0.85, 0.70, 0.56, 0.44, 0.34, 0.27]      # how much of it each coat lets through
const MERCY := [0.6, 1.0, 1.5]                              # the "Blows you take" setting: gentle, fair, cruel
const TRACKS := ["blade", "coat", "powder", "cannon"]
const NAMES := {
	"blade": ["Ship's Cutlass", "Honed Cutlass", "Boarding Cutlass", "Storm-iron Cutlass", "Riptide", "Kingbreaker", "The Last Word"],
	"coat": ["Sailor's Coat", "Quilted Coat", "Boiled Leather", "Mail-lined Coat", "Sharkhide Coat", "Storm-iron Coat", "Leviathan Coat"],
	"powder": ["Coarse Powder", "Corned Powder", "Fine Powder", "Double Fine", "Black Gale", "Thunder Meal", "King's Ransom"],
	"cannon": ["Six-pounder", "Nine-pounder", "Twelve-pounder", "Long Eighteen", "Carronade", "Storm-iron Gun", "Old Thunder"],
}
const SAYS := {
	"blade": "Your sword, and how hard you shove.",
	"coat": "How much of a blow gets through to you.",
	"powder": "Every gun you own, and your bombs.",
	"cannon": "The boat's cannon, broadside and harpoon.",
}
# To reach grade 1, 2, 3 ... : storm iron, doubloons, and great foes you must have beaten first.
const IRON := [2, 3, 5, 7, 9, 12]
const COIN := [40, 90, 160, 260, 380, 520]
const PROOF := [0, 1, 2, 4, 6, 9]

const ISLE_DANGER := {
	"Home Isle": 1, "Breezy Isle": 1, "Stone Isle": 1, "Clinker's Rock": 1, "Driftmarket": 1, "Gull Rock": 2, "Ruin Isle": 2, "Brawler's Ring": 2,
	"Windspire Islet": 3, "Hookspire": 3, "Emberwick Isle": 3, "Redsail Fort": 3, "The Kettle": 3, "Wreckers' Reach": 4, "Lanternmire": 4, "Lenswick": 4, "The Mainland": 3, "The Plot": 1, "The Lodger": 1,
	"Rimehold": 5, "Wolf Skerry": 5, "The Calving": 5, "Storm Isle": 6,
}
const SHIPS := {"ghostship": 3, "flaggun": 4, "tidecoil": 4, "shipback": 5}     # the rest go by how far you've come

# id: [the flag on main, name, danger, where to find it, what to call the place, is it one to go looking for]
const GREAT := {
	"mother": ["cave_cleared", "The Bogtoad Mother", 2, Vector3(-110, 0, -40), "the Counting House, under Stone Isle", true],
	"ironshell": ["vault_cleared", "The Ironshell", 3, Vector3(25, 0, 140), "the Records Office, under Ruin Isle", true],
	"barnacle": ["hold_cleared", "The Barnacle King", 3, Vector3(225, 0, 45), "the Impound, under Hookspire", true],
	"phantom": ["phantom_sunk", "The Phantom Ship", 3, null, "open water on a dark night", true],
	"redmane": ["flagship_beaten", "Captain Redmane", 4, Vector3(240, 0, -115), "the Crimson Maw, east of Redsail Fort", true],
	"hawk": ["sky_cleared", "The Thunderhawk", 4, Vector3(-60, 0, 150), "the Sky Temple, over Windspire", true],
	"gulper": ["gulper_beaten", "Old Gulper", 4, Vector3(-244, 0, -78), "the pool at Lanternmire", true],
	"coil": ["tide_slain", "The Tidecoil", 4, Vector3(-150, 0, -165), "the Coilwater", true],
	"shipback": ["shipback_beaten", "Old Shipback", 5, Vector3(258, 0, -222), "the wreck in the far north-east", true],
	"jarl": ["jarl_beaten", "The Rime Jarl", 5, Vector3(-95, 0, -305), "the barrow at Rimehold", true],
	"sexton": ["quiet_beaten", "The Sexton", 5, Vector3(-218, 0, -152), "the Quiet, under the Kettle", true],
	"foreman": ["forge_beaten", "The Foreman", 5, Vector3(-205, 0, 35), "the Underforge, beneath Emberwick", true],
	"mothilda": ["moth_beaten", "Mothilda", 5, Vector3(-95, 0, -115), "the Attic, a long way up, north-west of home", true],
	"laird": ["laird_beaten", "The Laird", 5, Vector3(-205, 0, 292), "the ring of stones on the Mainland, south-west past Windspire", true],
	"undermanager": ["mine_beaten", "The Undermanager", 6, Vector3(-266, 0, 273), "Muckle's Mine, under the tor on the Mainland", true],
	"loft": ["loft_beaten", "Air Commodore Loft", 6, Vector3(126, 0, 6), "the Overhang, a Redsail airship, a long way up and out east", true],
	"many": ["many_beaten", "Old Many", 6, Vector3(-60, 0, 236), "the Long Dark, far to the south", true],
	"adjudicator": ["judge_beaten", "The Adjudicator", 7, Vector3(20, 0, 280), "the last line on any of the sixteen trial stones", false],
	"king": ["boss_defeated", "The Squall King", 6, Vector3(0, 0, -215), "Storm Isle, in the middle of the weather", true],
	"crake": ["crake_beaten", "Admiral Crake", 7, Vector3(320, 0, 300), "the Red Meridian", false],
}
# Even in matching gear, the common run of foes takes a bit more putting down further out.
const HARDY := ["spinejack", "burrowmaw", "hushlight", "powdermonkey", "enemy", "crab", "shellback", "mossguard", "pirate", "musketeer", "rimewolf", "apprentice", "jackdaw", "lateshift", "snowman", "drummer"]

# The way in, where that isn't the middle of the isle.
const DOORS := {"mother": Vector3(-108.5, 1.85, -31.4)}

var main: Node
var grades := {"blade": 0, "coat": 0, "powder": 0, "cannon": 0}
var iron := 0
var paid: Array = []           # great foes whose iron you've had
var highest := 0               # the most signals ever flown
var raised := 0                # storm signals flying: each puts the danger up by one everywhere
var in_line := {}              # who's having a go at you: [since when, and till when if they don't get on with it]
var breather := 0.0
var lessons: Array = []        # things only worth saying once
var arms: Array = ["Cutlass"]  # what you can swing
var arm := "Cutlass"
var landing := ""                # what sort of blow is landing right now
var weight := 1.0              # how heavy the thing landing a blow is; an axe sets this
var carry := 0.0
var tick := 0.0
var warn := 0.0
var here := 1                  # the danger where you are standing, for the corner of the screen
var warned := []
var clink_t := 0.0
var met := 1                   # the danger of whatever last hit you


func told(what: String) -> bool:
	## True the first time only.
	if lessons.has(what):
		return false
	lessons.append(what)
	return true


# ---------------------------------------------------------------- what you carry

func grade(track: String) -> int:
	## Marlo's Gale Blade is worth a grade on its own.
	return mini(int(grades[track]) + (1 if track == "blade" and main.sword_level > 0 else 0), MAX_GRADE)


func title(track: String, g := -1) -> String:
	return NAMES[track][clampi(grade(track) if g < 0 else g, 0, MAX_GRADE)]


func ready_for() -> int:
	## The danger you can meet as an equal: your blade and your coat, whichever is worse.
	return mini(grade("blade"), grade("coat")) + 1


func price(track: String) -> Dictionary:
	var g := int(grades[track])
	if grade(track) >= MAX_GRADE:
		return {}
	return {"grade": grade(track) + 1, "iron": IRON[g], "coin": int(COIN[g] * (0.75 if main.lease.ours("Clinker's Rock") else 1.0)), "proof": PROOF[g]}


func forge(track: String) -> bool:
	var p := price(track)
	if p.is_empty() or iron < p.iron or main.glass < p.coin or beaten() < p.proof:
		return false
	iron -= p.iron
	main.glass -= p.coin
	grades[track] = int(grades[track]) + 1
	dress()
	main.save_game()
	return true


func give_arm(id: String) -> void:
	if arms.has(id):
		return
	arms.append(id)
	take_up(id)
	main.play_sfx("win")
	main.hud.show_card(id, Arms.of(id).what)
	main.hud.toast("Press R on foot to change what you're swinging. Ma Clinker's work counts for all of them.", "g_blade", 9.0)
	main.save_game()


func take_up(id: String) -> void:
	arm = id
	main.player.set_arm(id)


func next_arm() -> void:
	if arms.size() < 2:
		return
	var i := arms.find(arm)
	take_up(arms[(i + 1) % arms.size()])
	main.play_sfx("tick")
	main.hud.show_message("%s.  %s" % [arm, Arms.of(arm).what], 2.4)


func dress() -> void:
	if main.player:
		main.player.set_arm(arm)
		main.player.set_blade(grade("blade"))
		main.player.set_coat(grade("coat"))


func earn(n: int, why := "") -> void:
	if n <= 0:
		return
	iron += n
	main.play_sfx("chime")
	main.hud.toast("+%d storm iron%s" % [n, "" if why == "" else "  -  " + why], "iron", 5.0)
	if told("iron"):
		main.hud.toast("A smith could make something of that. Look for Clinker's Rock, west of home.", "quest", 9.0)


# ---------------------------------------------------------------- how bad it is out there

func step(b: CharacterBody3D) -> void:
	## move_and_slide, for somebody who's as likely as not stood still. Being pushed against the floor sixty times a second in
	## case you've moved costs more than thinking does, and there can be thirty of them about, so if they've not, it's a tenth.
	var v := b.velocity
	if v.y <= 0.0 and v.x * v.x + v.z * v.z < 0.0004 and b.is_on_floor() and (Engine.get_physics_frames() + b.get_instance_id()) % 6 != 0:
		b.velocity = Vector3.ZERO
		return
	b.move_and_slide()


func my_turn(foe: Node3D) -> bool:
	## On the soft isles they don't all come at you at once. Two of them do, or three, and the rest wait to see how it goes.
	var most := base_danger(foe.global_position) + 1
	if most > 3 or raised > 0:
		return true
	var now: float = main.playtime
	if now < breather:
		return false
	for q in in_line.keys():
		if not is_instance_valid(q) or q.dead or in_line[q][1] < now:
			in_line.erase(q)
	if not in_line.has(foe):
		if in_line.size() >= most:
			return false
		in_line[foe] = [now, 0.0]
	elif now - in_line[foe][0] > 4.5:
		in_line.erase(foe)      # stuck behind something. Next.
		return false
	in_line[foe][1] = now + 1.8
	return true


func next(foe: Node3D) -> void:
	## Had his turn, and nobody the worse for it.
	in_line.erase(foe)


func had_a_go(foe: Node3D) -> void:
	## Landed one, or got clouted. Somebody else's turn, when you've got your breath.
	in_line.erase(foe)
	breather = main.playtime + maxf(2.2 - 0.6 * base_danger(foe.global_position), 0.0)


func danger_at(pos: Vector3) -> int:
	return base_danger(pos) + raised


func base_danger(pos: Vector3) -> int:
	if pos.y > 200.0 and main.indoors != null and main.indoors.inside != "":
		return 0
	if pos.y > 200.0 and main.reef.inside:
		return main.reef.site.danger
	if pos.y > 200.0:
		for q in [[main.dungeon, 2], [main.vault, 3], [main.get("hold"), 3], [main.stair, -1], [main.get("underforge"), 5], [main.get("mine"), 6]]:
			if q[0] != null and q[0].global_position.distance_to(pos) < (330.0 if q[1] == 6 else 170.0):
				return main.stair.danger() if q[1] < 0 else q[1]
		return 5 if main.quiet != null and main.quiet.inside else 2
	if main.arena != null and main.arena.active and Vector2(pos.x - main.arena.CENTER.x, pos.z - main.arena.CENTER.z).length() < 20.0:
		return main.arena.danger()
	if pos.y > 26.0 and Vector2(pos.x + 60.0, pos.z - 150.0).length() < 130.0:
		return 4
	if pos.y > 74.0 and main.attic != null and main.attic.built and Vector2(pos.x - main.attic.POS.x, pos.z - main.attic.POS.z).length() < 55.0:
		return main.attic.DANGER
	if pos.y > 45.0 and main.airship != null and main.airship.visible and main.airship.global_position.distance_to(pos) < 60.0:
		return main.airship.DANGER
	var best := 16.0
	var found := -1
	for isl in main.islands:
		var d := Vector2(pos.x - isl.pos.x, pos.z - isl.pos.z).length() - Land.reach(isl, pos)
		if d < best:
			best = d
			found = int(ISLE_DANGER.get(isl.name, 1))
	return found if found > 0 else sea_danger()


func sea_danger() -> int:
	## Roaming ships and raiders keep pace with your voyage.
	return clampi(1 + main.lease.abroad() / 3 + beaten() / 4, 1, 5)


func danger_of(foe: Node3D) -> int:
	if foe.has_meta("danger"):
		return int(foe.get_meta("danger")) + raised
	var kind := _kind(foe)
	if SHIPS.has(kind):
		return int(SHIPS[kind]) + raised
	if kind in ["sloop", "raider", "prize", "captain_ship"]:
		return sea_danger() + raised
	var home: Variant = foe.get("home")
	return danger_at(home if home is Vector3 and home != Vector3.ZERO else foe.global_position)


func danger_here() -> int:
	return danger_at(main.player.global_position)


static func _kind(n: Node) -> String:
	return n.get_script().resource_path.get_file().get_basename() if n.get_script() else ""


static func _step(table: Array, i: int) -> float:
	## Past the end of a table it keeps climbing at the same sort of rate.
	return table[i] if i < table.size() else table[-1] * pow(1.35, i - table.size() + 1)


# ---------------------------------------------------------------- blows

func bite(how: String, danger: int) -> float:
	## What part of a blow gets through: 1 when you're a match for it.
	var track := "powder" if how in ["gun", "bomb"] else ("cannon" if how == "cannon" else "blade")
	return clampf(EDGE[grade(track)] / _step(EDGE, danger - 1), 0.05, 3.0)


func _counts(foe: Node3D) -> bool:
	return foe.is_in_group("enemies") or foe.has_meta("danger") or SHIPS.has(_kind(foe)) or _kind(foe) in ["sloop", "raider", "prize", "captain_ship"]


func strike(foe: Node3D, dir: Vector3, base: float, how := "cut") -> void:
	## Every blow you, your crew or your ship lands comes through here.
	if not _counts(foe):
		foe.hit(dir, maxi(int(round(base)), 1))
		return
	var danger := danger_of(foe)
	landing = how
	main.last_struck = foe
	main.struck_t = 3.5
	if not foe.has_meta("hale"):
		foe.set_meta("hale", true)
		if danger > 1 and _kind(foe) in HARDY and not foe.has_meta("hunt") and not foe.has_node("Guard"):
			foe.health = int(round(foe.health * (1.0 + 0.15 * (danger - 1))))
	var ratio := bite(how, danger)
	var total: float = base * ratio * main.galley.gives("edge" if how in ["cut", "spin", "charged", "shove", "boom"] else "powder" if how in ["gun", "bomb"] else "")
	if how == "gun" and main.has_rifling:
		total *= 1.25
	var guard := foe.get_node_or_null("Guard")
	if guard != null:
		total *= guard.take(how, ratio)
	var traits := foe.get_node_or_null("Traits")
	if traits != null:
		total *= traits.take(how)
	total += float(foe.get_meta("chip", 0.0))
	# Shot only counts against a hull in whole balls.
	var unit := 3 if how == "cannon" else 1
	var whole := maxi(int(floor(total / unit + 0.501)), 0) * unit     # to the nearest; what's over or under goes on the next blow
	foe.set_meta("chip", total - whole)
	if whole <= 0:
		_clink(foe, danger, how)
		return
	var had: Variant = foe.get("health")
	if how == "shove" and foe.has_method("caught"):
		foe.caught(dir, whole)
	else:
		foe.hit(dir, whole)
	if had != null and is_instance_valid(foe) and int(foe.health) < int(had):
		main.hitmarks.number(int(had) - int(foe.health), _head(foe), ratio, guard != null and guard.open > 0.0)
	if is_instance_valid(foe) and foe.get("dead") == true:
		main.galley.butcher(foe)
	if ratio < 0.55:
		_warn(danger, how)


func _head(foe: Node3D) -> Vector3:
	var sz: float = foe.size if "size" in foe else 1.0
	return foe.global_position + Vector3.UP * (float(foe.get_meta("hit_offset", 0.6 * sz)) + 0.5 * sz + 0.3)


func _clink(foe: Node3D, danger: int, how: String) -> void:
	if clink_t <= 0.0:
		clink_t = 0.12
		main.play_sfx("clang")
	main.spawn_burst(_head(foe) - Vector3.UP * 0.4, Color(0.72, 0.72, 0.76), 5, 0.07)
	main.hitmarks.clink(_head(foe))
	_warn(danger, how)


func _warn(danger: int, how: String) -> void:
	if warn > 0.0:
		return
	var track := "powder" if how in ["gun", "bomb"] else ("cannon" if how == "cannon" else "blade")
	if bite(how, danger) >= 0.72:
		return
	warn = 24.0
	main.hud.toast("That barely marked it. It's danger %d, and your %s is good for %d." % [danger, title(track), grade(track) + 1], "flag", 6.0)


func soak(amount: int, from_dir := Vector3.FORWARD) -> int:
	## What a blow costs you, once your coat has had its say. Never your last from full health.
	if from_dir == Vector3.ZERO:
		return amount     # falling, drowning: no coat helps with that
	var danger := danger_here()
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.global_position.distance_to(main.player.global_position) < (24.0 if e.has_node("Guard") else 6.0):
			danger = maxi(danger, danger_of(e))
	met = danger
	var total: float = amount * _step(HURT, danger - 1) * SOAK[grade("coat")] * MERCY[clampi(int(main.settings.get("toughness", 1.0)), 0, 2)] * main.galley.gives("soak") * (0.9 if main.lease.ours("Rimehold") else 1.0) + carry
	var whole := maxi(int(floor(total + 0.001)), 1)
	carry = clampf(total - whole, 0.0, 0.99)
	return mini(whole, maxi(int(ceil(main.player.max_health * 0.6)), 2))


# ---------------------------------------------------------------- great foes

func has_beaten(id: String) -> bool:
	if id == "crake":
		return main.lease.beaten
	return bool(main.get(GREAT[id][0]))


func beaten() -> int:
	return GREAT.keys().filter(has_beaten).size()


func next_rung() -> Dictionary:
	## What there is between you and being fitted out for one danger more: say (short), why (somebody telling you), and
	## at and to, for the arrow. Nothing, if there's no more to be had.
	var track := "blade" if grade("blade") <= grade("coat") else "coat"
	var p := price(track)
	if p.is_empty():
		return {}
	var thing := title(track, p.grade)
	thing = "coat of Boiled Leather" if thing == "Boiled Leather" else thing
	thing = thing if thing.begins_with("The ") or not thing.contains(" ") else "a " + thing
	var ma: Vector3 = main.smithy.POS + Vector3(0, 1.85, 0)
	if beaten() < p.proof:
		var best := ""
		for k in GREAT:
			if GREAT[k][5] and GREAT[k][3] != null and not has_beaten(k) and (best == "" or GREAT[k][2] < GREAT[best][2]):
				best = k
		if best == "":
			return {}
		var who: Array = GREAT[best]
		var place: String = who[4]
		return {"say": "Get tougher: beat %s, %s" % [str(who[1]).replace("The ", "the "), place.get_slice(", ", place.count(", "))],
			"why": "Ma Clinker won't make you anything better till you've beaten something DREADFUL. The fire wants it, she says. There's %s, in %s. That's dreadful." % [str(who[1]).replace("The ", "the "), place],
			"at": DOORS.get(best, who[3]), "to": place.get_slice(", ", 0)}
	if iron < p.iron:
		return {"say": "Get tougher: %d more storm iron, off the hunt board" % (p.iron - iron), "at": ma, "to": "the hunt board",
			"why": "Ma Clinker wants %d more storm iron for %s. The hunt board outside hers pays in it, and so does every isle you win." % [p.iron - iron, thing]}
	if main.glass < p.coin:
		return {"say": "Get tougher: Ma Clinker wants %d doubloons for %s" % [p.coin, thing], "at": ma, "to": "Ma Clinker",
			"why": "Ma Clinker'd do you %s for %d doubloons, and you've got %d. There's always cargo wants carrying." % [thing, p.coin, main.glass]}
	return {"say": "Get tougher: Ma Clinker can make you %s" % thing, "at": ma, "to": "Ma Clinker", "why": "Ma Clinker's got the fire hot, and you've got the iron. She could make you %s this minute." % thing}


func _fish_out() -> void:
	## A great foe that's gone over the edge climbs back up again. Nobody wins by losing one.
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e is CharacterBody3D or e.get("dead") == true or not main.entrance.great(_kind(e)):
			continue
		if e.is_on_floor():
			e.set_meta("stood", e.global_position)
		elif e.has_meta("stood"):
			var at: Vector3 = e.get_meta("stood")
			if e.global_position.y > at.y - 8.0:
				continue
			var mid: Variant = e.get("home")
			if mid != null and mid != Vector3.ZERO:
				at += ((mid - at) * Vector3(1, 0, 1)).limit_length(3.0)
			e.global_position = at + Vector3.UP * 1.2
			e.velocity = Vector3.ZERO
			main.play_sfx("splash")
			main.spawn_burst(at + Vector3.UP, Color(0.9, 0.97, 1.0), 50, 0.4)


func _process(delta: float) -> void:
	warn = maxf(warn - delta, 0.0)
	clink_t = maxf(clink_t - delta, 0.0)
	tick -= delta
	if tick > 0.0 or main.state == "title":
		return
	tick = 0.5
	_fish_out()
	here = 0 if main.player.in_boat else danger_here()
	if here > ready_for() and main.state == "play":
		var at := "%d:%d" % [here, ready_for()]
		if not warned.has(at):
			warned.append(at)
			main.hud.toast("Danger %d here. Your blade and coat are good for %d. Tread carefully." % [here, ready_for()], "flag", 7.0)
	var fresh: Array = []
	var sum := 0
	for k in GREAT:
		if not paid.has(k) and has_beaten(k):
			paid.append(k)
			fresh.append(GREAT[k][1])
			sum += 2 + int(GREAT[k][2])
	if sum > 0:
		earn(sum, fresh[0] if fresh.size() == 1 else "%d great foes" % fresh.size())
		main.save_game()


func signal_up() -> void:
	## One more storm signal on Brine's mast: everything is a danger worse, and pays better.
	raised = mini(raised + 1, 3)
	var fresh := raised > highest
	highest = maxi(highest, raised)
	if fresh:
		main.hunts.wipe()
	warned.clear()
	main.play_sfx("thunder")
	main.shake_camera(0.5)
	main.hud.show_card("Storm Signal %d" % raised, "Everything out there just got worse.", "All danger +%d" % raised)
	if fresh:
		main.hud.toast("The hunt board on Clinker's Rock has filled up again. Papers pay %d more storm iron each." % (2 * raised), "c_hunt", 8.0)
	main.save_game()


func signal_down() -> void:
	raised = maxi(raised - 1, 0)
	warned.clear()
	main.play_sfx("tick")
	main.hud.show_message("Brine takes one down. %s" % ("Fine weather." if raised == 0 else "%d still flying." % raised), 2.6)
	main.save_game()


func pack() -> Dictionary:
	return {"grades": grades, "iron": iron, "paid": paid, "raised": raised, "highest": highest, "lessons": lessons, "arms": arms, "arm": arm}


func unpack(d: Dictionary) -> void:
	var g: Dictionary = d.get("grades", {})
	for k in TRACKS:
		grades[k] = clampi(int(g.get(k, 0)), 0, MAX_GRADE)
	iron = int(d.get("iron", 0))
	paid = d.get("paid", [])
	raised = clampi(int(d.get("raised", 0)), 0, 3)
	highest = clampi(int(d.get("highest", raised)), raised, 3)
	lessons = d.get("lessons", [])
	arms = Array(d.get("arms", ["Cutlass"])).filter(func(id): return Arms.ARMS.has(id))
	if not arms.has("Cutlass"):
		arms.push_front("Cutlass")
	arm = str(d.get("arm", "Cutlass"))
	if not arms.has(arm):
		arm = "Cutlass"
