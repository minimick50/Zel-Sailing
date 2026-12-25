#!/bin/bash
# life.sh n: the whole of lifetest, n goes, each with a fresh save folder
S=/tmp/claude-0/s/611976034616/scratchpad; export S TAG=lf$(date +%s)
run(){ i=$1; cd $S/hp7; mkdir -p $S/xe/$TAG$i; f=$S/res/lf_$i.txt; XDG_DATA_HOME=$S/xe/$TAG$i timeout 400 $S/godot/Godot_v4.3-stable_linux.x86_64 --headless --fixed-fps 60 res://tools/lifetest.tscn > $f 2>&1
if grep -q "\[done\] ok=[0-9]* fail=0" $f && ! grep -q "SCRIPT ERROR" $f; then echo clean; else echo "BAD $i $(grep -h 'FAIL\|\[done\]\|SCRIPT ERROR' $f | head -4 | cut -c1-200 | tr '\n' '|')"; fi; }
export -f run; seq 1 $1 | xargs -P 4 -L1 bash -c 'run "$@"' _
