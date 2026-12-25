"""The three boards in the village (work going, trouble going, and who's wanted for it), and the front door of the Fort.
In metres, standing on nought. Writes into sculpts/.

    python3 tools/make_boards.py && python3 tools/pack_models.py board_trade board_bounty board_wanted fort_frame fort_door
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_leaves import unit  # noqa
from make_shrooms import TAU, Sculpt, grid, lump, sm  # noqa
from make_fangs import slab, tube, turned  # noqa

POST, PLANK, ROOF, PAPER, INK, RED, IRON, OLD, BRASS, ROPE = range(10)


def turn(x=0.0, y=0.0, z=0.0):
    c, s = np.cos([x, y, z]), np.sin([x, y, z])
    X = np.array([[1, 0, 0], [0, c[0], -s[0]], [0, s[0], c[0]]])
    Y = np.array([[c[1], 0, s[1]], [0, 1, 0], [-s[1], 0, c[1]]])
    Z = np.array([[c[2], -s[2], 0], [s[2], c[2], 0], [0, 0, 1]])
    return Y @ X @ Z


def bit(h, mid, size, slot, pale=1.0, rot=(0, 0, 0), bev=0.012):
    R = turn(*rot)
    slab(h, np.asarray(mid, float), size, slot, pale, bev if h.level == 0 else 0.0, skew=lambda P: P @ R.T)


class Sheet:
    """A bit of paper with a nail in it. What's on it is put on in shares of how wide and how high it is."""

    def __init__(self, h, mid, w, high, lean, seed, slot=PAPER, curl=1.0):
        self.h, self.w, self.high, self.seed, self.slot = h, w, high, seed, slot
        self.mid, self.R, self.curl = np.asarray(mid, float), turn(0, 0, lean), curl
        lod = h.level
        n, m = [(9, 11), (5, 5), (2, 2)][lod]
        v, u = np.meshgrid(np.linspace(0, 1, m), np.linspace(0, 1, n), indexing="ij")
        P = self.at(u.ravel(), v.ravel())
        pale = 1.0 + 0.03 * np.sin(u.ravel() * 9 + seed) - 0.06 * (v.ravel() < 0.08)
        h.lay(P, grid((m, n)), slot, 0.98, pale)
        if lod == 0:
            h.lay(P, grid((m, n), turn=True), slot, 0.55, 0.86)
        if lod < 2:
            q = self.at(np.array([0.5]), np.array([0.94]), 0.010)[0]
            a = np.arange(6) / 6 * TAU
            h.lay(np.vstack((q + np.stack((np.cos(a), np.sin(a), a * 0), 1) * 0.013, [q + (0, 0, 0.010)])), [(i, (i + 1) % 6, 6) for i in range(6)], IRON, 1.0, 1.2)

    def at(self, u, v, up=0.0):
        """v goes from the bottom to the top. The bottom corners have had some weather."""
        u, v = np.broadcast_arrays(np.asarray(u, float), np.asarray(v, float))
        s = self.seed
        z = 0.010 + 0.012 * np.sin(u * 3.1 + s) * (1 - v) + self.curl * (0.075 * np.clip(0.42 - v, 0, 1) ** 1.6 * 2.6 * np.clip(abs(u - 0.5 + 0.18 * np.sin(s)) * 2, 0, 1) ** 1.5)
        x, y = (u - 0.5) * self.w * (1 - 0.02 * z / 0.05), (v - 0.94) * self.high
        return self.mid + np.stack((x, y, z + up), -1) @ self.R.T

    def shape(self, uv, slot=INK, pale=1.0, up=0.004):
        """Anything you could cut out with one snip after another, going round to the left."""
        if self.h.level == 2:
            return
        uv = np.asarray(uv, float)
        area = np.sum(uv[:, 0] * np.roll(uv[:, 1], -1) - np.roll(uv[:, 0], -1) * uv[:, 1])
        if area < 0:
            uv = uv[::-1]
        c = uv.mean(0)
        P = self.at(np.append(uv[:, 0], c[0]), np.append(uv[:, 1], c[1]), up)
        n = len(uv)
        self.h.lay(P, [(n, i, (i + 1) % n) for i in range(n)], slot, 1.0, pale)

    def round(self, u, v, r, slot=INK, pale=1.0, up=0.004, flat=1.0, n=None):
        n = n or (14 if self.h.level == 0 else 7)
        a = np.arange(n) / n * TAU
        self.shape(np.stack((u + np.cos(a) * r, v + np.sin(a) * r * self.w / self.high * flat), 1), slot, pale, up)

    def words(self, v, u0=0.12, u1=0.88, tall=0.026, slot=INK, pale=1.0, seed=0):
        if self.h.level == 2:
            return
        g = np.random.default_rng(int(self.seed * 91) + seed + int(v * 1000))
        u = u0
        while u < u1 - 0.03:
            L = min(g.uniform(0.05, 0.17), u1 - u) if self.h.level == 0 else u1 - u0
            w = g.uniform(-0.004, 0.004)
            self.shape([(u, v + w), (u + L, v - w), (u + L, v + tall - w), (u, v + tall + w)], slot, pale)
            u += L + 0.026


