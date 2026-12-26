"""Air Commodore Loft's shed. He doesn't like heights, so it's as far from any edge as it could be put, and there aren't any
windows, but he's had some painted. And his boilers, and what the wheel's bolted to. The same colours by number as
tools/make_boat.py, except that hide's copper and paint's slate. Writes into sculpts/.

    python3 tools/make_loft.py && python3 tools/pack_models.py loft_shed loft_door loft_boiler loft_helm
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_boat import CREAM, DARK, GLASS, GOLD, HIDE, HOLE, HULL, IRON, PAINT, RED, ROPE, TRIM, UP_, Boat  # noqa
from make_leaves import unit  # noqa
from make_reef import bendy  # noqa
from make_shrooms import TAU, grid, lump  # noqa

COPPER, SLATE = HIDE, PAINT
W, H, D = 1.65, 2.30, 1.35           # half as wide, how high the walls are, half as deep


def shed():
    """Nought's the middle of the floor. The door's its own, at -z."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(12)
        n = [11, 6, 1][lod]
        for s in (1, -1):
            # The sides: boards laid across, each over the one below.
            for i in range(n):
                y0, y1 = H * i / n, H * (i + 1) / n
                a = 0.028 if lod < 2 else 0.0
                R = [[(s * (W + a), y0, z), (s * W, y1, z)] for z in np.linspace(-D, D, 3)]
                h.strip(R, HULL, [[1.0, 0.72 if lod < 2 else 0.95]] * 3, g.uniform(1.02, 1.22), turn=s < 0, both=False)
                if lod < 2:
                    h.strip([[(s * W, y0, z), (s * (W + a), y0, z)] for z in (-D, D)], HULL, 0.45, 1.0, turn=s < 0, both=False)
                if lod == 0:
                    h.studs([(s * (W + a * 0.7), y0 + 0.045, z) for z in (-1.18, 0.0, 1.18)], [(s, 0, 0)] * 3, 0.013, IRON, 1.1)
            # And the ends, up to the point.
            m = [16, 9, 1][lod]
            tall = H + 0.70
            for i in range(m):
                y0, y1 = tall * i / m, tall * (i + 1) / m
                wide = lambda y: W if y < H else W * (1 - (y - H) / 0.735)
                a = 0.028 if lod < 2 else 0.0
                runs = [(-1.0, 1.0)] if s > 0 or y0 > 1.98 else [(-1.0, -0.60 / W), (0.60 / W, 1.0)]
                for u0, u1 in runs:
                    R = [[(u * (wide(y0) if abs(u) == 1.0 else W), y0, s * (D + a)), (u * (wide(y1) if abs(u) == 1.0 else W), y1, s * D)] for u in (u0, u1)]
                    h.strip(R, HULL, [[1.0, 0.72 if lod < 2 else 0.95]] * 2, g.uniform(1.02, 1.22), turn=s > 0, both=False)
            # Corner posts, painted once.
            for z in (-D, D):
                h.block((s * W, H / 2 + 0.02, z), (0.20, H + 0.08, 0.20), DARK, 1.35, 0.016)
                if lod < 2:
                    for y in (0.10, H - 0.10):
                        h.block((s * W, y, z), (0.225, 0.075, 0.225), GOLD, 0.95, 0.010)
        h.block((0, 0.05, D + 0.02), (W * 2 + 0.1, 0.10, 0.07), DARK, 1.2, 0.010)
        h.block((0, 0.05, 0), (W * 2, 0.06, D * 2), HULL, 0.8, 0.002)
        window(h)
        roof(h, g)
        porch(h)
    h.done("loft_shed", (0.014, 0.060))


