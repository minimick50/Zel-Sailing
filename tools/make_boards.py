"""The three boards in the village (work going, trouble going, and who's wanted for it), the front door of the Fort,
and the ways down to the Records Office and the Impound. In metres, standing on nought. Writes into sculpts/.

    python3 tools/make_boards.py && python3 tools/pack_models.py board_trade board_bounty board_wanted fort_frame fort_door hatch_vault hatch_hold hatch_lid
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

    def __init__(self, h, mid, w, high, lean, seed, slot=PAPER, curl=1.0, both=False):
        self.h, self.w, self.high, self.seed, self.slot = h, w, high, seed, slot
        self.mid, self.R, self.curl = np.asarray(mid, float), turn(0, 0, lean), curl
        lod = h.level
        n, m = [(9, 11), (5, 5), (2, 2)][lod]
        v, u = np.meshgrid(np.linspace(0, 1, m), np.linspace(0, 1, n), indexing="ij")
        P = self.at(u.ravel(), v.ravel())
        pale = 1.0 + 0.03 * np.sin(u.ravel() * 9 + seed) - 0.06 * (v.ravel() < 0.08)
        h.lay(P, grid((m, n)), slot, 0.98, pale)
        if lod == 0 or both:
            h.lay(P, grid((m, n), turn=True), slot, 0.90 if both else 0.55, 0.95 if both else 0.86)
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



STONE, DARK, CARVED, MOSS, LEAF, BLACK, GOLD = range(7)


def block(h, mid, size, slot, g, rough=1.0, bev=0.035):
    """Cut by somebody who was good at it, a long time ago."""
    j = lambda k: g.uniform(-k, k) * rough
    bit(h, np.asarray(mid, float) + (j(0.012), j(0.008), j(0.012)), np.asarray(size, float) * (1 + j(0.012)), slot, 1.0 + j(0.11), (j(0.012), j(0.018), j(0.012)), bev)


def pad(h, c, r, high, seed, slot=MOSS, squash=1.0):
    """Moss, where it's sat."""
    k = [14, 8, 5][h.level]
    a = np.arange(k) / k * TAU
    ed = 1 + 0.22 * lump(a, seed, 4)
    c = np.asarray(c, float)
    ring = lambda q, y: np.stack((np.sin(a) * r * q * ed, np.full(k, y), np.cos(a) * r * q * ed * squash), 1) + c
    P = np.vstack((ring(1.0, -0.01), ring(0.86, high * 0.62), ring(0.50, high), [c + (0, high * 1.08, 0)]))
    h.lay(P, np.vstack((grid((3, k), shut=True), [(2 * k + i, 2 * k + (i + 1) % k, 3 * k) for i in range(k)])), slot, np.append(np.repeat([0.55, 0.85, 1.0], k), 1.0), np.append(np.repeat([0.85, 1.0, 1.10], k), 1.12))


def ivy(h, line, seed, thick=1.0):
    """Up the side and along the top."""
    if h.level == 2:
        return
    g = np.random.default_rng(seed)
    line = np.asarray(line, float)
    tube(h, line, 0.016, 5, DARK, 0.8, 0.8, n=len(line) * 4)
    from make_reef import bendy
    n = int(len(line) * (15 if h.level == 0 else 6) * thick)
    for c in bendy(line, n):
        c = c + g.normal(0, 0.055, 3)
        r = g.uniform(0.050, 0.095) * (1 if h.level == 0 else 1.5)
        R = turn(g.uniform(-0.9, 0.5), g.uniform(-0.8, 0.8), g.uniform(-3, 3))
        q = np.array([(0, -1, 0), (0.75, -0.55, 0.05), (0.95, 0.25, 0.10), (0.35, 0.30, 0.02), (0, 1.15, 0.12), (-0.35, 0.30, 0.02), (-0.95, 0.25, 0.10), (-0.75, -0.55, 0.05), (0, 0, -0.10)]) * r
        P = q @ R.T + c + (0, 0, 0.03)
        T = [(i, (i + 1) % 8, 8) for i in range(8)]
        w = g.uniform(0.78, 1.2)
        N = np.tile(R @ (0, 0.2, 1.0), (9, 1))
        h.lay(P, T, LEAF, [0.9, 0.95, 1, 0.9, 1, 0.9, 1, 0.95, 0.7], w, N)
        h.lay(P, [t[::-1] for t in T], LEAF, 0.7, w * 0.9, -N)


