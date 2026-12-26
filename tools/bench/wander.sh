#!/bin/bash
# wander.sh sheet isles... : places out of a hat on each isle (tools/wander), 3 isles at once, a sheet each; env N SEED TOD RAIN WON
S=${S:-$HOME/bench}; cd "$(dirname "$0")/../.."; O=$S/shots/wander; mkdir -p $O; N_=$1; shift; export S O N_
one() { SHOTS=$O XDG_DATA_HOME=$S/xe/wd_$1 timeout ${LIM:-240} xvfb-run -a -s "-screen 0 1280x720x24" $S/godot/Godot_v4.3-stable_linux.x86_64 --rendering-driver opengl3 --resolution 768x432 res://tools/wander.tscn -- $1 2>&1 | grep "SCRIPT\|\[wander\]" > $O/$1.txt
	python3 $S/sheet.py $S/shots/${N_}_$1.png 4 480 270 $O/wander_$1_?.png; }
export -f one; printf "%s\n" "$@" | xargs -d '\n' -P 3 -n1 bash -c 'one "$0"'