def window(h):
    """One on each side, shut, with a nice view of a field. It's oil on board."""
    lod = h.level
    for s in (1, -1):
        o, x, z = np.array((s * (W + 0.034), 1.32, 0.0)), np.array((0, 0, -1.0 * s)), np.array((s * 1.0, 0, 0))
        at = lambda u, v, up=0.0: o + x * u + UP_ * v + z * up
        quad = lambda u0, u1, v0, v1, slot, pale=1.0, up=0.010: h.strip([[at(u0, v0, up), at(u0, v1, up)], [at(u1, v0, up), at(u1, v1, up)]], slot, 1.0, pale, turn=True, both=False)
        quad(-0.42, 0.42, -0.36, 0.36, ROPE, 1.55)
        if lod < 2:
            # Sky, a hill, another hill, and a cow.
            k = [15, 7][lod]
            u = np.linspace(-0.42, 0.42, k)
            for f, slot, pale, up in ((lambda q: 0.04 + 0.05 * np.sin(q * 7 + 1), SLATE, 1.7, 0.012), (lambda q: -0.08 + 0.06 * np.sin(q * 5 - 1), TRIM, 0.75, 0.014), (lambda q: -0.22 + 0.03 * np.sin(q * 9), HULL, 0.95, 0.016)):
                h.strip([[at(q, -0.36, up), at(q, f(q), up)] for q in u], slot, 1.0, pale, turn=True, both=False)
            h.lathe([(0.070, 0.0), (0.001, 0.0)], 16, GOLD, 1.0, 1.0, at(0.24, 0.22, 0.014), z)
            for u0, v0, w, v in ((-0.20, -0.105, 0.085, 0.050), (-0.262, -0.085, 0.034, 0.030)):
                h.block(at(u0, v0, 0.018), (0.004, v, w), CREAM, 1.0, 0.0005)
            for q in (-0.232, -0.218, -0.182, -0.168):
                h.block(at(q, -0.142, 0.018), (0.004, 0.030, 0.008), CREAM, 0.9, 0.0005)
        for q in (-0.44, 0.0, 0.44):
            h.block(at(q, 0, 0.022), (0.045, 0.80, 0.055 if q else 0.035), CREAM, 1.0, 0.008)
        for q in (-0.38, 0.0, 0.38):
            h.block(at(0, q, 0.022), (0.045, 0.055 if q else 0.035, 0.93), CREAM, 1.0, 0.008)
        h.block(at(0, -0.44, 0.060), (0.140, 0.050, 1.04), CREAM, 0.96, 0.010)
        for q in (-1, 1):
            for i in range(4 if lod < 2 else 1):
                n = 4 if lod < 2 else 1
                h.block(at(q * 0.66, 0.36 - 0.72 * (i + 0.5) / n, 0.020), (0.035, 0.72 / n - 0.010, 0.33), RED, 0.95 + 0.06 * (i % 2), 0.008)
        if lod < 2:
            # In case anybody thought of opening it.
            for a, v in ((0.16, 0.10), (-0.20, -0.16)):
                d = x * np.cos(a) + UP_ * np.sin(a)
                h.bar([at(0, v, 0.066) - d * 0.62, at(0, v, 0.066) + d * 0.62], 0.085, 0.026, z, TRIM, 1.0, 0.95, 0.3)
                h.studs([at(0, v, 0.080) + d * q for q in (-0.56, -0.51, 0.51, 0.56)], [z] * 4, 0.013, IRON, 1.3)
            h.block(at(0, -0.50, 0.100), (0.150, 0.110, 0.86), TRIM, 0.85, 0.012)
            g = np.random.default_rng(5)
            for i in range(9 if lod == 0 else 5):
                p = at(-0.36 + 0.72 * i / (8 if lod == 0 else 4), -0.44, 0.110)
                L = g.uniform(0.10, 0.22)
                e = p + UP_ * L + x * g.uniform(-0.06, 0.06) + z * g.uniform(0.0, 0.07)
                h.tube([p, (p + e) / 2 + z * 0.02, e], 0.007, 4, TRIM, 0.8, 0.8, ends=False)
                h.lathe([(0.001, -0.015), (0.030, 0.0), (0.036, 0.016), (0.014, 0.026), (0.001, 0.022)], 9, RED if i % 3 else CREAM, [0.6, 0.9, 1, 1, 0.8], 1.1, e, unit(UP_ + z * 0.8))


