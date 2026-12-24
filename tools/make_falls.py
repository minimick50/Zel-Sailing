"""Hangs the Society's hoops: python3 tools/make_falls.py

For each hill it tries a few hundred ways down, and keeps the one that bends the most while
staying clear of the ground, over water at the end, and possible: a glider loses about 22 cm for
every metre it goes, and nobody can go further than that. Prints the table for scripts/falls.gd.
"""
import json
import math
import os
import struct
import sys
import zlib

import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.append(os.path.join(ROOT, "tools", "blender"))
import lands  # noqa
from land import ISLES
SINK = 0.218
# hill: hoops, how far apart, how sharply it bends (degrees), how many of them throw you upward
HILLS = {"breezy": (4, 10, 24, 1), "stone": (5, 10, 28, 1), "gull": (6, 11, 38, 2), "hookspire": (6, 10, 36, 2),
         "ember": (6, 10, 42, 3), "fort": (7, 10, 46, 4), "rimehold": (8, 12, 50, 3), "mainland": (11, 13, 54, 3)}
LIFT = 3.6
ROOFS = {"rimehold": 10.5, "ember": 99.0, "fort": 9.5}      # nobody flies through the longhouse


def load():
    raw = open(os.path.join(ROOT, "land", "isles.dat"), "rb").read()
    d = zlib.decompress(raw[4:])
    n = struct.unpack("<I", d[:4])[0]
    return json.loads(d[4:4 + n]), d, 4 + n


def main():
    table, d, base = load()
    spots = {k: v["at"] for k, v in table.items() if k != "sea"}
    grids = {}
    for k in spots:
        g = table[k]["grid"]
        grids[k] = (g, np.frombuffer(d, "<i2", g[2] * g[3], base + table[k]["from"]).reshape(g[3], g[2]) * 0.01)

    def ground(wx, wz):
        """The highest thing within a couple of metres, on any isle."""
        best = -5.0
        for k, (cx, cz) in spots.items():
            g, H = grids[k]
            i, j = int(round(wx - cx - g[0])), int(round(wz - cz - g[1]))
            if 0 <= i < g[2] and 0 <= j < g[3]:
                best = max(best, float(H[max(j - 1, 0):j + 2, max(i - 1, 0):i + 2].max()))
        return best

    for key, (n, gap, bend, lifts) in HILLS.items():
        v, (cx, cz) = table[key], spots[key]
        g, H = grids[key]
        x0, z0 = v["look"]
        top = float(H[int(round(z0 - g[1])), int(round(x0 - g[0]))]) + 1.2
        trees = [(q[1], q[3], q[2] + q[5] * 1.35, 2.4) for q in v["grow"] if q[0] == 0]
        dice = np.random.default_rng(sum(map(ord, key)))
        best = None

        def free(i, last, t, px, py, pz):
            if i == 0 and t < 0.25:
                return True
            if math.hypot(px, pz) < v["r"] * 0.95 and py < ROOFS.get(key, 0.0):
                return False
            # Nor in at anybody's window.
            if any(min(math.hypot(px - e[0], pz - e[1]) for e in (q[0], q[5])) < q[1] + 1.5 and py < q[2] + 7.5 for q in ISLES[key].quarters):
                return False
            if py - ground(cx + px, cz + pz) < (0.4 if last and t > 0.8 else 0.5 if i == 0 else 2.1):
                return False
            return not any(math.hypot(px - a, pz - b) < r + 1.4 and py < h + 1.6 for a, b, h, r in trees)

        for go in range(1500):
            x, y, z, on, bent = x0, top, z0, [], 0.0
            head, side = dice.uniform(0, math.tau), dice.choice([-1, 1])
            ups = set(dice.choice(np.arange(1, n - 1), lifts, replace=False)) if lifts else set()
            for i in range(n + 1):
                last = i == n
                rise = LIFT if i > 0 and (i - 1) in ups else 0.0
                for attempt in range(1 if i == 0 else 16):
                    s2 = -side if dice.random() < 0.45 else side
                    turn = 0.0 if i == 0 else s2 * math.radians(bend) * dice.uniform(0.35, 1.0)
                    way, step = head + turn, gap * dice.uniform(0.85, 1.25)
                    if last:
                        # Down to the water, straight on, as far as it takes.
                        step = (y + rise - 1.9) / (SINK + 0.06)
                        if not 4.0 < step < 46.0:
                            break
                        ny = 0.5
                    else:
                        ny = y + rise - SINK * step - dice.uniform(0.01, 0.10) * step - (dice.uniform(0.6, 1.6) if rise else 0.0)
                        if ny < 2.3:
                            continue
                    nx, nz = x + math.cos(way) * step, z + math.sin(way) * step
                    if last and max(ground(cx + nx + a, cz + nz + b) for a, b in ((0, 0), (4, 0), (-4, 0), (0, 4), (0, -4))) > -0.6:
                        continue
                    if all(free(i, last, t, x + (nx - x) * t, y + rise * min(t * 3, 1) + (ny - y - rise) * t, z + (nz - z) * t) for t in np.linspace(0.12 if i == 0 else 0.0, 1.0, 7)):
                        break
                else:
                    break
                if last and not 4.0 < step < 46.0:
                    break
                on.append((nx, ny, nz, i in ups))
                bent += abs(turn)
                head, side, x, y, z = way, s2, nx, ny, nz
            if len(on) == n + 1:
                low = sum(1 for q in on[:-1] if q[1] - ground(cx + q[0], cz + q[2]) < 9.0 and ground(cx + q[0], cz + q[2]) > 0.3)
                score = bent + 0.35 * low
                if best is None or score > best[0]:
                    best = (score, on)
        if best is None:
            print("# %s: no way down" % key)
            continue
        on = best[1]
        print('	"%s": [%s],' % (key, ", ".join("[%.1f, %.1f, %.1f%s]" % (q[0], q[1], q[2], ", 1" if q[3] else "") for q in on)))


if __name__ == "__main__":
    main()