def shingles(h, y0, half, long_, rows, slope, seed, slot=ROOF, wide=0.17):
    """A little roof, along x, going down both ways."""
    g = np.random.default_rng(seed)
    run = half / rows
    for side in (1, -1):
        a = side * slope
        if h.level == 2:
            bit(h, (0, y0 - half * np.tan(slope) / 2, side * half / 2), (long_, 0.035, half / np.cos(slope)), slot, 1.0, (a, 0, 0))
            continue
        for r in range(rows):
            z = (r + 0.5) * run
            n = max(int(long_ / wide), 1) if h.level == 0 else max(int(long_ / wide / 2), 1)
            for i in range(n + (r % 2)):
                x0 = -long_ / 2 + (i - 0.5 * (r % 2)) * long_ / n
                x1 = x0 + long_ / n
                x0, x1 = max(x0, -long_ / 2), min(x1, long_ / 2)
                if x1 - x0 < 0.03:
                    continue
                drop = g.uniform(0, 0.012) if h.level == 0 else 0
                bit(h, ((x0 + x1) / 2, y0 - z * np.tan(slope) + 0.016 - drop, side * z), (x1 - x0 - 0.008, 0.022, run * 1.30 / np.cos(slope)), slot, g.uniform(0.84, 1.14), (a + side * 0.07, g.uniform(-0.03, 0.03) * (h.level == 0), 0), 0.005)
    for i in range(3 if h.level == 0 else 1):
        L = long_ + 0.04
        n = 3 if h.level == 0 else 1
        if i < n:
            bit(h, (-L / 2 + (i + 0.5) * L / n, y0 + 0.030, 0), (L / n - 0.006, 0.030, 0.10), slot, g.uniform(0.80, 0.95), (0, 0, g.uniform(-0.01, 0.01)), 0.008)


def post(h, x, z, tall, r=0.085, seed=0, slot=POST):
    """Square, near enough, and not perfectly straight."""
    lod = h.level
    g = np.random.default_rng(seed + 60)
    n, k = [(9, 12), (4, 8), (2, 4)][lod]
    a = np.arange(k) / k * TAU + (TAU / 8 if lod == 2 else 0)
    sq = 1 / np.maximum(abs(np.cos(a)), abs(np.sin(a))) if lod < 2 else np.full(k, 1.2)
    sq = np.minimum(sq, 1.27)
    y = np.linspace(-0.25, tall, n)
    lean = g.uniform(-0.012, 0.012, 2)
    P, S, W = [], [], []
    for q in y:
        w = r * (1.10 if q < 0.1 else 1.0) * sq * (1 + 0.025 * lump(a * 2 + q * 2.0, seed, 3) * (lod == 0))
        P.append(np.stack((x + np.sin(a) * w + lean[0] * q + 0.008 * np.sin(q * 3 + seed), np.full(k, q), z + np.cos(a) * w + lean[1] * q), 1))
        S.append(np.full(k, np.interp(q, [-0.25, 0.0, 0.35, 5], [0.35, 0.55, 0.95, 1.0])))
        W.append(1 + 0.08 * np.sin(a * 5 + q * 1.3 + seed) * (lod == 0))
    P.append([[x + lean[0] * tall, tall + r * 0.62, z + lean[1] * tall]])
    T = np.vstack((grid((n, k), shut=True), [((n - 1) * k + i, (n - 1) * k + (i + 1) % k, n * k) for i in range(k)]))
    h.lay(np.vstack(P), T, slot, np.append(np.concatenate(S), 1.0), np.append(np.concatenate(W), 1.1))