def roof(h, g):
    lod = h.level
    half, rise = W + 0.36, 0.89
    long_ = D + 0.34
    L = np.hypot(half, rise)
    d0 = np.array((half, -rise, 0)) / L
    for s in (1, -1):
        d, up = d0 * (s, 1, 1), unit(np.array((rise * s, half, 0)))
        top = np.array((0, H + 0.80, 0))
        h.strip([[top + (0, -0.06, z), top + d * L + (0, -0.06, z)] for z in (-long_, long_)], HULL, 0.55, 1.2, turn=s < 0, both=False)
        rows = [9, 5, 1][lod]
        for r in range(rows):
            n = [13, 6, 1][lod]
            for i in range(n + (r % 2 if lod < 2 else 0)):
                z0 = -long_ + (i - 0.5 * (r % 2 if lod < 2 else 0)) * 2 * long_ / n
                z1 = min(z0 + 2 * long_ / n, long_)
                z0 = max(z0, -long_)
                if z1 - z0 < 0.04:
                    continue
                q = (r + 0.5) / rows * L
                R = np.stack((d, up, np.cross(d, up)), 1)
                tip = 0.045 if lod < 2 else 0.0
                c, si = np.cos(tip), np.sin(tip)
                T = np.array([[c, si, 0], [-si, c, 0], [0, 0, 1]])
                h.block(top + d * q + up * (0.022 + (g.uniform(0, 0.008) if lod == 0 else 0)) + (0, 0, (z0 + z1) / 2), (L / rows * 1.16, 0.026, z1 - z0 - 0.012), SLATE, g.uniform(0.84, 1.22), 0.006, R=R @ T)
        for z in (-long_ + 0.02, long_ - 0.02):
            h.bar([top + (0, -0.05, z), top + d * (L + 0.02) + (0, -0.05, z)], 0.060, 0.170, up, CREAM, 1.0, 0.95, 0.25)
        if lod < 2:
            # Somebody's hung a gutter. There's a hole at the end of it, and then a mile and a half.
            e = top + d * (L + 0.04) - UP_ * 0.03
            h.tube([e + (0, 0, -long_), e + (0, 0, long_)], 0.050, 9, COPPER, 0.9, 0.9)
            h.tube(bendy([e + (0, 0, long_ - 0.1), e + (0, -0.22, long_ - 0.1), e + (-s * 0.30, -0.42, long_ - 0.22), e + (-s * 0.32, -0.7, long_ - 0.24)], 11 if lod == 0 else 6), 0.036, 8, COPPER, 0.95, 0.9)
    h.tube([(0, H + 0.855, -long_ - 0.05), (0, H + 0.855, long_ + 0.05)], 0.070, [14, 8, 5][lod], GOLD, 1.0)
    for z in (-long_ - 0.06, long_ + 0.06):
        h.lathe([(0.001, -0.095), (0.055, -0.085), (0.092, -0.03), (0.096, 0.03), (0.070, 0.085), (0.030, 0.115), (0.040, 0.140), (0.022, 0.170), (0.001, 0.26)], 16, GOLD, [0.6, 0.7, 0.9, 1, 1, 0.9, 1, 1, 1], 1.0, (0, H + 0.89, z))


