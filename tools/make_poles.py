"""What the flags fly from: the company's, painted and bolted and put up by somebody with a form to fill in, and the camps',
which is a tree. The same colours by number as tools/make_boat.py; red's whoever's isle it is. Writes into sculpts/.

    python3 tools/make_poles.py && python3 tools/pack_models.py flag_pole camp_pole
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_boat import CREAM, DARK, GOLD, HULL, IRON, RED, ROPE, TRIM, UP_, Boat  # noqa
from make_leaves import unit  # noqa
from make_reef import bendy  # noqa
from make_shrooms import TAU, grid, lump  # noqa


def thick(y):
    return np.interp(y, [1.0, 7.3], [0.105, 0.054])


def cleat(h, p, out, turns=3):
    """Out's which way it sticks out. With the rope made fast on it, and the rest of it hung up."""
    p, out = np.asarray(p, float), unit(np.asarray(out, float))
    side = np.cross(UP_, out)
    h.bar([p, p + out * 0.045], 0.030, 0.075, UP_, IRON, 0.8, 1.0, 0.3)
    h.bar([p + out * 0.065 - UP_ * 0.130, p + out * 0.046 - UP_ * 0.05, p + out * 0.046 + UP_ * 0.05, p + out * 0.065 + UP_ * 0.130], [0.016, 0.034, 0.034, 0.016], [0.014, 0.028, 0.028, 0.014], out, IRON, 1.0, 1.1, 0.5)
    if h.level > 0:
        return
    f = lambda x, y, z: p + side * x + UP_ * y + out * z
    for c in range(turns):
        z = 0.060 + 0.013 * c
        h.rope([f(-0.030, 0.045, z), f(0.034, -0.045, z + 0.006), f(0.0, -0.105, 0.040), f(-0.034, -0.045, z + 0.006), f(0.030, 0.045, z), f(0, 0.100, 0.040)], 0.0095, ROPE, 16, 1.0, 1.0, 5)
    for c in range(5):
        w, d = 0.075 + 0.010 * c, 0.30 + 0.022 * c
        h.rope([f(0.0, 0.055, 0.075 + 0.005 * c), f(w, -0.10, 0.080 + 0.006 * c), f(w * 0.8, -d, 0.060), f(0, -d - 0.06, 0.055), f(-w * 0.8, -d, 0.060), f(-w, -0.10, 0.080 + 0.006 * c), f(0.0, 0.055, 0.075 + 0.005 * c)], 0.0095, ROPE, 26, 1.0, 0.94 + 0.03 * (c % 3), 5)
    h.wound(f(0.0, 0.0, 0.110), UP_, 0.012, 0.0095, 3)