def boards(h, x, y0, y1, z, wide, n, seed, slot=PLANK, thick=0.045):
    g = np.random.default_rng(seed + 9)
    d = (y1 - y0) / n
    for i in range(n):
        off = g.uniform(-0.035, 0.035)
        bit(h, (x + off, y0 + d * (i + 0.5), z + g.uniform(-0.006, 0.006)), (wide + g.uniform(-0.03, 0.05), d - 0.010, thick), slot, g.uniform(0.86, 1.12), (0, 0, g.uniform(-0.010, 0.010)), 0.010)
        if h.level == 0:
            for sx in (-1, 1):
                for dy in (-0.25, 0.25):
                    q = np.array((x + sx * (wide / 2 - 0.09), y0 + d * (i + 0.5 + dy), z + thick / 2))
                    a = np.arange(5) / 5 * TAU
                    h.lay(np.vstack((q + np.stack((np.cos(a), np.sin(a), a * 0), 1) * 0.012, [q + (0, 0, 0.008)])), [(j, (j + 1) % 5, 5) for j in range(5)], IRON, 1.0, 1.1)


def crate(s, u, v, r):
    k = s.w / s.high
    s.shape([(u - r, v - r * k), (u + r, v - r * k), (u + r, v + r * k), (u - r, v + r * k)], RED, 1.0)
    for a, b in (((-1, -1), (1, 1)), ((-1, 1), (1, -1))):
        d = np.array((b[0] - a[0], b[1] - a[1])) / 2 * r
        n = np.array((-d[1], d[0])) * 0.16
        s.shape([(u - d[0] + n[0], v + (-d[1] + n[1]) * k), (u - d[0] - n[0], v + (-d[1] - n[1]) * k), (u + d[0] - n[0], v + (d[1] - n[1]) * k), (u + d[0] + n[0], v + (d[1] + n[1]) * k)], PAPER, 1.0, 0.007)


def barrel(s, u, v, r):
    k = s.w / s.high
    s.shape([(u + r * np.cos(q) * (0.92 if abs(np.sin(q)) > 0.8 else 1.0), v + r * 1.25 * np.sin(q) * k) for q in np.linspace(0, TAU, 12, endpoint=False)], RED, 0.95)
    for q in (-0.5, 0.0, 0.5):
        s.shape([(u - r, v + (q - 0.07) * r * 1.6 * k), (u + r, v + (q - 0.07) * r * 1.6 * k), (u + r, v + (q + 0.07) * r * 1.6 * k), (u - r, v + (q + 0.07) * r * 1.6 * k)], INK, 1.0, 0.007)


def fish(s, u, v, r):
    k = s.w / s.high
    s.shape([(u - r + 2 * r * t, v + 0.42 * r * np.sin(t * np.pi) ** 0.8 * k) for t in np.linspace(0, 1, 9)] + [(u + r - 2 * r * t, v - 0.42 * r * np.sin(t * np.pi) ** 0.8 * k) for t in np.linspace(0, 1, 9)][1:-1], RED, 1.0)
    s.shape([(u + r * 0.85, v), (u + r * 1.45, v + 0.40 * r * k), (u + r * 1.30, v), (u + r * 1.45, v - 0.40 * r * k)], RED, 0.9, 0.005)
    s.round(u - r * 0.55, v + r * 0.10 * k, r * 0.09, PAPER, 1.0, 0.008)


def skull(s, u, v, r):
    k = s.w / s.high
    for sg in (1, -1):
        d = np.array((np.cos(0.55), np.sin(0.55) * sg)) * r * 1.65
        n = np.array((-d[1], d[0])) * 0.085
        s.shape([(u - d[0] + n[0], v - r * 0.25 * k + (-d[1] + n[1]) * k), (u - d[0] - n[0], v - r * 0.25 * k + (-d[1] - n[1]) * k), (u + d[0] - n[0], v - r * 0.25 * k + (d[1] - n[1]) * k), (u + d[0] + n[0], v - r * 0.25 * k + (d[1] + n[1]) * k)], INK, 1.0)
        for e in (1, -1):
            for f in (0.35, -0.35):
                s.round(u + d[0] * e * 1.02 + n[0] * f * 4.5, v - r * 0.25 * k + (d[1] * e * 1.02 + n[1] * f * 4.5) * k, r * 0.17, INK, 1.0, 0.005, n=8)
    s.round(u, v + r * 0.12 * k, r * 0.92, INK, 1.0, 0.006)
    s.shape([(u - r * 0.50, v - r * 0.95 * k), (u + r * 0.50, v - r * 0.95 * k), (u + r * 0.56, v - r * 0.3 * k), (u - r * 0.56, v - r * 0.3 * k)], INK, 1.0, 0.006)
    for sg in (1, -1):
        s.round(u + sg * r * 0.36, v + r * 0.06 * k, r * 0.25, PAPER, 1.0, 0.009)
    s.shape([(u, v - r * 0.16 * k), (u + r * 0.13, v - r * 0.42 * k), (u - r * 0.13, v - r * 0.42 * k)], PAPER, 1.0, 0.009)
    for q in (-0.24, 0.0, 0.24):
        s.shape([(u + (q - 0.03) * r, v - r * 0.92 * k), (u + (q + 0.03) * r, v - r * 0.92 * k), (u + (q + 0.03) * r, v - r * 0.62 * k), (u + (q - 0.03) * r, v - r * 0.62 * k)], PAPER, 1.0, 0.009)


