"""The Society's board, and what's in the trials you do with your ears: bells, stars, balls of wool and somewhere to put them.
The same colours by number as tools/make_boat.py. Writes into sculpts/.

    python3 tools/make_trialbits.py && python3 tools/pack_models.py fl_board fl_pip tr_bell tr_frame tr_star tr_wool tr_basket
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_boat import CREAM, DARK, GLASS, GOLD, HIDE, HOLE, HULL, IRON, PAINT, RED, ROPE, TRIM, UP_, Boat  # noqa
from make_leaves import unit  # noqa
from make_reef import bendy  # noqa
from make_shrooms import TAU  # noqa

Z = np.array((0, 0, 1.0))


def board():
    """THE SOCIETY FOR FALLING OFF THINGS. Its arms: somebody, falling, pleased about it. Nought's the middle; it faces +z."""
    h = Boat()
    W, H = 0.575, 0.46
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(4)
        for i in range(5 if lod < 2 else 1):
            n = 5 if lod < 2 else 1
            y = -H + (i + 0.5) * 2 * H / n
            h.block((0, y, 0), (W * 2, 2 * H / n - 0.006, 0.085), PAINT, g.uniform(0.94, 1.08), 0.008)
        h.block((0, H + 0.025, 0), (W * 1.7, 0.09, 0.070), PAINT, 1.0, 0.0)
        for s in (1, -1):
            # Top and bottom, with ears. And down the sides, tucked in.
            y = s * (H + 0.028)
            n = [15, 7, 3][lod]
            x = np.linspace(-W - 0.10, W + 0.10, n)
            h.bar(np.stack((x, y + s * 0.045 * np.cos(x / (W + 0.10) * np.pi / 2) ** 2 * (s > 0), 0 * x), 1), 0.088, 0.115, Z, HULL, 1.0, 1.08, 0.28)
            h.block((s * (W + 0.022), 0, 0), (0.070, H * 2, 0.105), HULL, 1.0, 0.012)
            if lod < 2:
                for e in (1, -1):
                    h.lathe([(0.030, 0.0), (0.032, 0.008), (0.018, 0.018), (0.001, 0.022)], 10, IRON, [0.8, 1, 1, 1], 1.2, (e * (W + 0.022), y * 0.985, 0.056), Z)
        if lod == 2:
            h.block((-0.02, 0.0, 0.05), (0.40, 0.42, 0.02), CREAM, 1.0, 0.0)
            continue
        z = 0.050
        p = lambda x, y, up=0.0: np.array((x, y, z + up))
        limb = lambda P, w, slot=CREAM, pale=1.0, up=0.0: h.bar([p(x, y, up) for x, y in P], w, 0.030, Z, slot, 1.0, pale, 0.45)
        # A cloud, going up. (It isn't. He's going down.)
        for x, y, r in ((-0.40, 0.255, 0.060), (-0.325, 0.290, 0.075), (-0.250, 0.262, 0.056), (0.300, -0.300, 0.050), (0.365, -0.275, 0.066), (0.430, -0.298, 0.048)):
            h.lathe([(r, -0.005), (r * 0.94, 0.012), (r * 0.6, 0.022), (0.001, 0.025)], 18, CREAM, [0.8, 0.95, 1, 1], 0.86, p(x, y), Z)
        # Him. Arms out, one shoe off.
        limb([(0.075, 0.135), (0.010, 0.030), (-0.050, -0.065)], [0.100, 0.118, 0.092], RED, 1.0)
        limb([(0.055, 0.110), (0.150, 0.045), (0.245, 0.095)], [0.052, 0.044, 0.034], RED, 0.92)
        limb([(0.035, 0.105), (-0.080, 0.150), (-0.175, 0.105)], [0.052, 0.044, 0.034], RED, 0.92, 0.004)
        limb([(-0.040, -0.050), (0.040, -0.150), (0.150, -0.165)], [0.066, 0.052, 0.040], DARK, 1.35)
        limb([(-0.055, -0.055), (-0.150, -0.120), (-0.170, -0.235)], [0.066, 0.052, 0.040], DARK, 1.35, 0.004)
        for x, y in ((0.262, 0.105), (-0.192, 0.095)):
            h.lathe([(0.028, 0.0), (0.026, 0.018), (0.001, 0.030)], 10, CREAM, 1.0, 1.0, p(x, y), Z)
        h.lathe([(0.030, 0.0), (0.028, 0.018), (0.001, 0.030)], 10, CREAM, 1.0, 1.0, p(0.172, -0.166), Z)
        limb([(-0.200, -0.246), (-0.140, -0.262)], [0.036, 0.046], TRIM, 0.7, 0.004)
        limb([(0.240, -0.215), (0.296, -0.190)], [0.036, 0.046], TRIM, 0.7)
        h.lathe([(0.074, -0.004), (0.072, 0.016), (0.052, 0.034), (0.001, 0.042)], 20, CREAM, [0.8, 1, 1, 1], 1.02, p(0.115, 0.205), Z)
        for x, y in ((0.092, 0.222), (0.132, 0.206)):
            h.lathe([(0.0105, 0.0), (0.0095, 0.006), (0.001, 0.008)], 10, HOLE, 1.0, 1.0, p(x, y, 0.038), Z)
        t = np.linspace(-2.6, -0.4, 8)
        h.bar([p(0.112 + 0.030 * np.cos(q - 0.3), 0.196 + 0.026 * np.sin(q - 0.3), 0.035) for q in t], 0.008, 0.006, Z, HOLE, 1.0, 1.0, 0.0)
        # His hat, which has stopped to look at the view.
        limb([(0.150, 0.335), (0.262, 0.372)], 0.022, GOLD, 0.95)
        limb([(0.185, 0.358), (0.232, 0.373)], [0.072, 0.060], GOLD, 1.0, 0.002)
        # Lines, so you know which way.
        for x, y0, y1 in ((-0.02, 0.26, 0.375), (0.040, 0.30, 0.40), (-0.27, -0.02, 0.11), (0.33, -0.05, 0.09), (-0.105, 0.225, 0.315)):
            limb([(x, y0), (x + 0.012, y1)], [0.006, 0.015], CREAM, 0.80)
        # And a ribbon to put the motto on. It's Latin for \"whoops\".
        x = np.linspace(-0.30, 0.20, 15 if lod == 0 else 7)
        y = -0.360 - 0.018 * np.cos((x + 0.05) * 9)
        h.strip(np.stack((np.stack((x, y - 0.034, 0 * x + z + 0.014), 1), np.stack((x, y + 0.034, 0 * x + z + 0.014), 1)), 1), GOLD, 1.0, 1.0, turn=True, both=False)
        for e, xx in ((-1, -0.30), (1, 0.20)):
            yy = -0.360 - 0.018 * np.cos((xx + 0.05) * 9)
            h.strip([[p(xx - e * 0.03, yy - 0.050, 0.002), p(xx - e * 0.03, yy + 0.018, 0.002)], [p(xx + e * 0.060, yy - 0.056, 0.002), p(xx + e * 0.060, yy + 0.012, 0.002)]], GOLD, 0.8, 0.8, turn=e > 0, both=False)
        if lod == 0:
            for i in range(9):
                xx = -0.245 + i * 0.049
                yy = -0.360 - 0.018 * np.cos((xx + 0.05) * 9)
                a = g.uniform(-0.012, 0.012)
                h.bar([p(xx + a, yy - 0.015, 0.018), p(xx - a, yy + 0.016, 0.018)], 0.007, 0.004, Z, HOLE, 1.0, 1.0, 0.0)
    h.done("fl_board", (0.006, 0.030))


