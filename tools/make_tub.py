"""Muckle's mine tub, number seven, and what's on the ends of Joan Halyard's ropes. The same colours by number as
tools/make_boat.py. Writes into sculpts/.

    python3 tools/make_tub.py && python3 tools/pack_models.py mt_tub mt_wheel lf_hamper lf_hammock lf_pull lf_block lf_pail lf_line
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_boat import CREAM, DARK, GOLD, HIDE, HOLE, HULL, IRON, PAINT, RED, ROPE, TAR, TRIM, UP_, Boat  # noqa
from make_leaves import unit  # noqa
from make_reef import bendy  # noqa
from make_shrooms import TAU  # noqa


# ---------------------------------------------------------------- the mine

def tub():
    """Nought's the rails, and it's going -z. You sit in it. It's had coal in, and before that it had somebody else in."""
    h = Boat()
    a = np.radians(11.0)
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(7)
        bev = 0.012
        h.block((0, 0.315, 0), (1.04, 0.06, 1.74), DARK, 0.9, 0.006)
        for x in (-0.30, 0.30):
            h.block((x, 0.235, 0), (0.115, 0.115, 2.02), DARK, 1.15, 0.014)
        for z in (-0.92, 0.92):
            h.block((0, 0.240, z), (0.98, 0.120, 0.130), DARK, 1.0, 0.014)
        for k in range(3):
            c = 0.135 + 0.262 * k
            slot = RED if k == 2 else HULL
            for s in (1, -1):
                up, out = np.array((s * np.sin(a), np.cos(a), 0)), np.array((s * np.cos(a), -np.sin(a), 0))
                h.block(np.array((s * 0.535, 0.330, 0)) + up * c, (0.058, 0.252, 1.80 + 0.075 * k), slot, g.uniform(0.92, 1.18), bev, R=np.stack((out, up, (0, 0, 1.0)), 1))
                up, out = np.array((0, np.cos(a), s * np.sin(a))), np.array((0, -np.sin(a), s * np.cos(a)))
                h.block(np.array((0, 0.330, s * 0.885)) + up * c, (1.05 + 0.095 * k, 0.252, 0.058), slot, g.uniform(0.92, 1.18), bev, R=np.stack(((1.0, 0, 0), up, out), 1))
        # Iron up the sides and round the corners, riveted by somebody who was paid by the rivet.
        for s in (1, -1):
            up, out = np.array((s * np.sin(a), np.cos(a), 0)), np.array((s * np.cos(a), -np.sin(a), 0))
            for z in (-0.52, 0.0, 0.52):
                b = np.array((s * 0.535, 0.330, z))
                h.block(b + up * 0.40 + out * 0.038, (0.022, 0.86, 0.095), IRON, 1.05, 0.005, R=np.stack((out, up, (0, 0, 1.0)), 1))
                h.studs([b + up * q + out * 0.050 + (0, 0, w) for q in (0.05, 0.22, 0.31, 0.48, 0.57, 0.74) for w in (-0.026, 0.026)], [out] * 12, 0.014, IRON, 1.5)
            for e in (1, -1):
                lo, hi = np.array((s * 0.565, 0.31, e * 0.915)), np.array((s * 0.722, 1.125, e * 1.072))
                w = unit(hi - lo)
                for d, n in (((-s, 0, 0), (0, 0, e)), ((0, 0, -e), (s, 0, 0))):
                    d, n = np.array(d, float), np.array(n, float)
                    h.bar([lo + d * 0.055 + n * 0.006, hi + d * 0.055 + n * 0.006], 0.125, 0.018, n, IRON, 1.0, 1.05, 0.2)
                    h.studs([lo + (hi - lo) * q + d * 0.075 + n * 0.016 for q in (0.08, 0.27, 0.40, 0.60, 0.73, 0.92)], [n] * 6, 0.014, IRON, 1.5)
        # Round the top. There's a dent in it, about the size of a head.
        X, Z, y = 0.735, 1.085, 1.130
        for s in (1, -1):
            n = [13, 7, 2][lod]
            z = np.linspace(-Z, Z, n)
            dent = 0.030 * np.exp(-((z + 0.45) / 0.11) ** 2) * (s > 0)
            h.bar(np.stack((np.full(n, s * X) - dent, y - dent * 1.1, z), 1), 0.095, 0.034, UP_, IRON, 1.0, 1.25, 0.35)
            h.bar([(-X, y, s * Z), (X, y, s * Z)], 0.095, 0.034, UP_, IRON, 1.0, 1.25, 0.35)
            for e in (1, -1):
                h.lathe([(0.062, -0.019), (0.066, -0.012), (0.066, 0.014), (0.056, 0.021), (0.001, 0.022)], 14, IRON, [0.8, 1, 1, 1, 1], 1.3, (s * X, y, e * Z))
        # Buffers, a hook on the front, and three links of chain at the back that aren't attached to anything.
        for e in (1, -1):
            for x in (-0.30, 0.30):
                h.lathe([(0.058, 0.0), (0.050, 0.05), (0.050, 0.11), (0.098, 0.12), (0.104, 0.130), (0.100, 0.150), (0.001, 0.162)], 18, IRON, [0.8, 0.8, 0.9, 1, 1, 1, 1], 1.1, (x, 0.240, e * 0.985), (0, 0, e))
        if lod < 2:
            h.tube(bendy([(0, 0.24, -0.98), (0, 0.24, -1.10), (0, 0.20, -1.17), (0, 0.145, -1.13), (0, 0.150, -1.07)], 13 if lod == 0 else 7), 0.020, 7, IRON, 1.0, 1.2)
            for i in range(3):
                h.ring((0, 0.215 - 0.062 * i, 1.005 + 0.012 * i), 0.040, 0.012, (1, 0, 0) if i % 2 else (0.2, 0, 1), IRON, 14, 6, 1.0, 1.2)
            # The brake. It's been used a lot. It hasn't always worked.
            h.tube(bendy([(0.655, 0.27, 0.42), (0.700, 0.55, 0.46), (0.830, 0.98, 0.56), (0.850, 1.30, 0.66)], 12 if lod == 0 else 6), 0.017, 8, IRON, 1.0, 1.2)
            h.lathe([(0.001, -0.02), (0.026, -0.005), (0.031, 0.05), (0.028, 0.13), (0.032, 0.155), (0.020, 0.180), (0.001, 0.186)], 12, TRIM, [0.7, 0.9, 1, 1, 1, 1, 1], 1.1, (0.853, 1.28, 0.655), unit(np.array((0.03, 1.0, 0.31))))
            h.lathe([(0.050, -0.02), (0.056, -0.01), (0.056, 0.02), (0.020, 0.03), (0.001, 0.032)], 12, IRON, 1.0, 1.4, (0.640, 0.27, 0.42), (1, 0, 0))
            h.bar([(0.600, 0.30, 0.42), (0.585, 0.22, 0.30)], 0.05, 0.09, (1, 0, 0), DARK, 1.0, 1.0, 0.2)
            # The number, on the back, where you'll be looking at it.
            up, out = np.array((0, np.cos(a), np.sin(a))), np.array((0, -np.sin(a), np.cos(a)))
            c = np.array((0, 0.330, 0.885)) + up * 0.66 + out * 0.030
            h.lathe([(0.112, 0.0), (0.118, 0.006), (0.116, 0.016), (0.100, 0.018), (0.096, 0.012), (0.001, 0.012)], 26, GOLD, [0.8, 1, 1, 1, 0.8, 0.92], 0.95, c, out)
            p = lambda x, y: c + np.array((1.0, 0, 0)) * x + up * y + out * 0.018
            h.bar([p(-0.040, 0.052), p(0.044, 0.052), p(0.020, 0.0), p(-0.008, -0.060)], 0.020, 0.010, out, HOLE, 1.0, 1.0, 0.1)
            # Scratches where it's been filled, and bits left in the corners.
            for i in range(26 if lod == 0 else 9):
                r = g.uniform(0.020, 0.048)
                q = np.array((g.choice((-1, 1)) * g.uniform(0.33, 0.49), 0.350 + r * 0.4, g.choice((-1, 1)) * g.uniform(0.60, 0.83)))
                h.lathe([(0.001, -r), (r * 0.8, -r * 0.5), (r, 0.1 * r), (r * 0.6, r * 0.75), (0.001, r * 0.9)], 6, TAR, [0.6, 0.8, 1, 1, 1], 1.3, q, unit(g.normal(0, 1, 3)))
    h.done("mt_tub", (0.012, 0.050))


