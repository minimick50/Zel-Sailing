#!/bin/bash
# cu.sh models... : walks up to each of them (tools/closeup), 3 processes; pictures in shots/close
S=${S:-$HOME/bench}; cd "$(dirname "$0")/../.."; mkdir -p $S/shots/close; n=0; a=("$@"); k=$(( (${#a[@]} + 2) / 3 ))
for i in 0 1 2; do p=("${a[@]:$((i*k)):$k}"); [ ${#p[@]} -gt 0 ] && (SHOTS=$S/shots/close XDG_DATA_HOME=$S/xe/cu$i timeout ${LIM:-112} xvfb-run -a -s "-screen 0 1280x720x24" $S/godot/Godot_v4.3-stable_linux.x86_64 --rendering-driver opengl3 --resolution ${RES:-640x360} res://tools/closeup.tscn -- "${p[@]}" 2>&1 | grep "SCRIPT" -A2 | head -3) & done; wait
f=(); for m in "${a[@]}"; do f+=($S/shots/close/close_$m.png); done; python3 $S/sheet.py $S/shots/${O:-close}.png 3 640 360 "${f[@]}"