def pip():
    """One of three. Painted when you've earned it."""
    h = Boat()
    for h.level in range(3):
        h.lathe([(0.052, 0.0), (0.060, 0.006), (0.060, 0.018), (0.050, 0.024), (0.044, 0.018), (0.001, 0.018)], 22, GOLD, [0.7, 1, 1, 1, 0.7, 0.9], 1.0, (0, 0, 0), Z)
        if h.level < 2:
            a = np.arange(11) / 10 * TAU + np.pi / 2
            r = np.where(np.arange(11) % 2 == 0, 0.036, 0.016)
            P = np.stack((np.cos(a) * r, np.sin(a) * r, 0 * a + 0.022), 1)
            h.strip(np.stack((P, P * (0, 0, 1) + (0, 0, 0.012)), 1), GOLD, 1.0, 1.1, turn=True, both=False)
            h.strip(np.stack((P, P * (1, 1, 0) + (0, 0, 0.016)), 1), GOLD, 0.8, 1.0, turn=False, both=False)
    h.done("fl_pip", (0.003, 0.014))


def bell():
    """Bronze, one of four. Nought's what it hangs from."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        k = 34
        out = [(0.001, -0.095), (0.075, -0.098), (0.120, -0.115), (0.150, -0.150), (0.163, -0.205), (0.170, -0.215), (0.170, -0.232), (0.166, -0.242), (0.176, -0.330), (0.198, -0.420), (0.236, -0.496), (0.246, -0.500), (0.246, -0.516), (0.244, -0.524), (0.282, -0.580), (0.300, -0.592), (0.300, -0.612), (0.286, -0.618)]
        sh = [0.8, 0.9, 1, 1, 1, 0.9, 1.05, 0.85, 1, 1, 0.95, 0.9, 1.05, 0.85, 1, 1.05, 1, 0.8]
        h.lathe(out[::-1], k, GOLD, sh[::-1], 1.0)
        h.lathe([(0.286, -0.618), (0.262, -0.585), (0.205, -0.470), (0.150, -0.280), (0.120, -0.150), (0.001, -0.125)][::-1][::-1], k, GOLD, [0.7, 0.55, 0.4, 0.3, 0.25, 0.2], 0.8)
        h.lathe([(0.001, -0.665), (0.040, -0.650), (0.056, -0.615), (0.044, -0.580), (0.016, -0.560), (0.014, -0.20)], 14, IRON, [0.8, 1, 1, 0.9, 0.7, 0.3], 1.1)
        if lod < 2:
            # Four loops cast in the top, and leaves going round, because whoever made it had time.
            for i in range(4):
                a = i * TAU / 4
                d, s = np.array((np.cos(a), 0, np.sin(a))), np.array((-np.sin(a), 0, np.cos(a)))
                h.tube(bendy([d * 0.075 - UP_ * 0.105, d * 0.082 - UP_ * 0.045, d * 0.040 - UP_ * 0.010, d * 0.006 - UP_ * 0.030], 9 if lod == 0 else 5), 0.0165, 7, GOLD, 1.0, 1.0)
            for i in range(16 if lod == 0 else 0):
                a = (i + 0.5) * TAU / 16
                d = np.array((np.cos(a), 0, np.sin(a)))
                s = np.array((-np.sin(a), 0, np.cos(a)))
                h.bar([d * 0.169 - UP_ * 0.262, d * 0.178 - UP_ * 0.300, d * 0.188 - UP_ * 0.345], [0.012, 0.040, 0.004], 0.012, d, GOLD, 1.0, 1.10, 0.4)
            h.ring((0, 0.012, 0), 0.034, 0.012, (0, 0, 1), IRON, 16, 6)
    h.done("tr_bell", (0.007, 0.034))


def frame():
    """Two sticks and another stick, lashed. It goes on top of a post. Nought's the ground; the bell hangs at 2.75."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        for s in (1, -1):
            h.bar([(s * 0.470, 1.18, 0), (s * 0.520, 2.05, 0.004 * s), (s * 0.575, 2.98, 0)], [0.105, 0.098, 0.088], 0.092, (0, 0, 1.0), HULL, 1.0, 1.05, 0.35)
            h.bar([(s * 0.30, 2.900, 0.0), (s * 0.545, 2.560, 0.0)], 0.055, 0.050, (0, 0, 1.0), HULL, 1.0, 0.92, 0.3)
            if lod < 2:
                for y in (2.845, 2.955):
                    h.ring((s * 0.565, y, 0), 0.072, 0.014, (0.05 * s, 1, 0.12), ROPE, 14, 5, 1.0, 1.0)
                h.tube(bendy([(s * 0.505, 2.96, 0.055), (s * 0.565, 2.90, 0.078), (s * 0.630, 2.84, 0.055)], 7), 0.014, 5, ROPE, 1.0, 1.05)
                h.tube(bendy([(s * 0.630, 2.96, 0.055), (s * 0.565, 2.90, 0.084), (s * 0.505, 2.84, 0.055)], 7), 0.014, 5, ROPE, 1.0, 1.05)
                h.lathe([(0.050, 0.0), (0.060, 0.012), (0.036, 0.030), (0.046, 0.060), (0.030, 0.092), (0.001, 0.104)], 12, GOLD, [0.7, 1, 0.8, 1, 1, 1], 0.9, (s * 0.577, 2.975, 0))
                for y in (1.24, 1.32):
                    h.ring((s * 0.476, y, 0), 0.074, 0.012, UP_, IRON, 14, 5, 1.0, 1.2)
        x = np.linspace(-0.74, 0.74, [13, 5, 2][lod])
        h.bar(np.stack((x, 2.900 + 0.030 * (x / 0.74) ** 2, 0 * x), 1), 0.090, 0.090, (0, 0, 1.0), HULL, 1.0, 1.1, 0.35)
        if lod < 2:
            h.ring((0, 2.862, 0), 0.066, 0.013, (1, 0, 0), IRON, 16, 6, 1.0, 1.1)
        h.bar([(-0.50, 1.24, 0), (0.50, 1.24, 0)], 0.085, 0.080, (0, 0, 1.0), HULL, 1.0, 0.95, 0.3)
    h.done("tr_frame", (0.009, 0.040))


