#!/bin/bash
S=${S:-$HOME/bench}; cd $S/smoke3; export XDG_DATA_HOME=$S/xe/wm; rm -rf $XDG_DATA_HOME; mkdir -p $XDG_DATA_HOME
openbox > /dev/null 2>&1 & sleep 1
./SeawardTrials.x86_64 --rendering-driver opengl3 > $S/res/_wm.txt 2>&1 & P=$!
sleep 34; import -window root $S/shots/wm_0.png; xdotool search --name "Seaward" getwindowgeometry | tail -2
xdotool key Return; sleep 6; xdotool key space; sleep 9; import -window root $S/shots/wm_1.png
xterm -geometry 40x8+300+200 & sleep 5; import -window root $S/shots/wm_2.png
kill %3 2>/dev/null; pkill xterm; sleep 3; xdotool key Escape; sleep 3; import -window root $S/shots/wm_3.png
xdotool key F11; sleep 4; import -window root $S/shots/wm_4.png; xdotool search --name "Seaward" getwindowgeometry | tail -2
xdotool key Escape; sleep 2; xdotool key Escape; sleep 3; cat "$XDG_DATA_HOME/godot/app_userdata/Seaward Trials/settings.json"; echo
kill $P; grep "SCRIPT\|Parse" $S/res/_wm.txt | head -5
