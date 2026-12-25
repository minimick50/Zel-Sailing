#!/bin/bash
# pk7.sh names... : make_nature.py, four at once, then pack
S=${S:-$HOME/bench}; cd "$(dirname "$0")/../.."/tools/blender
echo $@ | tr ' ' '\n' | xargs -P 4 -I{} bash -c 'timeout ${T:-110} blender -b --python make_nature.py -- --only {} 2>&1 | grep "Error\|line \|tris\|triangles\|box" | tail -5'
cd ../..; python3 tools/pack_models.py $@ | tail -5
