"""Brambles round a chest: canes as thick as your wrist that come up, go over and come down again, hooks, leaves, and a few
blackberries for whoever's patient. The same colours by number as tools/make_boat.py. Writes into sculpts/.

    python3 tools/make_bramble.py && python3 tools/pack_models.py bramble
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_boat import DARK, HULL, PAINT, RED, ROPE, UP_, Boat  # noqa
from make_leaves import unit  # noqa
from make_reef import bendy  # noqa
from make_shrooms import TAU  # noqa


def canes():
    """Ten or so of the big ones and twice that of the thin, in a ring 2.4 across the middle with a gap to see the chest by."""
    g = np.random.default_rng(11)
    out = []
    for i in range(34):
        big = i < 13
        a = (i + g.uniform(-0.3, 0.3)) / (13 if big else 21) * TAU
        r0 = g.uniform(1.75, 2.35)
        turn = g.uniform(0.7, 1.7) * (1 if g.random() < 0.6 else -1) * (1.0 if big else 0.8)
        high = g.uniform(1.7, 2.9) if big else g.uniform(0.9, 2.1)
        pts = []
        for u in np.linspace(0, 1, 6):
            b = a + turn * u
            r = r0 + (0.35 * np.sin(u * np.pi) - 0.10) * g.uniform(0.6, 1.3)
            y = high * np.sin(np.pi * min(u * 0.93, 1.0)) ** 0.75 - (0.18 if u in (0.0, 1.0) else 0)
            pts.append((np.cos(b) * r, y, np.sin(b) * r))
        out.append((big, g.uniform(0.060, 0.085) if big else g.uniform(0.024, 0.036), pts, g.uniform(0.85, 1.15)))
    return out


def leaf(h, p, d, n, L, pale):
    """Folded down the middle, with teeth."""
    s = unit(np.cross(d, n))
    n = unit(np.cross(s, d))
    if h.level == 0:
        us = np.array([0, 0.30, 0.44, 0.68, 1.0])
        ws = np.array([0.06, 0.42, 0.33, 0.29, 0.0])
    else:
        us, ws = np.array([0, 0.35, 1.0]), np.array([0.05, 0.42, 0.0])
    mid = p + np.outer(us * L, d) - np.outer(us ** 2 * L * 0.30, n)
    for q in (1, -1):
        edge = mid + np.outer(ws * L * q, s) + np.outer(ws * L * 0.34, n)
        for back in (False, True):
            h.strip(np.stack((mid, edge), 1), PAINT, 1.0, np.stack((np.full(len(us), 0.74), 0.88 + 0.22 * us), 1) * pale * (0.78 if back else 1.0), turn=(q > 0) != back, both=False)


def bramble():
    lot = canes()
    h = Boat()
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(3)
        for i, (big, th, pts, pale) in enumerate(lot):
            if lod == 2 and not big and i % 2:
                continue
            P = bendy(pts, ([26, 11, 6] if big else [18, 8, 4])[lod])
            u = np.linspace(0, 1, len(P))
            if lod < 2:
                P = P + g.normal(0, 0.014, P.shape) * (big + 0.4)
            h.tube(P, th * (1.0 - 0.62 * u) * (1 + 0.10 * np.sin(u * 40) * (lod == 0)), [8 if big else 5, 5 if big else 4, 3][lod], HULL, np.interp(P[:, 1], [0, 0.9], [0.66, 1.0]), pale * (0.95 + 0.25 * u))
            T = unit(np.gradient(P, axis=0))
            # Hooks, all leaning back the way it came, which is what makes them so hard to leave.
            for k in range(([17, 7, 0] if big else [8, 3, 0])[lod]):
                q = 1 + int(g.random() * (len(P) - 2))
                a = g.uniform(0, TAU)
                x = unit(np.cross(T[q], UP_ + 0.01))
                y = np.cross(T[q], x)
                d = unit(x * np.cos(a) + y * np.sin(a) - T[q] * 0.45)
                r = th * (1 - 0.62 * u[q])
                b, L = P[q] + d * r * 0.6, (0.135 if big else 0.075) * g.uniform(0.8, 1.25)
                h.tube([b, b + d * L * 0.55, b + d * L - T[q] * L * 0.35], [0.026 if big else 0.014, 0.014 if big else 0.008, 0.001], 5 if lod == 0 else 3, ROPE, 1.0, [0.8, 1.0, 1.12])
            # Three to a stalk, and more of them where there's light.
            for k in range(([13, 9, 4] if big else [11, 7, 3])[lod]):
                q = 1 + int(g.random() ** 0.8 * (len(P) - 2))
                a = g.uniform(0, TAU)
                x = unit(np.cross(T[q], UP_ + 0.01))
                y = np.cross(T[q], x)
                d = unit(x * np.cos(a) + y * np.sin(a) + UP_ * 0.35)
                at = P[q] + d * g.uniform(0.08, 0.20)
                size = g.uniform(0.19, 0.31) * [1, 1.25, 2.3][lod]
                shade = g.uniform(0.78, 1.18) * np.interp(P[q][1], [0, 2.4], [0.78, 1.10])
                if lod == 0:
                    h.tube([P[q], at], [0.009, 0.007], 3, HULL, 1.0, 1.1, ends=False)
                to = unit(d + UP_ * g.uniform(-0.5, 0.2))
                side = unit(np.cross(to, UP_ + d * 0.2))
                for t in ((0, 0.85, -0.85) if lod < 2 else (0,)):
                    leaf(h, at, unit(to * np.cos(t) + side * np.sin(t)), unit(UP_ + d * 0.5), size * (1.0 if t == 0 else 0.84), shade)
            if lod < 2 and i % 3 == 0:
                q = int(len(P) * g.uniform(0.35, 0.7))
                for k in range(g.integers(2, 5)):
                    c = P[q] + np.array((g.uniform(-0.10, 0.10), -g.uniform(0.07, 0.19), g.uniform(-0.10, 0.10)))
                    ripe = RED if g.random() < 0.4 else DARK
                    if lod == 0:
                        h.tube([P[q], c], 0.005, 3, HULL, 1.0, 1.0, ends=False)
                        for m in range(8):
                            v = unit(g.normal(0, 1, 3)) * (1, 1.25, 1) * 0.026
                            h.lathe([(0.001, -0.017), (0.017, -0.004), (0.001, 0.017)], 5, ripe, [0.7, 0.9, 1], 1.2, c + v)
                    else:
                        h.lathe([(0.001, -0.045), (0.036, 0.0), (0.001, 0.042)], 6, ripe, 1.0, 1.1, c)
    h.done("bramble", (0.012, 0.055))


if __name__ == "__main__":
    bramble()
