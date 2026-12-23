"""What grows on the sea bed, and the fish that go about in crowds. Light and dark goes in the points'
colour, for the game to multiply by whatever colour that one is. For the fish, red says which of its two
colours a point has, and green how bright it is. Writes into sculpts/.

    python3 tools/make_reef.py && python3 tools/pack_models.py rf_fan rf_brain rf_stag rf_table rf_tubes rf_anem rf_grass rf_star rf_pebble rf_shell rf_fish_a rf_fish_b rf_fish_c rf_fish_d
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import make_leaves  # noqa
from make_leaves import Heap, UP, unit, way


def tube(h, pts, radii, k=6, b=(0.7, 1.0), cap=True):
    """A bendy pipe through pts."""
    pts, n = np.asarray(pts, float), len(pts)
    P, N, B = [], [], []
    ref = np.array([0.3, 0.1, 1.0])
    for i in range(n):
        d = unit(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)])
        s = unit(np.cross(d, ref))
        u = np.cross(s, d)
        for j in range(k):
            a = j / k * 2 * np.pi
            o = s * np.cos(a) + u * np.sin(a)
            P.append(pts[i] + o * radii[i])
            N.append(o)
            B.append(b[0] + (b[1] - b[0]) * i / (n - 1))
    T = [f for i in range(n - 1) for j in range(k) for f in ((i * k + j, i * k + (j + 1) % k, i * k + k + (j + 1) % k), (i * k + j, i * k + k + (j + 1) % k, i * k + k + j))]
    if cap:
        P.append(pts[-1] + unit(pts[-1] - pts[-2]) * radii[-1] * 0.6)
        N.append(unit(pts[-1] - pts[-2]))
        B.append(b[1])
        T += [((n - 1) * k + j, (n - 1) * k + (j + 1) % k, n * k) for j in range(k)]
    # Which way's out depends on which way it's going.
    P = np.array(P)
    f = np.cross(P[T[0][1]] - P[T[0][0]], P[T[0][2]] - P[T[0][0]])
    if f @ np.array(N[0]) < 0:
        T = [(a, c, b_) for a, b_, c in T]
    h.add(P, N, B, T)


def fan():
    """Flat, stood up, and combed. About a yard across."""
    h = Heap()
    rows, cols = 7, 26
    P, N, B = [], [], []
    for i in range(rows):
        t = i / (rows - 1)
        for j in range(cols):
            a = (j / (cols - 1) - 0.5) * 2.5
            r = 0.06 + t * (0.92 + 0.07 * np.cos(j * 1.9) + 0.05 * np.cos(j * 0.8 + 1))
            z = 0.10 * np.sin(a * 2.2) * t + 0.02 * np.cos(j * np.pi) * t
            P.append((np.sin(a) * r * 0.86, 0.10 + np.cos(a) * r, z))
            N.append((0.18 * np.cos(j * np.pi), 0.1, 1))
            B.append((0.98 if j % 2 else 0.70) * (0.78 + 0.22 * t) * (1.0 if i % 2 else 0.93))
    T = [f for i in range(rows - 1) for j in range(cols - 1) for f in ((i * cols + j, i * cols + j + 1, (i + 1) * cols + j + 1), (i * cols + j, (i + 1) * cols + j + 1, (i + 1) * cols + j))]
    h.add(P, N, B, T)
    tube(h, [(0, -0.05, 0), (0, 0.16, 0)], [0.05, 0.035], 5, (0.6, 0.7), False)
    h.save("rf_fan")


def sphere(n):
    g = (1 + 5 ** 0.5) / 2
    V = [unit(np.array(v, float)) for v in [(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]]
    T = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(n):
        seen, Q = {}, []

        def half(a, b):
            k = (min(a, b), max(a, b))
            if k not in seen:
                seen[k] = len(V)
                V.append(unit((V[a] + V[b]) / 2))
            return seen[k]
        for a, b, c in T:
            x, y, z = half(a, b), half(b, c), half(c, a)
            Q += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
        T = Q
    return np.array(V), T


def brain():
    V, T = sphere(3)
    wob = np.sin(V[:, 0] * 9 + 1.9 * np.sin(V[:, 1] * 3.2 + 1) + 1.6 * np.sin(V[:, 2] * 3.6)) * 0.5 + 0.5
    r = 1 + 0.06 * np.sin(V[:, 0] * 3 + 1) + 0.055 * (wob - 0.5)
    P = V * r[:, None] * np.array([0.5, 0.40, 0.5]) + UP * 0.22
    keep = [t for t in T if P[list(t), 1].max() > -0.06]
    h = Heap()
    h.add(P, unit(V * np.array([1, 1.25, 1])), 0.58 + 0.42 * wob ** 0.7, keep)
    h.save("rf_brain")


def stag():
    """Antlers. Paler at the ends, where it's growing."""
    rnd = np.random.default_rng(9)
    h = Heap()

    def limb(at, d, L, r, left):
        e = at + d * L * 0.55 + rnd.normal(size=3) * 0.02
        f = e + unit(d + UP * 0.25 + rnd.normal(size=3) * 0.12) * L * 0.5
        tube(h, [at, e, f], [r, r * 0.86, r * (0.66 if left else 0.40)], 5, (0.66, 0.84) if left else (0.80, 1.0), True)
        if left:
            for q in range(2 + (rnd.random() < 0.5)):
                s = unit(np.cross(d, rnd.normal(size=3)))
                limb(e if q else f, unit(d * 0.7 + s * 0.75 + UP * 0.30), L * rnd.uniform(0.55, 0.75), r * 0.68, left - 1)
    for i in range(6):
        a = i * 2.399
        limb(way(a) * 0.05, unit(way(a) * 0.75 + UP * rnd.uniform(0.6, 1.1)), rnd.uniform(0.34, 0.46), 0.052, 1)
    h.save("rf_stag")


