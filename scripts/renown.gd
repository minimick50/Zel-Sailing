extends Node
## The Captain's Papers: renown earned for what you do, ranks, the knots you can
## tie in three ropes, and medals. Everything is read off the voyage itself, so
## an old save gets credit for what's already been done.

const RANKS := ["Stowaway", "Deckhand", "Able Hand", "Rope Hand", "Topman", "Bosun's Mate", "Bosun", "Gunner", "Second Mate", "First Mate", "Sailing Master", "Captain", "Commodore", "Storm Warden", "Terror of the Tide", "Legend of the Isles"]
const ROPES := ["blade", "powder", "sea"]
const ROPE_NAMES := {"blade": "Blade", "powder": "Powder", "sea": "Sea"}
# Tied in order from the top of each rope.
const KNOTS := {
	"blade": [
		["heels", "Quick Heels", "You roll a fifth further."],
		["arm", "Long Arm", "Your sword reaches half a stride further."],
		["riposte", "Riposte", "Block a blow, and your next cut within two seconds does double."],
		["whirl", "Head Start", "The running cut winds up in half the time."],
		["breath", "Second Breath", "Catch somebody with their arm up and you get a bar of health back, once every ten seconds."],
	],
	"powder": [
		["hands", "Quick Hands", "Every gun reloads a fifth faster."],
		["pockets", "Deep Pockets", "Carry five more bombs, and foes drop them more often."],
		["eye", "Steady Eye", "Shots that travel twelve paces or more hit harder."],
		["fuse", "Big Bang", "Bombs blast a third wider."],
		["word", "Last Word", "Your first shot after a roll does double."],
	],
	"sea": [
		["salt", "Old Salt", "Your boat sails six percent faster."],
		["timbers", "Sound Timbers", "Holes leak a third slower."],
		["drill", "Gun Drill", "The boat's cannon and broadside reload a fifth faster."],
		["storm", "Storm Rider", "Lightning at sea can't hole you, and squalls push you harder."],
		["comber", "Beachcomber", "Doubloons you pick up are worth a quarter more."],
	],
}
const WORTH := {
	"won": [40, "isle won back"], "chests": [8, "treasure chest"], "isles": [10, "new isle"], "washing": [5, "piece of washing"], "bottles": [5, "letter"],
	"salvage": [8, "sunken treasure"], "fish": [6, "new fish"], "game": [15, "big fish"], "castaways": [15, "castaway"], "cargo": [12, "cargo run"],
	"caches": [12, "buried cache"], "sloops": [8, "ship sunk"], "wanted": [25, "wanted captain"], "boarded": [20, "ship boarded"], "flags": [20, "squadron seen off"],
	"crew": [15, "new hand"], "bosses": [50, "great foe"], "stairs": [6, "new floor"], "hunts": [15, "hunt"], "grudges": [15, "grudge settled"], "forged": [12, "piece of smithing"], "recipes": [10, "new recipe"], "favours": [15, "favour"], "pages": [10, "torn page"], "built": [12, "thing built"], "cups": [20, "course won"], "tows": [20, "thing moved"], "managers": [40, "manager seen off"], "foes": [2, ""], "medals": [15, ""],
}
# id, name, how. The test for each is in _earned().
const MEDALS := [
	["toe", "Ow, My Foot", "Beat your first foe."],
	["hundred", "A Hundred Sore Heads", "Beat a hundred foes."],
	["five", "Five Hundred, and Counting", "Beat five hundred foes."],
	["shove", "Overboard", "Put twenty Redsails in the sea."],
	["wall", "No, Thank You", "Block twenty-five blows."],
	["reflect", "Return to Sender", "Knock five shots back where they came from."],
	["isle", "Notice Served", "Win back an isle that isn't your own."],
	["ways", "By Any Means", "Win isles back all four ways."],
	["planner", "Town Planning", "Build something on eight isles."],
	["mayor", "One of Everything", "Build all sixteen."],
	["office", "Middle Management", "See off all four Regional Managers."],
	["mover", "Mind the Paintwork", "Move all eight things that wanted moving."],
	["rent", "Return to Tenant", "Give the rent back three times."],
	["gang", "Bring a Friend", "Win a fight at sea with company."],
	["starve", "Let Them Eat Nothing", "Sink ten Redsail suppers."],
	["moan", "Strongly Worded", "Make ten complaints."],
	["king", "Fine Weather", "Beat the Squall King."],
	["cellar", "Below Stairs", "Clear out all three of the Redsails' strongholds."],
	["serpent", "It Was This Big", "Beat the Tidecoil."],
	["ghost", "Rest in Pieces", "Sink the Phantom Ship."],
	["cold", "Cold Hands", "Beat the Rime Jarl."],
	["lamp", "Lights On", "Relight Lanternmire and beat Old Gulper."],
	["hat", "Hat Stand", "Own five hats."],
	["armed", "Bristling", "Own every gun."],
	["chart", "Here Be Everything", "Set foot on every named isle."],
	["birds", "Wash Day", "Bring in all the washing."],
	["post", "Second Class Post", "Find all of Pell's letters."],
	["angler", "One of Each", "Fill the fish log."],
	["whopper", "Bigger Boat", "Land all three kinds of big fish."],
	["racer", "Round the Houses", "Win the Ring Race."],
	["ring", "Seven Rounds", "Win the Gauntlet."],
	["dice", "Never Play an Otter", "Win Bo's hat off him."],
	["rescue", "Lost and Found", "Save three castaways."],
	["haulier", "Signed For", "Deliver five cargoes."],
	["crew", "Full House", "Hire all five hands."],
	["sing", "Heave Away", "Land eight hauls in one song."],
	["mercy", "Off You Go", "Let a beaten crew keep their ship."],
	["tide", "Low Tide", "Send Admiral Crake home."],
	["deep", "Evicted", "Beat what lives in the Quiet."],
	["down", "Going Down", "Clear five floors of the Stair."],
	["further", "Still Going Down", "Clear ten floors of the Stair."],
	["bottom", "Rock Bottom", "Clear twenty floors of the Stair."],
	["lens", "Bright Idea", "Light all three crystals at Lenswick."],
	["lodger", "Room for One More", "See the Redsails off the Lodger."],
	["cup", "The Gale Cup", "Come first on every course in the Regatta."],
	["bell", "Ask Not for Whom", "Settle all four scores at the Grudge Bell."],
	["heights", "Head for Heights", "Put a stone on every cairn."],
	["falls", "Terminal Velocity", "Get gold for falling off all eight hills."],
	["trials", "All Comers", "Get a medal at every one of the Seaward Trials."],
	["trialgold", "They Did Look", "Get gold at every one of the Seaward Trials."],
	["judge", "Overruled", "Be judged, and disagree."],
	["goats", "Herd Instinct", "Bring all six of Ishbel's goats home."],
	["camps", "Camp Followers", "Have every Redsail camp yours at the same time."],
	["rent", "Paid in Full", "See off Rent Day with all six goats."],
	["laird", "Tenancy Dispute", "Make the Laird sit down."],
	["kid", "Got Your Goat", "Be chosen by one."],
	["kites", "Dear Sky", "Bring in every one of Ott's kites."],
	["ham", "Exit, Pursued by a Goat", "Get five roses for five different plays at Driftmarket."],
	["mole", "Exit Interview", "Have the Undermanager let go."],
	["loft", "Down to Earth", "Talk Air Commodore Loft down."],
	["flak", "Under the Radar", "Get aboard the Overhang without being hit once by her guns."],
	["friends", "On First Name Terms", "Get to know thirty of the Isles' animals."],
	["benches", "Took the Weight Off", "Sit on every bench in the Isles."],
	["encore", "Seen It Before", "Watch something over again in a picture box."],
	["nosy", "Curtain Twitcher", "Have a nose at forty things in other people's houses."],
	["homes", "Open House", "Be given a housewarming present by everybody."],
	["darts", "Mind the Wall", "Beat One-Eyed Jem at darts."],
	["book", "Not Past My Knees", "Fill in every page of Nettie's book."],
	["marbles", "All There", "Find all of Nettie's marbles."],
	["raid", "Finders Keepers", "See off three raids on the Overhang."],
	["moth", "Meet Flame", "Beat Mothilda, up in the Attic."],
	["lost", "Somewhere Safe", "Give everybody back what they'd lost."],
	["kegs", "Everything Must Go", "Shoot every keg on the way down Muckle's Mine in one ride."],
	["podium", "First Loser", "Finish second in a race. Somebody has to."],
	["snap", "Say Cheese", "Take five pictures."],
	["plot", "Location, Location", "Put up everything there is to put up on the Plot."],
	["story", "Sorry About the Toad", "Find every page of the Windsmiths' daybook."],
	["many", "Hands to Yourself", "Beat Old Many."],
	["shift", "Clocking Off", "Shut down the Underforge."],
	["papers", "Wanted: Everybody", "Take down eight hunt papers."],
	["board", "Well. Now What.", "Take down every paper on the hunt board."],
	["grudge", "Nothing Personal", "Settle five grudges in Marlo's ring."],
	["smith", "Regular Customer", "Have Ma Clinker better your gear six times."],
	["best", "Nothing Left to Sharpen", "Take a blade and a coat as far as they'll go."],
	["signal", "What Was That Noise", "Fly three storm signals."],
	["supper", "Something Smells Good", "Cook five different meals."],
	["kind", "Ask Me Another", "Do five favours."],
	["saint", "Good Neighbour", "Do every favour there is."],
	["cook", "My Compliments", "Cook everything there is to cook."],
]

