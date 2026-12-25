#!/bin/bash
# ck.sh: loads the game; prints script errors and fails if there are any
S=${S:-$HOME/bench}; cd "$(dirname "$0")/../.."
o=$(XDG_DATA_HOME=$S/xe/ck timeout 50 $S/godot/Godot_v4.3-stable_linux.x86_64 --headless --quit-after ${1:-8} 2>&1 | grep -E "SCRIPT ERROR|Parse Error|at: |ERROR: " | grep -v "Parameter \"m\"\|mesh_storage\|dummy\|Global uniform\|resources still in use at exit\|core/io/resource.cpp:604\|core/object/object.cpp:2284" | awk '!s[$0]++' | head -${2:-10})
[ -z "$o" ] || { echo "$o"; exit 1; }
