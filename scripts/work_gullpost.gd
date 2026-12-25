extends "res://scripts/work.gd"
## The Gull Post. One letter a day, from somebody, with something in it. They come in order, because
## some of them are answering each other.

# who from, what they say, and what's in with it.
const POST := [
	["Under-Clerk Twill", ["\"Dear Sir or Madam or Whoever's Got the Isle Now,\"\n\"I hope this finds you well. I hope this finds you at all, it's a gull.\"", "\"I've got a job with Captain Brine. I hold the other end of things. Nobody's shouted at me since Thursday and I've started sleeping. Yours, B. TWILL. (I'm allowed a first name here. It's Bernard.)\""], {"coin": 15}],
	["Farmer Oatley", ["\"Hens laying. Wind good. Found this in the hedge, thought of you.\"", "\"It's not that I think you look like a hedge.\""], {"plank": 3}],
	["The Accounts Department, Redsail Isles & Holdings", ["\"FINAL NOTICE. You owe us for: isles (various). Biscuits (1 crate). Dignity (assorted).\"", "\"Please send the money by return of gull.\"\n(The gull's already eaten the envelope. It's looking at the stamp.)"], {"none": "There's nothing in it, apart from an attitude."}],
	["Miss Paperweight", ["\"I've been moved twice this week by the wind and once by a poem.\"", "\"They've asked me to stay on. I said what as, and they said 'just as yourself, love', and I had to go and stand behind the rock. Enclosed: the nail.\""], {"iron": 1}],
	["Tamsin", ["\"You owe me a bucket.\"", "\"You don't know which bucket. I do. Never mind. Have some planks. Bring the BUCKET.\""], {"plank": 6}],
	["Mr Nesbit", ["\"Thank you for your letter of the fourth. I did not receive it. I received a photograph of my hat, on a gull.\"", "\"I look well in it, he looks better. I've let him keep it. I think that's what they call closure.\""], {"coin": 25}],
	["Ma Clinker", ["\"THE GULL SAYS I'M TO WRITE SMALLER. I SAID IT WAS A BIG GULL.\"", "\"HAVE SOME IRON. DON'T LET IT GET WET. IT'LL GO THROUGH THE GULL.\""], {"iron": 2}],
	["Twill again", ["\"I had a day off. I didn't know what it was. I sat in it.\"", "\"Captain Brine says I should try fishing. I've caught a cold, and a boot, and the boot's got somebody's address in. It's yours. I've sent the boot on. It should be there by now. It's the other parcel.\""], {"coin": 20}],
	["Old Wren", ["\"I had a dream about you and a wheelbarrow.\"", "\"I shan't say more. Mind out for wheelbarrows.\""], {"food": "fine"}],
	["The Admiral's Office", ["\"Admiral Crake thanks you for your interest in the isles. Your interest has been noted, and set at eleven per cent.\"", "(On the back, in the other hand:)\n\"She threw a chair at the map. It went through at Lenswick. Watch out for Lenswick.\""], {"none": "Somebody's drawn a small boat in the corner. It's got a smile on it. It's quite a brave thing to have done."}],
	["Joan Halyard", ["\"I've tied this letter shut. If you're reading it you've undone a constrictor, two half-hitches and a thing I made up.\"", "\"Well done. If you've used a KNIFE, I'll know.\""], {"plank": 4, "coin": 20}],
	["Ragna", ["\"It is cold.\"", "\"I hear it's less cold where you are. I don't believe it. Here is a fish. It was fresh when it set off. RAGNA.\""], {"food": "claw"}],
	["Auntie Flo", ["\"The goats have written to you. I've put it in with this. It's mostly chewed.\"", "\"I think it says 'APPROVED'. I don't know what you asked for, but you've got it.\""], {"coin": 40}],
	["Tess", ["\"Eleven years I guarded that sea, and I never once got a letter. So I thought I'd write one, and see what it was like.\"", "\"It's all right. You don't know what to do with your face. Fire shot enclosed. The gull's been told.\""], {"fire": 4}],
	["Head Clerk Wainscot (retired)", ["\"I have opened a shop. It sells envelopes. For the first time in my life I'm looking forward to a form.\"", "\"Enclosed is every doubloon I ever fined you. I kept a list. I always thought somebody might want it back.\""], {"coin": 90}],
	["Twill, a last one for a bit", ["\"I've been to see my mum. I told her I'd left insurance. She said she was glad, she'd never liked to say.\"", "\"She wants to know if you eat properly. I said I'd ask. Do you? She's sent a pie. It's not in with this one. The gull and I are having words. Yours ever, BERNARD.\""], {"food": "fine", "coin": 30}],
]
const LATER := ["\"To whom it may concern: it doesn't concern you. Sorry. Wrong gull.\"", "\"Nothing to report. That's the report.\"", "\"WANTED: gulls. Must have own wings.\"", "\"You may already have won a boat. (You've got a boat. Well done.)\"", "\"Best wishes from everybody at Lanternmire. It's very damp. We've enclosed some.\""]