def wheel():
    """Goes round x. The lip's on the inside, +x, and it's all that's keeping you on."""
    h = Boat()
    for h.level in range(3):
        k = 30
        X = (1.0, 0, 0)
        h.lathe([(0.172, -0.045), (0.214, -0.045), (0.220, -0.038), (0.220, 0.020), (0.250, 0.030), (0.252, 0.044), (0.240, 0.048), (0.172, 0.044), (0.166, 0.030), (0.166, -0.032), (0.172, -0.045)], k, IRON, [0.8, 1.1, 1.3, 1.3, 1.0, 1, 0.9, 0.7, 0.6, 0.6, 0.8], 1.05, (0, 0, 0), X)
        h.lathe([(0.001, -0.070), (0.030, -0.070), (0.036, -0.060), (0.062, -0.052), (0.066, -0.040), (0.066, 0.040), (0.040, 0.050), (0.001, 0.052)], 16, IRON, [1, 1, 1, 0.9, 0.9, 0.8, 0.8, 0.8], 1.3, (0, 0, 0), X)
        for i in range(6):
            q = i * TAU / 6
            d = np.array((0, np.cos(q), np.sin(q)))
            h.bar([d * 0.055, d * 0.115, d * 0.174], [0.052, 0.036, 0.050], 0.034, X, IRON, 1.0, 1.15, 0.35)
    h.done("mt_wheel", (0.008, 0.035))