def porch(h):
    """A frame for the door, a lamp, a mat, and a line painted on the floor that he doesn't go over."""
    lod = h.level
    z = -D - 0.030
    for s in (1, -1):
        h.block((s * 0.63, 1.00, z), (0.13, 2.02, 0.12), CREAM, 1.0, 0.012)
    h.block((0, 2.05, z - 0.01), (1.46, 0.15, 0.15), CREAM, 1.0, 0.014)
    h.block((0, 2.145, z - 0.05), (1.62, 0.045, 0.24), CREAM, 0.96, 0.010)
    h.strip([[(-0.60, 0.0, -D + 0.10), (-0.60, 2.0, -D + 0.10)], [(0.60, 0.0, -D + 0.10), (0.60, 2.0, -D + 0.10)]], HOLE, 0.6, 1.0, turn=False, both=False)
    if lod == 2:
        return
    c = np.array((0.98, 1.92, z - 0.02))
    h.tube(bendy([c + (0, 0.16, 0.02), c + (0, 0.27, -0.09), c + (0, 0.22, -0.20), c + (0, 0.13, -0.20)], 13 if lod == 0 else 6), 0.015, 7, IRON, 1.0)
    h.lathe([(0.001, 0.13), (0.075, 0.09), (0.082, 0.07), (0.060, 0.065), (0.055, -0.07), (0.072, -0.08), (0.066, -0.10), (0.001, -0.105)], 12, IRON, [1, 1, 0.9, 0.7, 0.7, 0.9, 0.7, 0.6], 1.1, c + (0, 0, -0.20))
    h.lathe([(0.062, -0.065), (0.066, 0.0), (0.062, 0.062)], 12, GLASS, 1.0, 1.0, c + (0, 0, -0.20))
    h.block((0, 0.018, z - 0.46), (0.95, 0.036, 0.56), TRIM, 0.72, 0.008)
    for i in range(3):
        h.block((0, 0.040, z - 0.30 - 0.15 * i), (0.80, 0.006, 0.030), HOLE, 1.3, 0.001)
    # A notice, with a drawing on it of a man standing well back.
    n = np.array((-1.12, 1.42, z + 0.005))
    h.block(n, (0.42, 0.50, 0.030), CREAM, 1.0, 0.008)
    h.lathe([(0.042, 0.0), (0.001, 0.0)], 12, HOLE, 1.0, 1.5, n + (-0.09, 0.10, -0.018), (0, 0, -1))
    for a, b, w in (((-0.09, 0.06), (-0.09, -0.06), 0.030), ((-0.09, -0.05), (-0.13, -0.17), 0.020), ((-0.09, -0.05), (-0.05, -0.17), 0.020), ((-0.09, 0.03), (-0.16, -0.05), 0.018), ((-0.09, 0.03), (-0.02, -0.05), 0.018), ((0.11, 0.17), (0.11, -0.19), 0.024)):
        p, q = n + (a[0], a[1], -0.018), n + (b[0], b[1], -0.018)
        h.bar([p, q], w, 0.004, (0, 0, -1), RED if a[0] > 0 else HOLE, 1.0, 1.5 if a[0] < 0 else 1.0, 0.0)
    h.studs([n + (x, y, -0.016) for x in (-0.18, 0.18) for y in (-0.22, 0.22)], [(0, 0, -1)] * 4, 0.013, GOLD, 1.0)


