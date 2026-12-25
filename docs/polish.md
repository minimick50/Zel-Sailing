# Polish log

**State:** RUNNING - session 3: looking at the great foes mid-fight, the theatre, the airship and the cutscenes, then the rest of the first hour (last published: p4, built from `0e571c8`).

One line, kept true: `RUNNING - session N: what's being done right now`, or `FINISHED - session N: what was published`.

## Every session

1. **Did the last one finish?** Read the state line and the log at the bottom, then:
   - `git status`, `git log -3`, and `git fetch origin main`: is anything uncommitted, half written, or not pushed?
   - Does the game load clean (`tools/bench/ck.sh`)? Does the last thing in the log do what it says?
   - Are the four live downloads the same as the last build, and is `main` where the log says?
   - Stop programs left over from the last session (only this game's).
   If it was cut off: look at what it was in the middle of, fix whatever that broke, finish it, and only then go on.
2. **Set the state line to RUNNING** and commit it, so the next one can tell.
3. **Find what needs it most.** Play it (pictures, the random-play test, a fresh game from the beginning, an old save) and look for the worst thing in it, not the easiest. Bugs and anything confusing first, then the plainest-looking places, then the thinnest content. The list below is where to start, and it's to be kept up to date.
4. **Improve it with what's there** before adding anything new.
5. **Check nothing's got plainer.** `qualitytest` after anything that touches a model, an isle, a picture setting or a sound. Before publishing, `tools/bench/looks.sh`, and then really look at the two sheets it makes: everybody, and every isle, then and now.
6. **Test each finished step, commit it, push it.** Small steps: the usage can run out at any moment.
7. **Publish** when something worth having is finished and tested, and with usage to spare. Whole test list on the final code, build, packaged game played with a new game and an old save, no address in the files, downloads checked against the build.
8. **Set the state line to FINISHED** and add a line to the log.

## Rules

- **Quality is mandatory, and it comes first:** before size, before speed, before getting more done. The user's words: they don't want to come back to "triangles instead of people".
  - Nobody and nothing gets plainer: not people, faces, hands, clothes, creatures, isles, water, light, sound or writing. New things are made to the standard of the best ones already there, not the average.
  - `docs/quality.json` holds how much detail there is in every model, how much is left of it at each distance, how much stands on every isle, the picture settings and the sounds. `build.sh` won't build if any of it has dropped. Never lower a mark, or switch the check off, to get a build out. If something's been made again and is really better with less, say so in the log with before and after pictures looked at, and only then change that one mark.
  - When something's better, `UPDATE=1` on the test raises the marks and `KEEP=1` on `looks.sh` keeps the new pictures.
  - If a session's running out of usage, stop and leave the last good version up. A smaller good step beats a bigger rough one.
  - Speed problems get fixed by doing less work, not by drawing less.
- Be efficient with space, but never by lowering quality: nothing in the download that isn't used, nothing stored bigger than it needs to be, and no loss of quality to do it. There is no size limit, so never hold back or cut content to hit a number. Note the download sizes in the log each time and say what made them change.
- Old saves must load. `main` is never rewritten. The `downloads` branch is always one commit.
- Nothing that looks or reads like somebody else's game. No personal details anywhere in the project, commits or files.
- This game only. The other games on the same account have their own sessions, and they share the same usage.
- Can't be checked here, so never say it was: sound by ear, real Windows and Mac machines, real graphics card speed, a gamepad, how it feels.

## If the machine's been replaced

`S` is a scratch folder (default `~/bench`). It needs Godot 4.3 stable (Linux, plus the export templates) in `$S/godot`, folders `res shots hp hp7 xe`, and `xvfb`, `blender` and `advancecomp` installed. The helpers are in `tools/bench`:

- `looks.sh` takes the pictures in `docs/looks` again and puts them next to the kept ones.
- `ck.sh` loads the game (no output is good), `lint.py` finds names that don't exist.
- `pt.sh test part part` runs one test's parts side by side. `suite7.sh tools/bench/tests.lst` runs the lot (about 25 minutes). `crumbtest` and `feeltest` need real time: `RT=1 hf7.sh crumbtest`.
- `VT=managerview bv.sh args` takes pictures with one of the `*view` or `*look` scenes, `sheet.py` puts them on one sheet.
- `pc.sh folder label places` measures speed. `FULL=1` measures it with everything built.
- `build.sh` builds, `publish.sh` publishes.

## Where to look next

- The rest of the first hour, after Breezy: what it asks of you, in what order, and whether it's clear. `tools/firsthour` plays the first two minutes and lists every word. Brine's tips (`main._all_tips`) read well; nobody's yet followed them in order.
- Looked at in session 2 and good: every house, the three strongholds, the forge, the mine, the Quiet, the reefs, the Attic, all sixteen trials, the amusements in use, the Regional Managers, the friends' boats, the Stair, rain. Not looked at yet: the great foes in the middle of a fight, the theatre, the airship, the cutscenes since the isles were sculpted again.
- `tools/bench/allsheets.sh` puts every model there is on 24 sheets (thirty each, all in the same paint). Go through it once in a while: it found the cave walls, the sea stacks and the wind-bent pine in one go. Next in line: the big mushrooms at Lanternmire, the haystack, the red-roofed well.
- `inn.sh` (houses, reefs, caves, mine, Attic) and `arr.sh` (landing on any isle, by day, night or in the rain) go through the game's own camera. `PICK=x,y` says what's under a point of the picture.
- A test that fails one time in four is telling you something. `lifetest`'s deer had been doing it since before session 1 and it was a real fault. Count only runs that FINISH with nothing wrong: a script that doesn't load prints no FAIL.
- An animal looking for a way round takes about 9 ms once in a while on the test machine. If that ever shows, spread the search over a few frames.
- Things that were see-through at the back: wall panels are hollow. Never stand one out in the open.
- Soft round blurs (`Toon.soft`) are still what the waterspout, the whirlpool, the ghost ship and a few others are made of. `Toon.smoke`, `Toon.fire` and `Toon.streak` are what to use for smoke, fire and wind.
- What the triangles go on: `tools/whatcosts -- home sea mainland`. About 90 bigger models have only one far-off version, or none.
- Big scripts with parts nothing uses any more: two shaders and a hidden wind effect found in session 2. Look again now and then.

## Log

- **t1, before the first session.** Works on every isle, tows, the rent, company, Regional Managers. Whole test list run. Fixed on the way: a great foe could fall off its isle for ever; warm floors on the Stair stopped working if a vent went off under a toad; animals gave up at the first bush; the moth's fight flickered while you were out cold. Downloads: Windows 96.2 MB, Linux 90.4, Mac 90.0 and 93.9, up about 3 MB each for the new models.
- **Session 1 (25 Dec).** The opening doesn't talk over itself: two notes at once, none during a conversation; the first horn gives you a chance; nothing bites on the first crossing; toads on the soft isles come two or three at a time, and winning an isle heals you. Things next to you were being drawn with the detail meant for the horizon (the engine goes by one corner of anything wide): `scripts/nearby.gd`. Rocks, boulders, trees, bushes, ivy, palms, pine bark, snowy pines, icebergs, ice pillars, basalt, the wolves' den and the floating isles sculpted again; ice you can see into. Lanternmire has grass and reeds. The telescope shows you the eight odd things now (six had been hidden behind trees and isles). The night market's got lanterns, customers and soup. E no longer pats a fox as well as getting you out of an amusement. Regional Managers turn up one at a time. Rank sixteen renamed. Speed level with t1. Published as p1: Windows 98.1 MB, Linux 92.3, Mac 91.9 and 95.8, about 1.9 MB up each, all of it the new sculpting. Lesson: new models were better close to and plainer from a distance (pines without snow, grey bergs, olive trees); only `looks.sh` showed it. Always look at both.
- **Session 1, second batch (25 Dec).** Bare rock close to has blocks, grooves and lichen, worked out in the light (`relief()` in the shader; nothing in the download, nothing moved): the cliffs had been the plainest thing in the game. The cottage's slates lie flat; they'd stood on edge through the roof since it was made. Cracked boulders are really cracked (`rock_split`). Soft puffs and sparks change size as they go (`billboard_keep_scale` had never been on). The larder page says what you could cook. *Marks changed:* things on Ruin Isle 372 to 339 and on Stone Isle 312 to 293, because each cracked boulder had about fifteen little black boxes stuck on it for a zigzag and now has none; looked at before and after, and there are more triangles on both isles than there were. Published as p2: Windows 98.2 MB, Linux 92.4, Mac 92.0 and 95.9, up 0.1 MB each. Whole list run on it: 163 of 167 clean, and the other four were the tests' own (a mark since agreed, a boat sunk early, a tougher toad, a coin by a wall), fixed and run again clean.
- **Session 2 (25 Dec).** Looked at everything from where a player stands, and sculpted or mended what let the rest down. Explosions are lumps of fire that cool to soot and come apart; every fire is flames, every chimney, funnel and gun has lumpy sunlit smoke, and you can see the wind go by at sea (the old streaks had been hidden since they were made, and the gust trial's went square on the diagonal). The sea bed's been grown again: branching sea fans, brain coral, chimneys with holes down them, long ruffled kelp, rounder fish, ripples in the sand, and a third fewer triangles. Cave walls and roofs are beds of broken stone; they had been crumpled paper. The Quiet had wall panels standing about with their backs showing; now it's boulders. Every ship that isn't yours has lapped planks, a stem, ribs, a capped rail and a laid deck (`tools/make_ships.py`). Leaves on the mangroves, cypresses and wind-bent pines; real stone and broken surf on the sea stacks (nobody had ever given the foam its noise, so it was a white hoop). *Bugs:* getting the churchyard ready behind the title lit the whole world for a moment; batches of things made bigger were drawn with the detail meant for small ones; the camera with its back to a wall showed you the back of your own head; the telescope's longer captions went under the key hints. Pirates and crabs take turns on the soft isles now, like the toads. The line at the top says which isle it's sending you to. Whole list run: 167 of 167 clean. Speed level with p2. Published as p3: Windows 99.9 MB, Linux 94.1, Mac 93.7 and 97.6, up 1.7 MB each, all of it sculpting.
- **Session 2, second batch (25 Dec).** Animals and foes have hides: warts and blotches on toads, fur, feathers, crab shell, scales, wet skin, and metal on the Foreman (`HIDES` in `beasts.gd`, `hide_of()` and `stands_up()` in the shader). It needs to know where each point is when the creature's stood still; the loader works that out (`Msh._at_rest`), so there's nothing extra in the download, and all fifty take a fifth of a second. Trees have bark (surface 10, and `bark_slot`), birches their dashes, and pines are needles when you're under them. Storm Isle's floor is broken slabs with rain in the cracks, and lightning in them when the King's raging (`storm_floor.gdshader`). Animals that come to see what you're doing get there: any slope used to count as a wall, they'd set off before they'd turned round, and one in three gave up. Now they look for a way round (`fauna.way_to`), or come as near as they can (`tools/bench/manners.sh 32` runs that part over and over, each with a fresh save; `lifetest` gives the deer 45 seconds where it had 26, since it bolts right across a cove first). Published as p4: Windows 100,138,977 bytes, Linux 94,367,017, Apple Silicon 93,940,833, Intel 97,861,362 (0.23 MB up on p3, all of it needles).
