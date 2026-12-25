#!/bin/bash
# allsheets.sh : every model there is, thirty to a sheet, four sheets at once, in shots/all
S=${S:-$HOME/bench}; cd "$(dirname "$0")/../.."; mkdir -p $S/shots/all
one() { i=$1; shift; NAMES="$*" COLS=6 OUT=$S/shots/all/all_$i.png XDG_DATA_HOME=$S/xe/as$i timeout 100 xvfb-run -a -s "-screen 0 2300x1700x24" $S/godot/Godot_v4.3-stable_linux.x86_64 --rendering-driver opengl3 --resolution 2280x1650 res://tools/msheet.tscn > /dev/null 2>&1; }
export -f one; export S
ls models/*.msh | xargs -n1 basename | sed 's/.msh//' | xargs -n30 | nl -v0 -nrz -w2 -s' ' | xargs -P 4 -L1 bash -c 'one "$@"' _
