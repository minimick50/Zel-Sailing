#!/bin/bash
# many.sh test n : one test, n goes, each with a fresh save folder
S=/tmp/claude-0/s/611976034616/scratchpad; export S T=$1 TAG=my$(date +%s)
run(){ i=$1; cd $S/hp7; mkdir -p $S/xe/$TAG$i; f=$S/res/my_${T}_$i.txt; XDG_DATA_HOME=$S/xe/$TAG$i timeout 240 $S/godot/Godot_v4.3-stable_linux.x86_64 --headless --fixed-fps 60 res://tools/$T.tscn > $f 2>&1; c=$?
if [ $c = 0 ] && ! grep -q "SCRIPT ERROR\|FAIL" $f; then echo clean; else echo "BAD $i exit $c $(grep -h 'FAIL\|SCRIPT ERROR' $f | head -4 | cut -c1-260 | tr '\n' '|')"; fi; }
export -f run; seq 1 $2 | xargs -P 4 -L1 bash -c 'run "$@"' _