def flag_pole():
    h = Boat()
    for h.level in range(3):
        lod = h.level
        # Two sleepers, crossed, let into each other, and a post stood on them.
        for a in (0.35, 0.35 + np.pi / 2):
            d = np.array((np.cos(a), 0, np.sin(a)))
            h.bar([d * -0.72 + UP_ * 0.045, d * 0.72 + UP_ * 0.045], 0.190, 0.150, UP_, HULL, 0.95, 1.7, 0.25)
            for s in (1, -1):
                foot, head = d * s * 0.60 + UP_ * 0.10, d * s * 0.115 + UP_ * 0.86
                h.bar([foot, head], 0.095, 0.085, UP_, HULL, [0.85, 1.0], 1.85, 0.3)
                if lod < 2:
                    e = unit(head - foot)
                    n = unit(np.cross(np.cross(e, UP_), e))
                    h.studs([foot + e * 0.09 + n * 0.043, head - e * 0.10 + n * 0.043], [n, n], 0.020, IRON, 1.2)
                    h.bar([d * s * 0.52 + UP_ * 0.123, d * s * 0.68 + UP_ * 0.123], 0.200, 0.012, UP_, IRON, 1.0, 1.0, 0.3)
        if lod < 2:
            for a in (0.35, 0.35 + np.pi / 2, 0.35 + np.pi, 0.35 - np.pi / 2):
                d = np.array((np.cos(a), 0, np.sin(a)))
                h.lathe([(0.026, 0.10), (0.026, 0.150), (0.020, 0.160), (0.001, 0.161)], 10, IRON, [0.6, 1, 1, 1], 1.2, d * 0.60 + np.array((-d[2], 0, d[0])) * 0.055)
        k = [24, 12, 6][lod]
        a = np.arange(k) / k * TAU
        sq = np.minimum(1 / np.maximum(abs(np.cos(a - 0.35)), abs(np.sin(a - 0.35))), 1.30)
        rows, lit, pale = [], [], []
        ys = [-0.35, 0.05, 0.30, 0.95, 1.03, 1.08] if lod < 2 else [-0.35, 1.05]
        for y in ys:
            r = np.interp(y, [0.95, 1.08], [1.0, 0.0])
            w = 0.118 * (sq * r + (1 - r)) * (1.0 if y < 1.0 else 0.94)
            rows.append(np.stack((np.cos(a) * w, np.full(k, y), np.sin(a) * w), 1))
            lit.append(np.full(k, np.interp(y, [0.0, 0.12, 0.4], [0.45, 0.65, 1.0])))
        h.lay(np.concatenate(rows), grid((len(ys), k), shut=True, turn=True), HULL, np.concatenate(lit), 1.8)
        for y in (0.36, 0.90):
            w = 0.126 * sq
            band = [np.stack((np.cos(a) * (w + b), np.full(k, y + q), np.sin(a) * (w + b)), 1) for q, b in ((-0.032, -0.006), (-0.028, 0.004), (0.028, 0.004), (0.032, -0.006))]
            h.lay(np.concatenate(band), grid((4, k), shut=True, turn=True), IRON, np.repeat([0.6, 1, 1, 0.8], k), 1.0)
        # The pole. Painted as far up as somebody could reach.
        stripes = [(1.04, 1.30, RED), (1.30, 1.56, CREAM), (1.56, 1.82, RED), (1.82, 2.08, CREAM), (2.08, 2.34, RED), (2.34, 7.30, CREAM)]
        for y0, y1, slot in stripes:
            ys = np.linspace(y0, y1, 2 if y1 < 3 or lod == 2 else [14, 5][lod])
            h.lathe([(thick(y), y) for y in ys], 20, slot, np.interp(ys, [1.0, 1.15, 7.1, 7.3], [0.7, 1.0, 1.0, 0.8]), 1.0 if slot == RED else 0.94 + 0.04 * np.sin(ys * 3))
        h.lathe([(0.104, 1.035), (0.128, 1.040), (0.132, 1.065), (0.122, 1.085), (0.104, 1.088)], 22, GOLD, [0.6, 0.9, 1, 1, 0.8])
        h.lathe([(thick(2.34), 2.320), (thick(2.34) + 0.014, 2.325), (thick(2.34) + 0.014, 2.358), (thick(2.34), 2.363)], 20, GOLD, [0.6, 1, 1, 0.8])
        # Its number, on a plate.
        for m in (1, -1):
            at = np.array((-np.sin(0.35), 0, np.cos(0.35))) * m * 0.1240
            side = np.array((np.cos(0.35), 0, np.sin(0.35)))
            h.bar([at + UP_ * 0.575, at + UP_ * 0.685], 0.165, 0.010, at * 8, GOLD, 1.0, 0.95, 0.4)
            if lod == 0:
                h.studs([at * 1.045 + side * x + UP_ * y for x in (-0.068, 0.068) for y in (0.592, 0.668)], [at] * 4, 0.007, IRON, 1.3)
                for y, w in ((0.650, 0.085), (0.630, 0.105), (0.610, 0.060)):
                    h.bar([at * 1.048 + side * -w / 2 + UP_ * y, at * 1.048 + side * w / 2 + UP_ * y], 0.004, 0.009, UP_, HULL, 0.6, 0.8, 0.0, ends=False)
        # The rope it goes up on: both sides of it, over the top, and made fast.
        out = unit(np.array((0.55, 0, 1.0)))
        side = np.cross(UP_, out)
        cleat(h, out * thick(1.62) + UP_ * 1.62, out)
        if lod < 2:
            for x, bow in ((0.030, 0.05), (-0.030, 0.09)):
                h.rope([out * (thick(1.7) + 0.045) + UP_ * 1.70 + side * x * 0.5, out * (thick(3) + 0.055 + bow) + UP_ * 3.2 + side * x, out * (thick(5) + 0.050 + bow) + UP_ * 5.2 + side * x, out * 0.085 + UP_ * 7.22 + side * x * 0.9], 0.0105, ROPE, 60 if lod == 0 else 10, 1.0, 1.0, 5)
        h.lathe([(0.052, 7.26), (0.105, 7.28), (0.115, 7.30), (0.115, 7.335), (0.100, 7.35), (0.040, 7.36)], 20, DARK, [0.6, 0.8, 1, 1, 1, 0.8], 1.4)
        h.lathe([(0.040, 7.355), (0.050, 7.37), (0.034, 7.385), (0.085, 7.43), (0.118, 7.49), (0.112, 7.545), (0.070, 7.595), (0.030, 7.615), (0.036, 7.635), (0.024, 7.66), (0.010, 7.78), (0.001, 7.84)], 20, GOLD, [0.6, 0.9, 0.7, 0.9, 1, 1, 1, 0.9, 1, 1, 1, 1])
    h.done("flag_pole", (0.012, 0.050))


