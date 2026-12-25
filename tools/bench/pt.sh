#!/bin/bash
# pt.sh test parts [parts...] : any test that takes ONLY, its parts side by side
S=${S:-$HOME/bench}; $S/sync.sh; cd $S/hp; export TT=$1; shift
e=$(timeout 40 $S/godot/Godot_v4.3-stable_linux.x86_64 --headless --check-only -s res://tools/$TT.gd 2>&1 | grep "Parse Error\|gd:[0-9]" | head -8); [ -z "$e" ] || { echo "$e"; exit 1; }
one() { export ONLY=$1; k=${TT}_$(echo $1 | tr ', ' '__'); export XDG_DATA_HOME=$S/xe/$k; rm -rf $XDG_DATA_HOME; mkdir -p $XDG_DATA_HOME; timeout ${T:-110} $S/godot/Godot_v4.3-stable_linux.x86_64 --headless --fixed-fps 60 res://tools/$TT.tscn > $S/res/$k.log 2>&1 & p=$!; while kill -0 $p 2>/dev/null; do sleep 0.7; if grep -q "at: .*res://tools/$TT.gd" $S/res/$k.log; then sleep 1; pkill -P $p; kill $p 2>/dev/null; fi; done; echo "== $1: $(grep "done ok" $S/res/$k.log)"; grep "FAIL" $S/res/$k.log | cut -c1-${W:-300}; [ -n "$V" ] && grep "^      \|ok   " $S/res/$k.log | cut -c1-200; grep "SCRIPT ERROR" -A2 $S/res/$k.log | awk '!s[$0]++' | head -${E:-6}; }
export -f one; export S; printf "%s\n" "$@" | xargs -P 4 -n1 bash -c 'one $0'