var main: Node
var points := 0
var tied: Array = []
var medals: Array = []
var counts := {}
var seen := {}
var tick := 0.0
var riposte := 0.0
var word := 0.0
var breath := 0.0
var fresh := true


static func need(rank: int) -> int:
	## Renown to go from this rank to the next.
	return 40 + 14 * rank


func rank() -> int:
	var left := points
	var r := 0
	while r < RANKS.size() - 1 and left >= need(r):
		left -= need(r)
		r += 1
	return r


func into_rank() -> int:
	var left := points
	for r in rank():
		left -= need(r)
	return left


func spare() -> int:
	return rank() - tied.size()


func has(id: String) -> bool:
	return tied.has(id)


func can_tie(rope: String, i: int) -> bool:
	return spare() > 0 and not has(KNOTS[rope][i][0]) and (i == 0 or has(KNOTS[rope][i - 1][0]))


func tie(rope: String, i: int) -> bool:
	if not can_tie(rope, i):
		return false
	tied.append(KNOTS[rope][i][0])
	return true


func count(what: String, n := 1) -> void:
	counts[what] = int(counts.get(what, 0)) + n


func best(what: String, n: int) -> void:
	counts[what] = maxi(int(counts.get(what, 0)), n)


func _tally() -> Dictionary:
	var m := main
	var bosses := 0
	for b in [m.cave_cleared, m.vault_cleared, m.hold_cleared, m.sky_cleared, m.jarl_beaten, m.gulper_beaten, m.shipback_beaten, m.tide_slain, m.phantom_sunk, m.flagship_beaten, m.boss_defeated, m.lease.beaten, m.quiet_beaten, m.forge_beaten, m.many_beaten]:
		bosses += 1 if b else 0
	return {"won": m.lease.count() + m.lease.lost_ever, "chests": m.opened_chests.size(), "isles": m.visited.size(), "washing": m.washing.size(), "bottles": m.bottles.size(), "salvage": m.salvaged.size(),
		"fish": m.fish_log.size(), "game": m.game_best.size(), "castaways": m.castaways_saved, "cargo": m.voyages_done, "caches": m.caches_dug, "sloops": m.sloops_sunk,
		"wanted": m.wanted_done.size(), "boarded": m.boardings, "flags": int(counts.get("seen_off", 0)), "crew": m.crew.hired.size(), "bosses": bosses, "stairs": m.stair.best, "hunts": m.hunts.total, "grudges": int(counts.get("grudges", 0)), "forged": _forged(), "recipes": m.galley.cooked.size(), "favours": m.favours.done.size(), "pages": m.pages.size(), "cups": m.regatta.wins() if m.regatta != null else 0, "built": (m.homestead.built.size() if m.homestead != null else 0) + (m.works.count() if m.works != null else 0), "tows": m.towage.done.size() if m.towage != null else 0, "managers": m.managers.done.size() if m.managers != null else 0, "foes": int(counts.get("foes", 0)), "medals": medals.size()}