def hatch_vault():
    """0 stone, 1 older stone, 2 the carved bits, 3 moss, 4 ivy, 5 the dark, 6 gilt. The door side's z going up."""
    h = Sculpt()
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(17)
        # The kerb, two courses of it, and open at the front where you walk in.
        for c, (out, high, y) in enumerate(((2.10, 0.24, 0.06), (1.92, 0.24, 0.29))):
            for side in range(4):
                n = 4 if c == 0 else 3
                for i in range(n):
                    along = -out + 0.24 + (i + 0.5) * (2 * out - 0.48) / n
                    size = np.array(((2 * out - 0.48) / n - 0.02, high, 0.48))
                    if side in (1, 3):
                        size = size[[2, 1, 0]]
                    at = [(along, y, -out + 0.24), (out - 0.24, y, along), (along, y, out - 0.24), (-out + 0.24, y, along)][side]
                    if side == 2 and abs(along) < 1.0:
                        # The step, worn down in the middle.
                        if c == 1:
                            continue
                    block(h, at, size, STONE if g.random() < 0.8 else DARK, g)
            for sx in (-1, 1):
                for sz in (-1, 1):
                    block(h, (sx * (out - 0.24), y, sz * (out - 0.24)), (0.47, high + 0.012, 0.47), DARK if c else STONE, g)
        # Down, and down, and then you can't see.
        for i in range(6):
            z = 1.44 - i * 0.50
            y = 0.150 - i * 0.021
            dark = [0.70, 0.42, 0.22, 0.10, 0.04, 0.02][i]
            P = np.array([(-1.46, y, z), (1.46, y, z), (1.46, y, z - 0.50), (-1.46, y, z - 0.50), (-1.46, y - 0.021, z - 0.50), (1.46, y - 0.021, z - 0.50)])
            h.lay(P, [(0, 1, 2), (0, 2, 3), (3, 2, 5), (3, 5, 4)], DARK if i < 4 else BLACK, [dark, dark, dark * 0.85, dark * 0.85, 0.02, 0.02], 1.0, np.tile((0, 1, 0), (6, 1)))
        for sx in (-1, 1):
            P = np.array([(sx * 1.46, 0.40, 1.44), (sx * 1.46, 0.40, -1.46), (sx * 1.46, 0.02, -1.46), (sx * 1.46, 0.02, 1.44)])
            T = [(0, 1, 2), (0, 2, 3)]
            h.lay(P, T if sx < 0 else [t[::-1] for t in T], DARK, [0.55, 0.06, 0.02, 0.4], 0.9, np.tile((-sx, 0, 0), (4, 1)))
        h.lay(np.array([(-1.46, 0.40, -1.46), (1.46, 0.40, -1.46), (1.46, 0.02, -1.46), (-1.46, 0.02, -1.46)]), [(0, 2, 1), (0, 3, 2)], DARK, [0.10, 0.10, 0.02, 0.02], 0.9, np.tile((0, 0, 1), (4, 1)))
        # The porch: two piers, drum on drum, and what's across the top.
        for sx in (-1, 1):
            x, z = 1.90 * sx, 1.92
            block(h, (x, 0.50, z), (0.72, 0.26, 0.72), CARVED, g)
            k = [24, 14, 8][lod]
            a = lambda q: q
            for i, (y0, y1) in enumerate(((0.63, 1.14), (1.15, 1.62), (1.63, 2.10))):
                fl = (lambda q, y: 1 - 0.055 * np.abs(np.cos(q * 6)) ** 6) if lod == 0 else None
                wob = g.uniform(-0.012, 0.012, 2)
                turned(h, [(0.255, y0), (0.272, y0 + 0.02), (0.262, y1 - 0.02), (0.245, y1)], k if lod else 48, STONE, [0.5, 0.95, 1.0, 0.6], g.uniform(0.92, 1.06), at=(x + wob[0], 0, z + wob[1]), wob=fl)
            turned(h, [(0.25, 2.09), (0.29, 2.13), (0.29, 2.17), (0.25, 2.20), (0.34, 2.28), (0.37, 2.31)], k, CARVED, [0.6, 0.9, 1.0, 0.7, 0.9, 1.0], at=(x, 0, z))
            block(h, (x, 2.37, z), (0.80, 0.13, 0.80), CARVED, g)
        # It's cracked, and it's been like that for longer than they've been complaining about it.
        for x0, x1, tilt in ((-2.36, 0.52, 0.010), (0.55, 2.36, -0.030)):
            bit(h, ((x0 + x1) / 2, 2.66 + (0.018 if tilt < 0 else 0), 1.92), (x1 - x0, 0.44, 0.66), CARVED, 1.0 if tilt > 0 else 0.95, (0, 0, tilt), 0.03)
        for x0, x1 in ((-2.48, -0.9), (-0.88, 0.72), (0.74, 2.48)):
            block(h, ((x0 + x1) / 2, 2.95, 1.92), (x1 - x0, 0.15, 0.84), STONE, g, 0.8)
        # A gable, with a ledger on it, open at the page you'd rather it wasn't.
        for i in range([5, 4, 2][lod]):
            n = [5, 4, 2][lod]
            half = 1.72 * (1 - i / n)
            y = 3.02 + (i + 0.5) * 0.72 / n
            for q in range(max(int(half * 2 / 0.9), 1)):
                m = max(int(half * 2 / 0.9), 1)
                block(h, (-half + (q + 0.5) * 2 * half / m, y, 1.92), (2 * half / m - 0.012, 0.72 / n - 0.008, 0.56), STONE if (i + q) % 3 else DARK, g, 0.7, 0.02)
        if lod < 2:
            for sx in (-1, 1):
                bit(h, (0.235 * sx, 3.30, 2.225), (0.45, 0.34, 0.07), GOLD, 1.0, (0.10, 0.22 * sx, 0), 0.010)
                bit(h, (0.225 * sx, 3.31, 2.262), (0.39, 0.29, 0.03), CARVED, 1.18, (0.10, 0.22 * sx, 0), 0.006)
                for q in range(4 if lod == 0 else 2):
                    bit(h, (0.225 * sx, 3.40 - q * 0.058, 2.285 - q * 0.004), (0.28 - 0.05 * (q == 3), 0.016, 0.012), DARK, 0.45, (0.10, 0.22 * sx, 0), 0.0)
            block(h, (0, 3.80, 1.92), (0.36, 0.26, 0.50), CARVED, g)
            for c, r, y, q in (((-1.7, 0.41, -1.72), 0.42, 0.05, 3), ((0.9, 0.41, -1.72), 0.30, 0.04, 4), ((-1.72, 0.41, 0.3), 0.32, 0.045, 5), ((1.74, 0.41, -0.6), 0.36, 0.05, 6), ((-1.6, 3.03, 1.95), 0.40, 0.06, 7), ((1.3, 3.03, 1.86), 0.52, 0.05, 8), ((-0.1, 3.92, 1.92), 0.16, 0.05, 9), ((1.9, 0.62, 2.15), 0.18, 0.04, 10), ((-2.0, 0.19, 2.1), 0.26, 0.04, 11)):
                pad(h, c, r, y, q, squash=0.7)
            ivy(h, [(-1.72, 0.1, 2.28), (-1.98, 0.8, 2.24), (-1.70, 1.5, 2.25), (-1.98, 2.2, 2.30), (-1.92, 2.7, 2.32), (-1.75, 3.04, 2.38), (-1.05, 3.10, 2.36), (-0.62, 3.36, 2.26)], 5, 1.6)
            ivy(h, [(2.28, 0.1, 1.80), (2.22, 1.0, 1.75), (2.26, 1.9, 1.85), (2.42, 2.6, 1.95), (2.2, 3.05, 2.3), (1.7, 2.86, 2.36)], 6, 1.2)
    h.done("hatch_vault", (0.022, 0.13))


