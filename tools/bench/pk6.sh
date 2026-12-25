#!/bin/bash
# pk1.sh names... : sculpt these island pieces side by side (4 at once) and pack them
S=${S:-$HOME/bench}; cd /home/user/gale-isles/tools/blender
echo $@ | tr ' ' '\n' | xargs -P 4 -I{} bash -c 'timeout ${T:-400} blender -b --python make_managers.py -- --only {} 2>&1 | grep "Error\|verts\|line \|tris" | tail -4'
cd ../..; python3 tools/pack_models.py $@ | tail -2
