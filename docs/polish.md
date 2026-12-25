# Polish log

**State:** FINISHED - the "isles update" (tag t1) is built, tested and published. No polish session has run yet.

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

- The whole of the first hour, played as somebody who's never seen it: what it asks of you, in what order, and whether it's clear.
- Things only ever tested and never looked at: company boats sailing beside you, the view through the long telescope, the night market, the claw crane where it is now.
- The isles that have had the least since they were made. Take a picture of every one from the same height and start with the plainest.
- The first minute of a new game: a welcome, three notes, a control list and a prompt are all on the screen at once.
- Coming back with an old save drops four notes and a letter on you together.
- The menus and papers now that there's so much more to list.
- Big scripts with parts nothing uses any more.

## Log

- **t1, before the first session.** Works on every isle, tows, the rent, company, Regional Managers. Whole test list run. Fixed on the way: a great foe could fall off its isle for ever; warm floors on the Stair stopped working if a vent went off under a toad; animals gave up at the first bush; the moth's fight flickered while you were out cold. Downloads: Windows 96.2 MB, Linux 90.4, Mac 90.0 and 93.9, up about 3 MB each for the new models.