def hatch_hold():
    """In the village boards' paint. A ship's hatch, and something to get other people's things down it with."""
    h = Sculpt()
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(23)
        for i, (w, y) in enumerate(((3.62, 0.09), (3.44, 0.27))):
            for side in range(4):
                size = np.array((w - (0.32 if side % 2 else 0.0), 0.175, 0.32))
                if side % 2:
                    size = size[[2, 1, 0]]
                at = [(0, y, -w / 2 + 0.16), (w / 2 - 0.16, y, 0), (0, y, w / 2 - 0.16), (-w / 2 + 0.16, y, 0)][side]
                bit(h, at, size, POST if i == 0 else PLANK, g.uniform(0.92, 1.06), (0, g.uniform(-0.004, 0.004), 0), 0.016)
        if lod < 2:
            for sx in (-1, 1):
                for sz in (-1, 1):
                    for along in (0, 1):
                        size, at = ((0.40, 0.27, 0.022), (sx * 1.54, 0.20, sz * 1.742)) if along else ((0.022, 0.27, 0.40), (sx * 1.742, 0.20, sz * 1.54))
                        bit(h, at, size, IRON, 1.0, (0, 0, 0), 0.006)
                        for q in (-0.12, 0.12):
                            stud(h, (at[0] + (q if along else sx * 0.011), 0.20, at[2] + (sz * 0.011 if along else q)), (0, 0, sz) if along else (sx, 0, 0), 0.026)
        # The dark, with a ladder in it.
        h.lay(np.array([(-1.41, 0.24, -1.41), (1.41, 0.24, -1.41), (1.41, 0.24, 1.41), (-1.41, 0.24, 1.41)]), [(0, 2, 1), (0, 3, 2)], INK, 0.02, 0.05, np.tile((0, 1, 0), (4, 1)))
        for side in range(4):
            c, s_ = [(0, 1), (1, 0), (0, -1), (-1, 0)][side]
            A = np.array((c, 0, s_)) * 1.41
            B = np.array((s_, 0, -c)) * 1.41
            P = np.array([A - B + (0, 0.34, 0), A + B + (0, 0.34, 0), A + B + (0, 0.23, 0), A - B + (0, 0.23, 0)])
            f = np.cross(P[1] - P[0], P[2] - P[0]) @ -A
            T = [(0, 1, 2), (0, 2, 3)]
            h.lay(P, T if f > 0 else [t[::-1] for t in T], POST, [0.45, 0.45, 0.02, 0.02], 0.8, np.tile(-A / 1.41, (4, 1)))
        for sx in (-1, 1):
            log(h, (0.26 * sx, 0.02, 1.02), (0.24 * sx, 1.28, 1.52), 0.045, 60 + sx, PLANK)
        for q in range(4):
            t = 0.10 + q * 0.27
            log(h, (-0.31, 0.02 + 1.26 * t, 1.02 + 0.50 * t), (0.31, 0.02 + 1.26 * t, 1.02 + 0.50 * t), 0.030, 70 + q, PLANK)
        # Sheer-legs: two one side, two the other, a bar, and a hook on a rope.
        for sx in (-1, 1):
            for sz in (-1, 1):
                log(h, (1.92 * sx, -0.15, 0.95 * sz), (1.42 * sx, 3.05, -0.10 * sz), 0.085, 80 + sx * 2 + sz)
            if lod < 2:
                for q in range(5 if lod == 0 else 2):
                    a = np.linspace(0, TAU, 13 if lod == 0 else 7)
                    y = 2.68 + q * (0.055 if lod == 0 else 0.13)
                    x = np.interp(y, [-0.15, 3.05], [1.92, 1.42]) * sx
                    tube(h, np.stack((x + 0.13 * np.cos(a), y + 0.02 * np.sin(a * 2), 0.17 * np.sin(a)), 1), 0.024 if lod == 0 else 0.045, 5, ROPE, 0.95)
        log(h, (-1.85, 2.98, 0), (1.85, 3.02, 0), 0.095, 90)
        if lod < 2:
            for q in (-0.10, 0.10):
                tube(h, [(q, 2.94, 0), (q * 0.8, 2.52, 0)], 0.018, 5, ROPE)
            for z in (-0.07, 0.07):
                bit(h, (0, 2.38, z), (0.20, 0.34, 0.045), POST, 1.05, (0, 0, 0), 0.02)
            k = 14 if lod == 0 else 8
            a = np.arange(k) / k * TAU
            tube(h, [(0, 2.38, -0.05), (0, 2.38, 0.05)], 0.105, k, IRON, 0.9)
            tube(h, [(0.10, 2.38, 0), (0.10, 1.75, 0), (0.05, 1.42, 0)], 0.016, 5, ROPE)
            b = np.linspace(-0.6, 3.9, 14 if lod == 0 else 7)
            tube(h, np.vstack(([(0.05, 1.44, 0), (0.05, 1.34, 0)], np.stack((0.0 + np.cos(b) * 0.10, 1.20 + np.sin(b) * 0.10, b * 0), 1)[::-1][::-1])), 0.022, 6, IRON, 1.0, 1.1)
            # The end of the rope goes off and gets tied to something.
            tube(h, [(-0.10, 2.38, 0), (-0.7, 1.9, 0.12), (-1.55, 1.1, 0.44), (-1.74, 0.75, 0.62)], 0.016, 5, ROPE, n=12)
            for q in range(4 if lod == 0 else 2):
                a = np.linspace(0, TAU, 13 if lod == 0 else 7)
                tube(h, np.stack((-1.78 + 0.13 * np.cos(a), np.full(len(a), 0.62 + q * 0.05), 0.68 + 0.13 * np.sin(a)), 1), 0.022, 5, ROPE)
            # What it's for, and what they think of it.
            bit(h, (1.60, 1.62, 0.52), (0.05, 0.36, 0.62), PLANK, 1.04, (0, -0.18, 0), 0.012)
    h.done("hatch_hold", (0.016, 0.10))