def door():
    """Nought's the hinge, at the bottom. It opens inwards, because he wouldn't have it the other way."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        n = 6 if lod < 2 else 1
        for i in range(n):
            w = 1.10 / n
            h.block((w * (i + 0.5), 0.985, 0), (w - 0.006, 1.95, 0.085), RED, 0.94 + 0.07 * (i % 2) + 0.02 * (i % 3), 0.010)
        for y in (0.36, 1.62):
            h.bar([(0.0, y, -0.052), (0.72, y, -0.052), (0.96, y, -0.052)], [0.105, 0.085, 0.030], 0.022, (0, 0, 1), IRON, 1.0, 1.1, 0.4)
            h.studs([(x, y, -0.063) for x in (0.08, 0.30, 0.52, 0.74)], [(0, 0, -1)] * 4, 0.020, IRON, 1.35)
            h.lathe([(0.032, y - 0.07), (0.036, y - 0.06), (0.036, y + 0.06), (0.032, y + 0.07), (0.001, y + 0.072)], 12, IRON, [0.7, 1, 1, 1, 1], 1.1, (0, 0, -0.055))
        # Five bolts. On the outside. He's thought about it from both directions.
        for i, y in enumerate((0.72, 0.92, 1.12, 1.32, 1.46) if lod < 2 else (1.1,)):
            x = 0.93 - 0.03 * (i % 2)
            h.block((x, y, -0.050), (0.24, 0.070, 0.016), GOLD, 0.9, 0.005)
            h.tube([(x - 0.10, y, -0.066), (x + 0.13, y, -0.066)], 0.013, 8, IRON, 1.0, 1.2)
            h.lathe([(0.011, 0.0), (0.011, 0.030), (0.020, 0.038), (0.016, 0.054), (0.001, 0.058)], 9, GOLD, 1.0, 1.0, (x - 0.05, y, -0.070), (0, 0, -1))
        h.block((0.50, 1.10, -0.047), (0.30, 0.085, 0.014), GOLD, 0.95, 0.006)
        h.block((0.50, 1.10, -0.056), (0.22, 0.020, 0.006), HOLE, 1.0, 0.001)
        h.lathe([(0.030, 0.0), (0.024, 0.020), (0.050, 0.045), (0.056, 0.070), (0.044, 0.098), (0.001, 0.108)], 16, GOLD, [0.7, 0.8, 0.95, 1, 1, 1], 1.0, (0.98, 0.55, -0.045), (0, 0, -1))
    h.done("loft_door", (0.010, 0.040))


def boiler():
    """Nought's the floor. The fire's at -z."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        k = 34
        h.lathe([(0.76, 0.0), (0.76, 0.12), (0.70, 0.16), (0.68, 0.30), (0.655, 1.62), (0.60, 1.80), (0.44, 1.95), (0.26, 2.02), (0.001, 2.03)], k, COPPER, [0.45, 0.6, 0.7, 0.95, 1, 1, 1, 1, 1], 1.0)
        for y, r in ((0.32, 0.679), (0.78, 0.672), (1.24, 0.662), (1.62, 0.655)):
            h.lathe([(r, y - 0.050), (r + 0.026, y - 0.042), (r + 0.026, y + 0.042), (r, y + 0.050)], k, GOLD, [0.6, 1, 1, 0.8], 0.95)
            if lod == 0:
                a = np.arange(22) / 22 * TAU
                N = np.stack((np.cos(a), 0 * a, np.sin(a)), 1)
                h.studs(N * (r + 0.026) + UP_ * y, N, 0.017, IRON, 1.2)
        # The stack, with a hat on.
        h.lathe([(0.30, 1.98), (0.33, 2.02), (0.33, 2.08), (0.235, 2.14), (0.225, 2.9), (0.205, 4.05), (0.255, 4.08), (0.265, 4.14), (0.340, 4.22), (0.345, 4.30), (0.300, 4.33), (0.200, 4.30), (0.180, 3.9)], 24, IRON, [0.6, 0.9, 1, 0.8, 1, 1, 0.8, 1, 0.9, 1, 1, 0.5, 0.3], 1.0)
        for y in (2.75, 3.4):
            h.lathe([(0.226, y - 0.03), (0.244, y - 0.025), (0.244, y + 0.025), (0.224, y + 0.03)], 24, GOLD, [0.7, 1, 1, 0.8], 0.9)
        # A door for the fire, with the fire in it.
        o = np.array((0, 0.72, -0.665))
        h.block(o + (0, 0, 0.02), (0.62, 0.54, 0.09), IRON, 1.05, 0.022)
        h.block(o + (0, 0, -0.030), (0.46, 0.38, 0.030), IRON, 1.25, 0.014)
        for i in range(5 if lod < 2 else 1):
            h.block(o + ((-0.15 + 0.075 * i) if lod < 2 else 0, 0.03, -0.047), (0.034 if lod < 2 else 0.30, 0.22, 0.006), GLASS, 1.0, 0.001)
        if lod < 2:
            for y in (-0.12, 0.12):
                h.lathe([(0.020, -0.05), (0.024, -0.04), (0.024, 0.04), (0.020, 0.05)], 10, IRON, 1.0, 1.3, o + (-0.255, y, -0.030))
            h.tube(bendy([o + (0.17, 0.10, -0.050), o + (0.17, 0.10, -0.105), o + (0.17, -0.10, -0.105), o + (0.17, -0.10, -0.050)], 9), 0.013, 7, GOLD, 1.0)
            h.studs([o + (x, y, -0.028) for x in (-0.27, 0.27) for y in (-0.23, 0.23)], [(0, 0, -1)] * 4, 0.024, GOLD, 1.0)
            # Dials, all of which say something different.
            for x, y, r in ((-0.20, 1.44, 0.090), (0.16, 1.46, 0.110)):
                d = unit(np.array((x, 0, -np.sqrt(0.655 ** 2 - x * x))))
                c = d * 0.660 + UP_ * y
                h.lathe([(r * 1.05, 0.0), (r * 1.12, 0.012), (r * 1.12, 0.045), (r * 0.98, 0.055), (r * 0.94, 0.040)], 20, GOLD, [0.6, 0.9, 1, 1, 0.6], 1.0, c, d)
                h.lathe([(r * 0.95, 0.040), (0.001, 0.040)], 20, CREAM, 1.0, 1.05, c, d)
                s = np.cross(UP_, d)
                q = 0.9 - 3.0 * x
                e = s * np.sin(q) + UP_ * np.cos(q)
                h.bar([c + d * 0.044 - e * r * 0.2, c + d * 0.044 + e * r * 0.75], [0.014, 0.005], 0.004, d, RED, 1.0, 1.0, 0.0)
            for s in (1, -1):
                h.tube(bendy([(s * 0.55, 1.72, 0.10), (s * 0.78, 1.86, 0.10), (s * 0.84, 1.55, 0.12), (s * 0.80, 0.70, 0.16), (s * 0.74, 0.10, 0.22)], 20 if lod == 0 else 9), 0.045, 9, GOLD if s > 0 else COPPER, 1.0, 0.9)
                h.lathe([(0.030, 0.0), (0.030, 0.06), (0.012, 0.062), (0.012, 0.11)], 9, IRON, 1.0, 1.0, (s * 0.83, 1.12, 0.14), (s, 0, 0))
                h.ring((s * 0.945, 1.12, 0.14), 0.075, 0.012, (1, 0, 0), RED, 20, 6)
                for q in (0, np.pi / 2):
                    h.tube([(s * 0.945, 1.12 + np.sin(q) * 0.07, 0.14 + np.cos(q) * 0.07), (s * 0.945, 1.12 - np.sin(q) * 0.07, 0.14 - np.cos(q) * 0.07)], 0.007, 5, RED, 1.0)
            # Coal.
            g = np.random.default_rng(2)
            for i in range(16 if lod == 0 else 7):
                r = g.uniform(0.045, 0.095)
                p = np.array((-0.62 + g.normal(0, 0.14), r * 0.6, -0.92 + g.normal(0, 0.10)))
                h.lathe([(0.001, -r), (r * 0.8, -r * 0.5), (r, 0.1 * r), (r * 0.6, r * 0.75), (0.001, r * 0.9)], 6, HOLE, [0.6, 0.8, 1, 1, 1], 1.7, p, unit(g.normal(0, 1, 3)))
    h.done("loft_boiler", (0.014, 0.060))


