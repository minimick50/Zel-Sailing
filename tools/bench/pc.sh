#!/bin/bash
# perfcheck: pc.sh <dir> <label>
S=${S:-$HOME/bench}; cd $1; XDG_DATA_HOME=$S/xe/pc_$2 timeout 260 xvfb-run -a -s "-screen 0 1280x720x24" $S/godot/Godot_v4.3-stable_linux.x86_64 --rendering-driver opengl3 --resolution 480x270 res://tools/perfcheck.tscn -- ${@:3} 2>&1 | grep -E "perf\]|SCRIPT" | sort | uniq -c | sort -k1nr | head -14 | cut -c1-200 | sed "s/^/$2 /"
