extends Node3D
## "Heave Away, the Soup's Gone Cold." Press jump at the helm and the crew strike
## up. Land your own HAUL on the beat and the boat feels it.

const BEAT := 0.56
const BARS := 20
# Bar numbers where everybody shouts HAUL on the first beat.
const HAULS := [2, 5, 6, 8, 12, 15, 16, 18]
const WORDS := {
	0: "Oh, the captain's wife had a wooden knee,", 2: "(Heave away, HAUL! Heave away!)", 3: "And she married the captain and sailed to sea,", 5: "(Heave away, HAUL! Heave away!)",
	6: "So it's HEAVE, boys, heave, for the soup's gone cold,", 8: "And it's HAUL, boys, haul, for the cheese is old!",
	10: "But she ran them aground on a Tuesday noon,", 12: "(Heave away, HAUL! Heave away!)", 13: "'Cause she steered by a lamp that she took for the moon,", 15: "(Heave away, HAUL! Heave away!)",
	16: "So it's HEAVE, boys, heave, for the soup's gone cold,", 18: "And it's HAUL, boys, haul, for the cheese is old!",
}

var main: Node
var solo: AudioStreamPlayer
var chorus: AudioStreamPlayer
var on := false
var bar := -1
var lift := 0.0
var done := {}
var hint := false
var streak := 0


func _ready() -> void:
	solo = _player("res://audio/shanty_solo_theme.wav")
	chorus = _player("res://audio/shanty_chorus_theme.wav")


func _player(path: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.bus = "Music"
	p.volume_db = -80.0
	add_child(p)
	return p


func can_sing() -> bool:
	return main.crew.aboard.size() + (1 if main.has_deckhand else 0) > 0


func toggle() -> void:
	if on:
		stop()
		return
	on = true
	bar = -1
	done.clear()
	streak = 0
	solo.volume_db = -8.0
	var n: int = main.crew.aboard.size() + (1 if main.has_deckhand else 0)
	chorus.volume_db = [-80.0, -13.0, -9.5, -7.5][mini(n, 3)]
	solo.play()
	chorus.play()
	if not hint:
		hint = true
		main.hud.show_message("Tap jump on every HAUL and she'll fairly fly.  (Jump again off the beat to stop.)", 4.5)


func stop() -> void:
	on = false
	solo.stop()
	chorus.stop()
	main.crew.subs.left = 0.0


func press(at := -1.0) -> void:
	## A tap: on the beat it hauls, well off it, it stops the song. at is where the song is, if you know better.
	if not on:
		toggle()
		return
	if at < 0.0:
		at = solo.get_playback_position()
	for h in HAULS:
		var due: float = h * 4 * BEAT
		if absf(at - due) < 0.26:
			if not done.has(h):
				done[h] = true
				streak += 1
				main.renown.best("song", streak)
				lift = minf(lift + 0.055, 0.16)
				main.play_sfx("wind")
				main.shake_camera(0.06)
				main.crew.subs.line("", "[color=#f2c063]HAUL![/color]", 0.7)
			return
		if at < due and due - at < 1.3:
			return
	stop()


func pulse() -> float:
	## 0..1, peaking on the next haul, for the display.
	if not on:
		return 0.0
	var at := solo.get_playback_position()
	for h in HAULS:
		var gap: float = h * 4 * BEAT - at
		if gap > -0.26 and gap < 1.6 and not done.has(h):
			return clampf(1.0 - absf(gap) / 1.6, 0.0, 1.0)
	return 0.0


func _process(delta: float) -> void:
	lift = maxf(lift - delta * 0.010, 0.0)
	if not on:
		return
	if not main.player.in_boat or main.state == "title" or main.hud.boss_name != "" or not can_sing():
		stop()
		return
	var b := int(solo.get_playback_position() / (BEAT * 4.0))
	if b < bar:
		done.clear()
	if b != bar:
		bar = b
		if WORDS.has(b):
			main.crew.subs.line("", "[i]%s[/i]" % WORDS[b], 4.2)