def face(s, who, u=0.5, v=0.56, r=0.24):
    """Whoever drew these had been told about them by somebody who was running at the time."""
    k = s.w / s.high
    p = lambda q, slot=INK, pale=1.0, up=0.010: s.shape([(u + a * r, v + b * r * k) for a, b in q], slot, pale, up)
    o = lambda a, b, q, slot=INK, pale=1.0, up=0.010, flat=1.0: s.round(u + a * r, v + b * r * k, q * r, slot, pale, up, flat)
    p([(-0.95, -1.35), (0.95, -1.35), (0.62, -0.72), (-0.62, -0.72)], INK, 1.3, 0.004)
    o(0, 0, 0.78, OLD, 0.80, 0.006, 1.12)
    if who == 0:        # a beard, and a hat with a dent in it
        p([(-0.80, 0.02), (-0.66, -0.62), (-0.28, -1.18), (0.05, -1.02), (0.34, -1.22), (0.68, -0.60), (0.80, 0.02), (0.44, -0.24), (0.0, -0.18), (-0.44, -0.24)], INK, 1.0, 0.009)
        p([(-1.15, 0.52), (1.15, 0.52), (0.92, 0.72), (0.62, 1.30), (0.10, 1.12), (-0.58, 1.34), (-0.92, 0.72)], INK, 1.0, 0.011)
        o(-0.30, 0.20, 0.09), o(0.30, 0.20, 0.09)
        p([(-0.52, 0.36), (-0.12, 0.28), (-0.12, 0.36), (-0.52, 0.46)]), p([(0.52, 0.36), (0.12, 0.28), (0.12, 0.36), (0.52, 0.46)])
        o(0.0, 0.92, 0.14, PAPER, 1.0, 0.014)
    elif who == 1:      # a patch, and a moustache you could hang washing on
        p([(-0.84, 0.45), (0.84, 0.45), (0.70, 0.95), (0.0, 1.12), (-0.70, 0.95)], RED, 1.0, 0.011)
        p([(0.80, 0.50), (1.25, 0.18), (1.10, 0.62)], RED, 0.9, 0.011)
        o(-0.30, 0.16, 0.20), p([(-0.90, 0.42), (-0.86, 0.32), (0.80, 0.50), (0.80, 0.58)], INK, 1.0, 0.012)
        o(0.32, 0.16, 0.09)
        p([(0.0, -0.18), (-0.50, -0.20), (-1.05, 0.10), (-0.86, -0.36), (-0.30, -0.44), (0.0, -0.32)]), p([(0.0, -0.18), (0.50, -0.20), (1.05, 0.10), (0.86, -0.36), (0.30, -0.44), (0.0, -0.32)])
        p([(-0.20, -0.62), (0.20, -0.58), (0.20, -0.52), (-0.20, -0.56)])
    else:               # long hair, and not sorry
        p([(-0.86, 0.60), (-1.12, -0.90), (-0.62, -1.10), (-0.66, 0.10), (-0.30, 0.66)], INK, 1.0, 0.009), p([(0.86, 0.60), (1.12, -0.90), (0.62, -1.10), (0.66, 0.10), (0.30, 0.66)], INK, 1.0, 0.009)
        p([(-1.10, 0.46), (0.0, 0.62), (1.10, 0.46), (0.74, 1.10), (0.0, 1.36), (-0.74, 1.10)], INK, 1.0, 0.011)
        p([(-0.10, 0.80), (0.10, 0.80), (0.18, 1.02), (0.0, 1.16), (-0.18, 1.02)], PAPER, 1.0, 0.014)
        for q in (-0.30, 0.30):
            p([(q - 0.17, 0.14), (q, 0.24), (q + 0.17, 0.14), (q, 0.09)]), p([(q - 0.20, 0.34), (q + 0.20, 0.34), (q + 0.20, 0.40), (q - 0.20, 0.40)])
        p([(-0.24, -0.40), (0.0, -0.46), (0.30, -0.30), (0.02, -0.36)]), p([(0.18, -0.10), (0.44, -0.24), (0.42, -0.16)], RED, 1.0)


