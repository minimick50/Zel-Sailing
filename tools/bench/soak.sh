#!/bin/bash
# soak.sh seeds... : the random-play test with each of those seeds
S=/tmp/claude-0/s/611976034616/scratchpad; export S
one(){ cd $S/hp; mkdir -p $S/xe/sk_$1; XDG_DATA_HOME=$S/xe/sk_$1 timeout 235 $S/godot/Godot_v4.3-stable_linux.x86_64 --headless --fixed-fps 60 res://tools/soaktest.tscn -- $1 > $S/res/sk_$1.txt 2>&1; echo "seed $1: $(grep '\[done\]' $S/res/sk_$1.txt) $(grep -c 'SCRIPT ERROR' $S/res/sk_$1.txt) errors $(grep 'FAIL' $S/res/sk_$1.txt | cut -c1-360)"; }
export -f one; printf "%s\n" "$@" | xargs -P 4 -n1 bash -c 'one "$0"'