# ---------------------------------------------------------------- the loft

def hamper():
    """Three pies and a length of rope. Nought's the middle of it; it hangs from +y."""
    h = Boat()
    W, D, H = 0.32, 0.215, 0.36
    for h.level in range(3):
        lod = h.level
        n = [72, 36, 8][lod]
        t = np.linspace(0, TAU, n + 1)

        def round_(w, d, p=5.0):
            c, s = np.cos(t), np.sin(t)
            r = 1.0 / (np.abs(c) ** p + np.abs(s) ** p) ** (1 / p)
            return np.stack((w * c * r, 0 * t, d * s * r), 1)
        rows = [13, 8, 0][lod]
        if lod == 2:
            h.block((0, 0, 0), (W * 2, H, D * 2), HIDE, 1.0, 0.0)
            h.block((0, H / 2 + 0.03, 0), (W * 2.1, 0.06, D * 2.1), HIDE, 0.9, 0.0)
        for i in range(rows):
            y = -H / 2 + (i + 0.5) * H / rows
            f = 0.90 + 0.10 * (y / H + 0.5)
            wob = 1.0 + (0.022 * np.sin(t * 18 + np.pi * (i % 2)) if lod == 0 else 0)
            P = round_(W * f, D * f) * np.stack((np.ones(n + 1) * wob, np.ones(n + 1), np.ones(n + 1) * wob), 1)
            P[:, 1] = y
            h.tube(P, H / rows * 0.60, 5 if lod == 0 else 4, HIDE, 1.0 - 0.16 * (i % 2), 0.98 + 0.05 * (i % 3), ends=False)
        if lod < 2:
            for i in range(18):
                q = round_(W * 0.95, D * 0.95)[i * n // 18]
                h.tube([(q[0] * 0.95, -H / 2, q[2] * 0.95), (q[0] * 1.03, H / 2, q[2] * 1.03)], 0.010, 5, HIDE, 0.8, 0.85)
            for y, r in ((-H / 2, 0.020), (H / 2, 0.017), (H / 2 + 0.035, 0.019)):
                P = round_(W * (0.91 if y < 0 else 1.02), D * (0.91 if y < 0 else 1.02))
                P[:, 1] = y
                h.tube(P, r, 7, HIDE, 1.0, 1.12, twist=24.0, ends=False)
            # The lid, with a bit of the tablecloth shut in it.
            for i in range(9 if lod == 0 else 5):
                k = 9 if lod == 0 else 5
                z = -D * 0.92 + (i + 0.5) * D * 1.84 / k
                x = np.linspace(-W * 0.98, W * 0.98, 25 if lod == 0 else 9)
                h.tube(np.stack((x, H / 2 + 0.046 + 0.014 * (1 - (x / W) ** 2) + (0.004 * np.sin(x * 60 + np.pi * i) if lod == 0 else 0), 0 * x + z), 1), D * 1.84 / k * 0.56, 5, HIDE, 1.0 - 0.14 * (i % 2), 1.0)
            for x in (-0.16, 0.16):
                h.bar(bendy([(x, H / 2 + 0.060, 0.10), (x, H / 2 + 0.062, -0.12), (x, H / 2 + 0.040, -D * 1.05), (x, H / 2 - 0.13, -D * 1.07)], 10), 0.036, 0.008, (1, 0, 0.0001), DARK, 1.0, 1.1, 0.1)
                h.block((x, H / 2 - 0.045, -D * 1.09), (0.050, 0.044, 0.010), GOLD, 1.0, 0.003)
            u, v = np.meshgrid(np.linspace(0, 1, 7), np.linspace(0, 1, 5), indexing="ij")
            P = np.stack((0.02 + 0.13 * u - 0.05 * v, H / 2 + 0.018 - 0.13 * v * (1 - 0.8 * np.abs(u - 0.4)), -D * (1.05 + 0.10 * np.sin(v * 2)) - 0.012 * np.sin(u * 9)), -1)
            for o, tn in ((0.0, False), (0.003, True)):
                h.strip(P + (0, 0, o), RED, 1.0, np.where(((u * 6).astype(int) + (v * 4).astype(int)) % 2, 1.0, 1.5), turn=tn, both=False)
        # The sling.
        top = np.array((0, 0.60, 0))
        for sx in (1, -1):
            for sz in (1, -1):
                h.rope([(sx * W * 0.97, H / 2 - 0.02, sz * D * 0.9), (sx * W * 0.55, 0.36, sz * D * 0.5), top], 0.011, ROPE, 9)
        h.ring(top + (0, 0.02, 0), 0.036, 0.010, (0, 0, 1), IRON, 16, 6)
    h.done("lf_hamper", (0.006, 0.030))


def hammock():
    """Reg. He came to buy some string. Nought's the middle, along z, and his head's at -z."""
    h = Boat()
    L, W = 0.98, 0.43
    for h.level in range(3):
        lod = h.level
        n, m = [(33, 19), (15, 9), (7, 5)][lod]
        u, v = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, m), indexing="ij")
        pinch = 1.0 - 0.28 * np.abs(u) ** 3
        sag = -0.20 * (1 - u ** 2)
        x = W * v * pinch * (1 - 0.10 * (1 - u ** 2))
        y = sag + 0.27 * np.abs(v) ** 2.6 * (1 - 0.55 * np.abs(u) ** 2) + 0.006 * np.sin(v * 14) * np.abs(u) ** 2
        P = np.stack((x, y, L * u), -1)
        stripe = np.where((np.abs(v * 7) % 2) < 1, 1.0, 0.80)
        h.strip(P, CREAM, 0.95, stripe, turn=False, both=False)
        h.strip(P + (0, 0.008, 0), CREAM, 0.85, stripe * 0.95, turn=True, both=False)
        # Him, under a blanket, going up and down in the middle.
        k = [(19, 13), (9, 7), (5, 4)][lod]
        a, b = np.meshgrid(np.linspace(-0.55, 0.80, k[0]), np.linspace(-1, 1, k[1]), indexing="ij")
        belly = 0.155 * np.exp(-((a - 0.02) / 0.34) ** 2) + 0.075 * np.exp(-((a - 0.62) / 0.16) ** 2) + 0.05
        Q = np.stack((0.285 * b * (1 - 0.18 * np.abs(a)), -0.20 * (1 - a ** 2) + 0.045 + belly * np.sqrt(np.clip(1 - b ** 2 * 0.98, 0, 1)) + 0.006 * np.sin(a * 21) * np.cos(b * 5), L * a), -1)
        plaid = np.where((((a + 2) * 9).astype(int) + ((b + 2) * 4).astype(int)) % 2, 1.0, 0.76)
        h.strip(Q, PAINT, 1.0, plaid, turn=True, both=False)
        # The hat's over his face. The boots are over the end.
        c = np.array((0.02, 0.055, -0.70))
        h.lathe([(0.250, -0.012), (0.262, 0.0), (0.250, 0.010), (0.135, 0.030), (0.125, 0.045), (0.120, 0.125), (0.105, 0.150), (0.060, 0.152), (0.001, 0.140)], 24, HIDE, [0.7, 1, 1, 0.8, 0.7, 1, 1, 0.95, 0.9], 1.0, c, unit(np.array((0.05, 1.0, 0.28))))
        h.lathe([(0.128, 0.040), (0.132, 0.045), (0.131, 0.066), (0.126, 0.070)], 24, RED, 1.0, 0.9, c, unit(np.array((0.05, 1.0, 0.28))))
        h.lathe([(0.001, -0.10), (0.09, -0.085), (0.135, -0.03), (0.135, 0.03), (0.09, 0.07), (0.001, 0.08)], 16, TRIM, 0.7, 0.75, c + (0, -0.075, 0.02))
        for s in (1, -1):
            f = np.array((0.095 * s, 0.075, 0.84))
            d = unit(np.array((0.16 * s, 1.0, 0.42)))
            h.lathe([(0.055, -0.14), (0.062, -0.05), (0.060, 0.02), (0.050, 0.05), (0.001, 0.06)], 12, DARK, [0.8, 1, 1, 0.9, 0.8], 1.3, f, unit(np.array((0, 0.25, 1.0))))
            h.lathe([(0.060, -0.02), (0.064, 0.03), (0.058, 0.11), (0.048, 0.165), (0.020, 0.188), (0.001, 0.19)], 12, DARK, [0.8, 1, 1, 1, 1, 1], 1.3, f + (0, 0, 0.05), d)
            if lod < 2:
                h.lathe([(0.066, -0.026), (0.072, 0.03), (0.066, 0.11), (0.056, 0.17), (0.02, 0.19)], 12, HOLE, 1.0, 1.4, f + (0, 0, 0.062), d)
        if lod < 2:
            # An arm, over the side, and what it was holding.
            A = bendy([(0.27, 0.10, -0.40), (0.42, 0.13, -0.36), (0.47, -0.02, -0.34), (0.46, -0.20, -0.33)], 12 if lod == 0 else 6)
            h.tube(A, np.linspace(0.050, 0.034, len(A)), 9, PAINT, 1.0, 1.35)
            h.lathe([(0.001, -0.055), (0.026, -0.045), (0.038, 0.0), (0.034, 0.030), (0.028, 0.042)], 10, TRIM, 1.0, 1.0, A[-1] + (0, -0.03, 0))
            h.lathe([(0.001, -0.045), (0.030, -0.036), (0.046, 0.0), (0.030, 0.036), (0.001, 0.045)], 14, ROPE, [0.8, 0.9, 1, 1, 1], 1.1, A[-1] + (0.01, -0.10, 0), (1, 0.2, 0))
        for e in (1, -1):
            h.tube([(-W * 0.76, 0.050, e * (L + 0.015)), (W * 0.76, 0.050, e * (L + 0.015))], 0.021, 9, HULL, 1.0, 1.2)
            q = np.array((0, 0.46, e * (L + 0.24)))
            for i in range([9, 5, 2][lod]):
                w = -1 + 2 * i / ([9, 5, 2][lod] - 1)
                h.tube([(W * 0.72 * w, 0.055, e * (L + 0.015)), q], 0.0065, 4 if lod else 5, ROPE, 1.0, 1.0, ends=False)
            h.ring(q + (0, 0.02, 0), 0.034, 0.010, (1, 0, 0), IRON, 14, 6)
    h.done("lf_hammock", (0.008, 0.040))


