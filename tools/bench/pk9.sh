#!/bin/bash
# pk9.sh script names... : that blender script, four at once
S=${S:-$HOME/bench}; cd "$(dirname "$0")/../../tools/blender"; export F=$1; shift
echo $@ | tr ' ' '\n' | xargs -P 4 -I{} bash -c 'timeout ${T:-118} blender -b --python $F.py -- --only {} 2>&1 | grep "Error\|line \|tris\|triangles\|verts" | tail -9'