def camp_pole():
    """Whatever was nearest, with the branches off. Most of them."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        n, k = [(26, 14), (9, 7), (4, 4)][lod]
        y = np.linspace(-0.35, 5.45, n)
        mid = np.stack((0.045 * np.sin(y * 1.1 + 0.4) + 0.03 * np.sin(y * 2.7), y, 0.040 * np.cos(y * 0.9)), 1)
        r = np.interp(y, [-0.35, 0.0, 0.3, 5.45], [0.135, 0.120, 0.098, 0.050])
        a = np.arange(k) / k * TAU
        P = np.concatenate([m + np.stack((np.cos(a), 0 * a, np.sin(a)), 1) * (w * (1 + 0.10 * lump(a * 2 + yy * 0.8, 5, 3) * (lod == 0)))[:, None] for m, w, yy in zip(mid, r, y)])
        lit = np.repeat(np.interp(y, [-0.1, 0.25, 1.0], [0.45, 0.8, 1.0]), k) * (1 + 0.10 * np.tile(lump(a * 3, 8, 4), n))
        h.lay(np.vstack((P, [mid[-1] + UP_ * 0.02])), np.vstack((grid((n, k), shut=True, turn=True), [((n - 1) * k + (i + 1) % k, (n - 1) * k + i, n * k) for i in range(k)])), HULL, np.append(lit, 1.0), 1.55)
        if lod < 2:
            for yy, q, L in ((1.15, 0.6, 0.10), (2.05, 3.4, 0.16), (2.9, 1.7, 0.08), (3.55, 5.0, 0.13), (4.2, 2.6, 0.10)):
                b = np.array([np.interp(yy, y, mid[:, 0]), yy, np.interp(yy, y, mid[:, 2])])
                d = unit(np.array((np.cos(q), 0.75, np.sin(q))))
                w = np.interp(yy, y, r)
                h.lathe([(w * 0.55, 0.02), (w * 0.42, w * 0.9), (w * 0.34, w + L), (0.001, w + L + 0.004)], 10, HULL, [0.6, 0.9, 1, 1], 1.7, b, d)
            for yy, t in ((0.62, 6), (1.62, 4), (4.98, 5)):
                h.wound((np.interp(yy, y, mid[:, 0]), yy, np.interp(yy, y, mid[:, 2])), UP_, np.interp(yy, y, r) * 1.04, 0.013, t)
            # Three stakes knocked in round the bottom of it.
            for i in range(3):
                q = i * TAU / 3 + 0.5
                d = np.array((np.cos(q), 0, np.sin(q)))
                h.lathe([(0.045, 0.0), (0.042, 0.55), (0.050, 0.60), (0.034, 0.625), (0.001, 0.63)], 8, HULL, [0.5, 0.95, 1, 1, 1], 1.9, d * 0.235 - UP_ * 0.12, unit(UP_ - d * 0.18))
            at = np.array((np.interp(1.45, y, mid[:, 0]), 1.45, np.interp(1.45, y, mid[:, 2])))
            for x in (0.018, -0.018):
                h.rope([at + (x, -0.10, 0.105), at + (x, 1.2, 0.150), at + (x * 1.2, 2.6, 0.120), (0.0, 5.02, 0.075)], 0.010, ROPE, 34 if lod == 0 else 6, 1.0, 1.0, 5)
            for c in range(4):
                h.rope([at + (0.0, -0.05, 0.115), at + (0.070 + 0.012 * c, -0.18, 0.125), at + (0.0, -0.36 - 0.02 * c, 0.115), at + (-0.070 - 0.012 * c, -0.18, 0.125), at + (0.0, -0.05, 0.115)], 0.010, ROPE, 22 if lod == 0 else 7, 1.0, 1.0 - 0.04 * (c % 2), 5)
    h.done("camp_pole", (0.012, 0.050))


if __name__ == "__main__":
    flag_pole()
    camp_pole()
