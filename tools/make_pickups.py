"""What you pick up all day: a lime, some planks, a bomb, a bottle with a letter in it, and a page of somebody's daybook.
In metres, round their own middles. Writes into sculpts/.

    python3 tools/make_pickups.py && python3 tools/pack_models.py pk_lime pk_planks pk_bomb pk_letter pk_bottle pk_page
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_leaves import unit  # noqa
from make_shrooms import TAU, Sculpt, grid, lump, sm  # noqa
from make_fangs import slab, tube, turned  # noqa
from make_boards import Sheet, turn  # noqa


def lathe(prof, k, R, at, wob=None):
    """Points out of a lathe, turned to lie the way R says."""
    a = np.arange(k) / k * TAU
    P = np.concatenate([np.stack((np.sin(a) * r * (1 if wob is None else wob(a, y)), np.full(k, y), np.cos(a) * r * (1 if wob is None else wob(a, y))), 1) for r, y in prof])
    return P @ np.asarray(R).T + at, grid((len(prof), k), shut=True)


def lime():
    """0 skin, 1 pith, 2 flesh, 3 leaf, 4 stalk. One, and half of another, because you'd want to see what you were getting."""
    h = Sculpt()
    for h.level in range(3):
        lod = h.level
        k, n = [(30, 15), (16, 8), (9, 5)][lod]
        g = np.random.default_rng(5)
        dim = (lambda a, y: 1 + 0.010 * lump(a * 3 + y * 40, 2, 5) + 0.008 * np.sin(a * 11 + y * 70)) if lod == 0 else None
        R = turn(0.2, 0.3, 1.35)
        t = np.linspace(0.02, np.pi - 0.02, n)
        prof = [(np.sin(q) * 0.205, -np.cos(q) * 0.235 - 0.030 * np.exp(-((np.pi - q) / 0.22) ** 2) * -1 - 0.020 * np.exp(-(q / 0.25) ** 2)) for q in t]
        P, T = lathe(prof, k, R, np.array((-0.02, 0.03, -0.05)), dim)
        shade = np.repeat(np.interp(np.arange(n), [0, 1, 2, n - 3, n - 1], [0.7, 0.86, 1.0, 1.0, 0.75]), k)
        h.lay(P, T, 0, shade, np.repeat(np.interp(np.arange(n), [0, n / 2, n - 1], [1.12, 1.0, 0.90]), k))
        top = np.array((0, -0.250, 0)) @ R.T + (-0.02, 0.03, -0.05)
        tube(h, [top, top + np.array((0, -0.035, 0)) @ R.T], 0.018, 5, 4)
        for s_ in ((0.35, 1.0), (-0.75, 0.8)) if lod < 2 else ((0.35, 1.0),):
            m = [7, 4, 3][lod]
            u = np.linspace(0, 1, m)
            d = unit(np.array((np.sin(s_[0]) * 0.8, 0.55, np.cos(s_[0]) * 0.9)) @ turn(0, -1.2, 0).T)
            sd = unit(np.cross(d, (0, 1, 0)))
            up = np.cross(sd, d)
            mid = top + d * (u * 0.24 * s_[1])[:, None] - up * (0.10 * u ** 2 * s_[1])[:, None]
            w = 0.062 * s_[1] * np.sin(np.pi * np.clip(u * 0.94 + 0.04, 0, 1)) ** 0.8
            E = np.vstack((mid - sd * w[:, None] + up * 0.012, mid, mid + sd * w[:, None] + up * 0.012))
            for tr in (False, True):
                h.lay(E, grid((3, m), turn=tr), 3, np.repeat([1.0, 0.72, 1.0], m) * (0.7 if tr else 1.0), np.repeat([1.06, 0.9, 1.0], m))
        # The half.
        R = turn(0.95, 0.55, 0.0)
        at = np.array((0.125, -0.105, 0.135))
        half = max(n // 2, 3)
        t = np.linspace(0.02, np.pi / 2, half)
        P, T = lathe([(np.sin(q) * 0.175, -np.cos(q) * 0.165) for q in t], k, R, at, dim)
        h.lay(P, T, 0, np.repeat(np.linspace(0.65, 1.0, half), k), 0.98)
        P, T = lathe([(0.175, 0.0), (0.170, 0.006), (0.150, 0.004), (0.001, 0.004)], k, R, at)
        h.lay(P, T, 1, 1.0, 1.0)
        if lod < 2:
            m = 9
            for i in range(m):
                a0, a1 = (i + 0.07) / m * TAU, (i + 0.93) / m * TAU
                q = np.linspace(a0, a1, 6 if lod == 0 else 3)
                c = np.array((np.sin((a0 + a1) / 2) * 0.022, 0.0065, np.cos((a0 + a1) / 2) * 0.022))
                out = np.stack((np.sin(q) * 0.143, np.full(len(q), 0.0065), np.cos(q) * 0.143), 1)
                V = np.vstack((c, out)) @ R.T + at
                h.lay(V, [(0, j + 1, j + 2) for j in range(len(q) - 1)], 2, np.append(0.80, np.ones(len(q))), g.uniform(0.92, 1.12))
    h.done("pk_lime", (0.004, 0.018))


def planks():
    """0 wood, 1 the ends of it, 2 rope, 3 nails."""
    h = Sculpt()
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(9)
        for y, z, yaw, L, w in ((-0.105, -0.075, 0.05, 0.98, 0.17), (-0.105, 0.110, -0.03, 0.90, 0.18), (-0.015, 0.00, -0.10, 1.02, 0.19), (0.072, 0.045, 0.13, 0.88, 0.17)):
            R = turn(g.uniform(-0.05, 0.05), yaw, g.uniform(-0.03, 0.03))
            off = g.uniform(-0.04, 0.04)
            bow = g.uniform(-0.018, 0.018)
            n = [7, 3, 1][lod]
            for i in range(n):
                x0, x1 = -L / 2 + L * i / n, -L / 2 + L * (i + 1) / n
                mid = np.array(((x0 + x1) / 2, bow * np.cos((x0 + x1) / L * np.pi), 0))
                slab(h, np.array((off, y, z)), (x1 - x0 + 0.004, 0.066, w), 0, g.uniform(0.94, 1.05), 0.0, skew=lambda P, m=mid: (P + m) @ R.T)
            if lod < 2:
                for sx in (-1, 1):
                    e = np.array(((sx * (L / 2 + 0.003)), bow * np.cos(np.pi / 2), 0))
                    q = np.array([(0, -0.030, -w / 2 + 0.006), (0, -0.030, w / 2 - 0.006), (0, 0.030, w / 2 - 0.006), (0, 0.030, -w / 2 + 0.006)]) + e
                    T = [(0, 1, 2), (0, 2, 3)]
                    h.lay(q @ R.T + (off, y, z), [t[::-1] for t in T] if sx > 0 else T, 1, 0.95, 1.12, np.tile(np.array((sx, 0, 0)) @ R.T, (4, 1)))
                    for dz in (-0.05, 0.05):
                        c = np.array((sx * (L / 2 - 0.06), 0.034, dz)) @ R.T + (off, y, z)
                        a = np.arange(6) / 6 * TAU
                        h.lay(np.vstack((c + np.stack((np.sin(a), a * 0, np.cos(a)), 1) * 0.011, [c + (0, 0.006, 0)])), [(j, (j + 1) % 6, 6) for j in range(6)], 3, 1.0, 1.0)
        for x in (-0.27, 0.27):
            for q in range([4, 2, 1][lod]):
                a = np.linspace(0, TAU, [21, 11, 7][lod])
                r = 1.0 / np.maximum(np.maximum(abs(np.cos(a)) / 0.215, abs(np.sin(a)) / 0.148), 1e-3)
                r = np.minimum(r, 0.235)
                xx = x + (q - 1.5) * 0.026 * (lod == 0) + 0.012 * np.sin(a * 2 + q)
                tube(h, np.stack((xx, np.sin(a) * r - 0.018, np.cos(a) * r + 0.018), 1), [0.013, 0.022, 0.030][lod], [6, 5, 4][lod], 2, 0.95, 0.94 + 0.08 * (q % 2))
            if lod < 2:
                tube(h, [(x, 0.130, 0.03), (x + 0.04, 0.165, 0.06), (x + 0.09, 0.135, 0.10), (x + 0.11, 0.09, 0.15)], 0.013, 5, 2, n=8)
                tube(h, [(x, 0.130, 0.03), (x - 0.05, 0.160, 0.02), (x - 0.10, 0.125, 0.05)], 0.013, 5, 2, n=7)
    h.done("pk_planks", (0.005, 0.028))


def bomb():
    """0 iron, 1 brass, 2 rope, 3 the lit end, 4 white. Somebody's painted a face on it. Nobody's owned up."""
    h = Sculpt()
    for h.level in range(3):
        lod = h.level
        k, n = [(28, 15), (16, 8), (9, 5)][lod]
        cast = (lambda a, y: 1 + 0.008 * lump(a * 2 + y * 9, 6, 5) + 0.018 * np.exp(-((a - np.pi / 2) / 0.05) ** 2) + 0.018 * np.exp(-((a - 1.5 * np.pi) / 0.05) ** 2)) if lod == 0 else None
        t = np.linspace(0.02, np.pi - 0.30, n)
        turned(h, [(np.sin(q) * 0.275, -np.cos(q) * 0.275) for q in t], k, 0, np.linspace(0.62, 1.0, n), 1.0, wob=cast)
        turned(h, [(0.085, 0.252), (0.118, 0.262), (0.122, 0.300), (0.100, 0.312), (0.090, 0.345), (0.030, 0.350)], [18, 10, 6][lod], 1, [0.6, 0.95, 1.0, 0.8, 1.0, 0.6])
        line = [(0, 0.34, 0), (0.005, 0.40, 0), (0.05, 0.455, 0.015), (0.105, 0.462, 0.02), (0.135, 0.50, 0.01)]
        tube(h, line, 0.019, [7, 5, 4][lod], 2, 0.95, n=[12, 6, 3][lod])
        c = np.array((0.137, 0.512, 0.010))
        turned(h, [(0.001, -0.026), (0.026, -0.006), (0.022, 0.018), (0.001, 0.040)], [8, 6, 4][lod], 3, 1.0, at=c)
        if lod < 2:
            on = lambda a, y, up=0.004: np.array((np.sin(a) * np.sqrt(0.279 ** 2 - y ** 2), y, np.cos(a) * np.sqrt(0.279 ** 2 - y ** 2))) * (1 + up / 0.279)
            def dab(pts):
                P = np.array([on(a, y) for a, y in pts])
                m = P.mean(0)
                P = np.vstack((P, m / np.linalg.norm(m) * 0.284))
                f = np.cross(P[1] - P[0], P[-1] - P[0]) @ m
                T = [(i, (i + 1) % len(pts), len(pts)) for i in range(len(pts))]
                h.lay(P, T if f > 0 else [q[::-1] for q in T], 4, 1.0, 1.0)
            j = 10 if lod == 0 else 6
            for sx in (-1, 1):
                dab([(sx * 0.42 + 0.15 * np.cos(q), 0.045 + 0.050 * np.sin(q) - 0.10 * abs(np.cos(q)) * 0.2) for q in np.linspace(0, TAU, j, endpoint=False)])
                dab([(sx * 0.18, 0.105), (sx * 0.66, 0.150), (sx * 0.66, 0.170), (sx * 0.18, 0.130)])
            for q in range(6):
                a0, a1 = -0.55 + q * 0.19, -0.55 + (q + 1) * 0.19 - 0.03
                bend_ = lambda a: -0.095 - 0.05 * np.cos(a * 2.2)
                dab([(a0, bend_(a0)), (a1, bend_(a1)), (a1, bend_(a1) + 0.045), (a0, bend_(a0) + 0.045)])
    h.done("pk_bomb", (0.004, 0.020))


GLASS = [(0.001, -0.300), (0.115, -0.315), (0.168, -0.305), (0.180, -0.270), (0.180, 0.060), (0.165, 0.130), (0.105, 0.200), (0.062, 0.250), (0.056, 0.360), (0.072, 0.370), (0.074, 0.405), (0.056, 0.412)]


def bottle():
    """Just the glass, for the game to see through."""
    h = Sculpt()
    for h.level in range(3):
        turned(h, GLASS, [26, 14, 8][h.level], 0, 1.0)
    h.done("pk_bottle", (0.005, 0.025))


def letter():
    """What's in it, and what's keeping it there. 0 paper, 1 ink, 2 ribbon, 3 cork, 4 wax, 5 string."""
    h = Sculpt()
    for h.level in range(3):
        lod = h.level
        R = turn(0, 0, 0.16)
        n = [40, 16, 7][lod]
        t = np.linspace(0, 1, n)
        a, r = t * TAU * 2.4, 0.028 + 0.062 * t
        line = np.stack((np.sin(a) * r, np.cos(a) * r), 1)
        m = 5 if lod == 0 else 2
        y = np.linspace(-0.215, 0.165, m)
        P = np.concatenate([np.stack((line[:, 0] * (1 + 0.06 * abs(q)), np.full(n, q) + 0.010 * np.sin(a), line[:, 1] * (1 + 0.06 * abs(q))), 1) for q in y]) @ R.T + (0.01, 0, 0)
        for tr in (False, True):
            h.lay(P, grid((m, n), turn=tr), 0, np.tile(np.interp(t, [0, 0.5, 1], [0.55, 0.75, 1.0]), m), 1.0)
        tube(h, np.stack((np.sin(np.linspace(0, TAU, [17, 9, 6][lod])) * 0.096, np.full([17, 9, 6][lod], -0.02), np.cos(np.linspace(0, TAU, [17, 9, 6][lod])) * 0.096), 1) @ R.T + (0.01, 0, 0), 0.012, [6, 4, 4][lod], 2)
        c = np.array((0, -0.02, 0.102)) @ R.T + (0.01, 0, 0)
        k = [12, 7, 5][lod]
        b = np.arange(k) / k * TAU
        W = np.vstack((c + np.stack((np.cos(b), np.sin(b), b * 0), 1) * 0.036, c + np.stack((np.cos(b), np.sin(b), b * 0), 1) * 0.026 + (0, 0, 0.012), [c + (0, 0, 0.009)]))
        h.lay(W, np.vstack((grid((2, k), shut=True), [(k + i, k + (i + 1) % k, 2 * k) for i in range(k)])), 4, np.append(np.repeat([0.8, 1.0], k), 0.8))
        turned(h, [(0.046, 0.330), (0.052, 0.400), (0.060, 0.452), (0.055, 0.468), (0.001, 0.470)], [14, 8, 5][lod], 3, [0.6, 0.9, 1.0, 1.0, 1.0], [0.9, 1.0, 1.05, 1.1, 1.1])
        if lod < 2:
            for q in range(3):
                b = np.linspace(0, TAU, 15 if lod == 0 else 8)
                tube(h, np.stack((np.sin(b) * 0.068, 0.290 + q * 0.018 + 0.004 * np.sin(b), np.cos(b) * 0.068), 1), 0.009, 5, 5)
            tube(h, [(0.068, 0.30, 0), (0.115, 0.25, 0.02), (0.125, 0.17, 0.03)], 0.008, 5, 5, n=7)
            tube(h, [(0.066, 0.31, 0.02), (0.120, 0.29, 0.05), (0.140, 0.23, 0.07)], 0.008, 5, 5, n=7)
    h.done("pk_letter", (0.004, 0.020))


def page():
    """3 paper, 4 ink, 5 red, 7 older paper, out of the same box as the notice boards. It's got two sides, and he's used both."""
    h = Sculpt()
    for h.level in range(3):
        s = Sheet(h, (0, 0.29, 0.0), 0.47, 0.62, 0.0, 4.4, 3, 0.9, both=True)
        s.words(0.82, 0.14, 0.52, 0.036, 5)
        for i, v in enumerate((0.73, 0.675, 0.62, 0.565)):
            s.words(v, 0.12, 0.88 if i != 2 else 0.60, 0.022, seed=i)
        # What it was he was making.
        s.round(0.36, 0.36, 0.15, 4), s.round(0.36, 0.36, 0.128, 3, 1.0, 0.0055)
        for q in range(6):
            a = q / 6 * TAU + 0.2
            u, v = 0.36, 0.36
            k = s.w / s.high
            d, e = np.array((np.cos(a), np.sin(a))), np.array((-np.sin(a), np.cos(a)))
            s.shape([(u + d[0] * 0.02, v + d[1] * 0.02 * k), (u + d[0] * 0.115 + e[0] * 0.012, v + (d[1] * 0.115 + e[1] * 0.012) * k), (u + d[0] * 0.115 + e[0] * 0.055, v + (d[1] * 0.115 + e[1] * 0.055) * k)], 5 if q == 0 else 4, 1.0, 0.007)
        s.round(0.36, 0.36, 0.020, 4, 1.0, 0.0085)
        s.shape([(0.52, 0.42), (0.66, 0.462), (0.66, 0.474), (0.52, 0.432)]), s.words(0.46, 0.68, 0.90, 0.022, seed=7), s.words(0.405, 0.68, 0.84, 0.022, seed=8), s.words(0.24, 0.60, 0.88, 0.022, seed=9)
        s.words(0.13, 0.12, 0.88, 0.022, seed=10), s.words(0.075, 0.12, 0.46, 0.022, seed=11)
        if h.level < 2:
            # Somebody's tea.
            for q in range(18 if h.level == 0 else 9):
                n = 18 if h.level == 0 else 9
                a0, a1 = q / n * 5.4 + 0.5, (q + 1) / n * 5.4 + 0.5
                k = s.w / s.high
                s.shape([(0.74 + np.cos(a0) * 0.13, 0.80 + np.sin(a0) * 0.13 * k), (0.74 + np.cos(a1) * 0.13, 0.80 + np.sin(a1) * 0.13 * k), (0.74 + np.cos(a1) * 0.112, 0.80 + np.sin(a1) * 0.112 * k), (0.74 + np.cos(a0) * 0.112, 0.80 + np.sin(a0) * 0.112 * k)], 7, 0.92, 0.0045)
            # The other side.
            for i, v in enumerate(np.linspace(0.84, 0.12, 11)):
                P = s.at(np.array([0.12, 0.88 if i % 4 != 3 else 0.55, 0.88 if i % 4 != 3 else 0.55, 0.12]), np.array([v, v, v + 0.020, v + 0.020]), -0.004)
                h.lay(P, [(0, 2, 1), (0, 3, 2)], 4, 0.9, 1.1)
    h.done("pk_page", (0.004, 0.022))


CAST = {"lime": lime, "planks": planks, "bomb": bomb, "letter": letter, "bottle": bottle, "page": page}
if __name__ == "__main__":
    for k in sys.argv[1:] or CAST:
        CAST[k]()
