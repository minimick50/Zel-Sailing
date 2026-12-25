"""Weathervanes, cut out of sheet metal by somebody who'd been told what the animal looked like. The foot stays where it is
and has the letters on; the arm goes round, and points the way -z goes. 0 the metal, 1 gilt, 2 where it's been scratched in.

    python3 tools/make_vanes.py && python3 tools/pack_models.py vane_foot vane_cock vane_fish vane_boat vane_goat
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_leaves import unit  # noqa
from make_shrooms import TAU, Sculpt, grid  # noqa
from make_fangs import tube, turned  # noqa


def ears(q):
    """Any outline at all, into triangles, so long as it doesn't cross itself."""
    q = np.asarray(q, float)
    ids = list(range(len(q)))
    if sum(q[i][0] * q[(i + 1) % len(q)][1] - q[(i + 1) % len(q)][0] * q[i][1] for i in ids) < 0:
        ids.reverse()
    x = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    out = []
    while len(ids) > 3:
        for k in range(len(ids)):
            a, b, c = ids[k - 1], ids[k], ids[(k + 1) % len(ids)]
            if x(q[a], q[b], q[c]) <= 1e-12:
                continue
            if any(x(q[a], q[b], q[p]) > -1e-12 and x(q[b], q[c], q[p]) > -1e-12 and x(q[c], q[a], q[p]) > -1e-12 for p in ids if p not in (a, b, c)):
                continue
            out.append((a, b, c))
            ids.pop(k)
            break
        else:
            break
    return out + [tuple(ids)]


def smooth(q, times):
    q = np.asarray(q, float)
    for _ in range(times):
        n = np.roll(q, -1, 0)
        q = np.stack((q * 0.75 + n * 0.25, q * 0.25 + n * 0.75), 1).reshape(-1, 2)
    return q


def cut(h, q, thick=0.018, slot=0, pale=1.0, corners=False, lift=0.0):
    """Out of a sheet. q is how far forward, and how high."""
    q = smooth(q, 0 if corners or h.level == 2 else 2 if h.level == 0 else 1)
    n = len(q)
    T = np.array(ears(q))
    for sx in (-1, 1):
        x = sx * (thick / 2 + lift)
        P = np.stack((np.full(n, x), q[:, 1], -q[:, 0]), 1)
        f = np.cross(P[T[0][1]] - P[T[0][0]], P[T[0][2]] - P[T[0][0]])[0]
        h.lay(P, T if f * sx > 0 else T[:, ::-1], slot, 1.0, pale, np.tile((sx, 0, 0), (n, 1)))
    if lift > 0 or h.level == 2:
        return
    A = np.stack((np.full(n, -thick / 2), q[:, 1], -q[:, 0]), 1)
    B = A + (thick, 0, 0)
    e = np.roll(q, -1, 0) - np.roll(q, 1, 0)
    area = np.sum(q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1])
    out = np.stack((e[:, 1], -e[:, 0]), 1) * np.sign(area)
    N = unit(np.stack((np.zeros(n), out[:, 1], -out[:, 0]), 1))
    R = grid((2, n), shut=True)
    P = np.vstack((A, B))
    f = np.cross(P[R[0][1]] - P[R[0][0]], P[R[0][2]] - P[R[0][0]]) @ N[0]
    h.lay(P, R if f > 0 else R[:, ::-1], slot, 0.72, pale, np.vstack((N, N)))


def line(h, a, b, w=0.008, slot=2):
    a, b = np.asarray(a, float), np.asarray(b, float)
    d = unit(b - a)
    n = np.array((-d[1], d[0])) * w / 2
    cut(h, [a + n, a - n, b - n, b + n], slot=slot, corners=True, lift=0.0015)


def dot(h, c, r, slot=2, k=8):
    a = np.arange(k) / k * TAU
    cut(h, np.stack((c[0] + np.cos(a) * r, c[1] + np.sin(a) * r), 1), slot=slot, corners=True, lift=0.0018)


def arrow(h):
    tube(h, [(0, 0, 0.47), (0, 0, -0.52)], 0.013, [8, 5, 4][h.level], 0)
    cut(h, [(0.50, 0.075), (0.70, 0.0), (0.50, -0.075), (0.545, 0.0)], corners=True, slot=1)
    cut(h, [(-0.30, 0.0), (-0.36, 0.10), (-0.56, 0.12), (-0.49, 0.0), (-0.56, -0.12), (-0.36, -0.10)], corners=True)
    if h.level < 2:
        for x in (-0.37, -0.42, -0.47):
            for s in (1, -1):
                line(h, (x + 0.02, 0.015 * s), (x - 0.025, 0.085 * s), 0.006)
    turned(h, [(0.016, -0.055), (0.034, -0.045), (0.034, 0.040), (0.022, 0.055), (0.001, 0.058)], [12, 8, 5][h.level], 1, 1.0)


