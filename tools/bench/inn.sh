#!/bin/bash
# inn.sh sheet "args" "args"... : insideview pictures; each quoted lot runs alongside the others. TOD=
S=${S:-~/bench}; cd "$(dirname "$0")/../.."; export S SHOTS=$S/shots/inn; mkdir -p $SHOTS; rm -f $S/shots/inn/in_*.png; out=$1; shift
one() { k=$(echo $1 | md5sum | cut -c1-6); XDG_DATA_HOME=$S/xe/inn_$k timeout 112 xvfb-run -a -s "-screen 0 1280x720x24" $S/godot/Godot_v4.3-stable_linux.x86_64 --rendering-driver opengl3 --resolution 640x360 --fixed-fps 24 res://tools/insideview.tscn -- $1 > $S/res/inn_$k.log 2>&1; grep "SCRIPT ERROR" -A1 $S/res/inn_$k.log | head -4; }
export -f one; printf "%s\n" "$@" | xargs -P 4 -d '\n' -n1 bash -c 'one "$0"'
ls $SHOTS/in_*.png | xargs -n1 basename; python3 $S/sheet.py $S/shots/$out.png ${COLS:-4} 480 270 $(ls -tr $SHOTS/in_*.png)
