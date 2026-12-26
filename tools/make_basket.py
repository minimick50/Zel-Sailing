"""What hangs under the Up: a basket that's been woven, a stove that's been borrowed, and the airscrew off something bigger.
The same colours, by the same numbers, as tools/make_boat.py. Writes into sculpts/.

    python3 tools/make_basket.py && python3 tools/pack_models.py up_basket up_stove up_engine up_screw
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_boat import CREAM, DARK, DECK, GLASS, GOLD, HIDE, HOLE, HULL, IRON, PAINT, RED, ROPE, TAR, TRIM, UP_, Boat, link  # noqa
from make_leaves import unit  # noqa
from make_reef import bendy  # noqa
from make_shrooms import TAU, grid, lump  # noqa

HALF, BEND, TALL = 0.86, 0.17, 1.06


def round_(s, half=HALF, bend=BEND):
    """A point on the way round, s from 0 to 1, and which way's out. Square, with the corners taken off."""
    flat = 2 * (half - bend)
    arc = bend * np.pi / 2
    d = (np.asarray(s, float) % 1.0) * 4 * (flat + arc)
    side = np.minimum((d // (flat + arc)).astype(int), 3)
    e = d - side * (flat + arc)
    a = np.where(e < flat, 0.0, (e - flat) / bend)
    x = np.where(e < flat, e - flat / 2, flat / 2 + np.sin(a) * bend)
    z = np.where(e < flat, half, half - bend + np.cos(a) * bend)
    q = side * np.pi / 2
    P = np.stack((x * np.cos(q) + z * np.sin(q), np.zeros(np.shape(x)), -x * np.sin(q) + z * np.cos(q)), -1)
    N = np.stack((np.sin(q + a), np.zeros(np.shape(x)), np.cos(q + a)), -1)
    return P, N


def basket():
    h = Boat()
    for h.level in range(3):
        lod = h.level
        # In and out, in and out, eighteen times round.
        rows, stakes = 18, 60
        high = (TALL - 0.14) / rows
        across, up = [(stakes * 2, 3), (stakes, 1), (24, 0)][lod]
        s = np.arange(across) / across
        P0, N0 = round_(s)
        if lod < 2:
            ring, slot_, lit, pale = [], [], [], []
            g = np.random.default_rng(6)
            for i in range(rows):
                tone = g.uniform(0.92, 1.08)
                dark = i in (4, 5, 12)
                for v in ([0.02, 0.5, 0.98] if lod == 0 else [0.5]):
                    j = s * stakes
                    way = np.cos(np.pi * (i + j))
                    out = 0.016 * way + 0.013 * np.sin(np.pi * v)
                    belly = 0.018 * np.sin(np.pi * (i + v) / rows)
                    ring.append(P0 + N0 * (out + belly)[:, None] + UP_ * (0.14 + (i + v) * high))
                    lit.append((0.80 + 0.20 * way) * (1.0 if v == 0.5 else 0.58))
                    pale.append(np.full(across, tone * (0.62 if dark else 1.0)) * (1 + 0.05 * np.sin(j * 0.7 + i)))
            n = len(ring)
            h.lay(np.concatenate(ring), grid((n, across), shut=True), TRIM, np.concatenate(lit), np.concatenate(pale))
            # And from inside.
            inner = [P0 - N0 * (0.045 - 0.010 * np.cos(np.pi * (i + s * stakes)))[:, None] + UP_ * (0.12 + i * high) for i in range(rows + 1)]
            shade = np.concatenate([(0.62 + 0.16 * np.cos(np.pi * (i + s * stakes))) * (0.70 + 0.30 * i / rows) for i in range(rows + 1)])
            h.lay(np.concatenate(inner), grid((rows + 1, across), shut=True, turn=True), TRIM, shade, 0.95)
        else:
            for off, turn in ((0.02, False), (-0.045, True)):
                h.lay(np.concatenate([P0 + N0 * off + UP_ * y for y in (0.12, TALL)]), grid((2, across), shut=True, turn=turn), TRIM, 0.85 if not turn else 0.6, 0.95)
        # A floor, and two runners under it.
        for i in range(7 if lod < 2 else 1):
            w = 1.56 / (7 if lod < 2 else 1)
            h.block((-0.78 + (i + 0.5) * w, 0.105, 0), (w - 0.008, 0.045, 1.60), DECK, 0.94 + 0.05 * (i % 3), 0.006)
        for x in (-0.52, 0.52):
            h.bar(bendy([(x, 0.075, -0.98), (x, 0.035, -0.86), (x, 0.030, 0.0), (x, 0.035, 0.86), (x, 0.075, 0.98)], [13, 7, 3][lod]), 0.10, 0.065, UP_, DARK, 0.95, 1.3, 0.4)
        # Bound in hide round the bottom, and up the corners.
        m = [96, 48, 24][lod]
        P1, N1 = round_(np.arange(m) / m)
        for y0, y1, o in ((0.085, 0.190, 0.040),):
            h.lay(np.concatenate([P1 + N1 * (o + b) + UP_ * y for y, b in ((y0, -0.010), (y0 + 0.012, 0.0), (y1 - 0.012, 0.0), (y1, -0.014))]), grid((4, m), shut=True), HIDE, np.repeat([0.55, 0.9, 1.0, 0.8], m), 1.0)
            if lod == 0:
                k = 48
                Q, M = round_((np.arange(k) + 0.5) / k)
                h.studs(Q + M * (o + 0.001) + UP_ * (y1 - 0.030), M, 0.012, GOLD, 1.0)
        for c in range(4):
            Q, M = round_(np.array([(c + 1) / 4 - 0.018 * f for f in (2.2, 1.65, 1.1, 0.55, 0.0)]) - 0.0002)
            h.strip([[q + n * 0.048 + UP_ * y for y in (0.18, 0.62, 1.04)] for q, n in zip(Q, M)], HIDE, [[0.85, 1.0, 0.95]] * 5, 1.0, both=False)
            if lod == 0:
                h.studs([Q[f] + M[f] * 0.049 + UP_ * y for f in (0, 4) for y in np.linspace(0.26, 0.98, 6)], [M[f] for f in (0, 4) for _ in range(6)], 0.011, GOLD, 1.0)
        # The edge: a roll of red leather, laced on.
        line, L = P1 + UP_ * TALL, len(P1)
        h.tube(np.vstack((line, line[:1])), 0.066, [12, 7, 4][lod], RED, 1.0, 1.0, ends=False)
        if lod < 2:
            k = 44 if lod == 0 else 16
            Q, M = round_((np.arange(k) + 0.25) / k)
            for i, (q, n) in enumerate(zip(Q, M)):
                h.ring(q + UP_ * TALL, 0.070, 0.0085, unit(np.cross(n, UP_) + n * 0.25 * (-1) ** i), CREAM, 12, 4, 1.0, 1.0)
        # Something to hold on to, each side.
        for a in range(4):
            q = a * np.pi / 2
            R = np.array([[np.cos(q), 0, np.sin(q)], [0, 1, 0], [-np.sin(q), 0, np.cos(q)]])
            f = lambda p: np.asarray(p, float) @ R.T
            h.rope([f(p) for p in ((-0.17, 0.92, 0.87), (-0.14, 0.80, 0.955), (0.0, 0.745, 0.985), (0.14, 0.80, 0.955), (0.17, 0.92, 0.87))], 0.017, ROPE, 26)
            # Sand, in case of going down when you'd sooner not.
            for x in (-0.50, 0.50):
                sack(h, f((x, 0.0, 1.03)), a * 3 + (x > 0))
                h.rope([f(p) for p in ((x, 0.735, 1.03), (x, 0.90, 1.00), (x, 1.02, 0.945), (x, 1.115, 0.86))], 0.012, ROPE, 9)
        # Poles, to keep the stove where it is, and ropes up to the bag.
        for sx in (1, -1):
            for sz in (1, -1):
                foot, head = np.array((sx * 0.775, 1.02, sz * 0.775)), np.array((sx * 0.30, 2.22, sz * 0.30))
                h.tube([foot, (foot + head) / 2, head], [0.030, 0.028, 0.026], [10, 6, 4][lod], DARK, 1.0, 1.5)
                d = unit(head - foot)
                h.wound(foot + d * 0.10, d, 0.029, 0.010, 7 if lod < 2 else 3, HIDE, 1.1)
                h.wound(head - d * 0.10, d, 0.026, 0.009, 4, ROPE)
                a, b = np.array((sx * 0.84, 1.08, sz * 0.84)), np.array((sx * 0.555, 3.50, sz * 0.555))
                h.rope([a, (a + b) / 2, b], 0.017, ROPE, 40 if lod == 0 else 3, k=7)
                h.ring(a - UP_ * 0.01, 0.040, 0.013, (sx, 0, -sz), IRON, 14, 6)
        # A hook on a line, a kettle, and a blanket for the top.
        if lod < 2:
            hook = np.array((0.99, 0.62, 0.16))
            h.tube([hook + UP_ * 0.22, hook, hook - UP_ * 0.14], 0.015, 7, IRON, 1.0)
            for i in range(4):
                q = i * np.pi / 2 + 0.5
                d = np.array((np.cos(q) * 0.75, 0, np.sin(q)))
                h.tube(bendy([hook - UP_ * 0.12, hook - UP_ * 0.19 + d * 0.06, hook - UP_ * 0.13 + d * 0.13, hook - UP_ * 0.03 + d * 0.15], 9 if lod == 0 else 5), np.linspace(0.014, 0.005, 9 if lod == 0 else 5), 6, IRON, 1.0)
            h.ring(hook + UP_ * 0.25, 0.028, 0.008, (0, 0, 1), IRON, 12, 5)
            for i in range(4):
                h.ring((0.975 + 0.012 * (i % 2), 0.80 - 0.012 * i, 0.16 + 0.010 * i), 0.120 - 0.004 * i, 0.014, (1, 0.05 * i, 0.10 * (i - 1.5)), ROPE, 26, 6, 0.96, 1.0 - 0.05 * (i % 2))
            kettle(h, np.array((-0.10, 0.46, -1.005)))
            h.tube([(-0.99, 0.70, -0.26), (-0.99, 0.70, 0.26)], 0.105, 16 if lod == 0 else 8, PAINT, 1.0, 1.0, twist=5.0)
            for z in (-0.14, 0.14):
                h.ring((-0.99, 0.70, z), 0.107, 0.013, (0, 0, 1), HIDE, 20, 5)
                h.tube(bendy([(-0.90, 0.72, z), (-0.92, 0.90, z), (-0.90, 1.02, z)], 5), 0.012, 5, HIDE, 0.9)
    h.done("up_basket", (0.014, 0.060))


def sack(h, at, seed):
    lod = h.level
    k = [18, 9, 6][lod]
    a = np.arange(k) / k * TAU
    g = np.random.default_rng(seed + 20)
    prof = [(0.020, 0.300), (0.110, 0.305), (0.158, 0.360), (0.172, 0.440), (0.160, 0.540), (0.120, 0.630), (0.052, 0.685), (0.034, 0.705), (0.058, 0.740), (0.076, 0.775)]
    if lod == 2:
        prof = [prof[i] for i in (0, 2, 4, 6, 9)]
    sag = g.uniform(0, TAU)
    P, S = [], []
    for r, y in prof:
        pleat = 1 + 0.10 * np.cos(a * 9) * np.interp(y, [0.55, 0.68, 0.80], [0.0, 1.0, 0.7]) + 0.035 * lump(a, seed) * (y < 0.6)
        P.append(np.stack((np.cos(a) * r * pleat * 0.92 + 0.012 * np.cos(sag), np.full(k, y) - 0.012 * np.cos(a - sag) * (y < 0.4), np.sin(a) * r * pleat * 0.92), 1))
        S.append(np.interp(y, [0.30, 0.36, 0.55, 0.69, 0.78], [0.50, 0.78, 1.0, 0.70, 1.0]) * (1 + 0.06 * np.cos(a * 9) * (y > 0.6)))
    P = np.concatenate(P) + at
    h.lay(P, grid((len(prof), k), shut=True, turn=True), CREAM, np.concatenate(S), g.uniform(0.80, 0.92))
    h.lay(np.vstack((P[:k], P[:k].mean(0))), [(i, (i + 1) % k, k) for i in range(k)], CREAM, 0.45, 0.85)
    if lod < 2:
        h.wound(np.asarray(at) + UP_ * 0.690, UP_, 0.032, 0.0085, 3, ROPE)


def kettle(h, c):
    k = 18
    h.lathe([(0.001, 0.0), (0.105, 0.0), (0.120, 0.020), (0.112, 0.095), (0.080, 0.150), (0.040, 0.165), (0.040, 0.175), (0.012, 0.185), (0.016, 0.205), (0.001, 0.212)], k, GOLD, [0.5, 0.55, 0.9, 1, 1, 0.8, 1, 0.8, 1, 1], 0.86, c)
    n = 9 if h.level == 0 else 5
    h.tube(bendy([c + (0.095, 0.050, 0), c + (0.150, 0.085, 0), c + (0.172, 0.145, 0), c + (0.200, 0.165, 0)], n), np.linspace(0.024, 0.012, n), 8 if h.level == 0 else 5, GOLD, 0.95, 0.86)
    h.tube(bendy([c + (-0.085, 0.130, 0), c + (-0.070, 0.260, 0), c + (0.0, 0.305, 0), c + (0.070, 0.260, 0), c + (0.085, 0.130, 0)], n + 4), 0.010, 6 if h.level == 0 else 4, IRON, 1.0)
    h.rope([c + (0, 0.300, 0), c + (0, 0.44, 0.02), c + (0, 0.60, 0.12)], 0.010, ROPE, 6, k=5)


def stove():
    """Off somebody's narrowboat. Nought's the middle of the basket's floor, so that it hangs where it hangs."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        y = 2.20
        c = (0, 0, 0)
        # The frame.
        for a in range(4):
            q = a * np.pi / 2
            p, r = np.array((np.cos(q) * 0.31, y, np.sin(q) * 0.31)), np.array((-np.sin(q) * 0.31, y, np.cos(q) * 0.31))
            h.bar([p + r - UP_ * y, r * (1, 1, 1) * 1.0 - p + UP_ * y], 0.045, 0.032, UP_, IRON, 1.0, 1.0, 0.35)
        h.lathe([(0.300, y - 0.02), (0.330, y - 0.02), (0.330, y + 0.02), (0.300, y + 0.02), (0.300, y - 0.02)], 32, IRON, [0.6, 0.9, 1, 1, 0.6], 1.0, c)
        for a in range(3):
            q = a * TAU / 3 + 0.4
            h.bar(bendy([(np.cos(q) * 0.30, y, np.sin(q) * 0.30), (np.cos(q) * 0.24, y + 0.06, np.sin(q) * 0.24), (np.cos(q) * 0.17, y + 0.10, np.sin(q) * 0.17)], 5), 0.040, 0.030, UP_, IRON, 0.95, 1.0, 0.4)
        # The pot of it, with a waist, a lid and a lip.
        prof = [(0.001, 0.05), (0.150, 0.055), (0.175, 0.075), (0.165, 0.100), (0.205, 0.140), (0.235, 0.200), (0.232, 0.260), (0.195, 0.315), (0.160, 0.340), (0.160, 0.355), (0.205, 0.370), (0.212, 0.392), (0.196, 0.408), (0.165, 0.412), (0.150, 0.395), (0.140, 0.330)]
        lit = [0.4, 0.55, 0.85, 0.65, 0.85, 1, 1, 0.9, 0.7, 0.75, 1, 1, 1, 0.9, 0.5, 0.3]
        h.lathe([(r, y + q) for r, q in prof], 28, IRON, lit, 1.05, c)
        for q in (0.150, 0.300):
            r = np.interp(q, [0.140, 0.200, 0.260, 0.315], [0.205, 0.235, 0.232, 0.195])
            h.lathe([(r, y + q - 0.010), (r + 0.010, y + q - 0.006), (r + 0.010, y + q + 0.006), (r, y + q + 0.010)], 28, GOLD, [0.7, 1, 1, 0.8], 1.0, c)
        # A door each side, with the fire showing in the slots.
        for s in (1, -1):
            h.block((0, y + 0.225, s * 0.232), (0.170, 0.120, 0.022), IRON, 1.15, 0.010)
            for x in (-0.048, -0.016, 0.016, 0.048):
                h.block((x, y + 0.225, s * 0.2445), (0.014, 0.075, 0.004), GLASS, 1.0, 0.001)
            if lod < 2:
                h.ring((s * 0.065, y + 0.170, s * 0.250), 0.012, 0.004, (0, 0, 1), GOLD, 10, 4)
                for q in (0.265, 0.185):
                    h.lathe([(0.010, -0.018), (0.010, 0.018)], 8, GOLD, 1.0, 1.0, (-s * 0.090, y + q, s * 0.240))
        # The pull: a chain, and something to get hold of.
        if lod == 0:
            top = np.array((0.215, y + 0.10, 0.0))
            for i in range(9):
                link(h, top - UP_ * (0.072 * i), -UP_, i % 2)
            h.lathe([(0.001, -0.050), (0.022, -0.045), (0.026, 0.0), (0.020, 0.040), (0.010, 0.055), (0.001, 0.058)], 12, RED, 1.0, 1.0, top - UP_ * 0.72)
        else:
            h.tube([(0.215, y + 0.10, 0), (0.215, y - 0.60, 0)], 0.012, 4, IRON, 1.0)
        # A pipe with a dial on. Nobody's asked what it's measuring.
        h.tube(bendy([(-0.20, y + 0.17, 0), (-0.29, y + 0.18, 0), (-0.33, y + 0.13, 0), (-0.33, y + 0.02, 0)], [12, 6, 3][lod]), 0.020, [8, 5, 3][lod], GOLD, 1.0, 0.9)
        h.lathe([(0.050, 0.0), (0.056, 0.008), (0.056, 0.024), (0.048, 0.030)], 18, GOLD, [0.7, 1, 1, 0.9], 1.0, (-0.335, y + 0.19, 0), (-1, 0, 0))
        h.lathe([(0.049, 0.027), (0.001, 0.027)], 18, CREAM, 1.0, 1.05, (-0.335, y + 0.19, 0), (-1, 0, 0))
        h.block((-0.364, y + 0.200, 0.008), (0.003, 0.034, 0.006), RED, 1.0, 0.0005)
    h.done("up_stove", (0.012, 0.050))


def engine():
    """Nought's where the airscrew goes. It was made for something a good deal bigger."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        prof = [(0.120, -0.86), (0.205, -0.84), (0.235, -0.79), (0.235, -0.46), (0.205, -0.40), (0.120, -0.38), (0.085, -0.34), (0.060, -0.10), (0.060, -0.02), (0.001, -0.02)]
        h.lathe(prof, 28, GOLD, [0.6, 0.9, 1, 1, 0.95, 0.8, 0.7, 0.9, 1, 1], 0.72, (0, 0, 0), (0, 0, 1))
        for z in (-0.78, -0.62, -0.47):
            h.lathe([(0.234, z - 0.014), (0.247, z - 0.010), (0.247, z + 0.010), (0.234, z + 0.014)], 28, IRON, [0.6, 1, 1, 0.7], 1.0, (0, 0, 0), (0, 0, 1))
            if lod == 0:
                a = np.arange(16) / 16 * TAU
                N = np.stack((np.cos(a), np.sin(a), a * 0), 1)
                h.studs(N * 0.247 + (0, 0, z), N, 0.009, GOLD, 1.0)
        h.lathe([(0.070, -0.20), (0.095, -0.19), (0.095, -0.13), (0.070, -0.12)], 20, IRON, [0.7, 1, 1, 0.7], 1.0, (0, 0, 0), (0, 0, 1))
        for s in (1, -1):
            h.bar([(s * 0.20, 0.10, -0.80), (s * 0.30, 0.16, -0.94), (s * 0.34, 0.27, -1.00)], 0.045, 0.035, (0, 1, 0), IRON, 1.0, 1.0, 0.4)
            h.bar([(s * 0.20, -0.12, -0.80), (s * 0.30, -0.22, -0.92), (s * 0.34, -0.36, -0.94)], 0.045, 0.035, (0, 1, 0), IRON, 0.9, 1.0, 0.4)
            h.tube(bendy([(s * 0.16, 0.14, -0.55), (s * 0.24, 0.25, -0.57), (s * 0.22, 0.34, -0.62)], [9, 5, 3][lod]), [0.030, 0.028, 0.030, 0.031, 0.032, 0.033, 0.034, 0.036, 0.040][:[9, 5, 3][lod]], [9, 6, 4][lod], IRON, 0.95, 1.0)
        h.lathe([(0.030, 0.0), (0.045, 0.010), (0.045, 0.055), (0.026, 0.070), (0.001, 0.072)], 16, GOLD, [0.7, 1, 1, 1, 1], 1.0, (0, 0.232, -0.62))
    h.done("up_engine", (0.012, 0.050))


def screw():
    h = Boat()
    for h.level in range(3):
        lod = h.level
        n, m = [(16, 7), (8, 5), (4, 3)][lod]
        for b in range(3):
            q = b * TAU / 3
            R = np.array([[np.cos(q), -np.sin(q), 0], [np.sin(q), np.cos(q), 0], [0, 0, 1.0]])
            r = np.linspace(0.06, 0.98, n)
            w = np.interp(r, [0.06, 0.18, 0.40, 0.75, 0.94, 0.98], [0.075, 0.110, 0.260, 0.215, 0.130, 0.060])
            t = np.interp(r, [0.06, 0.18, 0.5, 0.98], [0.050, 0.036, 0.020, 0.008])
            twist = np.interp(r, [0.06, 0.4, 0.98], [1.00, 0.62, 0.34])
            u = np.linspace(-1, 1, m)
            for s in (1, -1):
                rows = []
                for rr, ww, tt, a in zip(r, w, t, twist):
                    x = u * ww * 0.5
                    z = s * tt * np.sqrt(np.clip(1 - u ** 2, 0, 1)) + 0.10 * ww * (u ** 2 - 0.4)
                    rows.append(np.stack((x * np.cos(a) - z * np.sin(a), np.full(m, rr), x * np.sin(a) + z * np.cos(a)), 1) @ R.T)
                rows = np.array(rows)
                tip = r > 0.86
                split = int(np.argmax(tip)) if tip.any() else n - 1
                T = s < 0
                h.strip(rows[:split + 1], TRIM, np.repeat((0.9 + 0.1 * np.cos(np.arange(split + 1) * 0.9))[:, None], m, 1), 1.0 + 0.10 * np.sin(u * 5)[None], turn=T, both=False)
                h.strip(rows[split:], GOLD, 1.0, 1.0, turn=T, both=False)
        h.lathe([(0.060, -0.07), (0.115, -0.06), (0.125, 0.0), (0.115, 0.05), (0.080, 0.10), (0.040, 0.135), (0.001, 0.145)], 24, GOLD, [0.6, 0.9, 1, 1, 1, 1, 1], 1.0, (0, 0, 0), (0, 0, 1))
    h.done("up_screw", (0.012, 0.050))


if __name__ == "__main__":
    only = sys.argv[1:]
    for f in [f for f in (basket, stove, engine, screw) if not only or f.__name__ in only]:
        f()
