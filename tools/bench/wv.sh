#!/bin/bash
# wv.sh "args"... : worksview pictures from the working tree (4 at once)
RES=${RES:-640x360} T=${T:-85} VT=worksview ${S:-$HOME/bench}/bv.sh "$@"