def board_trade():
    h = Sculpt()
    for h.level in range(3):
        for sx in (-1, 1):
            post(h, 0.88 * sx, 0, 2.02, 0.080, 3 + sx)
        boards(h, 0, 0.90, 1.98, 0.055, 1.86, 5, 4)
        bit(h, (0, 0.86, 0.05), (1.98, 0.09, 0.11), POST, 1.0, (0, 0, 0.006))
        bit(h, (0, 1.96, 0.02), (1.90, 0.08, 0.10), POST, 0.95)
        shingles(h, 2.32, 0.36, 2.30, 3, 0.62, 5)
        if h.level < 2:
            for sx in (-1, 1):
                for sz in (-1, 1):
                    bit(h, (0.88 * sx, 2.07, 0.12 * sz), (0.055, 0.055, 0.36), POST, 0.9, (sz * 0.80, 0, 0), 0.008)
        z = 0.082
        s = Sheet(h, (-0.60, 1.86, z), 0.46, 0.60, 0.07, 1.0)
        s.words(0.80, 0.22, 0.78, 0.050), crate(s, 0.5, 0.52, 0.15), s.words(0.24, seed=1), s.words(0.17, seed=2), s.words(0.10, 0.12, 0.6, seed=3)
        s = Sheet(h, (0.02, 1.80, z), 0.44, 0.66, -0.03, 2.4)
        s.words(0.82, 0.15, 0.85, 0.046), s.words(0.71, seed=1), s.words(0.645, seed=2), s.words(0.58, 0.12, 0.7, seed=3), barrel(s, 0.32, 0.34, 0.12), barrel(s, 0.66, 0.34, 0.12), s.words(0.09, 0.3, 0.7)
        s = Sheet(h, (0.62, 1.88, z), 0.42, 0.50, -0.10, 3.9, OLD, 1.5)
        s.words(0.76, 0.2, 0.8, 0.05), fish(s, 0.46, 0.50, 0.22), s.words(0.24, seed=1), s.words(0.16, 0.12, 0.55, seed=2)
        s = Sheet(h, (0.63, 1.30, z), 0.34, 0.30, 0.06, 5.2, PAPER, 1.4)
        s.words(0.62, tall=0.06), s.words(0.42, tall=0.06, seed=1), s.words(0.22, 0.12, 0.6, 0.06, seed=2)
        s = Sheet(h, (-0.62, 1.20, z), 0.24, 0.22, -0.12, 6.4, OLD, 1.8)
        s.words(0.55, tall=0.08), s.words(0.30, tall=0.08, seed=1)
        if h.level == 0:
            # A bit of chalk on a string, for whoever's doing the sums.
            tube(h, [(0.95, 1.30, 0.10), (0.955, 1.05, 0.115), (0.95, 0.82, 0.11)], 0.006, 4, ROPE)
            tube(h, [(0.95, 0.82, 0.11), (0.955, 0.74, 0.112)], 0.013, 6, PAPER)
    h.done("board_trade", (0.007, 0.05))


def board_bounty():
    h = Sculpt()
    for h.level in range(3):
        for sx in (-1, 1):
            post(h, 0.98 * sx, 0, 2.20, 0.085, 13 + sx)
        boards(h, 0, 0.92, 2.18, 0.055, 2.10, 6, 14)
        for y in (0.90, 2.16):
            bit(h, (0, y, 0.05), (2.20, 0.09, 0.11), POST, 1.0, (0, 0, -0.005))
        shingles(h, 2.56, 0.38, 2.60, 3, 0.62, 15)
        if h.level < 2:
            for sx in (-1, 1):
                for sz in (-1, 1):
                    bit(h, (0.98 * sx, 2.29, 0.13 * sz), (0.055, 0.055, 0.40), POST, 0.9, (sz * 0.80, 0, 0), 0.008)
        z = 0.082
        s = Sheet(h, (-0.64, 2.00, z), 0.52, 0.70, -0.08, 1.7)
        s.words(0.80, 0.16, 0.84, 0.052, RED), skull(s, 0.5, 0.54, 0.17), s.words(0.24, seed=1), s.words(0.17, seed=2), s.words(0.09, 0.3, 0.7, 0.034, RED, seed=3)
        s = Sheet(h, (0.04, 1.90, z), 0.54, 0.74, 0.03, 2.9, OLD, 1.4)
        s.words(0.81, 0.2, 0.8, 0.050, RED), s.words(0.70, seed=1), s.words(0.64, seed=2), s.words(0.58, 0.12, 0.6, seed=3), skull(s, 0.5, 0.36, 0.13), s.words(0.09, 0.3, 0.7, 0.034, RED, seed=4)
        s = Sheet(h, (0.68, 2.02, z), 0.46, 0.60, 0.09, 4.1)
        s.words(0.78, 0.2, 0.8, 0.055, RED), fish(s, 0.46, 0.52, 0.22), s.words(0.24, seed=1), s.words(0.16, 0.12, 0.6, seed=2)
        s = Sheet(h, (0.70, 1.32, z), 0.30, 0.26, -0.07, 5.9, OLD, 1.6)
        s.words(0.58, tall=0.07), s.words(0.34, tall=0.07, seed=1)
        if h.level < 2:
            # Somebody's put theirs up with a knife.
            R = turn(0.55, 0.25, 0)
            for mid, size, slot in (((0, 0, 0.10), (0.036, 0.008, 0.20), IRON), ((0, 0, 0.205), (0.10, 0.024, 0.022), BRASS), ((0, 0, 0.275), (0.036, 0.034, 0.125), POST), ((0, 0, 0.345), (0.046, 0.044, 0.024), BRASS)):
                slab(h, np.array((0.04, 1.895, z + 0.004)), size, slot, 1.0, 0.006 if h.level == 0 else 0.0, skew=lambda P, m=mid: (P + m) @ R.T)
    h.done("board_bounty", (0.007, 0.05))