def table():
    """A plate on a stalk, with its edge gone wavy."""
    h = Heap()
    k = 30
    P, N, B = [], [], []
    for r, y, b in ((0.012, 0.355, 0.62), (0.30, 0.380, 0.84), (0.56, 0.42, 0.92), (0.72, 0.45, 1.0)):
        for j in range(k):
            a = j / k * 2 * np.pi
            w = 1 + 0.10 * np.sin(a * 3 + 1) + 0.05 * np.sin(a * 7)
            P.append((np.cos(a) * r * w, y + 0.035 * np.sin(a * 5) * (r / 0.7) ** 2, np.sin(a) * r * w))
            N.append(unit(UP + way(a) * 0.05 * np.sin(j * 2.1)))
            B.append(b * (0.86 + 0.14 * ((j + int(r * 10)) % 2)))
    ring = lambda m, up: [f for i in range(m) for j in range(k) for f in (((i * k + j, i * k + k + (j + 1) % k, i * k + (j + 1) % k), (i * k + j, i * k + k + j, i * k + k + (j + 1) % k)) if up else ((i * k + j, i * k + (j + 1) % k, i * k + k + (j + 1) % k), (i * k + j, i * k + k + (j + 1) % k, i * k + k + j)))]
    h.add(P, N, B, ring(3, True))
    Q = np.array(P) - UP * 0.055
    h.add(Q, [-UP] * len(Q), [0.42] * len(Q), ring(3, False))
    tube(h, [(0, -0.05, 0), (0.02, 0.18, 0), (0, 0.37, 0)], [0.13, 0.08, 0.15], 8, (0.55, 0.66), False)
    for j in range(k):
        a, b = j, (j + 1) % k
        o = 3 * k
        h.add([P[o + a], P[o + b], Q[o + b], Q[o + a]], [way(j / k * 2 * np.pi)] * 4, 0.98, [(0, 1, 2), (0, 2, 3), (0, 2, 1), (0, 3, 2)])
    h.save("rf_table")


