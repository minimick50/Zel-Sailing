extends RefCounted
## What Redsail Isles & Holdings has written down about each isle: who sits behind the table, how
## many are stood about looking official, what they'd take for it, and what the isle would do for
## you if it were its own again.

const COMPANY := "Redsail Isles & Holdings"
const RED := Color(0.70, 0.15, 0.14)
const CREAM := Color(0.93, 0.86, 0.70)
const TEAL := Color(0.16, 0.42, 0.50)

# danger; men: blades and guns; price (0 isn't for sale); ships: how many suppers it takes; at: where the table goes;
# clerk: name, whose figure, colours; hello: what they say; officer: name and trick; bell: who rings it; locals: who turns out;
# gives: [what it does for you, in a few words]; ship: her name and what she is; signal: what she does in a fight; won: what's said when it's yours.
const ISLES := {
	"Home Isle": {"danger": 1, "men": [2, 0], "price": 60, "ships": 1, "at": [4.2, 9.4], "bell": "Captain Brine", "locals": ["brine", "pell", "ollie"],
		"clerk": ["Under-Clerk Twill", "ollie", {0: Color(0.90, 0.70, 0.58), 1: Color(0.42, 0.28, 0.16)}],
		"hello": ["Good morning, and welcome to your own home. There's a small charge for that.", "I'm new. I've been told not to say so. The table's mine till five, and the isle's ours till further notice."],
		"gives": "The ferry stops here, and there's a pair of hands to be had on the dock.", "ship": ["The Damp Squib", "Brine's rowing boat, with Brine in it"], "signal": ["cheer", "Brine shouts. Everybody on your side feels better, and your guns load twice as fast for a bit."],
		"won": "It was yours anyway. Now it says so."},
	"Breezy Isle": {"danger": 1, "men": [3, 0], "price": 140, "ships": 2, "at": [6.0, 6.4], "bell": "Farmer Oatley", "locals": ["mags", "wren", "pell"],
		"clerk": ["Mr Ledge", "quill", {1: Color(0.30, 0.22, 0.18), 15: Color(0.30, 0.22, 0.18)}],
		"hello": ["If you've come about the wind, it's forty a month. If you've come about the noise, that's the wind.", "I've had nine ledgers go over that cliff. I've started tying myself to this one."],
		"gives": "Good flour. Whatever you eat lasts half as long again.", "ship": ["Self-Raising", "a barge with a windmill on it"], "signal": ["wind", "The mill turns the other way. You've a wind behind you wherever you point."],
		"won": "They've let the hens out to celebrate. The hens aren't sure what for."},
	"Stone Isle": {"danger": 2, "men": [3, 0], "price": 180, "ships": 2, "at": [5.0, 5.4], "bell": "whoever's nearest", "locals": ["tamsin", "marlo", "ollie"],
		"clerk": ["Miss Audit", "tess", {1: Color(0.16, 0.12, 0.12), 0: Color(0.80, 0.58, 0.44)}],
		"hello": ["Four thousand and eleven. Four thousand and twelve. ...You've made me lose count. That's stones. We own all of them.", "The rent goes in the cellar. It's very safe down there. There's a toad."],
		"gives": "The quarry fills your powder satchel every morning, and there's room for five more in it.", "ship": ["The Paperweight", "a raft, with a very large catapult"], "signal": ["stones", "Half a hill, in one go, on whatever's nearest you."],
		"won": "Four thousand and twelve stones, back with their families."},
	"Gull Rock": {"danger": 2, "men": [2, 1], "price": 200, "ships": 2, "at": [7.0, 7.0], "bell": "Mr Plover", "locals": ["quill", "pell", "ollie"],
		"clerk": ["Clerk Nesbit", "pell", {0: Color(0.92, 0.76, 0.66), 1: Color(0.72, 0.62, 0.42), 12: Color(0.72, 0.62, 0.42)}],
		"hello": ["Please don't wave. They think it's food. They think everything's food. They had my LUNCH, and then they had my HAT.", "There's nine hundred of them and none of them will sign anything."],
		"gives": "Gulls talk. You'll hear about Redsail squadrons in good time to do something.", "ship": ["The Scrap", "a fishing smack, and nine hundred gulls"], "signal": ["gulls", "Nobody can load a gun with a gull in it. Every Redsail holds fire for a while."],
		"won": "The gulls have agreed to stay on the same terms, which are none."},
	"Clinker's Rock": {"danger": 2, "men": [2, 1], "price": 220, "ships": 2, "at": [3.6, 8.8], "bell": "Young Ash", "locals": ["ollie", "clinker", "marlo"],
		"clerk": ["Mr Pemberton", "tamsin", {0: Color(0.88, 0.68, 0.56), 1: Color(0.20, 0.16, 0.16)}],
		"hello": ["I've told her twice that it's our forge now. She said WHAT. I've told her nine times.", "Do you know, I came here with a white collar?"],
		"gives": "Ma knocks a quarter off everything she forges for you.", "ship": ["The Kettle's On", "a barge with plates on, some of them dinner"], "signal": ["iron", "She goes and stands in front of you. Nothing gets past her for a while."],
		"won": "Nobody's told Ma. She thinks they've gone to lunch."},
	"Ruin Isle": {"danger": 3, "men": [3, 1], "price": 300, "ships": 2, "at": [5.0, 12.0], "bell": "Miss Lintel", "locals": ["tess", "quill", "mags"],
		"clerk": ["Deputy Registrar Vane", "quill", {1: Color(0.62, 0.60, 0.58), 12: Color(0.20, 0.18, 0.22)}],
		"hello": ["The ruins were in a shocking state when we took them on. We've issued a notice to whoever did it.", "All the papers are underneath us, in the vault. Every lease there is. It's perfectly dry, apart from the bottom."],
		"gives": "The Professor reads small print for fun. Any lease you buy costs a fifth less.", "ship": ["Exhibit A", "a punt, with a filing cabinet"], "signal": ["writ", "Serves a writ on the biggest ship out there. She has to stop and read it."],
		"won": "It's still a ruin, but it's not THEIR ruin."},
	"Windspire Islet": {"danger": 3, "men": [3, 1], "price": 280, "ships": 2, "at": [4.2, 6.4], "bell": "whoever's nearest", "locals": ["tamsin", "pike", "wren"],
		"clerk": ["Miss Paperweight", "tamsin", {0: Color(0.94, 0.76, 0.66), 1: Color(0.78, 0.50, 0.24)}],
		"hello": ["That's my name. I thought it was why they'd sent me. It turns out they were just being funny.", "Everything's nailed down. I'm nailed down. Mind the nail."],
		"gives": "They'll have a word with the weather. Your boat's a tenth quicker.", "ship": ["Up and Over", "a balloon, and a box of things to drop"], "signal": ["bombs", "Goes along their line from one end to the other, letting go of things."],
		"won": "The wind's been told. It said it had never heard of them."},
	"Hookspire": {"danger": 3, "men": [3, 1], "price": 320, "ships": 3, "at": [4.4, 6.2], "bell": "Joan Halyard", "locals": ["tamsin", "tess", "mags"],
		"clerk": ["Clerk Hitch", "pell", {0: Color(0.62, 0.42, 0.30), 1: Color(0.12, 0.09, 0.09), 12: Color(0.12, 0.09, 0.09)}],
		"hello": ["Everything that's owed and isn't paid ends up downstairs. We call it the Impound. They call it other things.", "I asked for a chair. They made me one out of rope. I've been sat in it since Tuesday and I can't get out."],
		"gives": "Proper rope. It's ten metres longer, and there's a second one.", "ship": ["Slack Alice", "a sloop that's nearly all rope"], "signal": ["ropes", "Gets a line round somebody's mast and leans on it. She'll be easy to board."],
		"won": "They've retied everything. It was tied before. It's tied now, though."},
	"Emberwick Isle": {"danger": 4, "men": [3, 2], "price": 440, "ships": 3, "at": [4.6, 12.4], "bell": "whoever's nearest", "locals": ["marlo", "tamsin", "ines"],
		"clerk": ["Mr Singe", "ollie", {0: Color(0.80, 0.50, 0.38), 1: Color(0.18, 0.12, 0.10)}],
		"hello": ["It's a dry heat. Then it's a wet heat. Then your shoes go.", "Head office wants to know what the mountain brings in. I've put down \"smoke\"."],
		"gives": "Four fire shot every morning, still warm.", "ship": ["Nobody Aboard", "a boat that's on fire, on purpose"], "signal": ["fire", "Goes in amongst them. Whatever she touches burns, and she's not fussy."],
		"won": "The volcano's been told it can stop. It wasn't doing it for them."},
	"Brawler's Ring": {"danger": 4, "men": [5, 0], "price": 400, "ships": 3, "at": [9.2, 9.0], "bell": "Bettina Odds", "locals": ["marlo", "pudding", "tamsin"],
		"clerk": ["Mr Purvis", "quill", {0: Color(0.92, 0.70, 0.60), 1: Color(0.56, 0.26, 0.14), 15: Color(0.56, 0.26, 0.14)}],
		"hello": ["Any fighting's to be done between ten and four, with a form.", "I've been thrown out of the ring six times. I was never IN the ring."],
		"gives": "Marlo sends people round. Every isle of yours is harder to take back.", "ship": ["The Undercard", "eleven wrestlers and one oar"], "signal": ["brawl", "They go aboard somebody. It's over quite quickly, and she's yours."],
		"won": "They carried Mr Purvis round the ring. He says it's the nicest thing that's ever happened to him."},
	"Lanternmire": {"danger": 4, "men": [3, 2], "price": 440, "ships": 3, "at": [8.0, 10.0], "bell": "Morel the Lamplighter", "locals": ["morel", "ines", "wren"],
		"clerk": ["Clerk Damp", "tess", {0: Color(0.78, 0.76, 0.66), 1: Color(0.30, 0.34, 0.24)}],
		"hello": ["I've put my foot down on this one. It went in up to the knee.", "The marsh is eight feet across bigger than it was when we bought it. So we're up on the deal, if anything."],
		"gives": "Lamps where you want them, and none where you don't. Ships don't see you till you're half as far off.", "ship": ["Barely", "a punt full of fog"], "signal": ["fog", "Lets the fog out. They can't hit what they can't find."],
		"won": "Morel's lit one extra, for the look of it."},
	"Lenswick": {"danger": 5, "men": [4, 2], "price": 580, "ships": 3, "at": [5.0, 13.0], "bell": "whoever's nearest", "locals": ["quill", "tess", "morel"],
		"clerk": ["Miss Ditto", "tamsin", {0: Color(0.58, 0.38, 0.28), 1: Color(0.10, 0.08, 0.09)}],
		"hello": ["We've filed the sun under fixtures.", "It shines in my eyes from nine until noon, off the first mirror, and from noon until three, off the second. I've written to the mirrors."],
		"gives": "Better glass to aim through. Your cannon's ready a sixth sooner.", "ship": ["Long Afternoon", "a raft with a lens the size of a door"], "signal": ["lens", "A long hot line across their sails, for as long as the sun holds."],
		"won": "All the mirrors turned round to look. Somebody left that on a timer."},
	"Wreckers' Reach": {"danger": 5, "men": [3, 3], "price": 580, "ships": 3, "at": [5.6, 10.6], "bell": "Tamsin the Shipwright", "locals": ["tamsin", "ines", "marlo"],
		"clerk": ["Mr Forfeit", "pell", {0: Color(0.88, 0.70, 0.60), 1: Color(0.44, 0.42, 0.42), 12: Color(0.44, 0.42, 0.42)}],
		"hello": ["If it's washed up here, it's ours. You've washed up here. I'll let you off.", "We bought it as seen. We hadn't seen it."],
		"gives": "Four planks every morning, and they've hardly been sunk at all.", "ship": ["Third Time Lucky", "a tug made out of two other tugs"], "signal": ["mend", "Comes alongside and nails you back together."],
		"won": "They've built an arch. It's made of the last arch."},
	"The Mainland": {"danger": 5, "men": [5, 2], "price": 820, "ships": 4, "at": [5.0, 14.6], "bell": "Auntie Flo", "locals": ["wren", "halla", "marlo"],
		"clerk": ["Regional Manager Cladwell", "brine", {0: Color(0.94, 0.72, 0.62), 1: Color(0.34, 0.22, 0.14), 12: Color(0.72, 0.16, 0.15), 15: Color(0.34, 0.22, 0.14)}],
		"hello": ["I manage the region. You're standing on it.", "We've had some difficulty with the goats. They were served notice in the spring. They ate it."],
		"gives": "Goat's milk. You're four points tougher, and you smell of it.", "ship": ["The Flock", "a flat boat, and something large that doesn't want to be on it"], "signal": ["ram", "Lets the ram off. It's hard to say what happens next, but it happens to them."],
		"won": "Six goats have been elected. It's a coalition."},
	"Rimehold": {"danger": 6, "men": [5, 2], "price": 900, "ships": 4, "at": [-2.0, 13.4], "bell": "Ragna", "locals": ["halla", "marlo", "ines"],
		"clerk": ["Clerk Numb", "quill", {0: Color(0.82, 0.74, 0.76), 1: Color(0.86, 0.86, 0.88), 12: Color(0.40, 0.36, 0.40), 15: Color(0.88, 0.90, 0.94)}],
		"hello": ["The ink's frozen. If you'd like to breathe on it I can have you evicted by teatime.", "They said it was a promotion. They said it from quite a long way off."],
		"gives": "Halla's lining for your coat. A tenth of every blow stays outside.", "ship": ["The Cold Shoulder", "a longship, with the sea going hard round it"], "signal": ["ice", "Freezes the water round a ship. She can stay there and think about it."],
		"won": "There's a feast. It's the same as every other night, but louder."},
	"Redsail Fort": {"danger": 6, "men": [4, 3], "price": 0, "ships": 5, "at": [3.0, 4.6], "bell": "Skipper Tess", "locals": ["tess", "bex", "marlo"],
		"clerk": ["Head Clerk Wainscot", "crake", {0: Color(0.84, 0.70, 0.64), 1: Color(0.24, 0.20, 0.20), 2: Color(0.70, 0.15, 0.14)}],
		"hello": ["This is head office. It isn't for sale. Head office is what does the selling.", "You'll find we're very well defended. We've three towers, a gate, and a gunner who's been here eleven years and hasn't once been thanked."],
		"gives": "The Redsails have nowhere left to start from. They come at you half as often.", "ship": ["Eleven Years", "Tess, and every gun in the fort"], "signal": ["guns", "Everything the fort had, all at once, from further off than you'd think."],
		"won": "Tess has put her feet up on the head clerk's desk. She's waited for that."},
}
# Extra men with names, for the isles that rate one: [name, trick].
const OFFICERS := {
	"Ruin Isle": ["Sergeant Dunnage", "iron"], "Windspire Islet": ["Bosun Gust", "swift"], "Hookspire": ["Bosun Splice", "warded"], "Emberwick Isle": ["Sergeant Cinders", "burning"],
	"Brawler's Ring": ["Company Champion Boggs", "giant"], "Lanternmire": ["Corporal Mildew", "leech"], "Lenswick": ["Lieutenant Glare", "storm"], "Wreckers' Reach": ["Lieutenant Flotsam", "volatile"],
	"The Mainland": ["Captain Bramley", "iron"], "Rimehold": ["Major Chilblain", "frost"], "Redsail Fort": ["Colonel Ramrod", "warded"],
}
# What'll bring an isle's people round: [what sort of thing, which one, how far it goes, what to call it].
const DEEDS := {
	"Home Isle": [["trial", "bread", 35, "Win a medal at the Bread Round"], ["favour", "brine_sardines", 35, "Do a favour for Captain Brine"], ["favour", "pell_claws", 35, "Do a favour for Pell"], ["gift", "winnie", 25, "Stop the drips at Winnie Thatch's"], ["top", "home", 15, "Climb Lamp Hill"], ["fish", "", 20, "Catch something off the dock"], ["cargo", "", 20, "Bring in a cargo"], ["saved", "", 20, "Bring a castaway home"]],
	"Breezy Isle": [["trial", "hens", 35, "Get Oatley's hens in"], ["favour", "wren_eggs", 30, "Do a favour for Old Wren"], ["hunt", "wartface", 25, "Hunt down Old Wartface"], ["hunt", "pincushion", 25, "Hunt down Pincushion"], ["gift", "mill", 25, "Bake something at the mill"], ["cargo", "", 25, "Bring in a cargo"], ["saved", "", 25, "Bring a castaway home"], ["top", "breezy", 15, "Climb the Downs"]],
	"Stone Isle": [["raid", "cave_cleared", 50, "Clean out the Counting House"], ["trial", "gran", 35, "Get past Grandmother Stone"], ["camp", "stone", 35, "Take the camp at the Quarry"], ["hunt", "pinch", 25, "Hunt down Mister Pinch"], ["cargo", "", 25, "Bring in a cargo"], ["saved", "", 25, "Bring a castaway home"], ["top", "stone", 15, "Climb the Lid"]],
	"Gull Rock": [["trial", "birds", 35, "Shoot the Wooden Birds"], ["camp", "gull", 35, "Take the camp at Egg Watch"], ["hunt", "scold", 30, "Hunt down the Scold"], ["raid", "gull_cage", 30, "Get the cage open"], ["cargo", "", 25, "Bring in a cargo"], ["saved", "", 25, "Bring a castaway home"], ["top", "gull", 15, "Climb Chalk Table"]],
	"Clinker's Rock": [["favour", "clinker_broth", 40, "Do a favour for Ma Clinker"], ["hunt", "fusewick", 30, "Hunt down Little Fusewick"], ["trial", "@", 35, "Win a medal at the trial stone"], ["hunts", "", 30, "Bring in any three hunts"], ["top", "clinker", 15, "Climb the Tip"], ["cargo", "", 25, "Bring in a cargo"]],
	"Ruin Isle": [["raid", "vault_cleared", 50, "Turn over the Records Office"], ["trial", "winds", 30, "Play back the Four Winds"], ["favour", "quill_spines", 30, "Do a favour for the Professor"], ["hunt", "headstone", 30, "Hunt down the Headstone"], ["pages", "", 25, "Find four pages of the daybook"], ["cargo", "", 20, "Bring in a cargo"], ["saved", "", 25, "Bring a castaway home"], ["top", "ruin", 15, "Climb the Third Step"]],
	"Windspire Islet": [["trial", "@", 35, "Win a medal at the trial stone"], ["raid", "sky_cleared", 50, "Beat the Thunderhawk"], ["hunt", "twotonne", 35, "Hunt down Two-Tonne"], ["top", "windspire", 20, "Climb the Short Needle"], ["cargo", "", 25, "Bring in a cargo"]],
	"Hookspire": [["raid", "hold_cleared", 50, "Break open the Impound"], ["trial", "@", 30, "Win a medal at the trial stone"], ["camp", "hookspire", 35, "Take the camp at the Drop"], ["hunt", "blunt", 30, "Hunt down Bosun Blunt"], ["gift", "joan", 20, "Tie something for Joan Halyard"], ["cargo", "", 25, "Bring in a cargo"], ["top", "hookspire", 15, "Climb Far Mesa"]],
	"Emberwick Isle": [["raid", "ember_solved", 35, "Light all four braziers"], ["raid", "forge_beaten", 50, "Shut down the Underforge"], ["camp", "ember", 35, "Take the camp at Warm Beds"], ["hunt", "cinderbelly", 30, "Hunt down Cinderbelly"], ["trial", "@", 30, "Win a medal at the trial stone"], ["saved", "", 20, "Bring a castaway home"], ["cargo", "", 25, "Bring in a cargo"], ["top", "ember", 15, "Climb Cinder Back"]],
	"Brawler's Ring": [["raid", "arena_won", 50, "Win five rounds in the ring"], ["favour", "marlo_pirates", 35, "Do a favour for Marlo"], ["trial", "@", 30, "Win a medal at the trial stone"], ["cargo", "", 25, "Bring in a cargo"], ["top", "ring", 15, "Climb the Cheap Seats"]],
	"Lanternmire": [["raid", "gulper_beaten", 50, "Beat Old Gulper"], ["lamps", "", 30, "Relight the great lanterns"], ["favour", "morel_lights", 30, "Do a favour for Morel"], ["hunt", "auntie", 30, "Hunt down Auntie Croak"], ["gift", "morel", 20, "Be of use inside the mushroom"], ["cargo", "", 20, "Bring in a cargo"], ["top", "mire", 15, "Climb the High Ground"]],
	"Lenswick": [["lens", "", 40, "Light the three crystals"], ["camp", "lenswick", 35, "Take the camp at Lights Out"], ["hunt", "nightlight", 35, "Hunt down Nightlight"], ["trial", "@", 30, "Win a medal at the trial stone"], ["cargo", "", 25, "Bring in a cargo"], ["top", "lenswick", 15, "Climb Rimside"]],
	"Wreckers' Reach": [["raid", "reach_cleared", 40, "Clear the wreckers off the hulk"], ["favour", "tamsin_teeth", 30, "Do a favour for Tamsin"], ["camp", "reach", 35, "Take the camp at Finders Keepers"], ["hunt", "meg", 30, "Hunt down Long Meg"], ["hunt", "undertaker", 30, "Hunt down the Undertaker"], ["trial", "@", 30, "Win a medal at the trial stone"], ["gift", "shack", 20, "Be of use at Tamsin's"], ["cargo", "", 20, "Bring in a cargo"], ["top", "reach", 15, "Climb First Wreck"]],
	"The Mainland": [["goats", "", 40, "Find all six of Ishbel's goats"], ["raid", "laird_beaten", 40, "See the Laird off"], ["raid", "mine_beaten", 40, "Clear out Muckle's Mine"], ["camp", "mainland", 30, "Take the camp at the Toll"], ["hunt", "maggie", 25, "Hunt down Gravel Maggie"], ["hunt", "trimmer", 25, "Hunt down the Lamp Trimmer"], ["trial", "@", 25, "Win a medal at the trial stone"], ["gift", "granny", 15, "Be of use at Granny Muckle's"], ["cargo", "", 20, "Bring in a cargo"]],
	"Rimehold": [["raid", "jarl_beaten", 50, "Beat the Rime Jarl"], ["favour", "halla_soup", 30, "Do a favour for Halla"], ["favour", "halla_wolves", 25, "Do another"], ["camp", "rimehold", 35, "Take the camp at Cold Storage"], ["gift", "ragna", 20, "Be of use at Ragna's"], ["gift", "hall", 20, "Be of use in the longhouse"], ["trial", "@", 30, "Win a medal at the trial stone"], ["cargo", "", 20, "Bring in a cargo"], ["top", "rimehold", 15, "Climb the Long Stair"]],
	"Redsail Fort": [["unpaid", "", 100, "Win ten other isles, so nobody here gets paid"]],
}
const NEED := 100
# Things to say to somebody who's stood by a flag all day.
const GUARDS := ["\"Move along. Or don't. I'm paid till five either way.\"", "\"I'm not allowed to talk to tenants. How are you?\"", "\"Is that a real sword? They gave us these.\"",
	"\"I've been guarding this flag since Tuesday. Nobody's so much as looked at it. You're looking at it.\"", "\"If you're going to do anything, could you do it on Corporal Hobb's shift?\"",
	"\"My mum thinks I'm in insurance.\"", "\"They said we'd see the world. I've seen that rock, and that other rock.\"", "\"No, I don't know what we're FOR. There was a talk. I was at the back.\"",
	"\"You didn't hear it from me, but the biscuits come by ship. If the ship stops, I stop.\"", "\"Nice boat. Is it yours? Is it OURS? I can never remember.\"",
	"\"Stand there and I can't see the sea. Lovely. I'm sick of the sea.\"", "\"Don't touch the flag. I mean it. It's the only thing I've got to do.\"",
	"\"I'm meant to salute the clerk. He salutes back. We've been at it since nine.\"", "\"Do I look official? Be honest.\"",
	"\"There's a horn in that crate. I'm the one who blows it. I've been practising in my head.\"", "\"We're all from Lower Snodding. Even the parrot.\""]
const COMPLAINTS := ["\"Certainly. You'll want form nine. It's in the drawer marked nine.\"\nThere's no drawer.", "\"Complaints are heard on the thirty-first. Of this month.\"\nThis month's got thirty.",
	"\"I'll see that it reaches the right person,\" and it's put, quite gently, in the sea.", "\"What's the nature of the complaint? You. ...One word. That's refreshing.\"",
	"\"We value your feedback at two doubloons.\"\nThey hold a hand out.", "\"Would you say you were satisfied, very satisfied, or a tenant?\"", "\"In triplicate, please.\"\nYou say it three times. It's quite satisfying.",
	"\"I hear you.\"\nThe pen doesn't move.", "\"There's a queue.\"\nYou look round. There isn't. \"It's a very quiet one.\"", "\"I'd complain as well,\" and there's a glance over the shoulder. \"I have. I'm not allowed another one till spring.\""]


static func ids() -> Array:
	return ISLES.keys()
