#!/bin/bash
# fh.sh : the first few minutes, new and old, side by side; what was read, and how much at once
S=${S:-$HOME/bench}; cd "$(dirname "$0")/../.."
run(){ (export XDG_DATA_HOME=$S/xe/fh$1; rm -rf $S/xe/fh$1; mkdir -p "$XDG_DATA_HOME/godot/app_userdata/Seaward Trials"; OLD=$2 timeout 100 $S/godot/Godot_v4.3-stable_linux.x86_64 --headless --fixed-fps 60 --path . res://tools/firsthour.tscn > $S/res/first_$1.log 2>&1); }
run new "" & run old $S/oldsave.json & wait