def cock():
    h = Sculpt()
    for h.level in range(3):
        arrow(h)
        cut(h, [(0.02, 0.015), (0.06, 0.09), (0.15, 0.14), (0.20, 0.22), (0.215, 0.31), (0.245, 0.35), (0.32, 0.375), (0.245, 0.39), (0.235, 0.43), (0.18, 0.455), (0.135, 0.42), (0.115, 0.35), (0.075, 0.29), (-0.01, 0.255), (-0.085, 0.265), (-0.13, 0.33), (-0.14, 0.42), (-0.20, 0.50), (-0.30, 0.52), (-0.375, 0.46), (-0.385, 0.37), (-0.33, 0.42), (-0.345, 0.30), (-0.30, 0.22), (-0.285, 0.31), (-0.24, 0.20), (-0.15, 0.12), (-0.06, 0.085), (-0.025, 0.015)])
        cut(h, [(0.125, 0.425), (0.115, 0.50), (0.155, 0.475), (0.165, 0.53), (0.195, 0.485), (0.225, 0.515), (0.235, 0.43), (0.18, 0.44)], thick=0.014, slot=1, corners=True)
        cut(h, [(0.225, 0.345), (0.25, 0.30), (0.235, 0.255), (0.205, 0.29)], thick=0.014, slot=1)
        if h.level < 2:
            dot(h, (0.205, 0.405), 0.013)
            for q in ((0.05, 0.215, -0.10, 0.165), (0.04, 0.18, -0.09, 0.135), (0.015, 0.15, -0.06, 0.115)):
                line(h, q[:2], q[2:], 0.008)
            for q in ((-0.17, 0.33, -0.24, 0.47), (-0.21, 0.30, -0.31, 0.45), (-0.24, 0.26, -0.35, 0.36)):
                line(h, q[:2], q[2:], 0.008)
    h.done("vane_cock", (0.004, 0.020))


def fish():
    h = Sculpt()
    for h.level in range(3):
        arrow(h)
        cut(h, [(0.40, 0.17), (0.33, 0.245), (0.20, 0.29), (0.10, 0.36), (0.01, 0.38), (-0.03, 0.30), (-0.14, 0.245), (-0.24, 0.205), (-0.33, 0.29), (-0.40, 0.33), (-0.355, 0.185), (-0.40, 0.04), (-0.32, 0.09), (-0.235, 0.155), (-0.10, 0.095), (-0.06, 0.03), (0.03, 0.035), (0.05, 0.075), (0.18, 0.065), (0.31, 0.10), (0.365, 0.145), (0.33, 0.160)])
        for x in (-0.12, 0.16):
            tube(h, [(0, 0, -x), (0, 0.11, -x)], 0.010, 5 if h.level == 0 else 4, 0)
        if h.level < 2:
            dot(h, (0.295, 0.205), 0.018, 1), dot(h, (0.298, 0.205), 0.008)
            for a, b in (((0.235, 0.255), (0.215, 0.17)), ((0.215, 0.17), (0.235, 0.10))):
                line(h, a, b, 0.009)
            for i in range(5 if h.level == 0 else 3):
                x = 0.15 - i * (0.06 if h.level == 0 else 0.11)
                t = 0.055 - i * 0.004
                for y in (0.215, 0.145):
                    line(h, (x, y + t * 0.5), (x - 0.022, y), 0.007), line(h, (x - 0.022, y), (x, y - t * 0.5), 0.007)
            for y in (0.27, 0.19, 0.10):
                line(h, (-0.29, 0.19 + (y - 0.19) * 0.3), (-0.365, y), 0.007)
    h.done("vane_fish", (0.004, 0.020))


def boat():
    h = Sculpt()
    for h.level in range(3):
        arrow(h)
        cut(h, [(0.40, 0.165), (0.29, 0.125), (0.05, 0.110), (-0.20, 0.125), (-0.30, 0.185), (-0.315, 0.18), (-0.27, 0.06), (-0.20, 0.02), (0.17, 0.02), (0.27, 0.06), (0.33, 0.125)], corners=True)
        tube(h, [(0, 0.10, -0.02), (0, 0.60, -0.02)], 0.010, 6 if h.level == 0 else 4, 0)
        tube(h, [(0, 0.135, -0.33), (0, 0.185, -0.50)], 0.008, 5 if h.level == 0 else 4, 0)
        cut(h, [(0.0, 0.145), (-0.27, 0.165), (-0.255, 0.29), (-0.17, 0.44), (-0.01, 0.56)])
        cut(h, [(0.045, 0.155), (0.24, 0.165), (0.42, 0.195), (0.23, 0.36), (0.05, 0.53)])
        cut(h, [(0.015, 0.60), (-0.05, 0.645), (-0.20, 0.625), (-0.125, 0.60), (-0.20, 0.565), (-0.05, 0.560), (0.015, 0.57)], thick=0.012, slot=1, corners=True)
        if h.level < 2:
            line(h, (-0.235, 0.085), (0.30, 0.080), 0.009)
            for y in (0.26, 0.37):
                line(h, (-0.03, y), (-0.23 + (y - 0.26) * 0.45, y - 0.01), 0.007)
            line(h, (0.07, 0.25), (0.31, 0.27), 0.007), line(h, (0.07, 0.36), (0.20, 0.365), 0.007)
            for x in (-0.12, 0.0, 0.12):
                dot(h, (x, 0.052), 0.011, 1)
    h.done("vane_boat", (0.004, 0.020))