def tubes():
    """Chimneys, with holes down the middle."""
    rnd = np.random.default_rng(2)
    h = Heap()
    for i in range(6):
        a, r = i * 2.399, 0.05 + 0.055 * i
        o, H, w = way(a) * r, (0.95, 0.70, 0.55, 0.80, 0.42, 0.60)[i], rnd.uniform(0.075, 0.105)
        lean = way(a) * 0.16 * H
        tube(h, [o, o + lean * 0.3 + UP * H * 0.5, o + lean + UP * H], [w * 0.8, w, w * 1.22], 9, (0.60, 1.0), False)
        m = o + lean + UP * H
        k = 9
        z = np.arange(k) / k * 2 * np.pi
        lip = lambda q, y: m + np.stack((np.cos(z) * q, np.full(k, y), np.sin(z) * q), 1)
        down = unit(lean * 0.7 + UP * H * 0.5) * -0.13
        h.add(np.vstack((lip(w * 1.22, 0.0), lip(w * 0.86, 0.012), lip(w * 0.55, 0.0) + down, [m + down])), np.vstack((np.tile(UP, (2 * k, 1)), -np.stack((np.cos(z), 0 * z, np.sin(z)), 1), [UP])), [1.0] * k + [0.86] * k + [0.16] * (k + 1),
              [f for q in range(2) for j in range(k) for f in ((q * k + j, q * k + k + (j + 1) % k, q * k + (j + 1) % k), (q * k + j, q * k + k + j, q * k + k + (j + 1) % k))] + [(2 * k + j, 3 * k, 2 * k + (j + 1) % k) for j in range(k)])
    h.save("rf_tubes")


def anemone():
    rnd = np.random.default_rng(17)
    h = Heap()
    tube(h, [(0, -0.04, 0), (0, 0.10, 0), (0, 0.20, 0)], [0.24, 0.19, 0.26], 12, (0.50, 0.62), False)
    for i in range(46):
        r, a = 0.27 * np.sqrt((i + 0.5) / 46), i * 2.399
        o = way(a) * r + UP * 0.17
        d = unit(way(a) * (0.25 + r * 3.6) + UP * 0.9)
        L = rnd.uniform(0.20, 0.30)
        tube(h, [o, o + d * L * 0.5, o + unit(d + UP * 0.5) * L], [0.024, 0.021, 0.026], 4, (0.66, 1.0), True)
    h.save("rf_anem")


def grass():
    rnd = np.random.default_rng(19)
    h = Heap()
    for i in range(16):
        a = i * 2.399
        o, d = way(a) * 0.17 * np.sqrt(rnd.random()), way(a + rnd.uniform(-1, 1))
        s, H = way(np.arctan2(d[2], d[0]) + np.pi / 2), rnd.uniform(0.32, 0.74)
        P, B = [], []
        for k in range(4):
            q = k / 3
            m = o + d * 0.16 * q * q + UP * H * q
            w = 0.022 * (1 - q ** 3)
            P += [m - s * w, m + s * w]
            B += [0.50 + 0.5 * q] * 2
        h.add(P, [unit(d * 0.4 + UP * 0.7)] * 8, B, [f for k in range(3) for f in ((2 * k, 2 * k + 1, 2 * k + 3), (2 * k, 2 * k + 3, 2 * k + 2))])
    h.save("rf_grass")


def star():
    h = Heap()
    P, N, B = [(0, 0.085, 0)], [UP], [0.92]
    for j in range(10):
        a = j / 10 * 2 * np.pi
        r = 0.42 if j % 2 == 0 else 0.13
        P += [way(a) * r * 0.5 + UP * (0.060 if j % 2 == 0 else 0.03), way(a) * r + UP * 0.012]
        N += [unit(UP + way(a) * 0.3)] * 2
        B += [1.0 if j % 2 == 0 else 0.72, 0.86 if j % 2 == 0 else 0.62]
    T = []
    for j in range(10):
        a, b = 1 + 2 * j, 1 + 2 * ((j + 1) % 10)
        T += [(0, b, a), (a, b, b + 1), (a, b + 1, a + 1)]
    h.add(P, N, B, T)
    h.save("rf_star")


