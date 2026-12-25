#!/bin/bash
# af.sh "isle isle" "isle isle" : where you'd be stood on nothing (tools/afloat), four lots at once
S=/tmp/claude-0/s/611976034616/scratchpad; export S; cd ${D:-/home/user/gale-isles}
one(){ k=$(echo $1 | md5sum | cut -c1-6); XDG_DATA_HOME=$S/xe/af_$k timeout ${T:-400} xvfb-run -a -s "-screen 0 640x360x24" $S/godot/Godot_v4.3-stable_linux.x86_64 --rendering-driver opengl3 --resolution 160x90 res://tools/afloat.tscn -- $1 2>&1 | grep "afloat\]\|SCRIPT ERR"; }
export -f one; printf "%s\n" "$@" | xargs -P 4 -d '\n' -n1 bash -c 'one "$0"'
