#!/bin/bash
# arr.sh sheet isles... : what you see on landing (tools/arriveview), 3 at once; env TOD RAIN HUD TAG
S=${S:-~/bench}; cd "$(dirname "$0")/../.."; O=$S/shots/arr; mkdir -p $O; N=$1; shift; a=("$@"); k=$(( (${#a[@]} + 2) / 3 ))
for i in 0 1 2; do p=("${a[@]:$((i*k)):$k}"); [ ${#p[@]} -gt 0 ] && (SHOTS=$O XDG_DATA_HOME=$S/xe/av$i timeout ${LIM:-114} xvfb-run -a -s "-screen 0 1280x720x24" $S/godot/Godot_v4.3-stable_linux.x86_64 --rendering-driver opengl3 --resolution 640x360 res://tools/arriveview.tscn -- "${p[@]}" 2>&1 | grep "SCRIPT" -A2 | head -3) & done; wait
f=(); for m in "${a[@]}"; do f+=("$O/arrive_$m$TAG.png"); done; python3 $S/sheet.py $S/shots/$N.png 4 480 270 "${f[@]}"
