# Polish log

**State:** RUNNING - the "isles update" (tag t1) is being tested, built and published. No polish session has run yet.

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
5. **Test each finished step, commit it, push it.** Small steps: the usage can run out at any moment.
6. **Publish** when something worth having is finished and tested, and with usage to spare. Whole test list on the final code, build, packaged game played with a new game and an old save, no address in the files, downloads checked against the build.
7. **Set the state line to FINISHED** and add a line to the log.

## Rules

- Downloads are 87 to 93 MB each. Keep them under 100 MB, and take something out before going over. No loss of quality to do it.
- Old saves must load. `main` is never rewritten. The `downloads` branch is always one commit.
- Nothing that looks or reads like somebody else's game. No personal details anywhere in the project, commits or files.
- This game only. The other games on the same account have their own sessions, and they share the same usage.
- Can't be checked here, so never say it was: sound by ear, real Windows and Mac machines, real graphics card speed, a gamepad, how it feels.

## If the machine's been replaced

`S` is a scratch folder (default `~/bench`). It needs Godot 4.3 stable (Linux, plus the export templates) in `$S/godot`, folders `res shots hp hp7 xe`, and `xvfb`, `blender` and `advancecomp` installed. The helpers are in `tools/bench`:

- `ck.sh` loads the game (no output is good), `lint.py` finds names that don't exist.
- `pt.sh test part part` runs one test's parts side by side. `suite7.sh tools/bench/tests.lst` runs the lot (about 25 minutes). `crumbtest` and `feeltest` need real time: `RT=1 hf7.sh crumbtest`.
- `VT=managerview bv.sh args` takes pictures with one of the `*view` or `*look` scenes, `sheet.py` puts them on one sheet.
- `pc.sh folder label places` measures speed. `FULL=1` measures it with everything built.
- `build.sh` builds, `publish.sh` publishes.

## Where to look next

- The whole of the first hour, played as somebody who's never seen it: what it asks of you, in what order, and whether it's clear.
- Things only ever tested and never looked at: company boats sailing beside you, the view through the long telescope, the night market, the claw crane where it is now.
- The isles that have had the least since they were made. Take a picture of every one from the same height and start with the plainest.
- The menus and papers now that there's so much more to list.
- Big scripts with parts nothing uses any more.

## Log

- (nothing yet)
