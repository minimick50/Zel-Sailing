"""What fell up. The eight things in the Attic that somebody's been looking for. Each stands about 0.75 off the ground,
in the middle of the air, because that's where you find them. The same colours by number as tools/make_boat.py; every one
of them's got its own, in attic.gd. (The bear's in tools/blender/make_attic.py.) Writes into sculpts/.

    python3 tools/make_lost.py && python3 tools/pack_models.py lost_bottle lost_glass lost_hat lost_needle lost_letter lost_egg lost_map lost_shadow
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_boat import CREAM, DARK, GOLD, HOLE, HULL, IRON, PAINT, RED, ROPE, TRIM, UP_, Boat  # noqa
from make_leaves import unit  # noqa
from make_reef import bendy  # noqa
from make_shrooms import TAU, grid, lump  # noqa

FINE = (0.006, 0.030)


def turn(x=0.0, y=0.0, z=0.0):
    c, s = np.cos([x, y, z]), np.sin([x, y, z])
    X = np.array([[1, 0, 0], [0, c[0], -s[0]], [0, s[0], c[0]]])
    Y = np.array([[c[1], 0, s[1]], [0, 1, 0], [-s[1], 0, c[1]]])
    Z = np.array([[c[2], -s[2], 0], [s[2], c[2], 0], [0, 0, 1]])
    return Y @ X @ Z


GLASS_ = [(0.001, -0.440), (0.17, -0.435), (0.235, -0.400), (0.262, -0.320), (0.268, -0.10), (0.262, 0.12), (0.225, 0.235), (0.140, 0.320), (0.085, 0.365), (0.072, 0.420), (0.070, 0.540)]


def bottle():
    """The Marigold, who's got her sails up and nowhere to go. The glass is on its own, since you see through it."""
    X = np.array((1.0, 0, 0))
    h = Boat()
    for h.level in range(3):
        h.lathe(GLASS_ + [(0.086, 0.545), (0.090, 0.565), (0.086, 0.585), (0.062, 0.590), (0.058, 0.56)], 28, CREAM, 1.0, 1.0, (0, 0.78, 0), X)
    h.done("lost_glass", FINE)
    h = Boat()
    for h.level in range(3):
        lod = h.level
        o = np.array((0, 0.78, 0))
        h.lathe([(0.050, 0.50), (0.056, 0.56), (0.064, 0.60), (0.066, 0.66), (0.058, 0.675), (0.001, 0.678)], 14, TRIM, [0.6, 0.8, 1, 1, 1, 1], 1.0, o, X)
        # A bit of sea, made of putty.
        n, m = [(22, 13), (11, 7), (6, 4)][lod]
        x = np.linspace(-0.425, 0.235, n)
        rad = np.interp(x, [q[1] for q in GLASS_], [q[0] for q in GLASS_]) * 0.955
        rows = []
        for xx, r in zip(x, rad):
            w = np.sqrt(max(r * r - 0.10 ** 2, 0.0004))
            z = np.linspace(-w, w, m)
            rows.append(np.stack((np.full(m, xx), 0.68 + 0.016 * np.sin(xx * 34 + z * 9) + 0.007 * np.sin(z * 50 + xx * 11), z), 1))
        rows = np.array(rows)
        crest = np.clip((rows[..., 1] - 0.682) / 0.018, 0, 1)
        h.strip(rows, PAINT, 0.78 + 0.22 * crest, 1.0 + 0.55 * crest, turn=False, both=False)
        # The hull: carved, and small, and she never forgot a plank.
        zs = np.linspace(-1, 1, [17, 9, 5][lod])
        side = [[(-0.055 + 0.205 * t, 0.690 + 0.072 * v + 0.020 * t * t, (0.052 * (1 - abs(t) ** 2.6) ** 0.7) * np.interp(v, [0, 0.35, 1.0], [0.25, 0.85, 1.0])) for v in ((0.0, 0.33, 0.62, 0.66, 1.0) if lod == 0 else (0.0, 0.5, 1.0))] for t in zs]
        lit = [(0.6, 0.9, 1.0, 0.5, 1.0) if lod == 0 else (0.6, 0.9, 1.0)] * len(zs)
        R = np.array(side)
        h.strip(R, RED, lit, 1.0, turn=False, both=False)
        h.strip(R * (1, 1, -1), RED, lit, 1.0, turn=True, both=False)
        h.strip([[p[-1] - (0, 0.010, 0), p[-1] * (1, 1, -1) - (0, 0.010, 0)] for p in R], TRIM, 0.9, 1.05, turn=False, both=False)
        for s in (1, -1):
            h.tube([p[-1] * (1, 1, s) for p in R], 0.0055, [6, 4, 3][lod], CREAM, 1.0, 1.0)
        # Masts, yards and sails, all of which folded flat, once.
        for mx, tall, w in ((0.055, 0.225, 0.120), (-0.060, 0.250, 0.135), (-0.165, 0.165, 0.085)):
            b = np.array((mx, 0.755, 0))
            h.lathe([(0.0062, 0.0), (0.0035, tall)], 7, DARK, 1.0, 1.5, b)
            for lo, hi, ww in ((0.045, 0.125, 1.0), (0.135, 0.200, 0.80)):
                if hi > tall:
                    continue
                k = [7, 4, 2][lod]
                u, v = np.meshgrid(np.linspace(-1, 1, k), np.linspace(0, 1, k), indexing="ij")
                belly = 0.034 * (1 - u ** 2) * np.sin(np.pi * (0.25 + 0.65 * (1 - v)))
                S = np.stack((mx + 0.010 + belly, 0.755 + lo + (hi - lo) * v, u * w * ww * 0.5 * (1.0 + 0.10 * (1 - v))), -1)
                h.strip(S, CREAM, 0.90 + 0.10 * v, 1.05, turn=False, both=False)
                h.strip(S - (0.0012, 0, 0), CREAM, 0.80, 1.0, turn=True, both=False)
                if lod < 2:
                    for y in (lo, hi):
                        h.tube([(mx + 0.006, 0.755 + y, -w * ww * 0.56), (mx + 0.006, 0.755 + y, w * ww * 0.56)], 0.0034, 5, DARK, 1.0, 1.5)
        if lod < 2:
            h.tube([(0.140, 0.775, 0), (0.225, 0.815, 0)], 0.0042, 5, DARK, 1.0, 1.5)
            for a, b in (((0.225, 0.815, 0), (0.055, 0.975, 0)), ((0.055, 0.978, 0), (-0.060, 1.002, 0)), ((-0.060, 1.002, 0), (-0.165, 0.918, 0)), ((-0.165, 0.918, 0), (-0.245, 0.790, 0)), ((-0.06, 0.96, 0), (-0.09, 0.775, 0.045)), ((-0.06, 0.96, 0), (-0.09, 0.775, -0.045)), ((0.055, 0.94, 0), (0.03, 0.775, 0.050)), ((0.055, 0.94, 0), (0.03, 0.775, -0.050))):
                h.tube([a, b], 0.0016, 3, HOLE, 1.0, 2.0, ends=False)
            for mx, y in ((0.055, 0.985), (-0.060, 1.010)):
                h.strip([[(mx, y, 0), (mx, y - 0.016, 0)], [(mx + 0.022, y - 0.005, 0.004), (mx + 0.022, y - 0.013, 0.004)], [(mx + 0.044, y - 0.010, -0.002), (mx + 0.044, y - 0.011, -0.002)]], RED, 1.0, 1.0, both=False)
                h.strip([[(mx, y, 0), (mx, y - 0.016, 0)], [(mx + 0.022, y - 0.005, 0.004), (mx + 0.022, y - 0.013, 0.004)], [(mx + 0.044, y - 0.010, -0.002), (mx + 0.044, y - 0.011, -0.002)]], RED, 1.0, 1.0, turn=True, both=False)
        # What it stands on.
        for s in (1, -1):
            c = [(s * 0.20, 0.44, -0.20), (s * 0.20, 0.465, -0.12), (s * 0.20, 0.50, 0.0), (s * 0.20, 0.465, 0.12), (s * 0.20, 0.44, 0.20)]
            h.bar(bendy(c, [13, 7, 5][lod]), 0.040, 0.075, UP_, HULL, 1.0, 1.4, 0.35)
        h.bar([(-0.22, 0.445, 0.0), (0.22, 0.445, 0.0)], 0.050, 0.028, UP_, HULL, 0.9, 1.4, 0.35)
        h.bar([(-0.075, 0.452, -0.075), (0.075, 0.452, -0.075)], 0.012, 0.050, UP_, GOLD, 1.0, 1.0, 0.3)
    h.done("lost_bottle", FINE)


