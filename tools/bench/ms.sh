#!/bin/bash
# ms.sh out cols names... : a sheet of those sculpts, from in front (YAW= to turn them)
S=/tmp/claude-0/s/611976034616/scratchpad; cd $S/hp; O=$1; C=$2; shift 2; R=$(( ($# + C - 1) / C ))
NAMES="$*" COLS=$C OUT=$S/shots/$O.png XDG_DATA_HOME=$S/xe/ms timeout 60 xvfb-run -a -s "-screen 0 1900x1400x24" $S/godot/Godot_v4.3-stable_linux.x86_64 --rendering-driver opengl3 --resolution $((C*380))x$((R*330)) res://tools/msheet.tscn 2>&1 | grep "SCRIPT\|Failed" -A1 | head
