#!/bin/bash
# usage: sheet.sh out scale who[:dist:focus[:mode]] ...   four views each, stacked
S=${S:-$HOME/bench}; O=$1; K=$2; shift 2; L=()
n=0
for w in "$@"; do IFS=: read a d f m <<< "$w"; $S/rig.sh $a sh_$a ${m:-rest} ${d:-4.4} ${f:-1.08} & L+=("rig_sh_$a.png"); n=$((n+1)); [ $((n%3)) = 0 ] && wait; done; wait
cd $S/shots && python3 - "$O" "$K" "${L[@]}" <<'P'
import sys
from PIL import Image
a=[Image.open(f).convert('RGB') for f in sys.argv[3:]]
k=float(sys.argv[2]); a=[i.resize((int(i.width*k),int(i.height*k))) for i in a]
cols=1 if len(a)<3 else 2
w=max(i.width for i in a); h=max(i.height for i in a)
o=Image.new('RGB',(w*cols,h*((len(a)+cols-1)//cols)))
for n,i in enumerate(a): o.paste(i,((n%cols)*w,(n//cols)*h))
o.save(sys.argv[1]+'.png'); print(o.size)
P