def hat():
    """An Admiral's, in a small. There are holes for the ears."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        k, n = [(48, 9), (20, 5), (10, 3)][lod]
        a = np.arange(k) / k * TAU
        R = turn(0.14, 0.4, 0.0)
        o = np.array((0, 0.66, 0))
        put = lambda P: P @ R.T + o
        # The brim, turned up fore and aft, the way they do.
        for s, slot, shade in ((1, PAINT, 1.0), (-1, PAINT, 0.62)):
            rows = []
            for t in np.linspace(0.0, 1.0, n):
                r = 0.150 + 0.165 * t
                up = 0.150 * t ** 1.7 * (0.35 + 0.65 * np.abs(np.sin(a)) ** 1.5)
                rows.append(np.stack((np.cos(a) * r * (1.12 - 0.05 * t), up + s * 0.005, np.sin(a) * r * (1.0 - 0.36 * t * np.abs(np.sin(a)))), 1))
            h.lay(put(np.concatenate(rows)), grid((n, k), shut=True, turn=s < 0), slot, shade * (0.80 + 0.20 * np.repeat(np.linspace(0, 1, n), k)))
        edge = np.stack((np.cos(a) * 0.315 * 1.07, 0.150 * (0.35 + 0.65 * np.abs(np.sin(a)) ** 1.5), np.sin(a) * 0.315 * (1.0 - 0.36 * np.abs(np.sin(a)))), 1)
        h.tube(put(np.vstack((edge, edge[:1]))), 0.0125, [7, 5, 3][lod], GOLD, 1.0, 1.0, ends=False)
        # The crown, with a dent in it from being sat on. It was a cat that sat on it.
        prof = [(0.155, 0.0), (0.160, 0.050), (0.156, 0.110), (0.140, 0.155), (0.095, 0.180), (0.040, 0.176), (0.001, 0.170)]
        P, S = [], []
        for r, y in prof:
            P.append(np.stack((np.cos(a) * r * 1.10, y - 0.020 * np.exp(-((np.cos(a) - 0.5) ** 2 + np.sin(a) ** 2) * 3) * (y > 0.12), np.sin(a) * r), 1))
            S.append(np.full(k, np.interp(y, [0, 0.06], [0.7, 1.0])))
        h.lay(put(np.concatenate(P)), grid((len(prof), k), shut=True, turn=True), PAINT, np.concatenate(S), 1.0)
        for y, w in ((0.028, 0.014), (0.046, 0.006)):
            c = np.stack((np.cos(a) * 0.164 * 1.10, np.full(k, y), np.sin(a) * 0.164), 1)
            h.tube(put(np.vstack((c, c[:1]))), w * 0.6, [6, 4, 3][lod], GOLD, 1.0, 1.0, ends=False)
        # A badge, a cockade and a small stain.
        f = lambda x, y, z: put(np.array([(x, y, z)]))[0]
        out = R @ unit(np.array((0, 0.25, -1.0)))
        c = f(0, 0.105, -0.205)
        h.lathe([(0.052, 0.0), (0.050, 0.008), (0.030, 0.014), (0.001, 0.016)], 20, CREAM, [0.7, 1, 1, 1], 1.0, c, out)
        h.lathe([(0.034, 0.010), (0.032, 0.018), (0.001, 0.020)], 18, RED, [0.7, 1, 1], 1.0, c, out)
        h.lathe([(0.015, 0.018), (0.013, 0.027), (0.001, 0.030)], 12, GOLD, [0.7, 1, 1], 1.0, c, out)
        if lod < 2:
            for i in range(5):
                q = (i - 2) * 0.32
                d = R @ np.array((np.sin(q), np.cos(q), -0.10))
                h.lathe([(0.010, 0.0), (0.013, 0.050), (0.004, 0.105), (0.001, 0.108)], 7, CREAM, [0.7, 1, 1, 1], 1.0 - 0.10 * (i % 2), c + d * 0.030, d)
    h.done("lost_hat", FINE)


def needle():
    """One needle, stuck in the ball it was always in. The rest of the scarf's on it."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        c = np.array((0.16, 0.55, 0))
        # Wound every which way.
        r = 0.225
        h.lathe([(0.001, -r * 0.93), (r * 0.62, -r * 0.70), (r * 0.93, 0.0), (r * 0.62, r * 0.70), (0.001, r * 0.93)], 16, PAINT, 0.55, 1.0, c)
        g = np.random.default_rng(4)
        for i in range([30, 12, 5][lod]):
            z = unit(g.normal(0, 1, 3))
            off = g.uniform(-0.55, 0.55) * r
            h.ring(c + z * off, np.sqrt(r * r - off * off) - 0.004, 0.0135 if lod < 2 else 0.03, z, PAINT, 26, 5, g.uniform(0.86, 1.0), g.uniform(0.88, 1.15))
        a, b = np.array((0.36, 0.36, 0.05)), np.array((-0.46, 1.27, -0.06))
        d = unit(b - a)
        L = np.linalg.norm(b - a)
        h.lathe([(0.001, 0.0), (0.008, 0.05), (0.017, 0.11), (0.018, L)], 12, IRON, 1.0, 1.0, a, d)
        h.lathe([(0.018, L - 0.01), (0.040, L), (0.056, L + 0.030), (0.052, L + 0.062), (0.030, L + 0.084), (0.001, L + 0.090)], 16, RED, [0.6, 0.9, 1, 1, 1, 1], 1.0, a, d)
        # A dozen rows of something. She'll know what it was going to be.
        n, m = [(13, 21), (7, 9), (3, 3)][lod]
        root = a + d * L * 0.60
        s, t = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, m), indexing="ij")
        along = root[None, None] + d * (s[..., None] * 0.30)
        hang = along + np.stack((0.035 * np.sin(s * 5 + t * 3), -0.020 - 0.33 * t * (1 + 0.10 * np.sin(s * 9)), 0.020 + 0.050 * np.sin(t * 4 + s * 4)), -1)
        knit = 0.82 + 0.18 * np.abs(np.sin(s * (n - 1) * np.pi / 2 + t * 40))
        band = np.where((t * 6).astype(int) % 2 == 0, 1.0, 0.68)
        for off, turn_ in ((0.007, False), (-0.007, True)):
            h.strip(hang + (0, 0, off), RED, knit * (1 if off > 0 else 0.85), band * 1.15, turn=turn_, both=False)
        if lod < 2:
            for i in range(11):
                h.ring(along[0, 0] + d * (0.30 * (i + 0.5) / 11), 0.022, 0.0075, d + (0.1 * (-1) ** i, 0, 0), RED, 9, 4, 1.0, 1.1)
            h.tube(bendy([hang[0, -1], hang[0, -1] + (0.02, -0.12, 0.05), (0.10, 0.30, 0.16), (0.22, 0.33, 0.20), c + (0.05, -0.12, 0.17)], 26 if lod == 0 else 9), 0.0085, 5, RED, 1.0, 1.1)
    h.done("lost_needle", FINE)