def hatch_lid():
    """Lying flat, hinged along the back edge. z is how far out from the hinge."""
    h = Sculpt()
    for h.level in range(3):
        g = np.random.default_rng(29)
        n = 6
        for i in range(n):
            w = 2.62 / n
            bit(h, (-1.31 + (i + 0.5) * w, 0.06 + g.uniform(-0.004, 0.004), 1.32), (w - 0.012, 0.10, 2.64 + g.uniform(-0.03, 0.03)), PLANK, g.uniform(0.86, 1.12), (0, g.uniform(-0.003, 0.003), 0), 0.012)
        for z in (0.36, 1.32, 2.28):
            bit(h, (0, -0.03, z), (2.46, 0.10, 0.22), POST, 0.95, (0, 0, 0), 0.014)
        for x in (-0.82, 0.82):
            bit(h, (x, 0.122, 1.10), (0.16, 0.03, 2.16), IRON, 1.0, (0, 0, 0), 0.008)
            tube(h, [(x - 0.12, 0.10, -0.02), (x + 0.12, 0.10, -0.02)], 0.05, [10, 7, 5][h.level], IRON)
            if h.level < 2:
                for z in (0.18, 0.72, 1.26, 1.80, 2.10):
                    stud(h, (x, 0.136, z), (0, 1, 0), 0.036)
        k = [24, 12, 8][h.level]
        b = np.linspace(0, TAU, k + 1)
        tube(h, np.stack((np.cos(b) * 0.19, 0.15 + 0.012 * np.cos(b * 2), 2.30 + np.sin(b) * 0.19), 1), 0.032, [8, 5, 4][h.level], BRASS)
        bit(h, (0, 0.13, 2.13), (0.16, 0.06, 0.09), IRON, 1.0, (0, 0, 0), 0.010)
    h.done("hatch_lid", (0.012, 0.09))


CAST = {"vault": hatch_vault, "hold": hatch_hold, "lid": hatch_lid, "trade": board_trade, "bounty": board_bounty, "wanted": board_wanted, "frame": fort_frame, "door": fort_door}
if __name__ == "__main__":
    for k in sys.argv[1:] or CAST:
        CAST[k]()
