#!/bin/bash
# cv.sh sheet isles... : their cliffs, from close to (tools/cliffview), 3 at once
S=${S:-$HOME/bench}; cd "$(dirname "$0")/../.."; O=$S/shots/cliff; mkdir -p $O; N=$1; shift; n=0; a=("$@"); k=$(( (${#a[@]} + 2) / 3 ))
for i in 0 1 2; do p=("${a[@]:$((i*k)):$k}"); [ ${#p[@]} -gt 0 ] && (SHOTS=$O XDG_DATA_HOME=$S/xe/cv$i timeout ${LIM:-114} xvfb-run -a -s "-screen 0 1280x720x24" $S/godot/Godot_v4.3-stable_linux.x86_64 --rendering-driver opengl3 --resolution 640x360 res://tools/cliffview.tscn -- "${p[@]}" 2>&1 | grep "SCRIPT" -A2 | head -3) & done; wait
f=(); for m in "${a[@]}"; do for w in foot edge; do [ -f $O/cliff_${m}_$w.png ] && f+=($O/cliff_${m}_$w.png); done; done; python3 $S/sheet.py $S/shots/$N.png 3 640 360 "${f[@]}"