func _forged() -> int:
	return main.might.grades.values().reduce(func(a, b): return int(a) + int(b), 0)


func _earned(id: String) -> bool:
	var m := main
	var c := func(k: String) -> int: return int(counts.get(k, 0))
	match id:
		"toe": return c.call("foes") >= 1
		"hundred": return c.call("foes") >= 100
		"five": return c.call("foes") >= 500
		"shove": return c.call("overboard") >= 20
		"wall": return c.call("block") >= 25
		"reflect": return c.call("reflect") >= 5
		"isle": return m.lease.abroad() >= 1
		"ways": return ["fought", "starved", "bought", "locals"].all(func(w): return m.lease.mine.values().has(w)) or c.call("ways") >= 1
		"office": return m.managers != null and m.managers.done.size() >= m.managers.LIST.size()
		"mover": return m.towage != null and m.towage.done.size() >= m.towage.LIST.size()
		"rent": return c.call("rent_back") >= 3
		"gang": return c.call("together") >= 1
		"planner": return m.works != null and m.works.count() >= 8
		"mayor": return m.works != null and m.works.count() >= m.works.LIST.size()
		"starve": return c.call("suppers") >= 10
		"moan": return c.call("complaints") >= 10
		"king": return m.boss_defeated
		"cellar": return m.cave_cleared and m.vault_cleared and m.hold_cleared
		"serpent": return m.tide_slain
		"ghost": return m.phantom_sunk
		"cold": return m.jarl_beaten
		"lamp": return m.gulper_beaten
		"hat": return m.hats_owned.size() >= 5
		"armed": return m.weapons.owned.size() >= m.weapons.ORDER.size()
		"chart": return m.CHART_ISLES.all(func(n): return m.visited.has(n))
		"birds": return m.washing.size() >= m.WASHING.size()
		"post": return m.bottles.size() >= m.BOTTLES_TOTAL
		"angler": return m.fish_log.size() >= m.FishingScript.ORDER.size()
		"whopper": return m.game_best.size() >= 3
		"racer": return m.race_won
		"ring": return m.gauntlet_won
		"dice": return m.hats_owned.has("Bo's Bowler")
		"rescue": return m.castaways_saved >= 3
		"haulier": return m.voyages_done >= 5
		"crew": return m.crew.hired.size() >= m.crew.ORDER.size()
		"sing": return c.call("song") >= 8
		"mercy": return m.spared >= 1
		"tide": return m.lease.beaten
		"deep": return m.quiet_beaten
		"down": return m.stair.best >= 5
		"further": return m.stair.best >= 10
		"bottom": return m.stair.best >= 20
		"lens": return m.lens_lit.size() >= 3
		"lodger": return m.lodger != null and m.lodger.saved
		"cup": return m.regatta != null and m.regatta.won_all()
		"bell": return m.bell != null and m.bell.settled() >= 4
		"falls": return m.falls != null and m.falls.golds() >= m.FallsScript.HILLS.size()
		"trials": return m.trials != null and m.trials.won() >= m.TrialsScript.LIST.size()
		"trialgold": return m.trials != null and m.trials.golds() >= m.TrialsScript.LIST.size()
		"judge": return m.judge_beaten
		"goats": return m.mainland != null and m.mainland.home.size() >= 6
		"camps": return m.camps != null and m.camps.mine.size() >= m.CampsScript.LIST.size()
		"rent": return m.mainland != null and m.mainland.rent.best >= 6
		"laird": return m.laird_beaten
		"kid": return m.crumb != null and m.crumb.met
		"mole": return m.mine_beaten
		"loft": return m.loft_beaten
		"benches": return m.benches != null and m.benches.sat.size() >= m.benches.LIST.size()
		"friends": return m.fauna != null and m.fauna.met.size() >= 30
		"encore": return int(counts.get("encores", 0)) > 0
		"nosy": return m.indoors != null and m.indoors.houses.poked.size() >= 40
		"homes": return m.indoors != null and m.indoors.houses.gifts.size() >= m.indoors.houses.PLACES
		"darts": return m.indoors != null and int(m.indoors.houses.st.get("darts", 0)) > 0
		"book": return m.reef != null and m.reef.book.size() >= m.reef.BOOK.size()
		"marbles": return m.reef != null and m.reef.marbles.size() >= 15
		"raid": return m.airship != null and m.airship.raids >= 3
		"moth": return m.moth_beaten
		"lost": return m.attic != null and m.attic.given.size() >= m.attic.LOST.size()
		"flak": return m.airship != null and m.airship.clean
		"kites": return m.balloon != null and m.balloon.got.size() >= m.balloon.KITES.size()
		"ham": return m.theatre != null and m.theatre.full_houses() >= 5
		"kegs": return m.mine_kegs >= m.mine.KEGS.size()
		"heights": return m.heights != null and m.heights.done.size() >= m.HeightsScript.TOPS.size()
		"podium": return m.regatta != null and m.regatta.second
		"snap": return int(counts.get("pictures", 0)) >= 5
		"plot": return m.homestead != null and m.homestead.built.size() >= m.HomesteadScript.PLANS.size()
		"story": return m.daybook != null and m.daybook.done()
		"many": return m.many_beaten
		"shift": return m.forge_beaten
		"papers": return m.hunts.total >= 8
		"board": return m.hunts.total >= m.hunts.LIST.size()
		"grudge": return c.call("grudges") >= 5
		"smith": return _forged() >= 6
		"best": return m.might.grade("blade") >= m.might.MAX_GRADE and m.might.grade("coat") >= m.might.MAX_GRADE
		"signal": return m.might.highest >= 3
		"kind": return m.favours.done.size() >= 5
		"saint": return m.favours.done.size() >= m.favours.LIST.size()
		"supper": return m.galley.cooked.size() >= 5
		"cook": return m.galley.cooked.size() >= m.galley.MENU.size()
	return false