def board_wanted():
    h = Sculpt()
    for h.level in range(3):
        post(h, 0, 0, 2.52, 0.090, 23)
        boards(h, 0, 0.86, 2.36, 0.11, 1.34, 6, 24)
        for sx in (-1, 1):
            bit(h, (0.52 * sx, 1.61, 0.075), (0.09, 1.52, 0.035), POST, 0.9)
        shingles(h, 2.70, 0.30, 1.56, 2, 0.60, 25)
        z = 0.138
        for i, (x, y, lean) in enumerate(((-0.34, 2.24, -0.06), (0.34, 2.26, 0.04), (-0.33, 1.52, 0.05))):
            s = Sheet(h, (x, y, z), 0.54, 0.68, lean, 1.3 + i * 1.9, PAPER if i != 1 else OLD, 1.0 + 0.4 * i)
            face(s, i)
            s.words(0.125, 0.14, 0.86, seed=i), s.words(0.055, 0.28, 0.72, 0.036, RED, seed=i + 5)
        # The one that's gone. The corners haven't.
        if h.level < 2:
            for u, v in ((0.17, 1.47), (0.52, 1.49)):
                h.lay(np.array([(u - 0.06, v + 0.05, z + 0.006), (u - 0.05, v - 0.03, z + 0.012), (u + 0.01, v - 0.055, z + 0.02), (u + 0.06, v + 0.01, z + 0.012), (u + 0.05, v + 0.055, z + 0.006)]), [(0, 1, 2), (0, 2, 3), (0, 3, 4)], OLD, 0.98, 0.95)
    h.done("board_wanted", (0.007, 0.05))


def log(h, p0, p1, r, seed, slot=POST, taper=0.94):
    """Round, and it was a tree quite lately."""
    lod = h.level
    n, k = [(12, 16), (5, 9), (2, 6)][lod]
    p0, p1 = np.asarray(p0, float), np.asarray(p1, float)
    d = unit(p1 - p0)
    s1 = unit(np.cross(d, (0.31, 0.2, 0.93)))
    s2 = np.cross(d, s1)
    a = np.arange(k) / k * TAU
    t = np.linspace(0, 1, n)
    P = []
    for q in t:
        rr = r * (1 + (taper - 1) * q) * (1 + 0.035 * lump(a + q * 0.6, seed, 4) * (lod < 2))
        P.append(p0 + (p1 - p0) * q + s1 * (np.cos(a) * rr)[:, None] + s2 * (np.sin(a) * rr)[:, None])
    P = np.vstack(P + [p0[None], p1[None]])
    T = np.vstack((grid((n, k), shut=True, turn=True), [(n * k, i, (i + 1) % k) for i in range(k)], [(n * k + 1, (n - 1) * k + (i + 1) % k, (n - 1) * k + i) for i in range(k)]))
    f = np.cross(P[T[0][1]] - P[T[0][0]], P[T[0][2]] - P[T[0][0]])
    if f @ (P[T[0]].mean(0) - (p0 + (p1 - p0) * 0.04)) < 0:
        T = T[:, ::-1]
    bark = np.concatenate([1 + 0.10 * np.sin(a * 7 + q * 3 + seed) for q in t]) if lod == 0 else np.ones(n * k)
    h.lay(P, T, slot, np.append(np.full(n * k, 0.96), [0.85, 0.9]), np.append(bark, [1.25, 1.25]))


def hoop(h, c, r, wide, slot=IRON, out=0.022):
    k = [20, 10, 6][h.level]
    turned(h, [(r, -wide / 2), (r + out, -wide / 2 + 0.008), (r + out, wide / 2 - 0.008), (r, wide / 2)], k, slot, [0.6, 0.95, 1.0, 0.9], 1.0, at=np.asarray(c, float))