def paper(h, R, o, w, tall, seed, slot, bump, hole=None, pale=1.0):
    """A sheet that's been somewhere. hole(u, v): less than nothing where it's gone."""
    lod = h.level
    n, m = [(26, 20), (12, 9), (5, 4)][lod]
    u, v = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, m), indexing="ij")
    if hole is not None:
        k = hole(u, v)
        pull = np.clip(-k, 0, None)[..., None] * np.stack((u, v), -1)
        uu, vv = u - pull[..., 0], v - pull[..., 1]
    else:
        uu, vv = u, v
    P = np.stack((uu * w / 2, vv * tall / 2, bump(uu, vv)), -1)
    lit = 0.90 + 0.10 * np.sin(uu * 7 + seed) * np.sin(vv * 5)
    stain = np.ones_like(u) * pale
    if hole is not None:
        stain = stain * np.clip(0.30 + 5.0 * np.clip(hole(uu * 0.98, vv * 0.98) + 0.02, 0, 0.14), 0.30, 1.0)
    for off, t in ((0.0022, False), (-0.0022, True)):
        h.strip((P + (0, 0, off)) @ R.T + o, slot, lit if off > 0 else lit * 0.85, stain, turn=t, both=False)
    return lambda x, y, up=0.004: np.stack((np.asarray(x) * w / 2, np.asarray(y) * tall / 2, bump(np.asarray(x), np.asarray(y)) + up), -1) @ R.T + o