def pull():
    """What you get hold of. Nought's where the rope comes in at the top. The colour's red here, and it's painted to match."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        h.lathe([(0.022, 0.0), (0.050, -0.020), (0.078, -0.055), (0.084, -0.085), (0.070, -0.120), (0.044, -0.140), (0.036, -0.150)][::-1], 18, RED, [0.7, 0.8, 0.9, 1, 1, 1, 0.9], 1.0)
        if lod < 2:
            for t in np.arange(8) / 8 * TAU:
                P = [(np.cos(t + q * 1.2) * r, y, np.sin(t + q * 1.2) * r) for q, (r, y) in enumerate(((0.030, -0.006), (0.056, -0.022), (0.082, -0.056), (0.088, -0.086), (0.073, -0.122), (0.045, -0.143)))]
                h.tube(bendy(P, 9 if lod == 0 else 5), 0.0085, 5, RED, 1.0, 0.80, ends=False)
        h.lathe([(0.044, -0.176), (0.050, -0.170), (0.050, -0.150), (0.040, -0.144)], 16, GOLD, [0.8, 1, 1, 0.9], 1.0)
        k = [30, 14, 6][lod]
        g = np.random.default_rng(1)
        for i in range(k):
            t = i * 2.39996
            r = 0.040 * np.sqrt((i + 0.5) / k)
            e = np.array((np.cos(t) * r * 1.9, -0.36 + g.uniform(-0.012, 0.012), np.sin(t) * r * 1.9))
            h.tube([(np.cos(t) * r, -0.172, np.sin(t) * r), (np.cos(t) * r * 1.35, -0.26, np.sin(t) * r * 1.35), e], [0.009, 0.010, 0.007] if lod < 2 else 0.02, 4, RED, [0.75, 0.95, 1.05], g.uniform(0.92, 1.15))
    h.done("lf_pull", (0.005, 0.022))


def block():
    """What it goes through. Nought's the middle, and it hangs from +y."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        for s in (1, -1):
            h.lathe([(0.001, 0.0), (0.112, 0.0), (0.124, 0.007), (0.124, 0.020), (0.110, 0.030), (0.001, 0.032)], 22, HULL, [0.8, 0.8, 1, 1, 1, 1], 1.15, (s * 0.026, 0, 0), (s, 0, 0))
            h.bar([(s * 0.062, -0.085, 0), (s * 0.062, 0.120, 0), (s * 0.020, 0.170, 0)], 0.036, 0.009, (1, 0, 0), IRON, 1.0, 1.1, 0.2)
        h.lathe([(0.092, -0.024), (0.098, -0.018), (0.076, 0.0), (0.098, 0.018), (0.092, 0.024)], 22, GOLD, [0.7, 1, 0.8, 1, 0.7], 0.85, (0, 0, 0), (1, 0, 0))
        h.lathe([(0.020, -0.078), (0.026, -0.074), (0.026, 0.074), (0.020, 0.078), (0.001, 0.080)], 12, IRON, 1.0, 1.3, (0, 0, 0), (1, 0, 0))
        h.ring((0, 0.205, 0), 0.034, 0.011, (0, 0, 1), IRON, 16, 6)
    h.done("lf_block", (0.006, 0.028))