func start() -> void:
	## Called once the world is built. A voyage from before the papers existed is
	## credited in one go, quietly.
	var now := _tally()
	if fresh and now.values().any(func(v): return v > 0):
		for md in MEDALS:
			if not medals.has(md[0]) and _earned(md[0]):
				medals.append(md[0])
		now = _tally()
		for k in now:
			points += int(now[k]) * int(WORTH[k][0])
	seen = now
	fresh = false


func _process(delta: float) -> void:
	riposte = maxf(riposte - delta, 0.0)
	word = maxf(word - delta, 0.0)
	breath = maxf(breath - delta, 0.0)
	tick -= delta
	if tick > 0.0 or main.state == "title" or seen.is_empty():
		return
	tick = 0.4
	review()


func review() -> void:
	## Compares the voyage with a moment ago and pays out for anything new.
	var was := rank()
	for md in MEDALS:
		if not medals.has(md[0]) and _earned(md[0]):
			medals.append(md[0])
			main.hud.toast("Medal: %s" % md[1], "quest", 5.5)
			main.play_sfx("chime")
	var now := _tally()
	for k in now:
		var more: int = int(now[k]) - int(seen.get(k, 0))
		if more > 0:
			points += more * int(WORTH[k][0])
	seen = now
	var r := rank()
	if r > was:
		main.play_sfx("win")
		main.hud.show_card(RANKS[r], "New rank. You've a knot to tie.", "K")
		main.hud.toast("New rank: %s. Press K to tie a knot." % RANKS[r], "quest", 7.0)


# ------------------------------------------------------------------ what the knots do

func on_block() -> void:
	count("block")
	if has("riposte"):
		riposte = 2.0


func on_roll() -> void:
	if has("word"):
		word = 2.5


func on_counter() -> void:
	count("caught")
	if has("breath") and breath <= 0.0 and main.player.health < main.player.max_health:
		breath = 10.0
		main.player.heal(1)
		main.play_sfx("heart")


func blade_mult() -> int:
	if riposte <= 0.0:
		return 1
	riposte = 0.0
	main.play_sfx("chime")
	return 2


func shot_mult() -> int:
	if word <= 0.0:
		return 1
	word = 0.0
	return 2


func pack() -> Dictionary:
	return {"points": points, "tied": tied, "medals": medals, "counts": counts}


func unpack(d: Dictionary) -> void:
	fresh = d.is_empty()
	points = int(d.get("points", 0))
	medals = d.get("medals", [])
	counts = d.get("counts", {})
	tied = []
	for t in d.get("tied", []):
		for rope in ROPES:
			for k in KNOTS[rope]:
				if k[0] == t:
					tied.append(t)