def goat():
    """It was going to be a horse."""
    h = Sculpt()
    for h.level in range(3):
        arrow(h)
        cut(h, [(0.20, 0.015), (0.225, 0.015), (0.215, 0.12), (0.195, 0.20), (0.235, 0.275), (0.265, 0.315), (0.345, 0.285), (0.385, 0.30), (0.375, 0.345), (0.31, 0.395), (0.255, 0.425), (0.205, 0.40), (0.155, 0.345), (0.06, 0.325), (-0.12, 0.335), (-0.205, 0.325), (-0.245, 0.375), (-0.265, 0.355), (-0.235, 0.27), (-0.225, 0.17), (-0.265, 0.11), (-0.235, 0.015), (-0.205, 0.015), (-0.215, 0.10), (-0.165, 0.18), (-0.135, 0.115), (-0.145, 0.015), (-0.115, 0.015), (-0.10, 0.12), (-0.085, 0.175), (0.08, 0.165), (0.115, 0.12), (0.105, 0.015), (0.135, 0.015), (0.15, 0.13), (0.175, 0.13), (0.19, 0.08)], corners=h.level > 0)
        cut(h, [(0.215, 0.415), (0.175, 0.50), (0.095, 0.535), (0.03, 0.50), (0.10, 0.505), (0.15, 0.47), (0.185, 0.405)], thick=0.014, slot=1)
        cut(h, [(0.345, 0.292), (0.335, 0.215), (0.312, 0.29)], thick=0.012, slot=1, corners=True)
        if h.level < 2:
            dot(h, (0.29, 0.365), 0.011)
            for x in (0.03, -0.03, -0.09, -0.15):
                line(h, (x, 0.30), (x - 0.012, 0.215 + 0.02 * (x < -0.06)), 0.007)
            line(h, (0.20, 0.40), (0.165, 0.425), 0.012)
    h.done("vane_goat", (0.004, 0.020))


LETTERS = {"N": [((-1, -1), (-1, 1)), ((-1, 1), (1, -1)), ((1, -1), (1, 1))], "E": [((-0.8, -1), (-0.8, 1)), ((-0.8, 1), (0.9, 1)), ((-0.8, 0), (0.6, 0)), ((-0.8, -1), (0.9, -1))],
           "S": [((0.9, 0.9), (-0.6, 1.0)), ((-0.6, 1.0), (-0.9, 0.35)), ((-0.9, 0.35), (0.9, -0.35)), ((0.9, -0.35), (0.6, -1.0)), ((0.6, -1.0), (-0.9, -0.9))], "W": [((-1.2, 1), (-0.6, -1)), ((-0.6, -1), (0, 0.5)), ((0, 0.5), (0.6, -1)), ((0.6, -1), (1.2, 1))]}


def foot():
    h = Sculpt()
    for h.level in range(3):
        k = [9, 6, 4][h.level]
        tube(h, [(0, -0.12, 0), (0, 0.50, 0), (0, 0.88, 0)], [0.028, 0.022, 0.016], k, 0)
        turned(h, [(0.02, 0.60), (0.055, 0.625), (0.066, 0.665), (0.055, 0.705), (0.02, 0.73)], [16, 9, 5][h.level], 1, [0.6, 0.9, 1.0, 1.0, 0.9])
        turned(h, [(0.022, 0.385), (0.045, 0.40), (0.045, 0.44), (0.022, 0.455)], [12, 7, 4][h.level], 0, [0.6, 1.0, 1.0, 0.9])
        for i, c in enumerate("NESW"):
            a = i * TAU / 4
            o, sd = np.array((np.sin(a), 0, -np.cos(a))), np.array((np.cos(a), 0, np.sin(a)))
            tube(h, [o * 0.03 + (0, 0.42, 0), o * 0.275 + (0, 0.42, 0)], 0.009, k - 1 if k > 4 else 4, 0)
            if h.level == 2:
                continue
            for p, q in LETTERS[c]:
                e = lambda w: o * (0.335 + 0) + sd * w[0] * 0.040 + np.array((0, 0.42 + w[1] * 0.058, 0))
                tube(h, [e(p), e(q)], 0.0085, 5 if h.level == 0 else 4, 1)
            # A curl underneath, because he had some left.
            t = np.linspace(0, 1, 13 if h.level == 0 else 6)
            r = 0.075 * (1 - 0.72 * t)
            b = t * 5.2 + 1.2
            tube(h, o * (0.115 + np.cos(b) * r)[:, None] + np.outer(0.325 + np.sin(b) * r, (0, 1, 0)), 0.0075, 5 if h.level == 0 else 4, 0)
    h.done("vane_foot", (0.004, 0.020))


if __name__ == "__main__":
    for f in (foot, cock, fish, boat, goat):
        f()
