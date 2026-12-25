#!/bin/bash
# suite7.sh [list] : own copy (hp7) of the game as it is now; the whole list, then what failed again in real time
S=${S:-$HOME/bench}; mkdir -p $S/hp7; cd /home/user/gale-isles; cp -r $S/hp/. $S/hp7/; rm -rf $S/hp7/tools; cp -r scripts shaders land tools docs project.godot $S/hp7/
sed -i 's/await RenderingServer\.frame_post_draw/await Engine.get_main_loop().process_frame/g; s/get_viewport()\.get_texture()\.get_image()\.save_png(\(.*\))$/str(\1)/' $S/hp7/tools/*.gd
L=${1:-$S/run7.lst}; : > $S/res/_7f.txt; : > $S/res/_7l.txt; xargs -P ${P:-4} -n1 $S/hf7.sh < $L > /dev/null 2>&1
echo "ran $(grep -c exit= $S/res/_7f.txt) of $(wc -l < $L), clean $(grep -c 'exit=0 fail=0 err=0' $S/res/_7f.txt)"; grep -v "exit=0 fail=0 err=0" $S/res/_7f.txt
grep -v "exit=0 fail=0 err=0" $S/res/_7f.txt | cut -d' ' -f1 > $S/res/_7a.lst
[ -z "$ONCE" ] && { RT=1 xargs -P ${P:-4} -n1 $S/hf7.sh < $S/res/_7a.lst > /dev/null 2>&1; echo "still, in real time:"; grep -v "exit=0 fail=0 err=0" $S/res/_7l.txt; }; echo SUITE DONE