def stroke(h, at, pts, wide, slot, pale=1.0, side=1.0):
    """Ink. A line on a bit of paper, on whichever side."""
    if h.level > 1:
        return
    p = np.asarray(pts, float)
    d = unit(np.gradient(p, axis=0))
    q = np.stack((-d[:, 1], d[:, 0]), 1) * wide
    A, B = at(p[:, 0] + q[:, 0], p[:, 1] + q[:, 1], 0.0040 * side), at(p[:, 0] - q[:, 0], p[:, 1] - q[:, 1], 0.0040 * side)
    h.strip(np.stack((A, B), 1), slot, 1.0, pale, turn=side < 0, both=False)


def letter():
    """Very thick paper."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        R, o = turn(0.18, 0.25, 0.14), np.array((0, 0.77, 0))
        burn = lambda u, v: np.hypot(u - 1.05, v + 1.05) - 0.55 - 0.10 * np.sin(u * 9 + v * 13) - 0.06 * np.sin(u * 23 - v * 17)
        bump = lambda u, v: 0.022 * np.sin(u * 2.4 + 0.4) + 0.018 * np.abs(v) ** 1.3 * np.sign(v) * u
        for z, sc in ((0.0, 1.0), (-0.012, 0.985)):
            at = paper(h, R, o + R @ np.array((0, 0, z)), 0.66 * sc, 0.45 * sc, 3, CREAM, bump, burn)
        # The flap, the folds, a seal with a hammer on it, and what it says.
        for side in (1.0, -1.0):
            if side > 0:
                stroke(h, at, [(-0.97, 0.94), (-0.5, 0.42), (0.0, 0.02), (0.5, 0.42), (0.93, 0.90)], 0.012, HULL, 1.5, side)
                stroke(h, at, [(-0.96, -0.92), (-0.5, -0.40), (-0.06, 0.0)], 0.008, HULL, 1.8, side)
            else:
                g = np.random.default_rng(5)
                for i, y in enumerate(np.linspace(0.72, -0.62, 8)):
                    x = -0.82
                    end = 0.80 - 0.10 * (i % 3) - (0.55 if y < -0.1 else 0) * abs(y)
                    while x < end:
                        L = g.uniform(0.08, 0.26)
                        xs = np.linspace(x, min(x + L, end), 5)
                        stroke(h, at, np.stack((xs, y + 0.020 * np.sin(xs * 60)), 1), 0.012, HOLE, 2.0, side)
                        x += L + 0.05
        c, out = at(np.array(0.0), np.array(0.03), 0.009), R @ np.array((0, 0, 1.0))
        h.lathe([(0.075, 0.0), (0.082, 0.006), (0.072, 0.018), (0.056, 0.020), (0.052, 0.013), (0.001, 0.013)], 22, RED, [0.6, 0.9, 1, 1, 0.75, 0.9], 1.0, c, out, wob=lambda a, y: 1 + 0.07 * lump(a * 2, 6, 3))
        if lod < 2:
            x, y = R @ np.array((1.0, 0, 0)), R @ np.array((0, 1.0, 0))
            h.bar([c + out * 0.017 - y * 0.030, c + out * 0.017 + y * 0.012], 0.010, 0.008, out, RED, 1.0, 1.25, 0.3)
            h.bar([c + out * 0.018 - x * 0.024 + y * 0.020, c + out * 0.018 + x * 0.024 + y * 0.020], 0.022, 0.010, out, RED, 1.0, 1.25, 0.3)
    h.done("lost_letter", FINE)


def egg():
    """Gerald. He's not a bomb."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        o = np.array((0, 0.40, 0))
        y = np.linspace(0, 1, [22, 11, 6][lod])
        r = 0.232 * np.sin(np.pi * y ** 0.86) ** 0.78 + 0.001
        g = np.random.default_rng(9)
        h.lathe([(rr, 0.62 * yy) for rr, yy in zip(r, y)], 34, CREAM, np.interp(y, [0, 0.25, 0.5], [0.62, 0.9, 1.0]), 1.0, o)
        at = lambda yy, off=0.0: (np.interp(yy, y, r) + off)
        # Brass round the middle, bolted, with a little window and something going round inside.
        for yy, w in ((0.50, 0.040), (0.235, 0.014), (0.775, 0.014)):
            h.lathe([(at(yy - w), 0.62 * (yy - w)), (at(yy - w, 0.012), 0.62 * (yy - w * 0.85)), (at(yy, 0.014), 0.62 * yy), (at(yy + w, 0.012), 0.62 * (yy + w * 0.85)), (at(yy + w), 0.62 * (yy + w))], 34, GOLD, [0.6, 0.95, 1, 1, 0.8], 1.0, o)
        if lod == 0:
            a = np.arange(14) / 14 * TAU + 0.15
            N = np.stack((np.cos(a), 0 * a, np.sin(a)), 1)
            h.studs(o + N * at(0.50, 0.0145) + UP_ * 0.31, N, 0.011, IRON, 1.2)
        f = o + np.array((0, 0.350, -at(0.50) - 0.012))
        out = unit(np.array((0, 0.10, -1.0)))
        h.lathe([(0.112, -0.012), (0.120, 0.004), (0.120, 0.026), (0.108, 0.034), (0.098, 0.030), (0.096, 0.016)], 28, GOLD, [0.6, 0.9, 1, 1, 0.9, 0.6], 1.0, f, out)
        h.lathe([(0.098, 0.018), (0.001, 0.018)], 28, CREAM, 1.0, 1.08, f, out)
        if lod < 2:
            x, u = np.array((1.0, 0, 0)), unit(np.cross(out, (1.0, 0, 0))) * -1
            for i in range(12):
                q = i / 12 * TAU
                d = x * np.sin(q) + u * np.cos(q)
                h.bar([f + out * 0.0195 + d * 0.074, f + out * 0.0195 + d * (0.092 if i % 3 else 0.096)], 0.005 if i % 3 else 0.009, 0.003, out, HOLE if i % 3 else RED, 1.0, 1.5, 0.0)
            for q, L, w in ((0.5, 0.048, 0.010), (-0.62, 0.070, 0.007)):
                d = x * np.sin(q) + u * np.cos(q)
                h.bar([f + out * 0.022 - d * 0.014, f + out * 0.022 + d * L], [w, w * 0.4], 0.004, out, HOLE, 1.0, 1.2, 0.0)
            h.lathe([(0.011, 0.018), (0.010, 0.028), (0.001, 0.030)], 10, GOLD, 1.0, 1.0, f, out)
        # The key in the top, and three feet so he doesn't roll off things.
        t = o + UP_ * 0.61
        h.lathe([(0.036, -0.02), (0.040, 0.004), (0.026, 0.016), (0.014, 0.022), (0.013, 0.095), (0.020, 0.100), (0.020, 0.115), (0.012, 0.120)], 14, GOLD, [0.6, 1, 1, 0.8, 1, 1, 1, 0.9], 1.0, t)
        for s in (1, -1):
            h.ring(t + (s * 0.042, 0.150, 0), 0.031, 0.0105, (0, 0, 1), GOLD, 20, 7)
        for i in range(3):
            q = i * TAU / 3 + np.pi / 6
            d = np.array((np.cos(q), 0, np.sin(q)))
            h.tube(bendy([o + d * 0.130 + UP_ * 0.050, o + d * 0.185 + UP_ * 0.015, o + d * 0.190 - UP_ * 0.045, o + d * 0.225 - UP_ * 0.075], [11, 6, 4][lod]), 0.014, [8, 5, 4][lod], GOLD, 1.0)
            h.lathe([(0.001, -0.020), (0.020, -0.012), (0.024, 0.0), (0.018, 0.012), (0.001, 0.018)], 10, GOLD, 1.0, 1.0, o + d * 0.228 - UP_ * 0.075)
    h.done("lost_egg", FINE)


