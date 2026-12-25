#!/bin/bash
# bv.sh "args" "args" : battle pictures, side by side
S=${S:-$HOME/bench}; cd "$(dirname "$0")/../.."; export OUT=$S/shots/battle; mkdir -p $OUT
one() { k=$(echo $1 | md5sum | cut -c1-6); XDG_DATA_HOME=$S/xe/bv_$k timeout ${T:-112} xvfb-run -a -s "-screen 0 1280x720x24" $S/godot/Godot_v4.3-stable_linux.x86_64 --rendering-driver opengl3 --resolution ${RES:-640x360} --fixed-fps 12 res://tools/${VT:-battleview}.tscn -- $1 > $S/res/bv_$k.log 2>&1; grep "SCRIPT ERROR" -A1 $S/res/bv_$k.log | head -4; }
export -f one; export S; printf "%s\n" "$@" | xargs -P 4 -d '\n' -n1 bash -c 'one "$0"'