var gulls: Array = []
var flag: Node3D


func build() -> void:
	piece("wk_gullpost", Vector3.ZERO, 0.0, 1.0, {9: TEAL})
	solid(Vector3(1.9, 1.2, 0.5), Vector3(0, 1.6, 0.05))
	for s in [-1.0, 1.0]:
		round_(0.10, 1.2, Vector3(0.55 * s, 0.5, 0.05))
	for k in 5:
		var g := gull()
		add_child(g)
		g.position = [Vector3(-0.9, 2.02, -0.1), Vector3(-0.35, 2.36, 0.02), Vector3(0.40, 2.80, 0.02), Vector3(0.72, 2.80, 0.02), Vector3(1.5, 0.05, -0.7)][k]
		g.rotation.y = [0.4, PI + 0.3, 1.2, -0.4, 2.0][k]
		gulls.append([g, g.position, randf() * 9.0])
	who("pell", "lookout", Vector3(1.55, 0, 0.5), 0.5, {2: Color(0.24, 0.40, 0.52)})
	flag = Toon.flag(self, Vector2(0.55, 0.34), Color(0.95, 0.74, 0.30), Vector3(-0.98, 2.62, 0.05), -60.0, TEAL)
	Toon.add(self, Toon.cyl(0.02, 0.02, 0.8, 5), DARK, Vector3(-0.98, 2.42, 0.05))
	spot(Vector3(0, 0.6, -1.1), 2.0, "E  Anything for me?", _ask)


func idle(delta: float) -> void:
	flag.visible = not works.used(id)
	for q in gulls:
		# They look about, and now and then they shuffle.
		q[2] += delta
		var g: Node3D = q[0]
		g.position.y = q[1].y + 0.025 * absf(sin(q[2] * 2.3)) * (1.0 if fmod(q[2], 7.0) < 1.6 else 0.0)
		g.rotation.y += 0.7 * delta * sin(q[2] * 0.8) * (1.0 if fmod(q[2], 5.0) < 1.0 else 0.0)


func _ask() -> void:
	if works.used(id):
		main.open_dialog("Mr Plover", ["\"That was today's. They only do the one. After that they're off the clock, and then they're just gulls.\""])
		return
	works.use(id)
	var n := int(works.note(id).get("n", 0))
	works.note(id)["n"] = n + 1
	main.sounds.at("gull", global_position + Vector3.UP * 2.0, 2.0)
	if n >= POST.size():
		main.open_dialog("", ["(A gull drops something on your foot.)\n" + LATER[n % LATER.size()]], [], func(_c):
			main.glass += 12
			main.hud.show_message("Twelve doubloons, in a sock.", 2.6)
			main.save_game())
		return
	var q: Array = POST[n]
	main.open_dialog("From: " + q[0], q[1], [], func(_c): _open(q[2]))


func _open(has: Dictionary) -> void:
	var got: Array = []
	if has.has("coin"):
		main.glass += has.coin
		got.append("%d doubloons" % has.coin)
	if has.has("plank"):
		main.planks = mini(main.planks + has.plank, main.plank_cap())
		got.append("%d planks" % has.plank)
	if has.has("iron"):
		main.might.iron += has.iron
		got.append("%d storm iron" % has.iron)
	if has.has("fire"):
		main.fire_shot = mini(main.fire_shot + has.fire, main.AMMO_CAP)
		got.append("%d fire shot" % has.fire)
	if has.has("food"):
		main.galley.larder[has.food] = int(main.galley.larder.get(has.food, 0)) + 2
		got.append(main.galley._list({has.food: 2}))
	main.play_sfx("chime" if not got.is_empty() else "tick")
	main.hud.show_message("In with it: %s." % " and ".join(got) if not got.is_empty() else has.get("none", ""), 4.0)
	main.save_game()
