#!/bin/bash
# first.sh tag isles : the first hour played by tools/firsthour, fresh save, into $S/res/first_<tag>.txt
S=/tmp/claude-0/s/611976034616/scratchpad; cd $S/hp; D=$S/xe/fst_$1_$(date +%s); mkdir -p $D; ISLES=$2 XDG_DATA_HOME=$D timeout 900 $S/godot/Godot_v4.3-stable_linux.x86_64 --headless --fixed-fps 60 res://tools/firsthour.tscn > $S/res/first_$1.txt 2>&1; echo "over $1" >> $S/res/first_$1.txt
