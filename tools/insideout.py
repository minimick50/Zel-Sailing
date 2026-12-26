"""Which bits of which sculpts are inside out? pack_models turns closed lumps the right way out by itself, so this is for
finding out which of the tools is making them like that. Run it after making anything.

    python3 tools/insideout.py [names]
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import pack_models  # noqa

HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sculpts")

if __name__ == "__main__":
    names = sys.argv[1:] or sorted(f[:-4] for f in os.listdir(HERE) if f.endswith(".glb"))
    total = 0
    for n in names:
        m, _ = pack_models.read_glb(os.path.join(HERE, n + ".glb"))
        P, T = m["POSITION"].astype(float), m["I"].astype(np.int64)
        sure = pack_models.inside_out(P, T)
        bad = pack_models.inside_out(P, T, 0.80)
        if bad:
            total += 1
            print("%-22s %4d lumps inside out, %5d of %6d triangles, %d of them open at an end (a lining?), e.g. round %s" % (n, len(bad), sum(len(i) for i, _ in bad), len(T), len(bad) - len(sure), np.round(bad[0][1], 2)))
    print("%d of %d models have something inside out" % (total, len(names)))
