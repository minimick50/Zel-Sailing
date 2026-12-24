extends RefCounted
## One plain line about each thing for sale, shown under the list while it is
## picked. Looked up by how the option starts.

const NOTES := {
	"Vigor Charm": "One more bar of health, for good.",
	"Swift Sail": "A third faster in any wind.",
	"Powder Satchel": "Opens cracked boulders. There's one behind the lighthouse.",
	"Refill bombs": "Fills the bag right up.",
	"Bundle of 5 planks": "Each one mends a hole in the hull.",
	"5 chain shot": "For the boat's gun. Shreds sails, so a ship can't run.",
	"5 fire shot": "For the boat's gun. Sets ships alight.",
	"Revive Tonic": "Picks you up once when you fall.",
	"Crossbow": "Quiet and far-reaching. A bolt through a flame catches fire.",
	"Blunderbuss": "Slow to load. Very hard to miss with up close.",
	"Any jobs going?": "Odd errands that pay.",
	"Sail dyes": "Buy a colour once, change back whenever you like.",
	"Hats": "They do nothing at all. Splendidly.",
	"Straw Hat": "Keeps the sun off. Smells faintly of donkey.",
	"Sailor Cap": "Crisp, white, and gone by the first squall.",
	"Jib Sail": "The boat turns much sharper.",
	"Bilge Pump": "Holes leak slower and the hold drains twice as fast.",
	"Deep Hold": "Cargo pays more, and a full hold no longer slows you.",
	"Ironbound Hull": "Holes leak half as fast.",
	"Hire": "He patches holes while you steer.",
	"My own map": "Marks every unopened chest on your sea chart.",
	"Moon Charm": "Doubloons you pick up count double.",
}


static func note(option: String) -> String:
	for k in NOTES:
		if option.begins_with(k):
			return NOTES[k]
	return ""
