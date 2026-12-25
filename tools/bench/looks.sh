#!/bin/bash
# looks.sh : takes the pictures in docs/looks again, as the game is now, and puts them in $S/shots/looks beside the kept
# ones. LOOK at them. KEEP=1 makes the new ones the ones to beat; only for when they are at least as good, everywhere.
S=${S:-$HOME/bench}; G=$S/godot/Godot_v4.3-stable_linux.x86_64; R=$(cd "$(dirname "$0")/../.." && pwd); O=$S/shots/looks; mkdir -p $O/isles; cd $R
run() { XDG_DATA_HOME=$S/xe/looks_$1 timeout 200 xvfb-run -a -s "-screen 0 1280x900x24" $G --rendering-driver opengl3 "${@:2}" 2>&1 | grep "SCRIPT\|SHADER" | head -3; }
OUT=$O/people.png run p res://tools/castview.tscn &
export WALK=0 SHOTS=$O/isles
run a --resolution 640x360 res://tools/isleview.tscn -- Home_Isle Breezy_Isle Stone_Isle Ruin_Isle Gull_Rock "Brawler's_Ring" "Clinker's_Rock" &
run b --resolution 640x360 res://tools/isleview.tscn -- Windspire_Islet Redsail_Fort Hookspire Emberwick_Isle "Wreckers'_Reach" Rimehold Lanternmire &
run c --resolution 640x360 res://tools/isleview.tscn -- Driftmarket Lenswick The_Mainland The_Plot Wolf_Skerry The_Calving Storm_Isle &
(XDG_DATA_HOME=$S/xe/looks_q timeout 200 xvfb-run -a -s "-screen 0 640x360x24" $G --rendering-driver opengl3 --resolution 320x180 res://tools/qualitytest.tscn 2>&1 | grep "\[quality\]") &
wait
python3 - "$O" "$R/docs/looks" "$KEEP" <<'P'
import sys, glob, os
from PIL import Image, ImageDraw
o, d, keep = sys.argv[1:4]
f = sorted(glob.glob(o + '/isles/*_0.png')); c, w, h = 4, 480, 270
s = Image.new('RGB', (c * w, -(-len(f) // c) * h))
for i, p in enumerate(f):
    im = Image.open(p).convert('RGB').resize((w, h)); ImageDraw.Draw(im).text((6, 4), os.path.basename(p)[5:-6].replace('_', ' '), fill=(255, 255, 255)); s.paste(im, (i % c * w, i // c * h))
new = {'isles': s, 'people': Image.open(o + '/people.png').convert('RGB')}
for n, im in new.items():
    old = Image.open('%s/%s.jpg' % (d, n)).convert('RGB') if os.path.exists('%s/%s.jpg' % (d, n)) else im
    both = Image.new('RGB', (old.size[0] + im.size[0] + 20, max(old.size[1], im.size[1])), (255, 0, 255)); both.paste(old, (0, 0)); both.paste(im, (old.size[0] + 20, 0))
    both.save('%s/%s_then_and_now.jpg' % (o, n), quality=85); print('%s/%s_then_and_now.jpg' % (o, n))
    if keep: im.save('%s/%s.jpg' % (d, n), quality=82)
P
