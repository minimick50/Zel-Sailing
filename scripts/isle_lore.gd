extends RefCounted
## What the chart and the title cards say about each isle, and how other
## people's talk puts a place on your chart before you have been there.

const LINES := {
	"Home Isle": "The kettle is never quite cold.",
	"Breezy Isle": "Hold on to your hat. Somebody else's just went past.",
	"Stone Isle": "Mostly stone. The rest is toad.",
	"Ruin Isle": "It was like this when we got here.",
	"Gull Rock": "The gulls charge no rent. They do collect.",
	"Brawler's Ring": "Everyone is welcome. Briefly.",
	"Windspire Islet": "A small isle with very tall weather.",
	"Redsail Fort": "Visitors are greeted by cannon.",
	"Hookspire": "Mind the gap. Mind all of the gaps.",
	"Storm Isle": "Nobody comes here for the weather.",
	"Emberwick Isle": "Warm beaches. Suspiciously warm beaches.",
	"Wreckers' Reach": "Every ship here meant to go somewhere else.",
	"Rimehold": "The cold bites. Someone has a fire going.",
	"Lanternmire": "Everything glows except the lanterns.",
	"Driftmarket": "A town with no land under it.",
	"Lenswick": "Somebody left the light on.",
	"The Mainland": "It isn't. But nobody's had the heart.",
	"The Lodger": "It wasn't here yesterday.",
	"The Plot": "Unfurnished. Sea views, all sides.",
	"Clinker's Rock": "You can hear it from here. She can't.",
	"Wolf Skerry": "That howling is not the wind.",
	"The Kettle": "One barge, one bell, one brother.",
	"The Calving": "The ice creaks. Try to look light.",
}
## Drawn from the start: home, and the three isles under the beams of light.
const KNOWN := ["Home Isle", "Breezy Isle", "Stone Isle", "Ruin Isle"]
const COIL := "Coilwater"
const DARK := "The Long Dark"
## Other ways people say it.
const HINTS := {
	"Ruins": "Ruin Isle", "ring of black rocks": COIL, "Coilwater": COIL, "Long Dark": DARK, "Sky Temple": "Windspire Islet", "fighting ring": "Brawler's Ring", "Marlo": "Brawler's Ring",
	"The Redsails have built a fort": "Redsail Fort", "Crimson Maw is anchored": "Redsail Fort", "Tamsin": "Wreckers' Reach", "Ma Clinker": "Clinker's Rock", "Halla": "Rimehold", "undying fire": "Emberwick Isle",
	"drowned forest": "Lanternmire", "isle for sale": "The Plot", "Mainland": "The Mainland",
}


static func arrival(text: String) -> bool:
	## True for a plain "Place. Its line." message, which the title card already says.
	for n in LINES:
		if text == "%s. %s" % [n, LINES[n]]:
			return true
	return false


static func named_in(text: String) -> Array:
	var out: Array = []
	for n in LINES:
		if text.contains(n):
			out.append(n)
	for h in HINTS:
		if text.contains(h) and not out.has(HINTS[h]):
			out.append(HINTS[h])
	return out