def chart():
    """The corner. It's just more sea."""
    h = Boat()
    for h.level in range(3):
        R, o = turn(0.16, -0.22, -0.12), np.array((0, 0.78, 0))
        torn = lambda u, v: 1.32 - (u * 0.75 + v * 0.66 + 0.30) - 0.30 - 0.09 * np.sin(u * 14 - v * 9) - 0.05 * np.sin(u * 31 + v * 27)
        bump = lambda u, v: 0.030 * np.cos(u * 3.0) + 0.026 * np.sin(v * 2.2) + 0.007 * np.abs(np.sin(u * 4.7)) + 0.007 * np.abs(np.sin(v * 4.7))
        at = paper(h, R, o, 0.72, 0.56, 1, CREAM, bump, torn, 0.92)
        # A border, a compass, a ship, some waves, and a monster that turned out to be a wave.
        for off, w in ((0.93, 0.010), (0.86, 0.005)):
            stroke(h, at, [(x, -off) for x in np.linspace(-off, 0.93, 14)], w * 1.2, HULL, 1.3)
            stroke(h, at, [(-off, y) for y in np.linspace(-off, 0.93, 14)], w, HULL, 1.3)
        for i, (x, y) in enumerate([(-0.55, -0.55), (-0.15, -0.62), (0.28, -0.56), (0.62, -0.62), (-0.66, 0.02), (-0.18, 0.14), (0.30, -0.18), (-0.62, 0.55), (0.02, 0.52), (0.56, -0.26)]):
            xs = np.linspace(x - 0.11, x + 0.11, 13)
            stroke(h, at, np.stack((xs, y + 0.045 * np.abs(np.sin((xs - x) * 28))), 1), 0.011, PAINT, 1.0)
        c = np.array((-0.40, 0.30))
        for i in range(8):
            q = i / 8 * TAU
            L = 0.20 if i % 2 == 0 else 0.11
            d = np.array((np.sin(q) * 0.78, np.cos(q)))
            stroke(h, at, [c + d * L * t for t in (0.0, 0.5, 1.0)], 0.016 if i % 2 == 0 else 0.010, RED if i == 0 else HULL, 1.2)
        ring_ = [(c[0] + np.cos(q) * 0.115 * 0.78, c[1] + np.sin(q) * 0.115) for q in np.linspace(0, TAU, 21)]
        stroke(h, at, ring_, 0.008, HULL, 1.2)
        stroke(h, at, [(0.44, 0.02), (0.36, 0.08), (0.24, 0.10), (0.12, 0.05), (0.02, -0.04), (-0.05, -0.16), (-0.02, -0.30)], 0.009, RED, 1.0)
        if h.level < 2:
            # Where it's been folded, and a corner that's curled right over.
            for x in (-0.33, 0.33):
                stroke(h, at, [(x, y) for y in np.linspace(-0.98, 0.35, 9)], 0.005, HULL, 2.0)
            p = at(np.array(-0.90), np.array(0.88), 0.0)
            h.tube([p - R @ np.array((0.05, 0.05, -0.012)), p + R @ np.array((0.05, 0.05, 0.012))], 0.016, 9, CREAM, 0.95, 0.88)
    h.done("lost_map", FINE)


