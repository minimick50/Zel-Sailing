extends RefCounted
## What you can swing. All three take the smith's work on your blade; they differ in
## how they fight. The cutlass is quick and sweeps, the axe is slow and goes through
## shields and guards, the lance keeps things at arm's length and then some.

const ORDER := ["Cutlass", "Boarding Axe", "Whale Lance"]
# Three swings to a combo: seconds each, when each one lands, how hard, how far, and how
# wide (the dot product a foe must beat to be in the way; -2 is all the way round).
const ARMS := {
	"Cutlass": {"model": "cutlass", "icon": "g_blade", "style": "slash", "time": [0.28, 0.28, 0.5], "lands": [0.0, 0.0, 0.0], "power": [1.0, 1.0, 2.0], "reach": [2.5, 2.5, 3.0], "arc": [0.25, 0.25, -2.0],
		"weight": 1.0, "heft": 1.0, "big_reach": 4.2, "big_arc": -2.0, "what": "Quick, and the third swing goes all the way round."},
	"Boarding Axe": {"model": "arm_axe", "icon": "i_axe", "style": "chop", "time": [0.50, 0.50, 0.80], "lands": [0.17, 0.17, 0.34], "power": [1.8, 1.8, 3.8], "reach": [2.6, 2.6, 3.0], "arc": [0.0, 0.0, 0.3],
		"weight": 2.2, "heft": 1.5, "big_reach": 4.0, "big_arc": -2.0, "what": "Slow. Splits shields and shells, and wears a guard down twice as fast."},
	"Whale Lance": {"model": "arm_lance", "icon": "i_lance", "style": "thrust", "time": [0.32, 0.32, 0.56], "lands": [0.08, 0.08, 0.16], "power": [0.9, 0.9, 1.9], "reach": [4.3, 4.3, 5.2], "arc": [0.88, 0.88, 0.84],
		"weight": 1.0, "heft": 1.2, "big_reach": 6.4, "big_arc": 0.80, "what": "Reaches twice as far as a sword, straight ahead. Hold to charge right through something."},
}


static func of(id: String) -> Dictionary:
	return ARMS.get(id, ARMS["Cutlass"])