def helm():
    """What the wheel's bolted to, and a chair that's bolted to that. Belt, blanket, bucket. Nought's the floor."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        h.block((0, 0.035, -0.02), (0.72, 0.07, 0.62), DARK, 1.2, 0.014)
        h.lathe([(0.26, 0.07), (0.28, 0.10), (0.20, 0.17), (0.15, 0.24), (0.135, 0.66), (0.17, 0.78), (0.15, 0.86)], 20, HULL, [0.6, 0.9, 0.8, 0.95, 1, 1, 0.9], 1.5, (0, 0, -0.02))
        h.lathe([(0.153, 0.42), (0.170, 0.43), (0.170, 0.49), (0.153, 0.50)], 20, GOLD, [0.7, 1, 1, 0.8], 1.0, (0, 0, -0.02))
        h.block((0, 1.05, -0.02), (0.30, 0.42, 0.24), HULL, 1.5, 0.022)
        h.lathe([(0.045, -0.02), (0.045, 0.24)], 12, IRON, 1.0, 1.1, (0, 1.1, 0.02), (0, 0, 1))
        for x, r in ((-0.27, 0.085), (0.27, 0.085)):
            c = np.array((x, 1.16, 0.0))
            h.bar([(x * 0.4, 1.10, -0.02), (x, 1.12, -0.01)], 0.05, 0.05, UP_, IRON, 1.0, 1.1, 0.3)
            d = unit(np.array((0, 0.45, 1.0)))
            h.lathe([(r, -0.03), (r * 1.1, -0.02), (r * 1.1, 0.020), (r * 0.96, 0.028)], 18, GOLD, [0.6, 0.9, 1, 1], 1.0, c, d)
            h.lathe([(r * 0.97, 0.022), (0.001, 0.022)], 18, CREAM, 1.0, 1.05, c, d)
            e = unit(np.cross(d, (1.0, 0, 0))) * (-1 if x < 0 else 0.3) + np.array((0.6, 0, 0))
            h.bar([c + d * 0.026, c + d * 0.026 + unit(e) * r * 0.8], [0.014, 0.005], 0.004, d, RED, 1.0, 1.0, 0.0)
        # The chair.
        o = np.array((-1.20, 0, 0.45))       # Nev won't have it. He stands.
        for x in (-0.24, 0.24):
            for z in (-0.20, 0.22):
                h.bar([o + (x, 0, z), o + (x * 0.96, 0.44, z * 0.94)], 0.055, 0.055, (0, 0, 1), HULL, [0.7, 1.0], 1.5, 0.3)
                if lod < 2:
                    h.block(o + (x, 0.010, z), (0.13, 0.020, 0.13), IRON, 1.1, 0.005)
                    h.studs([o + (x + q, 0.020, z + w) for q in (-0.045, 0.045) for w in (-0.045, 0.045)], [UP_] * 4, 0.014, GOLD, 1.0)
            h.bar([o + (x, 0.44, 0.22), o + (x * 1.02, 0.80, 0.27), o + (x, 1.18, 0.36)], 0.055, 0.050, (0, 0, 1), HULL, 1.0, 1.5, 0.3)
            h.bar(bendy([o + (x * 1.02, 0.44, -0.18), o + (x * 1.10, 0.62, -0.20), o + (x * 1.16, 0.70, -0.10), o + (x * 1.10, 0.70, 0.24)], [9, 6, 4][lod]), 0.050, 0.040, (1.0, 0, 0), HULL, 1.0, 1.5, 0.35)
        h.block(o + (0, 0.45, 0.01), (0.56, 0.05, 0.50), HULL, 1.5, 0.012)
        for y in (0.72, 0.90, 1.08):
            h.bar([o + (-0.25, y, 0.25 + (y - 0.72) * 0.25), o + (0, y + 0.02, 0.275 + (y - 0.72) * 0.25), o + (0.25, y, 0.25 + (y - 0.72) * 0.25)], 0.030, 0.090, UP_, HULL, 1.0, 1.55, 0.3)
        # A blanket, tucked in, and a belt, and another belt.
        n, m = [(18, 15), (9, 8), (4, 4)][lod]
        u, v = np.meshgrid(np.linspace(-1, 1, n), np.linspace(0, 1, m), indexing="ij")
        x = u * 0.31
        y = np.interp(v, [0, 0.45, 0.60, 1.0], [0.50, 0.50, 0.44, 0.10]) + 0.012 * np.sin(u * 9) * (v > 0.5) - 0.030 * np.abs(u) ** 6
        z = np.interp(v, [0, 0.45, 0.60, 1.0], [0.20, -0.20, -0.285, -0.32]) + 0.020 * np.sin(u * 7 + 1) * np.clip(v - 0.5, 0, 1)
        P = np.stack((x, y, z), -1) + o
        check = np.where((((u + 1) * 4).astype(int) + (v * 7).astype(int)) % 2 == 0, 1.0, 0.72)
        for off, t in ((0.006, True), (-0.006, False)):
            h.strip(P + (0, off, -off * 0.5), RED, 0.96 if off > 0 else 0.7, check * 1.05, turn=t, both=False)
        for yy, sl in ((0.545, TRIM), (0.64, DARK)):
            h.bar(bendy([o + (-0.30, yy, 0.20), o + (-0.26, yy + 0.015, -0.10), o + (0, yy + 0.02, -0.17), o + (0.26, yy + 0.015, -0.10), o + (0.30, yy, 0.20)], [15, 8, 5][lod]), 0.055, 0.010, UP_, sl, 1.0, 1.2, 0.2)
            h.block(o + (0.02, yy + 0.02, -0.180), (0.085, 0.075, 0.018), GOLD, 1.0, 0.006)
        b = o + (0.52, 0, -0.12)
        h.lathe([(0.001, 0.012), (0.125, 0.0), (0.135, 0.01), (0.170, 0.27), (0.180, 0.275), (0.180, 0.295), (0.160, 0.29), (0.128, 0.03), (0.001, 0.03)], 20, IRON, [0.5, 0.6, 0.8, 1, 1, 1, 0.7, 0.4, 0.4], 1.2, b)
        h.tube(bendy([b + (-0.175, 0.27, 0), b + (-0.14, 0.40, 0.06), b + (0, 0.46, 0.09), b + (0.14, 0.40, 0.06), b + (0.175, 0.27, 0)], [15, 8, 5][lod]), 0.009, [6, 4, 3][lod], IRON, 1.0)
    h.done("loft_helm", (0.012, 0.050))


if __name__ == "__main__":
    only = sys.argv[1:]
    for f in [f for f in (shed, door, boiler, helm) if not only or f.__name__ in only]:
        f()
