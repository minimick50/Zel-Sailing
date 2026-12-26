#!/bin/bash
S=${S:-$HOME/bench}; cd $S/smoke3; export XDG_DATA_HOME=$S/xe/wm2; rm -rf $XDG_DATA_HOME; mkdir -p "$XDG_DATA_HOME/godot/app_userdata/Seaward Trials"
cp $S/oldsave.json "$XDG_DATA_HOME/godot/app_userdata/Seaward Trials/seaward_trials_save.json"; echo '{"full": 1, "keys": {"E": 85}, "sens": 1.4}' > "$XDG_DATA_HOME/godot/app_userdata/Seaward Trials/settings.json"
openbox > /dev/null 2>&1 & sleep 1
./SeawardTrials.x86_64 --rendering-driver opengl3 > $S/res/_wm.txt 2>&1 & P=$!
sleep 34; xdotool key Return; sleep 8; for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14; do xdotool keydown u; sleep 0.35; xdotool keyup u; sleep 0.5; done; sleep 2; import -window root $S/shots/wn_0.png
xterm -geometry 40x8+500+300 & X=$!; sleep 6; import -window root $S/shots/wn_1.png
kill $X; sleep 3; import -window root $S/shots/wn_2.png
kill $P; grep "SCRIPT\|Parse" $S/res/_wm.txt | head -5