def pail():
    """It's always the bucket. Nought's the middle, and it hangs from +y."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        n = 13
        for i in range(n if lod < 2 else 0):
            t0, t1 = (i + 0.04) * TAU / n, (i + 0.96) * TAU / n
            R = []
            for r, y in ((0.140, -0.165), (0.166, 0.0), (0.192, 0.165), (0.170, 0.165), (0.150, 0.0), (0.126, -0.150)):
                R.append([(np.cos(t) * r, y, np.sin(t) * r) for t in np.linspace(t0, t1, 3)])
            h.strip(np.array(R), HULL, [[0.8] * 3, [1] * 3, [1.05] * 3, [0.9] * 3, [0.6] * 3, [0.4] * 3], 0.90 + 0.10 * (i % 3), turn=False, both=False)
        if lod == 2:
            h.lathe([(0.140, -0.165), (0.192, 0.165), (0.170, 0.165), (0.126, -0.150)], 16, HULL, [0.8, 1, 0.9, 0.5], 1.0)
        h.lathe([(0.001, -0.155), (0.138, -0.155)][::-1], 16, DARK, 0.6, 1.0)
        h.lathe([(0.001, -0.150), (0.132, -0.148)][::-1], 16, DARK, 0.7, 1.0)
        for y, r in ((-0.105, 0.150), (0.090, 0.181)):
            h.lathe([(r - 0.003, y - 0.018), (r + 0.005, y - 0.016), (r + 0.009, y + 0.016), (r + 0.001, y + 0.018)], 30, IRON, [0.7, 1, 1, 0.8], 1.2)
        for s in (1, -1):
            h.block((s * 0.193, 0.120, 0), (0.016, 0.090, 0.052), IRON, 1.2, 0.004)
        t = np.linspace(0, np.pi, [17, 9, 5][lod])
        h.tube(np.stack((0.200 * np.cos(t), 0.140 + 0.240 * np.sin(t), 0 * t), 1), 0.0095, [7, 5, 3][lod], IRON, 1.0, 1.3)
        h.lathe([(0.014, -0.05), (0.020, -0.04), (0.020, 0.04), (0.014, 0.05)], 10, TRIM, 1.0, 1.0, (0, 0.382, 0), (1, 0, 0))
    h.done("lf_pail", (0.006, 0.028))


def line():
    """A yard of it, more or less, up from nought. It gets stretched, so the lay of it's loose."""
    h = Boat()
    for h.level in range(3):
        h.tube([(0, y, 0) for y in np.linspace(0, 1, [41, 9, 2][h.level])], 0.0185, [9, 5, 4][h.level], RED, 1.0, 1.0, twist=70.0, ends=False)
    h.done("lf_line", (0.004, 0.018))


if __name__ == "__main__":
    only = sys.argv[1:]
    for f in [f for f in (tub, wheel, hamper, hammock, pull, block, pail, line) if not only or f.__name__ in only]:
        f()
