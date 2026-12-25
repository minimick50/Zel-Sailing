#!/bin/bash
# manners.sh n: the animals' manners, n goes with a fresh save folder each. Only a finished run with nothing wrong is clean.
S=/tmp/claude-0/s/611976034616/scratchpad; export S TAG=mn$(date +%s)
run(){ i=$1; cd $S/hp7; mkdir -p $S/xe/$TAG$i; f=$S/res/mn_$i.txt; ONLY=manners XDG_DATA_HOME=$S/xe/$TAG$i timeout 100 $S/godot/Godot_v4.3-stable_linux.x86_64 --headless --fixed-fps 60 res://tools/lifetest.tscn -- manners > $f 2>&1
if grep -q "\[done\] ok=11 fail=0" $f && ! grep -q "SCRIPT ERROR" $f; then echo clean; else echo "BAD $i $(grep -h 'FAIL\|\[done\]\|SCRIPT ERROR' $f | head -3 | cut -c1-120 | tr '\n' '|')"; fi; }
export -f run; seq 1 $1 | xargs -P 4 -L1 bash -c 'run "$@"' _ | sort | uniq -c