def stud(h, c, out, r=0.04, slot=IRON):
    out = unit(np.asarray(out, float))
    s1 = unit(np.cross(out, (0.2, 1, 0.1)))
    s2 = np.cross(out, s1)
    n = [8, 5, 4][h.level]
    a = np.arange(n) / n * TAU
    ring = lambda q, up: np.asarray(c, float) + out * up + (s1[None] * np.cos(a)[:, None] + s2[None] * np.sin(a)[:, None]) * q
    P = np.vstack((ring(r, 0.0), ring(r * 0.72, r * 0.42), [np.asarray(c, float) + out * r * 0.62]))
    T = np.vstack((grid((2, n), shut=True), [(n + i, n + (i + 1) % n, 2 * n) for i in range(n)]))
    f = np.cross(P[T[0][1]] - P[T[0][0]], P[T[0][2]] - P[T[0][0]])
    if f @ (P[T[0]].mean(0) - np.asarray(c, float)) < 0:
        T = T[:, ::-1]
    h.lay(P, T, slot, np.append(np.repeat([0.7, 1.0], n), 1.0), 1.1)


def fort_frame():
    """Out's the way x goes. Two trees, another one across the top, and a sign saying what sort of place it is."""
    h = Sculpt()
    for h.level in range(3):
        for sz in (-1, 1):
            log(h, (0, -0.4, 2.40 * sz), (0, 5.05, 2.40 * sz), 0.50, 5 + sz)
            for y in (0.55, 2.4, 4.05):
                hoop(h, (0, y, 2.40 * sz), 0.495, 0.13)
            # A hat, so it doesn't rot. They think of everything, and then they charge for it.
            turned(h, [(0.40, 4.98), (0.72, 5.02), (0.74, 5.14), (0.50, 5.30), (0.16, 5.62), (0.09, 5.66)], [4, 4, 4][h.level], RED, [0.5, 0.8, 1.0, 1.0, 1.0, 1.0], [0.8, 1.0, 1.0, 0.95, 1.05, 1.0], at=(0, 0, 2.40 * sz))
            turned(h, [(0.05, 5.64), (0.15, 5.74), (0.17, 5.84), (0.11, 5.95), (0.001, 5.99)], [14, 8, 5][h.level], BRASS, [0.7, 0.9, 1.0, 1.0, 1.0], at=(0, 0, 2.40 * sz))
            if h.level < 2:
                # The stays, out at the back.
                log(h, (-0.30, 3.2, 2.40 * sz), (-1.75, -0.3, 2.40 * sz + 0.35 * sz), 0.14, 40 + sz)
        log(h, (0, 4.52, -3.05), (0, 4.60, 3.05), 0.30, 9, taper=0.98)
        if h.level < 2:
            for sz in (-1, 1):
                for i in range(7 if h.level == 0 else 3):
                    y = 4.18 + i * (0.12 if h.level == 0 else 0.30)
                    a = np.linspace(0, TAU, 15 if h.level == 0 else 8)
                    sg = 1 if i % 2 else -1
                    tube(h, np.stack((np.cos(a) * 0.555, y + 0.16 * np.sin(a) * sg, 2.40 * sz + np.sin(a) * 0.555), 1), 0.045 if h.level == 0 else 0.07, 6 if h.level == 0 else 4, ROPE, 0.92, 0.95 + 0.10 * (i % 2))
        # What it says over the door goes on by itself.
        for i, y in enumerate((4.46, 4.80)):
            bit(h, (0.36, y, 0.02 * (i * 2 - 1)), (0.07, 0.33, 2.70 - 0.10 * i), PLANK, 1.02 - 0.06 * i, (0, 0, 0), 0.014)
        if h.level < 2:
            for y in (4.46, 4.80):
                for z in (-1.18, 1.18):
                    stud(h, (0.395, y, z), (1, 0, 0), 0.032)
            for z in (-0.9, 0.9):
                bit(h, (0.33, 4.63, z), (0.06, 0.74, 0.10), IRON, 0.9, (0, 0, 0), 0.008)
    h.done("fort_frame", (0.02, 0.14))