def shadow():
    """Hers. Folded in four, like a shirt, with string round it, and a bit that won't stay in."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        n, m = [(20, 14), (9, 7), (4, 3)][lod]
        for k in range(5):
            w, d = 0.29 - 0.006 * k, 0.215 - 0.003 * k
            y = 0.555 + 0.050 * k
            R = turn(0.0, 0.07 * np.sin(k * 2.1), 0.0)
            a = np.arange(n * 2) / (n * 2) * TAU
            box = lambda t: np.sign(t) * np.abs(t) ** 0.28
            rows = []
            for v, s in ((-1.0, 0.90), (-0.75, 0.985), (0.0, 1.015), (0.75, 0.985), (1.0, 0.90)):
                sag = 0.008 * np.sin(a * 3 + k) + 0.005 * np.sin(a * 5 + k * 2)
                rows.append(np.stack((box(np.cos(a)) * w * s, np.full(n * 2, y + v * 0.0235) + sag, box(np.sin(a)) * d * s), 1) @ R.T)
            P = np.concatenate(rows)
            j = n * 2
            h.lay(P, grid((5, j), shut=True, turn=True), HOLE, np.repeat([0.55, 0.85, 1.0, 1.0, 0.9], j), 1.0 + 0.16 * (k % 2))
            for e, t in ((0, True), (4, False)):
                C = np.vstack((rows[e], rows[e].mean(0)))
                T = np.array([(i, j, (i + 1) % j) for i in range(j)])
                h.lay(C, T if not t else T[:, ::-1], HOLE, 0.95 if e else 0.5, 1.0 + 0.16 * (k % 2))
        # A hand, that's got out, and is waving.
        q = np.linspace(0, 1, [12, 7, 4][lod])
        arm = bendy([(0.27, 0.74, 0.08), (0.37, 0.80, 0.10), (0.42, 0.92, 0.06), (0.45, 1.00, 0.02)], len(q))
        h.bar(arm, np.linspace(0.075, 0.045, len(q)), 0.012, (0.2, 0.2, 1.0), HOLE, 1.0, 1.35, 0.3)
        if lod < 2:
            for i, (dx, dy) in enumerate(((-0.055, 0.045), (-0.030, 0.090), (0.0, 0.100), (0.030, 0.085), (0.052, 0.030))):
                h.bar([arm[-1] + (dx * 0.4, -0.008, 0), arm[-1] + np.array((dx, dy, 0.004 * i))], [0.020, 0.012], 0.010, (0.2, 0, 1.0), HOLE, 1.0, 1.35, 0.3)
        # String.
        for ax in (0, 1):
            w = 0.302 if ax == 0 else 0.228
            y0, y1 = 0.522, 0.790
            loop = [(-w, y0 + 0.02, 0), (-w * 0.94, y0, 0), (w * 0.94, y0, 0), (w, y0 + 0.02, 0), (w * 1.01, (y0 + y1) / 2, 0), (w * 0.98, y1 - 0.01, 0), (w * 0.90, y1, 0), (-w * 0.90, y1, 0), (-w * 0.98, y1 - 0.01, 0), (-w * 1.01, (y0 + y1) / 2, 0), (-w, y0 + 0.02, 0)]
            loop = np.array(loop)
            if ax:
                loop = loop[:, [2, 1, 0]]
            h.tube(loop, 0.0085, [7, 5, 3][lod], ROPE, 1.0, 1.0, ends=False)
        if lod < 2:
            for s in (1, -1):
                h.tube(bendy([(0, 0.795, 0), (s * 0.055, 0.830, 0.030), (s * 0.110, 0.815, 0.010), (s * 0.060, 0.800, -0.015), (0, 0.797, 0)], 13 if lod == 0 else 7), 0.0075, 6 if lod == 0 else 4, ROPE, 1.0, 1.0, ends=False)
                h.tube(bendy([(0, 0.797, 0), (s * 0.030, 0.800, -0.060), (s * 0.055, 0.790, -0.125)], 7), 0.0070, 5, ROPE, 1.0)
            h.ring((0, 0.800, 0), 0.012, 0.009, (1, 0, 0.3), ROPE, 10, 5)
    h.done("lost_shadow", FINE)


if __name__ == "__main__":
    only = sys.argv[1:]
    for f in [f for f in (bottle, hat, needle, letter, egg, chart, shadow) if not only or f.__name__ in only]:
        f()