def bits():
    """What's lying about: a pebble, and half of something's house."""
    V, T = sphere(0)
    h = Heap()
    h.add(V * np.array([0.5, 0.26, 0.42]) + UP * 0.10, V, 0.80 + 0.20 * V[:, 1], T)
    h.save("rf_pebble")
    h = Heap()
    k = 9
    P, N, B = [(0, 0.03, 0.36)], [UP], [0.80]
    for r, y in ((0.55, 0.24), (1.0, 0.0)):
        for j in range(k):
            a = (j / (k - 1) - 0.5) * 2.5
            rr = r * 0.82 * (1.0 if j % 2 else 0.93)
            P.append((np.sin(a) * rr * 0.62, y + (0.03 if j % 2 else 0), 0.36 - np.cos(a) * rr))
            N.append(unit(UP + np.array((np.sin(a), 0, -np.cos(a))) * r * 0.7))
            B.append(1.0 if j % 2 else 0.74)
    T = [f for j in range(k - 1) for f in ((0, 1 + j, 2 + j), (1 + j, 1 + k + j, 2 + k + j), (1 + j, 2 + k + j, 2 + j))]
    h.add(P, N, B, [(a, c, b) for a, b, c in T])
    h.save("rf_shell")


# ---------------------------------------------------------------- fish. Nose at -z, about a foot long.

class Fish(Heap):
    """Two colours: `two` says how much of the second."""

    def __init__(self):
        super().__init__()
        self.W = []

    def put(self, P, N, two, lit, T):
        self.add(P, N, lit, T)
        self.W.append(np.broadcast_to(np.asarray(two, float), (len(P),)))

    def save(self, name):
        two = np.concatenate(self.W)
        lit = np.concatenate(self.C)
        self.rgb = np.stack((two, lit, np.zeros(len(lit))), 1)
        super().save(name)


def fish(name, side, wide, two, fins, tail, L=0.34):
    """side: how tall above and below at each step from nose to tail; two(t, y) paints it."""
    f = Fish()
    n, k = len(side), 8
    P, N, W, B = [], [], [], []
    for i, (up, dn) in enumerate(side):
        t = i / (n - 1)
        for j in range(k):
            a = j / k * 2 * np.pi
            y = np.sin(a) * (up if np.sin(a) > 0 else dn)
            x = np.cos(a) * wide[i]
            P.append((x, y, (t - 0.5) * L))
            N.append((np.cos(a) * 1.2, np.sin(a), 0.0))
            W.append(two(t, np.sin(a)))
            B.append(0.80 + 0.20 * (np.sin(a) * 0.5 + 0.5))
    T = [q for i in range(n - 1) for j in range(k) for q in ((i * k + j, i * k + k + (j + 1) % k, i * k + (j + 1) % k), (i * k + j, i * k + k + j, i * k + k + (j + 1) % k))]
    f.put(P, N, W, B, T)
    for pts, w in list(fins) + [(tail, None)]:
        pts = np.array([(0, y, z * L) for z, y in pts], float)
        tri = [(0, i, i + 1) for i in range(1, len(pts) - 1)]
        for s in (1, -1):
            f.put(pts + np.array((0.002 * s, 0, 0)), [(s, 0.2, 0)] * len(pts), 1.0 if w is None else w, [0.72] + [1.0] * (len(pts) - 1), tri if s > 0 else [(a, c, b) for a, b, c in tri])
    for s in (1, -1):
        e = np.array((s * wide[1] * 0.93, side[1][0] * 0.30, (1.15 / (n - 1) - 0.5) * L))
        o = np.array([(0, 1, 0), (0, 0, 1), (0, -1, 0), (0, 0, -1)]) * 0.013
        f.put([e + (s * 0.006, 0, 0)] + list(e + o), [(s, 0, 0)] * 5, 0.0, 0.06, [(0, 1 + i, 1 + (i + 1) % 4) if s < 0 else (0, 1 + (i + 1) % 4, 1 + i) for i in range(4)])
        c = np.array((s * wide[2] * 0.95, -0.01, -0.10 * L))
        f.put([c, c + (s * 0.05, 0.012, 0.055), c + (s * 0.03, -0.035, 0.06)], [(s * 0.3, 1, 0)] * 3, 1.0, 1.0, [(0, 1, 2)])
        f.put([c, c + (s * 0.05, 0.012, 0.055), c + (s * 0.03, -0.035, 0.06)], [(s * 0.3, 1, 0)] * 3, 1.0, 1.0, [(0, 2, 1)])
    f.save(name)


