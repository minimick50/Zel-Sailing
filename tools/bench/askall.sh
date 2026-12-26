#!/bin/bash
# askall.sh [seed] : presses E on everything (tools/asktest), four parts at once, a new voyage and then a rich one
S=${S:-$HOME/bench}; cd "$(dirname "$0")/../.."; export S SEED=${1:-5}
one() { PART=$1/4 RICH=$2 XDG_DATA_HOME=$S/xe/ask$1$2 timeout ${LIM:-900} $S/godot/Godot_v4.3-stable_linux.x86_64 --headless --fixed-fps 60 res://tools/asktest.tscn 2>&1 | grep "^\[\|SCRIPT\|  at: .*res://" | grep -v "^\[ok" | cut -c1-260 > $S/res/ask_$1$2.txt; }
export -f one; for r in "" 1; do printf "%s\n" 1 2 3 4 | xargs -P 4 -I{} bash -c "one {} $r"; done; cat $S/res/ask_[1-4].txt $S/res/ask_[1-4]1.txt
