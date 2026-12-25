#!/bin/bash
# pkgplay.sh new|old : the packaged game under its own screen, by key presses
S=${S:-$HOME/bench}; cd $S/smoke3; export XDG_DATA_HOME=$S/xe/pp_$1; rm -rf $XDG_DATA_HOME; mkdir -p "$XDG_DATA_HOME/godot/app_userdata/Seaward Trials"
[ $1 = old ] && cp $S/oldsave.json "$XDG_DATA_HOME/godot/app_userdata/Seaward Trials/seaward_trials_save.json"
./SeawardTrials.x86_64 --rendering-driver opengl3 --resolution 800x450 > $S/res/_pp_$1.txt 2>&1 & P=$!
sleep 32; import -window root $S/shots/pp_$1_0.png; python3 $S/keys.py Return; sleep 9; import -window root $S/shots/pp_$1_1.png
if [ $1 = new ]; then sleep 9; import -window root $S/shots/pp_$1_2.png; python3 $S/keys.py space; sleep 6; import -window root $S/shots/pp_$1_3.png; python3 $S/keys.py w:1.6 q x; sleep 3; import -window root $S/shots/pp_$1_4.png
else python3 $S/keys.py e e e e e e e e; sleep 3; import -window root $S/shots/pp_$1_2.png; python3 $S/keys.py Escape; sleep 3; import -window root $S/shots/pp_$1_3.png; python3 $S/keys.py Down Return; sleep 3; import -window root $S/shots/pp_$1_4.png; fi
kill $P; grep "SCRIPT\|Parse" $S/res/_pp_$1.txt | head -5