def fishes():
    # A round flat one with a stripe through its eye.
    fish("rf_fish_a", [(0.012, 0.012), (0.072, 0.060), (0.112, 0.100), (0.104, 0.096), (0.060, 0.056), (0.020, 0.020)], [0.008, 0.026, 0.034, 0.030, 0.018, 0.006],
         lambda t, y: 1.0 if 0.15 < t < 0.25 or t > 0.75 else 0.0, [([(-0.20, 0.09), (0.02, 0.165), (0.34, 0.10), (0.36, 0.05)], 1.0), ([(-0.10, -0.085), (0.34, -0.05), (0.32, -0.10), (0.05, -0.150)], 1.0)], [(0.47, 0.0), (0.68, 0.085), (0.63, 0.0), (0.68, -0.085)])
    # A tall one, all fins.
    fish("rf_fish_b", [(0.012, 0.012), (0.080, 0.070), (0.128, 0.122), (0.112, 0.110), (0.050, 0.050), (0.018, 0.018)], [0.007, 0.022, 0.027, 0.023, 0.014, 0.005],
         lambda t, y: 1.0 if 0.35 < t < 0.45 or 0.75 < t < 0.85 or t < 0.05 else 0.0, [([(-0.12, 0.11), (0.42, 0.30), (0.34, 0.20), (0.34, 0.045)], 1.0), ([(-0.12, -0.105), (0.34, -0.045), (0.34, -0.19), (0.42, -0.28)], 1.0)], [(0.47, 0.0), (0.66, 0.062), (0.62, 0.0), (0.66, -0.062)], 0.32)
    # A thin quick silver one.
    fish("rf_fish_c", [(0.008, 0.008), (0.030, 0.030), (0.040, 0.044), (0.036, 0.040), (0.020, 0.022), (0.009, 0.009)], [0.006, 0.020, 0.026, 0.024, 0.013, 0.004],
         lambda t, y: 1.0 if y > 0.35 else 0.0, [([(0.0, 0.035), (0.10, 0.072), (0.18, 0.032)], 1.0), ([(0.12, -0.036), (0.24, -0.030), (0.22, -0.058)], 0.0)], [(0.47, 0.0), (0.68, 0.062), (0.58, 0.0), (0.68, -0.062)], 0.36)
    # A stout one with bands round it. Lives in something that stings.
    fish("rf_fish_d", [(0.018, 0.016), (0.058, 0.052), (0.078, 0.072), (0.074, 0.070), (0.046, 0.044), (0.024, 0.024)], [0.014, 0.036, 0.044, 0.040, 0.026, 0.010],
         lambda t, y: 1.0 if 0.18 < t < 0.24 or 0.55 < t < 0.65 or 0.95 < t else 0.0, [([(-0.14, 0.070), (0.02, 0.112), (0.12, 0.085), (0.24, 0.10), (0.32, 0.045)], 0.0), ([(0.06, -0.065), (0.32, -0.042), (0.24, -0.090)], 0.0)], [(0.45, 0.0), (0.60, 0.060), (0.66, 0.0), (0.60, -0.060)], 0.26)


if __name__ == "__main__":
    for grow in (fan, brain, stag, table, tubes, anemone, grass, star, bits, fishes):
        grow()
