"""A cage that came off a ship, and a crane for getting things off the bottom. The same colours by number as
tools/make_boat.py, except that paint's weed. Writes into sculpts/.

    python3 tools/make_iron.py && python3 tools/pack_models.py gull_cage salvage_crane
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_boat import CREAM, DARK, GOLD, HIDE, HOLE, HULL, IRON, PAINT, RED, ROPE, TRIM, UP_, Boat, link  # noqa
from make_leaves import unit  # noqa
from make_reef import bendy  # noqa
from make_shrooms import TAU, grid, lump  # noqa


def barnacles(h, at, out, n, spread, seed):
    if h.level > 1:
        return
    g = np.random.default_rng(seed)
    at, out = np.asarray(at, float), unit(np.asarray(out, float))
    x = unit(np.cross(out, UP_ + 0.01))
    y = np.cross(out, x)
    for _ in range(n if h.level == 0 else n // 2):
        r = g.uniform(0.014, 0.034)
        p = at + x * g.normal(0, spread[0]) + y * g.normal(0, spread[1])
        h.lathe([(r, -0.006), (r * 0.78, r * 0.55), (r * 0.42, r * 0.95), (r * 0.30, r * 0.60)], 9, CREAM, [0.6, 0.95, 1, 0.35], g.uniform(0.9, 1.1), p, out + x * g.uniform(-0.2, 0.2) + y * g.uniform(-0.2, 0.2))


def weed(h, at, out, L, seed):
    if h.level > 1:
        return
    g = np.random.default_rng(seed)
    at, out = np.asarray(at, float), unit(np.asarray(out, float))
    for i in range(3):
        side = np.cross(UP_, out) * g.uniform(-0.05, 0.05)
        l_ = L * g.uniform(0.6, 1.0)
        line = bendy([at + side, at + side * 1.6 + out * 0.045 - UP_ * l_ * 0.35, at + side * 1.2 + out * 0.030 - UP_ * l_ * 0.7, at + side * 2.0 + out * 0.040 - UP_ * l_], 9)
        h.bar(line, np.linspace(0.050, 0.012, 9), 0.010, out, PAINT, np.linspace(0.75, 1.0, 9), g.uniform(0.8, 1.2), 0.2)


def cage():
    """Square, three metres high, and riveted by somebody who was worried about what was going in it. Nought's the ground."""
    h = Boat()
    W, H = 1.65, 3.0
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(3)
        f = [np.array([[np.cos(q), 0, np.sin(q)], [0, 1, 0], [-np.sin(q), 0, np.cos(q)]]) for q in (0, np.pi / 2, np.pi, -np.pi / 2)]
        for i, R in enumerate(f):
            on = lambda p: np.asarray(p, float) @ R.T
            # Bars, forged, so there's a twist in the middle of each, and one that something's had a go at.
            for k in range(7):
                x = -1.32 + 0.44 * k
                bent = 0.10 if (i, k) in ((1, 2), (3, 5)) else 0.0
                line = np.array([(x, 0.08, W), (x + bent * 0.4, 0.8, W + bent * 0.6), (x + bent, 1.35, W + bent), (x + bent * 0.3, 2.1, W + bent * 0.4), (x, 2.93, W)])
                h.tube([on(p) for p in (bendy(line, 13) if lod == 0 else line)], 0.038 if lod < 2 else 0.045, [9, 6, 4][lod], IRON, 0.96, g.uniform(0.92, 1.08), ends=False)
                if lod == 0:
                    for y in (0.72, 2.28):
                        c = on((np.interp(y, line[:, 1], line[:, 0]), y, np.interp(y, line[:, 1], line[:, 2])))
                        h.lathe([(0.038, -0.050), (0.060, -0.022), (0.064, 0.0), (0.060, 0.022), (0.038, 0.050)], 9, IRON, [0.7, 1, 1, 1, 0.9], 1.1, c)
            # Straps round it, with a rivet for every bar.
            for y, deep in ((0.13, 0.20), (1.55, 0.14), (2.88, 0.20)):
                h.bar([on((-W - 0.02, y, W + 0.045)), on((W + 0.02, y, W + 0.045))], 0.030, deep, UP_, IRON, 1.0, 1.12, 0.35)
                h.bar([on((-W, y, W - 0.045)), on((W, y, W - 0.045))], 0.025, deep, UP_, IRON, 0.75, 1.0, 0.35)
                h.studs([on((-1.32 + 0.44 * k, y, W + 0.061)) for k in range(7)], [on((0, 0, 1))] * 7, 0.030, IRON, 1.35)
            # The corner, with a foot and a cap.
            c = on((W, 0, W))
            h.lathe([(0.21, -0.10), (0.21, 0.05), (0.17, 0.09), (0.125, 0.12), (0.115, 0.30), (0.105, 1.50), (0.105, 3.06), (0.150, 3.10), (0.155, 3.16), (0.120, 3.20), (0.070, 3.215), (0.060, 3.24)], 16, IRON, [0.45, 0.7, 0.85, 0.85, 0.95, 1, 1, 0.9, 1, 1, 0.9, 0.8], 1.05, c)
            h.lathe([(0.055, 3.23), (0.115, 3.27), (0.165, 3.34), (0.168, 3.41), (0.125, 3.49), (0.060, 3.53), (0.040, 3.57), (0.020, 3.61), (0.001, 3.63)], 18, GOLD, [0.6, 0.85, 1, 1, 1, 0.9, 1, 1, 1], 0.95, c)
            for y in (0.98, 2.10):
                h.lathe([(0.108, y - 0.035), (0.128, y - 0.028), (0.128, y + 0.028), (0.108, y + 0.035)], 16, IRON, [0.7, 1, 1, 0.8], 1.15, c)
            # The roof: plates, lapped, up to the ring.
            top = np.array((0, 3.86, 0))
            n = [5, 3, 1][lod]
            for m in range(n):
                t0, t1 = m / n, (m + 1) / n
                q = lambda s_, t, up=0.0: on((s_ * W * 1.02 * (1 - t) + 0, 3.02 + 0.80 * t ** 0.86 + up, W * 1.02 * (1 - t)))
                lift = 0.022 if lod < 2 else 0.0
                rows = [[q(-1, t0, lift), q(1, t0, lift)], [q(-1, t1 * 0.999), q(1, t1 * 0.999)]]
                h.strip(rows, IRON, [[0.96, 0.96], [0.90, 0.90]], 1.0 + 0.09 * (m % 2), turn=True, both=False)
                h.strip([[q(-1, t0, -0.012), q(1, t0, -0.012)], [q(-1, t0, lift), q(1, t0, lift)]], IRON, 0.55, 1.0, turn=True, both=False)
                if lod == 0:
                    k = max(int(9 * (1 - t0)), 2)
                    h.studs([q(s_, t0 + 0.05 / n * 2.0, lift + 0.004) for s_ in np.linspace(-0.92, 0.92, k)], [on(unit(np.array((0, 1.0, 0.55))))] * k, 0.022, IRON, 1.3)
            h.bar([on((-W * t * 1.03, 3.05 + 0.80 * (1 - t) ** 0.86, W * t * 1.03)) for t in (1.0, 0.66, 0.33, 0.02)], 0.090, 0.050, UP_, IRON, 1.0, 1.2, 0.4)
            h.strip([[on((-W, 3.01, W)), on((W, 3.01, W))], [on((0, 3.70, 0)), on((0, 3.70, 0))]], IRON, 0.45, 0.8, turn=False, both=False)
            barnacles(h, on((-0.9, 0.13, W + 0.060)), on((0, 0, 1)), 16, (0.34, 0.05), 5 + i)
            barnacles(h, on((W + 0.10, 0.35, W + 0.10)), on((1, 0, 1)), 9, (0.04, 0.16), 15 + i)
            weed(h, on((0.62 - 0.4 * (i % 2), 1.55, W + 0.062)), on((0, 0, 1)), 0.75, 25 + i)
            weed(h, on((-1.1 + 0.5 * i, 2.86, W + 0.062)), on((0, 0, 1)), 0.55, 35 + i)
        # A floor to it, more or less.
        for k in range(8 if lod < 2 else 2):
            n = 8 if lod < 2 else 2
            h.block((0, 0.035, -1.55 + 3.10 * (k + 0.5) / n), (3.2, 0.06, 3.10 / n - 0.03), HULL, 0.95 + 0.10 * (k % 3), 0.008)
        # A door in the front of it, hinged, with a lock you'd need a hand cart for.
        for x in (-0.44, 0.44):
            h.bar([(x, 0.24, W + 0.052), (x, 2.30, W + 0.052)], 0.110, 0.034, (0, 0, 1), IRON, 1.0, 1.25, 0.35)
        h.bar([(-0.50, 2.30, W + 0.052), (0.50, 2.30, W + 0.052)], 0.034, 0.110, UP_, IRON, 1.0, 1.25, 0.35)
        for y in (0.62, 1.92):
            h.lathe([(0.042, y - 0.10), (0.046, y - 0.09), (0.046, y + 0.09), (0.042, y + 0.10), (0.001, y + 0.102)], 12, IRON, [0.7, 1, 1, 1, 1], 1.3, (-0.52, 0, W + 0.085))
            h.bar([(-0.52, y, W + 0.080), (-0.05, y, W + 0.076), (0.06, y, W + 0.074)], 0.018, [0.085, 0.060, 0.030], UP_, IRON, 1.0, 1.3, 0.35)
        lock = np.array((0.44, 1.22, W + 0.115))
        h.block(lock, (0.24, 0.27, 0.085), GOLD, 0.85, 0.022)
        h.tube(bendy([lock + (-0.075, 0.12, 0), lock + (-0.075, 0.24, 0), lock + (0.0, 0.30, 0), lock + (0.075, 0.24, 0), lock + (0.075, 0.12, 0)], [13, 7, 5][lod]), 0.024, [9, 6, 4][lod], IRON, 1.0, 1.35, ends=False)
        if lod < 2:
            h.lathe([(0.026, 0.0), (0.026, 0.006), (0.001, 0.006)], 12, HOLE, 1.0, 1.0, lock + (0, 0.02, 0.041), (0, 0, 1))
            h.block(lock + (0, -0.035, 0.045), (0.020, 0.080, 0.004), HOLE, 1.0, 0.001)
            h.studs([lock + (x, y, 0.043) for x in (-0.095, 0.095) for y in (-0.11, 0.11)], [(0, 0, 1)] * 4, 0.014, IRON, 1.2)
        # And the ring.
        h.lathe([(0.30, 3.80), (0.31, 3.84), (0.24, 3.88), (0.13, 3.90), (0.10, 3.95), (0.001, 3.96)], 20, IRON, [0.7, 1, 1, 0.9, 1, 1], 1.2)
        h.ring((0, 4.12, 0), 0.215, 0.046, (0.25, 0, 1), GOLD, 28, 10, 1.0, 0.95)
    h.done("gull_cage", (0.016, 0.070))


