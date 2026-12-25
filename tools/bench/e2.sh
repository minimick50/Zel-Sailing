#!/bin/bash
S=${S:-$HOME/bench}; export XDG_DATA_HOME=$S/xe/e$1; mkdir -p $XDG_DATA_HOME; cd $S/hp7
timeout 150 $S/godot/Godot_v4.3-stable_linux.x86_64 --headless --fixed-fps 60 res://tools/e2e.tscn > $S/res/e2e_$1.log 2>&1
grep -h "FAIL\|boss defeated" $S/res/e2e_$1.log | cut -c1-100