def star():
    """A lamp somebody's folded out of glass and brass. Twenty points. Nought's the middle."""
    h = Boat()
    f = (1 + 5 ** 0.5) / 2
    V = unit(np.array([(-1, f, 0), (1, f, 0), (-1, -f, 0), (1, -f, 0), (0, -1, f), (0, 1, f), (0, -1, -f), (0, 1, -f), (f, 0, -1), (f, 0, 1), (-f, 0, -1), (-f, 0, 1)], float))
    F = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for h.level in range(3):
        lod = h.level
        core = V * 0.150
        done = set()
        for i, t in enumerate(F):
            c = unit(core[list(t)].mean(0))
            tip = c * (0.400 if i % 2 else 0.330)
            for a, b in ((0, 1), (1, 2), (2, 0)):
                A, B = core[t[a]], core[t[b]]
                h.lay(np.array((A, B, tip)), [(0, 1, 2)], GLASS, [0.72, 0.72, 1.0], 1.0)
                if lod == 0:
                    h.tube([A * 1.01, tip], [0.0065, 0.0045], 4, GOLD, 1.0, 1.0, ends=False)
                    k = tuple(sorted((t[a], t[b])))
                    if k not in done:
                        done.add(k)
                        h.tube([A * 1.01, B * 1.01], 0.0070, 4, GOLD, 1.0, 0.9, ends=False)
            if lod < 2:
                h.lathe([(0.011, -0.012), (0.014, 0.0), (0.008, 0.012), (0.001, 0.016)], 7, GOLD, 1.0, 1.1, tip, c)
        if lod < 2:
            h.ring((0, 0.425, 0), 0.026, 0.007, (0, 0, 1), GOLD, 14, 5)
    h.done("tr_star", (0.006, 0.030))