def crane():
    """Nought's the foot of the post. The arm goes out over -z, as it always has."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        n = [18, 7, 3][lod]
        ys = np.linspace(-0.4, 5.0, n)
        h.lathe([(np.interp(y, [-0.4, 0.2, 5.0], [0.30, 0.25, 0.17]), y) for y in ys], 14, HULL, np.interp(ys, [-0.1, 0.3, 5.0], [0.45, 0.95, 1.0]), 1.45, wob=lambda a, y: 1 + 0.05 * lump(a * 2 + y, 4, 3))
        for y in (0.9, 3.9, 4.7):
            r = np.interp(y, [0.2, 5.0], [0.25, 0.17])
            h.lathe([(r, y - 0.05), (r + 0.024, y - 0.042), (r + 0.024, y + 0.042), (r, y + 0.05)], 16, IRON, [0.6, 1, 1, 0.8], 1.2)
        # Braced, on four sleepers with stones on.
        for i in range(4):
            q = i * np.pi / 2 + 0.4
            d = np.array((np.cos(q), 0, np.sin(q)))
            h.bar([d * 0.12 + UP_ * 0.05, d * 1.25 + UP_ * 0.03], 0.22, 0.16, UP_, HULL, 0.9, 1.3, 0.25)
            h.bar([d * 1.02 + UP_ * 0.10, d * 0.20 + UP_ * 1.45], 0.13, 0.11, UP_, HULL, [0.85, 1.0], 1.5, 0.3)
        # The arm: two spars with a gap, a strut under it, and a chain back to the top.
        out, tip = np.array((0, 4.35, 0.75)), np.array((0, 5.22, -3.55))
        d = unit(tip - out)
        for x in (-0.16, 0.16):
            h.bar([out + (x, 0, 0), tip + (x * 0.55, 0, 0)], [0.10, 0.075], [0.20, 0.13], UP_, HULL, 1.0, 1.55, 0.3)
        for t in (0.02, 0.22, 0.48, 0.74, 0.97):
            p = out + (tip - out) * t
            h.bar([p + (-0.24 + 0.08 * t, 0, 0), p + (0.24 - 0.08 * t, 0, 0)], 0.06, 0.075, UP_, IRON, 1.0, 1.15, 0.35)
        h.bar([(0, 2.35, -0.18), (0, 4.62, -1.75)], 0.13, 0.13, UP_, HULL, 0.95, 1.5, 0.3)
        h.bar([(0, 4.9, 0), (0, 5.75, 0)], 0.15, 0.15, (0, 0, 1), HULL, 1.0, 1.5, 0.3)
        a, b = np.array((0, 5.70, -0.05)), out + (tip - out) * 0.94 + UP_ * 0.08
        if lod == 0:
            m = int(np.linalg.norm(b - a) / 0.105)
            for i in range(m):
                p = a + (b - a) * (i + 0.5) / m - UP_ * 0.12 * np.sin(np.pi * (i + 0.5) / m)
                link(h, p, unit(b - a), i % 2)
        else:
            h.tube([a, b], 0.018, 4, IRON, 1.0)
        # A wheel at the end, and a winch at the bottom, and the rope between.
        w = tip + (0, 0.02, 0.10)
        h.lathe([(0.10, -0.045), (0.19, -0.040), (0.19, -0.030), (0.15, -0.012), (0.15, 0.012), (0.19, 0.030), (0.19, 0.040), (0.10, 0.045), (0.001, 0.046)], 22, TRIM, [0.8, 1, 0.8, 0.6, 0.6, 0.8, 1, 0.9, 0.9], 0.95, w, (1, 0, 0))
        h.lathe([(0.030, -0.13), (0.030, 0.13)], 8, IRON, 1.0, 1.2, w, (1, 0, 0))
        drum = np.array((0, 1.30, 0.42))
        h.lathe([(0.26, -0.31), (0.26, -0.27), (0.13, -0.26), (0.13, 0.26), (0.26, 0.27), (0.26, 0.31), (0.001, 0.31)], 18, HULL, [0.9, 1, 0.6, 0.6, 1, 0.95, 0.95], 1.6, drum, (1, 0, 0))
        h.lathe([(0.001, -0.31), (0.26, -0.31)], 18, HULL, 0.95, 1.6, drum, (1, 0, 0))
        h.wound(drum + (-0.24, 0, 0), (1, 0, 0), 0.13, 0.020, 12)
        for x in (-0.36, 0.36):
            h.bar([(x, 1.30, 0.55), (x * 0.75, 1.24, 0.05)], 0.055, 0.16, UP_, IRON, 1.0, 1.15, 0.3)
        for s in (1, -1):
            c = drum + (s * 0.42, 0, 0)
            e = np.array((0, np.cos(0.8 * s), np.sin(0.8 * s)))
            h.bar([c - e * 0.04, c + e * 0.36], 0.045, 0.030, (1, 0, 0), IRON, 1.0, 1.2, 0.35)
            h.lathe([(0.028, 0.0), (0.034, 0.02), (0.034, 0.17), (0.020, 0.19), (0.001, 0.192)], 10, TRIM, [0.7, 1, 1, 1, 1], 1.0, c + e * 0.33, (s, 0, 0))
        h.rope([drum + (0.02, 0.15, 0.02), (0.02, 3.2, 0.40), out + (0, 0.20, -0.10), w + (0, 0.17, 0.02)], 0.022, ROPE, 60 if lod == 0 else 6, 1.0, 1.0, 7)
        hook = w + (0, -1.60, -0.18)
        h.rope([w + (0, 0.0, -0.17), (w + hook) / 2 + (0, 0, -0.06), hook + (0, 0.16, 0)], 0.022, ROPE, 26 if lod == 0 else 4, 1.0, 1.0, 7)
        h.lathe([(0.030, 0.10), (0.060, 0.12), (0.060, 0.20), (0.035, 0.22)], 12, IRON, [0.8, 1, 1, 0.9], 1.2, hook)
        h.tube(bendy([hook + (0, 0.12, 0), hook + (0, 0.02, 0), hook + (0, -0.09, 0.07), hook + (0, -0.15, -0.01), hook + (0, -0.09, -0.09), hook + (0, -0.03, -0.09)], [16, 8, 5][lod]), 0.024, [9, 6, 4][lod], IRON, 1.0, 1.25)
        loot(h, hook + (0, -0.16, 0))
    h.done("salvage_crane", (0.016, 0.070))


def loot(h, at):
    """A net, with the sea's idea of treasure in it."""
    lod = h.level
    mid = at + (0, -0.95, 0)
    k, n = [(16, 9), (10, 6), (6, 4)][lod]
    a = np.arange(k) / k * TAU
    v = np.linspace(0.0, 1.0, n)
    r = lambda t: 0.62 * np.sin(np.clip(t, 0.0, 1) ** 0.72 * np.pi) ** 0.8 * (1 - 0.15 * t) + 0.03
    y = lambda t: 0.90 - 1.45 * t
    P = np.array([mid + np.stack((np.cos(a + 0.2 * i) * r(t), np.full(k, y(t)), np.sin(a + 0.2 * i) * r(t)), 1) for i, t in enumerate(v)])
    if lod < 2:
        for j in range(k):
            for s in (0, 1):
                line = np.array([P[i][(j + (i // 2 if s == 0 else -(i // 2) - (i % 2) * 0)) % k] for i in range(n)])
                h.tube(bendy(line, n * 2) if lod == 0 else line, 0.013, [5, 3][lod], ROPE, 0.95, 1.0 - 0.08 * s, ends=False)
    # What's in it: a barrel, a box, a big jug, somebody's bath, a wheel and some weed.
    R = lambda x, z: None
    c = mid + (0.10, 0.02, 0.08)
    ax = unit(np.array((0.9, 0.35, 0.25)))
    h.lathe([(0.001, -0.33), (0.19, -0.33), (0.21, -0.30), (0.26, 0.0), (0.21, 0.30), (0.19, 0.33), (0.001, 0.33)], 16, HULL, [0.8, 0.8, 1, 1, 1, 0.9, 0.9], 1.7, c, ax)
    for q in (-0.21, 0.21):
        h.lathe([(0.232, q - 0.030), (0.246, q - 0.024), (0.246, q + 0.024), (0.232, q + 0.030)], 16, IRON, [0.7, 1, 1, 0.8], 1.1, c, ax)
    Q = np.array([[0.88, 0.30, -0.36], [-0.20, 0.94, 0.28], [0.43, -0.17, 0.89]])
    h.block(mid + (-0.20, 0.30, -0.14), (0.44, 0.30, 0.34), TRIM, 0.95, 0.018, R=Q)
    for q in (-0.14, 0.14):
        h.block(mid + (-0.20, 0.30, -0.14) + Q @ np.array((q, 0, 0)), (0.045, 0.315, 0.355), GOLD, 0.95, 0.006, R=Q)
    h.lathe([(0.001, -0.26), (0.11, -0.25), (0.18, -0.12), (0.19, 0.02), (0.12, 0.16), (0.055, 0.21), (0.055, 0.28), (0.085, 0.31), (0.060, 0.30)], 14, RED, [0.5, 0.7, 0.95, 1, 1, 0.9, 1, 1, 0.5], 1.0, mid + (-0.08, -0.22, 0.24), unit(np.array((-0.7, 0.5, 0.4))))
    h.ring(mid + (0.22, -0.26, -0.22), 0.20, 0.030, unit(np.array((0.5, 0.5, -0.7))), DARK, 22, 7, 1.0, 1.5)
    if lod < 2:
        for i in range(6):
            q = i * np.pi / 3
            z = unit(np.array((0.5, 0.5, -0.7)))
            x = unit(np.cross(z, UP_))
            e = x * np.cos(q) + np.cross(z, x) * np.sin(q)
            h.tube([mid + (0.22, -0.26, -0.22), mid + np.array((0.22, -0.26, -0.22)) + e * 0.19], 0.014, 5, DARK, 1.0, 1.5, ends=False)
        g = np.random.default_rng(8)
        for i in range(7):
            q = g.uniform(0, TAU)
            t = g.uniform(0.45, 0.8)
            p = mid + np.array((np.cos(q) * r(t), y(t), np.sin(q) * r(t)))
            weed(h, p, (np.cos(q), 0.1, np.sin(q)), g.uniform(0.35, 0.75), 60 + i)


if __name__ == "__main__":
    cage()
    crane()