def fort_door():
    """It comes off in one piece if you pull hard enough. Out's the way x goes."""
    h = Sculpt()
    for h.level in range(3):
        g = np.random.default_rng(8)
        n = 9
        for i in range(n):
            z = -2.0 + (i + 0.5) * 4.0 / n
            tall = 3.86 + g.uniform(-0.10, 0.14)
            w = 4.0 / n
            # A stake with a point on.
            bit(h, (g.uniform(-0.012, 0.012), tall / 2 + 0.03, z), (0.17, tall, w - 0.016), PLANK, g.uniform(0.86, 1.12), (0, 0, 0), 0.016)
            P = np.array([(0.085, tall + 0.03, z - w / 2 + 0.01), (0.085, tall + 0.03, z + w / 2 - 0.01), (-0.085, tall + 0.03, z + w / 2 - 0.01), (-0.085, tall + 0.03, z - w / 2 + 0.01), (0, tall + 0.36, z)])
            T = np.array([(0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0)])
            f = unit(np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]))
            if f[0][0] < 0:
                T, f = T[:, ::-1], -f
            h.lay(P[T].reshape(-1, 3), np.arange(12).reshape(-1, 3), PLANK, 1.0, 1.18, np.repeat(f, 3, 0))
        for y in (0.62, 2.0, 3.36):
            bit(h, (0.115, y, 0), (0.055, 0.25, 4.04), IRON, 1.0, (0, 0, 0), 0.012)
            bit(h, (-0.115, y, 0), (0.09, 0.30, 4.00), POST, 0.92, (0, 0, 0), 0.016)
            if h.level < 2:
                for i in range(n):
                    if y == 2.0 and i == n // 2:
                        continue
                    stud(h, (0.142, y, -2.0 + (i + 0.5) * 4.0 / n), (1, 0, 0), 0.052)
        L = np.hypot(3.6, 2.5)
        for y0 in (1.31,):
            bit(h, (-0.13, y0 + 0.02, 0), (0.07, 0.20, 3.9), POST, 0.88, (0.33, 0, 0), 0.014)
            bit(h, (-0.13, y0 + 1.38, 0), (0.07, 0.20, 3.9), POST, 0.88, (0.33, 0, 0), 0.014)
        # The ring, and what it's bolted to.
        k = [24, 12, 8][h.level]
        a = np.arange(k) / k * TAU
        P = np.vstack((np.stack((np.full(k, 0.142), 2.0 + np.sin(a) * 0.36, np.cos(a) * 0.36), 1), np.stack((np.full(k, 0.185), 2.0 + np.sin(a) * 0.33, np.cos(a) * 0.33), 1), [[0.19, 2.0, 0]]))
        T = np.vstack((grid((2, k), shut=True), [(k + i, k + (i + 1) % k, 2 * k) for i in range(k)]))
        f = np.cross(P[T[-1][1]] - P[T[-1][0]], P[T[-1][2]] - P[T[-1][0]])
        h.lay(P, T if f[0] > 0 else T[:, ::-1], IRON, np.append(np.repeat([0.7, 1.0], k), 1.0), 1.05)
        if h.level < 2:
            for q in range(6):
                stud(h, (0.188, 2.0 + np.sin(q * TAU / 6) * 0.27, np.cos(q * TAU / 6) * 0.27), (1, 0, 0), 0.034)
        b = np.linspace(0, TAU, k + 1)
        tube(h, np.stack((0.30 + 0.04 * np.cos(b), 1.80 + 0.33 * np.cos(b), np.sin(b) * 0.33), 1), 0.058, [9, 6, 4][h.level], IRON, 1.0, 1.15)
        tube(h, [(0.17, 2.18, -0.10), (0.30, 2.23, 0), (0.17, 2.18, 0.10)][::1], 0.05, [8, 5, 4][h.level], IRON, 1.0, 1.0, n=[9, 5, 3][h.level])
        # The hatch he looks at you through, and the slot for the rent.
        bit(h, (0.105, 2.84, -0.98), (0.06, 0.34, 0.46), POST, 1.1, (0, 0, 0), 0.012)
        bit(h, (0.115, 2.84, -0.98), (0.06, 0.20, 0.32), INK, 0.6, (0, 0, 0), 0.0)
        if h.level < 2:
            for q in (-0.10, 0.0, 0.10):
                tube(h, [(0.150, 2.73, -0.98 + q), (0.150, 2.95, -0.98 + q)], 0.014, 5, IRON)
            bit(h, (0.105, 1.28, 1.02), (0.05, 0.20, 0.56), BRASS, 1.0, (0, 0, 0), 0.010)
            bit(h, (0.122, 1.29, 1.02), (0.03, 0.045, 0.40), INK, 0.6, (0, 0, 0), 0.0)
    h.done("fort_door", (0.016, 0.12))


CAST = {"trade": board_trade, "bounty": board_bounty, "wanted": board_wanted, "frame": fort_frame, "door": fort_door}
if __name__ == "__main__":
    for k in sys.argv[1:] or CAST:
        CAST[k]()
