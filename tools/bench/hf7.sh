#!/bin/bash
# hf7.sh test[:parts] in copy hp7, fixed clock; real time if RT is set
S=/tmp/claude-0/s/611976034616/scratchpad; t=${1%%:*}; k=${1//[:,]/_}; [ "$t" != "$1" ] && export ONLY=${1#*:}; cd $S/hp7; export XDG_DATA_HOME=$S/xe/s$k; rm -rf $XDG_DATA_HOME; mkdir -p $XDG_DATA_HOME
FX="--fixed-fps 60"; [ "$t" = steadytest ] && FX="--fixed-fps 144"; O=$S/res/_7f.txt; [ -n "$RT" ] && { FX=""; O=$S/res/_7l.txt; }
timeout 240 $S/godot/Godot_v4.3-stable_linux.x86_64 --headless $FX res://tools/$t.tscn > $S/res/s7_$k.log 2>&1; c=$?
f=$(grep -c "FAIL" $S/res/s7_$k.log); e=$(grep "SCRIPT ERROR" $S/res/s7_$k.log | grep -vc "save_png\|get_image"); echo "$1 exit=$c fail=$f err=$e" >> $O
[ "$c$f$e" != "000" ] && cp $S/res/s7_$k.log $S/res/bad_$k$([ -n "$RT" ] && echo _rt).log; true