def wool():
    """One of Gran's. The colour's red here, and it's painted to match whichever it is. Nought's the middle."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(6)
        h.lathe([(0.001, -0.205), (0.105, -0.176), (0.176, -0.105), (0.205, 0.0), (0.176, 0.105), (0.105, 0.176), (0.001, 0.205)], 18, RED, [0.7] * 7, 0.72)
        # Wound one way for a bit, and then another way, the way you do.
        for w in range([7, 5, 3][lod]):
            to = unit(g.normal(0, 1, 3))
            for i in range([7, 4, 2][lod]):
                q = (i - ([7, 4, 2][lod] - 1) / 2) * [0.030, 0.050, 0.09][lod]
                r = np.sqrt(max(0.214 ** 2 - q * q, 0.01)) + 0.003 * w * 0.5
                h.ring(to * q, r, [0.0155, 0.022, 0.030][lod], unit(to + g.normal(0, 0.05, 3)), RED, 30, 6, 1.0 - 0.10 * (i % 2), 0.92 + 0.05 * (w % 4))
    h.done("tr_wool", (0.006, 0.032))


def basket():
    """Gran's. It's bigger than she is. Nought's the ground."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        n = [84, 36, 12][lod]
        t = np.linspace(0, TAU, n + 1)
        wide = lambda y: 0.455 + 0.165 * np.sin(np.clip(y / 0.46, 0, 1) * np.pi / 2)
        rows = [11, 7, 3][lod]
        for i in range(rows):
            y = 0.03 + (i + 0.5) * 0.41 / rows
            wob = 0.016 * np.sin(t * 21 + np.pi * (i % 2)) if lod == 0 else 0
            r = wide(y) + wob
            h.tube(np.stack((r * np.cos(t), 0 * t + y, r * np.sin(t)), 1), 0.41 / rows * 0.60, [5, 4, 3][lod], HIDE, 1.0 - 0.16 * (i % 2), 0.98 + 0.05 * (i % 3), ends=False)
        if lod < 2:
            for i in range(21):
                a = i * TAU / 21
                h.tube([(np.cos(a) * wide(y) * 0.985, y, np.sin(a) * wide(y) * 0.985) for y in (0.0, 0.12, 0.26, 0.46)], 0.013, 5, HIDE, 0.8, 0.84)
        for r, y, th, tw in ((0.462, 0.018, 0.026, 26.0), (0.625, 0.462, 0.034, 20.0), (0.612, 0.425, 0.020, 0.0)):
            h.tube(np.stack((r * np.cos(t), 0 * t + y, r * np.sin(t)), 1), th, [8, 5, 3][lod], HIDE, 1.0, 1.10, twist=tw, ends=False)
        h.lathe([(0.001, 0.045), (0.45, 0.045)][::-1], 24, HIDE, 0.55, 0.8)
        for s in (1, -1):
            a = np.linspace(0, np.pi, [15, 8, 5][lod])
            h.tube(np.stack((s * (0.630 + 0.055 * np.sin(a)), 0.400 + 0.170 * np.sin(a), 0.150 * np.cos(a)), 1), 0.021, [7, 5, 3][lod], HIDE, 1.0, 1.05, twist=22.0)
        if lod < 2:
            # A blanket in the bottom, so nothing gets a chill.
            u, v = np.meshgrid(np.linspace(0, TAU, 25 if lod == 0 else 13), np.linspace(0.02, 1, 7 if lod == 0 else 4), indexing="ij")
            y = 0.10 + 0.05 * np.sin(u * 5) * v + 0.12 * v ** 4
            h.strip(np.stack((np.cos(u) * v * 0.500, y, np.sin(u) * v * 0.500), -1), PAINT, 1.0, np.where(((u * 4).astype(int) + (v * 5).astype(int)) % 2, 1.0, 0.8), turn=False, both=False)
    h.done("tr_basket", (0.009, 0.042))


if __name__ == "__main__":
    only = sys.argv[1:]
    for f in [f for f in (board, pip, bell, frame, star, wool, basket) if not only or f.__name__ in only]:
        f()
