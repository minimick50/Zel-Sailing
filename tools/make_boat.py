"""Your boat. The same boat she always was, the same size and the same colours, and built properly this time: lapped
planks on ribs, a deck that's been laid, turned rails, rope that's rope. In the boat's own metres: x to starboard, y up,
the bow at -z. Writes into sculpts/.

    python3 tools/make_boat.py && python3 tools/pack_models.py my_hull my_deck my_rails my_rig my_shrouds my_yard my_furl my_wheel my_rudder my_anchor my_cable my_oar my_coil lantern_frame lantern_glass swivel_yoke
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_fangs import slab  # noqa
from make_leaves import unit  # noqa
from make_reef import bendy, frames  # noqa
from make_shrooms import TAU, Sculpt, grid, lump  # noqa

HULL, PAINT, CREAM, GOLD, TRIM, DARK, IRON, DECK, ROPE, HOLE, RED, TAR, HIDE, GLASS = range(14)
WOOD = (HULL, TRIM, DARK, DECK)       # what's got a grain to it
UP_ = np.array((0.0, 1.0, 0.0))
FLOOR = 0.605


# ---------------------------------------------------------------- her lines, as boat.gd has them

def clamp(v):
    return min(max(v, 0.0), 1.0)


def wide(z):
    if z < -0.4:
        return 1.25 * np.sin(clamp((z + 3.4) / 3.0) * np.pi * 0.5)
    return 1.25 + (0.98 - 1.25) * clamp((z + 0.4) / 3.2)


def sheer(z):
    return 0.95 + clamp((-z - 0.6) / 2.8) ** 2 * 0.55 + clamp((z - 1.2) / 1.6) ** 2 * 0.2


def keel(z):
    if z < -1.0:
        return -0.62 + (sheer(z) - 0.2 + 0.62) * clamp((-z - 1.0) / 2.4) ** 1.6
    return -0.62 + 0.32 * clamp((z - 0.5) / 2.3)


def skin(z, u, off=0.0):
    """A point on her side: u is 0 at the rail and 1 at the keel, off is how far out of the wood."""
    w, top, low = max(wide(z), 0.0), sheer(z), keel(z)
    a = u * np.pi / 2
    n = np.array(((top - low) * np.cos(a), -w * np.sin(a)))
    n = n / (np.hypot(*n) or 1.0)
    return np.array((w * np.cos(a) + n[0] * off, top - (top - low) * np.sin(a) + n[1] * off, z))


def stations(lod, a=-3.4, b=2.8):
    n = [44, 21, 10][lod]
    return a + (b - a) * np.linspace(0, 1, n) ** 0.85


# ---------------------------------------------------------------- tools

class Boat(Sculpt):
    def done(self, name, coarse=(0.014, 0.060)):
        slot = (np.vstack(self.K)[:, 0] * 255 / 16).astype(int)
        self.alpha = np.where(np.isin(slot, WOOD), 128, 0).astype(np.uint8)
        super().done(name, coarse)

    def strip(self, rows, slot, shade, pale=1.0, turn=False, both=True):
        """Quads between rows of points, to starboard, and the same again to port."""
        R = np.asarray(rows, float)
        m, n = R.shape[:2]
        s = np.broadcast_to(np.asarray(shade, float), (m, n)).ravel()
        p = np.broadcast_to(np.asarray(pale, float), (m, n)).ravel()
        T = grid((m, n), turn=turn)
        P = R.reshape(-1, 3)
        self.lay(P, T, slot, s, p)
        if both:
            self.lay(P * (-1, 1, 1), T[:, ::-1], slot, s, p)

    def bar(self, path, w, d, up, slot, shade=1.0, pale=1.0, bevel=0.3, ends=True, both=False):
        """A squared timber along a path, its edges knocked off. w goes across, d goes along `up`."""
        p = np.asarray(path, float)
        t = unit(np.gradient(p, axis=0)) if len(p) > 2 else np.repeat(unit(p[-1] - p[0])[None], len(p), 0)
        up = np.broadcast_to(np.asarray(up, float), p.shape)
        s = unit(np.cross(t, up))
        v = unit(np.cross(s, t))
        w, d = np.broadcast_to(w, (len(p),)) * 0.5, np.broadcast_to(d, (len(p),)) * 0.5
        b = bevel * np.minimum(w, d) if self.level < 2 else 0 * w
        c = [(w, -(d - b)), (w, d - b), (w - b, d), (-(w - b), d), (-w, d - b), (-w, -(d - b)), (-(w - b), -d), (w - b, -d)]
        if self.level == 2:
            c = [c[i] for i in (0, 1, 4, 5)]
        R = np.stack([p + s * np.asarray(x)[:, None] + v * np.asarray(y)[:, None] for x, y in c], 1)
        n, k = len(p), len(c)
        sh = np.broadcast_to(shade, (n,))
        for m in ((1, -1) if both else (1,)):
            for a in range(k):
                q = np.stack((R[:, a], R[:, (a + 1) % k]), 1).reshape(-1, 3) * (m, 1, 1)
                T = grid((n, 2))
                self.lay(q, T[:, ::-1] if m > 0 else T, slot, np.repeat(sh, 2), pale)
            if ends:
                for e, flip in ((0, False), (-1, True)):
                    T = np.array([(0, i, i + 1) for i in range(1, k - 1)])
                    self.lay(R[e] * (m, 1, 1), T if flip != (m > 0) else T[:, ::-1], slot, sh[e] * 0.9, pale)

    def tube(self, pts, r, k, slot, shade=1.0, pale=1.0, n=None, twist=0.0, ends=True):
        """Round, and bendy. With a twist it's rope."""
        line = np.asarray(pts, float) if n is None else bendy(pts, n)
        t, A, B = frames(line)
        rr = np.broadcast_to(np.asarray(r, float), (len(line),))
        a = np.arange(k) / k * TAU
        P = (line[:, None] + (A[:, None] * np.cos(a)[None, :, None] + B[:, None] * np.sin(a)[None, :, None]) * rr[:, None, None]).reshape(-1, 3)
        sh = np.repeat(np.broadcast_to(shade, (len(line),)), k)
        if twist and self.level == 0:
            s = np.concatenate(([0], np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))))
            sh = sh * (0.84 + 0.16 * np.sin(np.tile(a, len(line)) * 3 - np.repeat(s, k) * twist))
        pl = np.repeat(np.broadcast_to(pale, (len(line),)), k)
        self.lay(P, grid((len(line), k), shut=True), slot, sh, pl)
        if ends:
            for e, d, flip in ((0, -1, False), (len(line) - 1, 1, True)):
                C = np.vstack((P[e * k:e * k + k], line[e] + t[e] * d * rr[e] * 0.35))
                T = np.array([(i, (i + 1) % k, k) for i in range(k)])
                self.lay(C, T if flip else T[:, ::-1], slot, sh[e * k], pl[e * k])

    def lathe(self, prof, k, slot, shade=1.0, pale=1.0, at=(0, 0, 0), to=UP_, wob=None):
        """How far out and how high, from the bottom. `to` is which way's up."""
        k = max(int(k * [1, 0.5, 0.3][self.level]), 4)
        if self.level == 2 and len(prof) > 5:
            pick = np.unique(np.linspace(0, len(prof) - 1, 5).astype(int))
            prof = [prof[i] for i in pick]
            shade = np.asarray(shade)[pick] if np.ndim(shade) else shade
            pale = np.asarray(pale)[pick] if np.ndim(pale) else pale
        z = unit(np.asarray(to, float))
        x = unit(np.cross(z, (0, 0, 1.0) if abs(z[2]) < 0.9 else UP_))
        y = np.cross(z, x)
        a = np.arange(k) / k * TAU
        P = np.concatenate([(x[None] * np.cos(a)[:, None] + y[None] * np.sin(a)[:, None]) * r * (1.0 if wob is None else wob(a, q))[:, None] + z * q if wob is not None else (x[None] * np.cos(a)[:, None] + y[None] * np.sin(a)[:, None]) * r + z * q for r, q in prof]) + at
        rep = lambda v: np.repeat(v, k) if np.ndim(v) else v
        self.lay(P, grid((len(prof), k), shut=True), slot, rep(shade), rep(pale))

    def block(self, mid, size, slot, pale=1.0, bev=0.010, R=None, shade=0.96):
        slab(self, np.asarray(mid, float), size, slot, pale, bev if self.level == 0 else 0.0, skew=None if R is None else (lambda P: P @ np.asarray(R).T))

    def ring(self, at, big, small, to, slot, k=22, j=7, shade=1.0, pale=1.0):
        """Round a pole, or through something."""
        k, j = [(k, j), (k // 2, 5), (max(k // 4, 5), 3)][self.level]
        z = unit(np.asarray(to, float))
        x = unit(np.cross(z, (0, 0, 1.0) if abs(z[2]) < 0.9 else UP_))
        y = np.cross(z, x)
        a, b = np.meshgrid(np.arange(k) / k * TAU, np.arange(j) / j * TAU, indexing="ij")
        out = np.cos(a)[..., None] * x + np.sin(a)[..., None] * y
        P = (np.asarray(at, float) + out * (big + small * np.cos(b))[..., None] + z * (small * np.sin(b))[..., None]).reshape(-1, 3)
        i, m = np.meshgrid(np.arange(k), np.arange(j), indexing="ij")
        p, q, r, s = i * j + m, ((i + 1) % k) * j + m, ((i + 1) % k) * j + (m + 1) % j, i * j + (m + 1) % j
        T = np.concatenate((np.stack((p, q, r), -1).reshape(-1, 3), np.stack((p, r, s), -1).reshape(-1, 3)))
        self.lay(P, T, slot, shade, pale)

    def studs(self, at, n, r, slot=IRON, pale=1.1):
        """Heads of nails. Not worth it from any distance."""
        if self.level > 0:
            return
        at, n = np.asarray(at, float).reshape(-1, 3), unit(np.asarray(n, float).reshape(-1, 3))
        x = unit(np.cross(n, UP_ + 0.01))
        y = np.cross(n, x)
        a = np.arange(6) / 6 * TAU
        for p, z, x_, y_ in zip(at, n, x, y):
            P = np.vstack((p + (x_ * np.cos(a)[:, None] + y_ * np.sin(a)[:, None]) * r, [p + z * r * 0.55]))
            self.lay(P, [(i, (i + 1) % 6, 6) for i in range(6)], slot, 1.0, pale)

    def rope(self, pts, r, slot=ROPE, n=None, shade=1.0, pale=1.0, k=8, ends=True):
        line = np.asarray(pts, float) if n is None else bendy(pts, max(int(n * [1, 0.4, 0.2][self.level]), 3))
        self.tube(line, r, [k, 5, 3][self.level], slot, shade, pale, twist=2.6 / r / 3.0, ends=ends and self.level < 2)

    def wound(self, at, to, r, thick, turns, slot=ROPE, pale=1.0):
        """Rope, round and round something, laid close."""
        at, z = np.asarray(at, float), unit(np.asarray(to, float))
        if self.level > 0:
            L = turns * thick * 2
            self.lathe([(r, 0), (r + thick * 1.7, 0.0), (r + thick * 1.7, L), (r, L)], 20, slot, [0.7, 0.95, 0.95, 0.7], pale, at, z)
            return
        for i in range(turns):
            self.ring(at + z * thick * (2 * i + 1), r + thick * 0.9, thick * 1.02, z, slot, int(np.clip(r * 260, 8, 22)), 4 if thick < 0.0105 else 5, 0.96 - 0.10 * (i % 2), pale)


# ---------------------------------------------------------------- hull

EDGE = [0.0, 0.085, 0.167, 0.250, 0.333, 0.440, 0.550, 0.670, 0.800, 1.0]
LAP = 0.032


def hull():
    h = Boat()
    for h.level in range(3):
        lod = h.level
        zs = stations(lod)
        thin = np.array([clamp(wide(z) / 0.35) for z in zs])
        g = np.random.default_rng(4)
        for k in range(len(EDGE) - 1):
            slot = CREAM if k < 2 else PAINT if k < 4 else HULL
            a, b = EDGE[k], EDGE[k + 1]
            ts = [(0.0, 1.0), (0.16, 1.0), (0.55, 1.0), (1.0, 1.0)] if lod == 0 else [(0.0, 1), (1.0, 1)]
            deep = 1.0 - 0.34 * max(a - 0.33, 0) / 0.67
            tone = g.uniform(0.95, 1.05)
            wear = 1 + 0.02 * np.sin(zs * 2.3 + k * 2) + 0.015 * np.sin(zs * 7 + k)
            rows = [[skin(z, a + (b - a) * t, LAP * t * f) for t, _ in ts] for z, f in zip(zs, thin)]
            h.strip(rows, slot, [[deep * (0.60 if t == 0 else 0.90 if t < 0.2 else 1.0) for t, _ in ts]] * len(zs), (tone * wear)[:, None], turn=True)
            if k + 2 < len(EDGE) and lod < 2:
                h.strip([[r[-1], skin(z, b)] for r, z in zip(rows, zs)], slot, [[0.55, 0.30]] * len(zs), tone, turn=True)
            # Where two lengths of it meet, and what it's nailed on with.
            if lod == 0 and k < 6:
                for z0 in (-1.9 + 0.83 * ((k * 5) % 7) * 0.62, 0.55 + 0.83 * ((k * 3) % 5) * 0.55):
                    q = [[skin(z, a + (b - a) * t, LAP * t + 0.0025) for t in (0.10, 0.5, 0.97)] for z in (z0 - 0.004, z0 + 0.004)]
                    h.strip(q, slot, 0.45, 0.75, turn=True)
                at, n = [], []
                for z in np.arange(-2.72, 2.6, 0.42):
                    p, o = skin(z, a + (b - a) * 0.86, LAP * 0.86 + 0.001), skin(z, a + (b - a) * 0.86, 1.0)
                    for m in (1, -1):
                        at.append(p * (m, 1, 1))
                        n.append((o - p) * (m, 1, 1))
                h.studs(at, n, 0.0085, IRON, 0.9)
        far = [z for z in zs if wide(z) > 0.06]
        # A line of gold where the cream stops, and a good thick strake where the paint does.
        for u, r, slot, out in ((EDGE[2], 0.013, GOLD, LAP + 0.004), (EDGE[4], 0.030, TRIM, LAP + 0.006)):
            line = [z for z in zs if wide(z) > 0.02]
            slim = np.array([max(clamp(wide(z) / 0.5), 0.35) for z in line])
            path = np.array([skin(z, u - 0.006, LAP * clamp(wide(z) / 0.35) + out - LAP) for z in line])
            h.bar(path, r * 1.5 * slim, r * 2 * slim, UP_, slot, 1.0, 1.0, 0.6, both=True)
        # A rope all the way round, under the rail, for coming alongside a bit harder than you meant to.
        path = np.array([skin(z, 0.030, 0.034) for z in far] )
        for m in (1, -1):
            h.rope(path * (m, 1, 1) if lod else bendy(path * (m, 1, 1), 150), 0.030, TAR, None, 1.0, 1.95, 8)
        if lod < 2:
            for z in np.arange(-2.6, 2.7, 0.66):
                p, q = skin(z, 0.030, 0.034), skin(z + 0.05, 0.030, 0.034)
                for m in (1, -1):
                    h.wound(p * (m, 1, 1), (q - p) * (m, 1, 1), 0.026, 0.008, 3, ROPE, 1.0)
        backbone(h, zs)
        stern(h)
        # Straps for the shrouds, bolted through.
        for z in SHROUD_Z:
            for m in (1, -1):
                path = np.array([skin(z, u, LAP + 0.012) for u in (0.0, 0.05, 0.10, 0.16, 0.21)]) * (m, 1, 1)
                h.bar(path + (m * 0.012, 0, 0), 0.036, 0.012, (m, 0, 0), IRON, 1.0, 1.0, 0.4)
                h.studs([path[i] + (m * 0.020, 0, 0) for i in (2, 4)], [(m, 0, 0)] * 2, 0.014, IRON, 1.25)
    h.done("my_hull")


SHROUD_Z = (-0.02, -0.50, -1.0)


def backbone(h, zs):
    lod = h.level
    step = [1, 1, 1][lod]
    path = [(0.0, keel(2.82) - 0.03, 2.86)] + [(0.0, keel(z) - 0.035, z) for z in reversed(zs[1:-1:step])]
    path += [(0.0, sheer(-3.4) - 0.14, -3.45), (0.0, sheer(-3.4) + 0.05, -3.475), (0.0, sheer(-3.4) + 0.17, -3.46), (0.0, sheer(-3.4) + 0.25, -3.42)]
    path = np.array(path)
    n = len(path)
    lit = np.interp(path[:, 1], [-0.7, 0.2, 1.2], [0.55, 0.80, 1.0])
    h.bar(path, 0.115, np.linspace(0.14, 0.15, n), (1, 0, 0), DARK, lit, 1.0, 0.35)
    if lod == 2:
        return
    # What the seabird sits on: a bracket, with a curl to it, let into the stem.
    k = [16, 8][lod]
    knee = bendy([(0, 0.70, -2.98), (0, 0.83, -3.26), (0, 0.92, -3.52), (0, 0.99, -3.76), (0, 1.09, -3.91), (0, 1.17, -3.88), (0, 1.14, -3.80)], k + 6)
    h.bar(knee, 0.075, np.linspace(0.17, 0.045, len(knee)), (1, 0, 0), DARK, np.linspace(0.8, 1.0, len(knee)), 1.0, 0.4)
    for m in (1, -1):
        rib = bendy([(m * 0.040, 0.80, -3.20), (m * 0.038, 0.91, -3.48), (m * 0.034, 0.985, -3.74), (m * 0.026, 1.09, -3.905)], k)
        h.tube(rib, np.linspace(0.016, 0.010, k), [7, 5][lod], GOLD, 1.0)


def stern(h):
    """Planked across, with a frame round it, and a board that says what she is."""
    lod = h.level
    z = 2.80
    us = np.linspace(0, 1, [22, 11, 6][lod])
    edge = np.array([skin(z, u, LAP) for u in us])
    n = [8, 4, 2][lod]
    top, low = edge[0][1], edge[-1][1]
    ys = np.linspace(top - 0.01, low + 0.02, n + 1)
    half = lambda y: np.interp(-y, -edge[:, 1], edge[:, 0])
    for a, b in zip(ys[:-1], ys[1:]):
        cut = np.linspace(a, b, [4, 2, 2][lod])
        rows = [(np.array((-half(y), y, z + 0.030 - 0.010 * i / len(cut))), np.array((half(y), y, z + 0.030 - 0.010 * i / len(cut)))) for i, y in enumerate(cut)]
        lit = [[1.0]] + [[0.96]] * (len(cut) - 2) + [[0.62]]
        h.strip(rows, PAINT if a > 0.12 else HULL, lit, 1.0, turn=True, both=False)
    rim = edge + (0, 0, 0.035)
    h.bar(rim[::-1] * (0.985, 1, 1), 0.085, 0.070, (0, 0, 1), TRIM, 1.0, 1.0, 0.4, both=True)
    # Arched along the top.
    x = np.linspace(-edge[0][0], edge[0][0], [15, 9, 5][lod])
    lift = 0.10 * (1 - (x / x[-1]) ** 2)
    h.bar(np.stack((x, top + 0.005 + lift * 0.4, np.full(len(x), z + 0.035)), 1), 0.075, 0.10 + lift * 0.8, UP_, TRIM, 1.0, 1.0, 0.3)
    if lod == 2:
        h.block((0, 0.72, z + 0.060), (1.02, 0.20, 0.03), CREAM)
        return
    # The board: a cream one, with a gold bead round it and a curl either end.
    w, b = 0.50, 0.105
    k = [10, 5][lod]
    a = np.linspace(-np.pi / 2, np.pi / 2, k)
    out = np.concatenate((np.stack((w + np.cos(a) * b, 0.72 + np.sin(a) * b), 1), np.stack((-w - np.cos(a) * b, 0.72 - np.sin(a) * b), 1)))
    P = np.vstack((np.column_stack((out, np.full(len(out), z + 0.062))), [(0, 0.72, z + 0.066)]))
    m = len(out)
    h.lay(P, [(i, (i + 1) % m, m) for i in range(m)], CREAM, 0.98, 1.0)
    rim = np.column_stack((out, np.full(m, z + 0.052)))
    h.tube(np.vstack((rim, rim[:2])), 0.017, [7, 5][lod], GOLD, 1.0, ends=False)
    for s in (1, -1):
        c = np.linspace(0, 1, [18, 9][lod])
        curl = np.stack((s * (w + b + 0.085 - 0.075 * (1 - c * 0.8) * np.cos(c * 8.5)), 0.72 + 0.075 * (1 - c * 0.8) * np.sin(c * 8.5), np.full(len(c), z + 0.058)), 1)
        h.tube(curl, np.linspace(0.016, 0.008, len(c)), [6, 4][lod], GOLD, 1.0)
        h.studs([(s * 0.52, 0.72, z + 0.066)], [(0, 0, 1)], 0.016, GOLD, 1.0)


# ---------------------------------------------------------------- inside

def deck():
    h = Boat()
    for h.level in range(3):
        lod = h.level
        zs = [z for z in stations(lod) if z < 2.79 and wide(z) > 0.12]
        # Boards up the inside, with the ribs stood out from them.
        us = [0.0, 0.11, 0.22, 0.33, 0.46]
        for a, b in zip(us[:-1], us[1:]):
            if lod == 0:
                rows = [[skin(z, a + 0.004, -0.060), skin(z, a + 0.012, -0.070), skin(z, b - 0.012, -0.070), skin(z, b - 0.004, -0.060)] for z in zs]
                h.strip(rows, HULL, [[0.42, 0.74, 0.70, 0.36]] * len(zs), 1.35 + 0.05 * np.sin(a * 40))
            else:
                h.strip([[skin(z, a, -0.066), skin(z, b, -0.066)] for z in zs], HULL, 0.68, 1.35)
        if lod < 2:
            for z in np.arange(-2.7, 2.7, 0.42 if lod == 0 else 0.84):
                if 1.2 < z < 1.45 or wide(z) < 0.3:
                    continue
                rib = [skin(z, u, -0.088) for u in np.linspace(0.0, 0.42, [6, 3][lod])]
                h.bar(rib, 0.060, 0.045, (0, 0, 1), HULL, np.linspace(0.95, 0.66, len(rib)), 1.55, 0.35, both=True)
            h.bar([skin(z, 0.085, -0.105) for z in zs if z < 1.25], 0.030, 0.075, UP_, TRIM, 0.90, 0.95, 0.35, both=True)
        # Down in the bow, past the end of the deck, where it's dark.
        low = [z for z in zs if z < -1.9]
        h.strip([[skin(z, u, -0.030) for u in (0.40, 0.60, 0.80, 0.985)] for z in low], HULL, [[0.55, 0.36, 0.28, 0.25]] * len(low), 1.2)
        planks(h, FLOOR, -2.95, 1.30, 0.105, 7)
        planks(h, FLOOR + 0.30, 1.33, 2.76, 0.105, 11)
        step(h)
        hatch(h)
        # The back of the stern.
        w = skin(2.76, 0.0, -0.06)[0]
        h.strip([[(-w, sheer(2.77), 2.770), (w, sheer(2.77), 2.770)], [(-w * 0.97, 0.88, 2.770), (w * 0.97, 0.88, 2.770)]], HULL, [[0.85, 0.85], [0.5, 0.5]], 1.35, both=False)
    h.done("my_deck")


def inside(z, y):
    """How far out her side is, that high up. Under the bow there isn't any side."""
    top, low = sheer(z), keel(z)
    s = (top - y) / (top - low)
    return wide(z) * np.sqrt(max(1 - s * s, 0.0)) if s < 1 else 0.0


def planks(h, y, z0, z1, inset, seed):
    """Laid fore and aft, butted anyhow, nailed at the ends, and a board round the edge to finish it off."""
    lod = h.level
    g = np.random.default_rng(seed)
    edge = lambda z: inside(z, y - 0.02) - inset
    zs = np.linspace(z0, z1, [24, 12, 6][lod])
    zs = np.array([z for z in zs if edge(z) > 0.05])
    h.strip([[(edge(z), y - 0.020, z), (-edge(z), y - 0.020, z)] for z in zs], HOLE if lod == 0 else DECK, 0.75 if lod else 0.6, 1.0, turn=False, both=False)
    if lod == 2:
        return
    board = 0.150
    n = int(np.ceil(1.2 / board))
    for j in range(-n, n):
        x0, x1 = j * board + 0.004, (j + 1) * board - 0.004
        stops = [z0 - g.uniform(0, 1.0)]
        while stops[-1] < z1:
            stops.append(stops[-1] + (g.uniform(1.1, 1.9) if lod == 0 else 9.0))
        for a, b in zip(stops[:-1], stops[1:]):
            a, b = max(a + 0.003, z0), min(b - 0.003, z1)
            if b - a < 0.05:
                continue
            run = np.unique(np.concatenate(([a], zs[(zs > a) & (zs < b)], [b])))
            rows = []
            for z in run:
                e = edge(z) - 0.055
                p, q = np.clip((x0, x1), -e, e)
                if q - p > 0.010:
                    rows.append((p, q, z))
            if len(rows) < 2:
                continue
            tone, c = g.uniform(0.86, 1.10), 0.006
            if lod == 0:
                R = np.array([[(p, y - 0.016, z), (p, y - c, z), (p + c, y, z), (q - c, y, z), (q, y - c, z), (q, y - 0.016, z)] for p, q, z in rows])
                wall = np.array([[np.clip((edge(r[2]) - abs(x)) / 0.26, 0, 1) for x in (r[0], r[0], r[0], r[1], r[1], r[1])] for r in rows])
                h.strip(R, DECK, np.array([[0.35, 0.60, 1.0, 1.0, 0.60, 0.35]] * len(rows)) * (0.68 + 0.32 * wall), tone, turn=True, both=False)
                for z in (rows[0][2] + 0.045, rows[-1][2] - 0.045):
                    h.studs([((rows[0][0] + rows[0][1]) / 2 + s * 0.036, y + 0.0005, z) for s in (1, -1)], [UP_] * 2, 0.0075, HOLE, 1.4)
            else:
                R = np.array([[(p, y, z), (q, y, z)] for p, q, z in rows])
                h.strip(R, DECK, 0.95, tone, turn=True, both=False)
    ring = [[(edge(z) + 0.055, y + 0.010, z), (max(edge(z) - 0.090, 0.004), y + 0.010, z), (max(edge(z) - 0.098, 0.003), y - 0.012, z)] for z in zs]
    h.strip(ring, TRIM, [[0.50, 0.95, 0.5]] * len(zs), 0.95)


def step(h):
    """Up to the wheel: two treads, and lockers either side of them."""
    lod = h.level
    z, y0, y1 = 1.315, FLOOR - 0.02, FLOOR + 0.30
    w = skin(z, 0.14)[0] - 0.09
    h.block((0, (y0 + y1) / 2, z), (w * 2, y1 - y0, 0.03), HULL, 1.25, 0.004)
    h.bar([(-w - 0.02, y1 + 0.012, z - 0.028), (w + 0.02, y1 + 0.012, z - 0.028)], 0.105, 0.045, UP_, TRIM, 1.0, 1.0, 0.45)
    if lod < 2:
        for s in (1, -1):
            for x in (0.60, 0.92):
                x *= s
                h.block((x, 0.755, z - 0.024), (0.28, 0.225, 0.020), TRIM, 0.90, 0.006)
                h.block((x, 0.755, z - 0.034), (0.21, 0.155, 0.016), HULL, 1.5, 0.006)
                if lod == 0:
                    h.ring((x - s * 0.075, 0.755, z - 0.052), 0.017, 0.0045, (0, 0.2, 1), IRON, 12, 5, 1.0, 1.3)
    for y, zz in ((0.715, 1.20), (0.650, 1.03)):
        h.block((0, y - 0.022, zz), (0.72, 0.044, 0.19), TRIM, 1.05, 0.010)
        h.block((0, (y - 0.044 + FLOOR) / 2, zz + 0.03), (0.66, max(y - 0.044 - FLOOR + 0.01, 0.01), 0.12), DARK, 1.0, 0.002)


def hatch(h):
    """What the cargo goes on, and what's left of the light goes down."""
    lod = h.level
    z0, z1, x = -1.74, -0.94, 0.43
    y = FLOOR + 0.038
    h.block((0, FLOOR + 0.004, (z0 + z1) / 2), (x * 2, 0.012, z1 - z0), HOLE, 0.7, 0.001)
    for s in (1, -1):
        h.block((s * x, FLOOR + 0.020, (z0 + z1) / 2), (0.070, 0.060, z1 - z0 + 0.07), TRIM, 1.0, 0.010)
    for z in (z0, z1):
        h.block((0, FLOOR + 0.020, z), (x * 2 - 0.07, 0.060, 0.070), TRIM, 0.96, 0.010)
    if lod == 2:
        h.block((0, y - 0.012, (z0 + z1) / 2), (x * 2, 0.02, z1 - z0), DARK, 1.6, 0.001)
        return
    n, m = [(9, 8), (5, 4)][lod]
    for i in range(1, n):
        h.block((-x + 2 * x * i / n, y - 0.010, (z0 + z1) / 2), (0.030, 0.022, z1 - z0), TRIM, 0.86, 0.004)
    for i in range(1, m):
        h.block((0, y - 0.006, z0 + (z1 - z0) * i / m), (x * 2, 0.022, 0.030), TRIM, 0.94, 0.004)


# ---------------------------------------------------------------- rails

def rails():
    h = Boat()
    for h.level in range(3):
        lod = h.level
        zs = stations(lod)
        # The cap, all the way round.
        path = np.array([skin(z, 0.0) + (-0.030, 0.036, 0.02 if z > 2.79 else 0.0) for z in zs[::-1]])
        path[:, 0] = np.maximum(path[:, 0], 0.030)
        h.bar(path, 0.165, 0.070, UP_, TRIM, 1.0, 1.0, 0.65, both=True)
        w = wide(2.8) * 0.985
        if lod == 0:
            # Lengths of it scarfed together, and pegged.
            for z in (-1.75, 0.62):
                p = skin(z, 0.0) + (-0.030, 0.0725, 0)
                for m in (1, -1):
                    q = p * (m, 1, 1)
                    h.lay([q + (m * 0.070, 0, -0.075), q + (m * 0.070, 0, -0.063), q + (-m * 0.070, 0, 0.075), q + (-m * 0.070, 0, 0.063)], [(0, 1, 2), (0, 2, 3)] if m < 0 else [(0, 2, 1), (0, 3, 2)], HOLE, 0.9, 1.5)
                    h.studs([q + (m * 0.03, 0, 0.055), q + (-m * 0.03, 0, -0.055)], [UP_] * 2, 0.012, DARK, 1.5)
        # Pins in a rack either side of the mast, with the ropes that come down to them.
        if lod < 2:
            for m in (1, -1):
                z0, z1 = -0.92, -0.06
                line = np.array([skin(z, 0.075, -0.150) * (m, 1, 1) for z in np.linspace(z0, z1, 5)])
                h.bar(line, 0.080, 0.032, UP_, TRIM, 0.95, 0.95, 0.4)
                for i, z in enumerate(np.linspace(z0 + 0.12, z1 - 0.12, 4)):
                    p = skin(z, 0.075, -0.150) * (m, 1, 1)
                    h.lathe([(0.001, -0.115), (0.011, -0.110), (0.013, 0.0), (0.020, 0.018), (0.012, 0.030), (0.020, 0.070), (0.017, 0.105), (0.001, 0.120)], 10, DARK, 1.0, 1.7, p)
                    if i != 1 and lod == 0:
                        for c in range(4):
                            loop = [p + (-m * (0.020 + 0.006 * c), 0.03, -0.018), p + (-m * 0.034, -0.10 - 0.010 * c, -0.052 - 0.004 * c), p + (-m * 0.030, -0.200 - 0.012 * c, 0.0), p + (-m * 0.034, -0.10 - 0.010 * c, 0.052 + 0.004 * c), p + (-m * (0.020 + 0.006 * c), 0.03, 0.018)]
                            h.rope(loop, 0.0085, ROPE, 12, 0.96, 1.0 - 0.05 * (c % 2), 5)
                        h.wound(p + (0, 0.022, 0), UP_, 0.014, 0.0075, 3)
            for z in (-2.35, 1.05, 2.15):
                p = skin(z, 0.0) + (-0.030, 0.071, 0)
                for m in (1, -1):
                    cleat(h, p * (m, 1, 1), (0, 0, 1))
        # Turned, every one of them, and no two bought the same week.
        posts = [(m * (wide(z) - 0.05), z) for z in np.arange(1.52, 2.66, 0.225) for m in (1, -1)] + [(x, 2.755) for x in np.linspace(-0.68, 0.68, 7)]
        for x, z in posts:
            y, t = sheer(z) + 0.066, 0.385
            prof = [(0.036, 0.0), (0.036, 0.030), (0.026, 0.040), (0.034, 0.058), (0.021, 0.085), (0.024, 0.130), (0.044, 0.190), (0.047, 0.215), (0.036, 0.262), (0.021, 0.300), (0.031, 0.322), (0.024, 0.338), (0.034, 0.350), (0.034, t)]
            lit = [0.62, 0.80, 0.70, 0.95, 0.80, 0.90, 1.0, 1.0, 1.0, 0.88, 0.96, 0.80, 0.86, 0.70]
            if lod == 1:
                prof, lit = prof[::2] + prof[-1:], lit[::2] + lit[-1:]
            h.lathe(prof, 14, CREAM, lit, 1.0, (x, y, z))
        for x, z in ((wide(1.32) - 0.05, 1.32), (0.80, 2.755)):
            for m in (1, -1):
                y = sheer(z) + 0.04
                tall = 0.50 if z < 2 else 0.44
                h.block((m * x, y + tall / 2, z), (0.115, tall, 0.115), CREAM, 1.0, 0.012)
                if z < 2:
                    h.block((m * x, y + tall + 0.012, z), (0.150, 0.030, 0.150), CREAM, 0.96, 0.010)
                    h.lathe([(0.030, 0.0), (0.024, 0.015), (0.050, 0.040), (0.058, 0.068), (0.046, 0.098), (0.020, 0.114), (0.001, 0.118)], 16, GOLD, [0.6, 0.7, 0.95, 1, 1, 1, 1], 1.0, (m * x, y + tall + 0.026, z))
        side = [(wide(z) - 0.05, sheer(z) + 0.472, z) for z in np.linspace(1.36, 2.62, [8, 5, 3][lod])]
        bend = [(wide(2.8) - 0.055, sheer(2.74) + 0.474, 2.70), (wide(2.8) - 0.105, sheer(2.8) + 0.474, 2.745), (0.70, sheer(2.8) + 0.478, 2.757)]
        half = np.array(side + bend)
        path = np.vstack((half, [(0.0, sheer(2.8) + 0.488, 2.757)], half[::-1] * (-1, 1, 1)))
        h.bar(path, 0.105, 0.052, UP_, TRIM, 1.0, 1.0, 0.65)
        # Along the stern.
        h.bar([(x, sheer(2.8) + 0.036, 2.785) for x in np.linspace(-w, w, 5)], 0.13, 0.070, UP_, TRIM, 1.0, 1.0, 0.6)
    h.done("my_rails")


def cleat(h, p, along):
    p, d = np.asarray(p, float), unit(np.asarray(along, float))
    for s in (1, -1):
        h.bar([p + d * 0.032 * s, p + d * 0.032 * s + UP_ * 0.040], 0.022, 0.022, d, IRON, 0.8, 1.0, 0.3)
    h.bar([p - d * 0.115 + UP_ * 0.062, p - d * 0.055 + UP_ * 0.046, p + d * 0.055 + UP_ * 0.046, p + d * 0.115 + UP_ * 0.062], [0.013, 0.030, 0.030, 0.013], [0.013, 0.028, 0.028, 0.013], UP_, IRON, 1.0, 1.15, 0.6)


# ---------------------------------------------------------------- mast and rigging

MAST = -0.5
TOP = 0.62 + 6.62


def mast_r(y):
    return np.interp(y, [0.6, 7.3], [0.132, 0.070])


def rig():
    h = Boat()
    for h.level in range(3):
        lod = h.level
        at = (0, 0, MAST)
        ys = np.linspace(FLOOR - 0.02, TOP - 0.06, [22, 8, 3][lod])
        h.lathe([(mast_r(y), y) for y in ys], 22, DARK, np.interp(ys, [0.6, 0.8, 5.4, 5.6, 5.95, 6.1], [0.55, 0.95, 1.0, 0.7, 0.7, 1.0]), 1.0 + 0.05 * np.sin(ys * 5), at)
        # Where it goes through the deck, wedged, and tarred cloth over that.
        h.lathe([(0.250, FLOOR - 0.01), (0.250, FLOOR + 0.035), (0.235, FLOOR + 0.050), (0.150, FLOOR + 0.052)], 22, TRIM, [0.6, 0.95, 1.0, 0.7], 1.0, at)
        h.lathe([(0.185, FLOOR + 0.050), (0.176, FLOOR + 0.075), (0.150, FLOOR + 0.105), (mast_r(0.7) + 0.004, FLOOR + 0.150)], 22, TAR, [0.6, 0.9, 1.0, 0.8], 1.3, at)
        if lod < 2:
            h.wound((0, FLOOR + 0.128, MAST), UP_, mast_r(0.75) + 0.004, 0.010, 2)
        # Gold hoops, and a wrapping of rope where she was sprung once.
        for y in (1.82, 3.12, 4.42):
            r = mast_r(y)
            h.lathe([(r, y - 0.034), (r + 0.016, y - 0.030), (r + 0.021, y), (r + 0.016, y + 0.030), (r, y + 0.034)], 22, GOLD, [0.6, 0.9, 1, 1, 0.7], 1.0, at)
        h.wound((0, 2.28, MAST), UP_, mast_r(2.3), 0.012, 8)
        h.wound((0, 3.72, MAST), UP_, mast_r(3.7), 0.012, 6)
        # Halyards down the back of it, not quite straight.
        if lod < 2:
            for x, z, e in ((0.05, 0.13, 1.30), (-0.06, 0.12, 1.34)):
                h.rope([(x * 0.8, 5.70, MAST + 0.11), (x, 4.0, MAST + 0.145), (x * 1.3, 2.4, MAST + 0.165), (x * 1.6, e, MAST + 0.150)], 0.010, ROPE, 60, 0.95, 0.95, 6)
            cleat_up(h, (0.10, 1.32, MAST + 0.115))
            cleat_up(h, (-0.10, 1.32, MAST + 0.115))
        nest(h)
        h.lathe([(0.030, TOP - 0.07), (0.072, TOP - 0.05), (0.072, TOP - 0.03), (0.050, TOP - 0.02), (0.092, TOP + 0.02), (0.102, TOP + 0.06), (0.088, TOP + 0.10), (0.050, TOP + 0.128), (0.001, TOP + 0.135)], 20, GOLD, [0.6, 0.9, 1, 0.7, 0.95, 1, 1, 1, 1], 1.0, at)
        sprit(h)
        lamp_arm(h)
        helm(h)
        cathead(h)
    h.done("my_rig")


def cleat_up(h, p):
    p = np.asarray(p, float)
    h.block(p + (0, 0, 0.012), (0.024, 0.060, 0.035), DARK, 1.5, 0.004)
    h.bar([p + (0, -0.085, 0.052), p + (0, -0.03, 0.036), p + (0, 0.03, 0.036), p + (0, 0.085, 0.052)], [0.012, 0.026, 0.026, 0.012], [0.012, 0.024, 0.024, 0.012], (0, 0, 1), DARK, 1.0, 1.6, 0.5)
    if h.level == 0:
        for c in range(3):
            h.rope([p + (-0.020, 0.030, 0.045 + 0.010 * c), p + (0.022, -0.030, 0.050 + 0.010 * c), p + (0.0, -0.070, 0.030), p + (-0.022, -0.030, 0.050 + 0.010 * c), p + (0.020, 0.030, 0.045 + 0.010 * c), p + (0, 0.066, 0.030)], 0.0085, ROPE, 14, 1.0, 1.0, 5)
        h.rope([p + (0.01, -0.06, 0.05), p + (0.05, -0.22, 0.075), p + (0.0, -0.36, 0.07), p + (-0.05, -0.22, 0.075), p + (-0.01, -0.04, 0.06)], 0.0085, ROPE, 22, 0.95, 0.95, 5)


def nest(h):
    """A barrel with most of the top off, stood on a cross of timber. There's room for one, if they're keen."""
    lod = h.level
    y = 0.62 + 5.42
    n = [16, 8, 6][lod]
    at = np.array((0.0, y, MAST))
    for a in (0, np.pi / 2):
        d = np.array((np.cos(a), 0, np.sin(a)))
        h.bar([at - d * 0.44 + UP_ * -0.045, at + d * 0.44 + UP_ * -0.045], 0.070, 0.070, UP_, DARK, 0.85, 1.2, 0.3)
        if lod < 2:
            for s in (1, -1):
                h.bar(bendy([at + d * s * 0.36 + UP_ * -0.08, at + d * s * 0.25 + UP_ * -0.19, at + d * s * 0.11 + UP_ * -0.36], 6), 0.045, 0.050, np.cross(d, UP_), DARK, [1, 0.95, 0.9, 0.85, 0.8, 0.8], 1.2, 0.4)
    h.lathe([(0.001, 0.0), (0.42, 0.0)], n * 2, TRIM, [0.7, 0.5], 0.8, at - UP_ * 0.012, -UP_)
    h.lathe([(0.40, 0.055), (0.001, 0.055)], n * 2, PAINT, [0.45, 0.7], 1.0, at)
    if lod < 2:
        rnd = np.random.default_rng(5)
        for i in range(n):
            a0, a1 = (i + 0.03) / n * TAU, (i + 0.97) / n * TAU
            am = np.linspace(a0, a1, 3 if lod == 0 else 2)
            tone = rnd.uniform(0.9, 1.1)
            prof = [(0.405, -0.01), (0.430, 0.10), (0.455, 0.22), (0.482, 0.385)]
            rows = [[at + np.array((np.sin(a) * r, q, np.cos(a) * r)) for a in am] for r, q in prof]
            h.strip(rows, TRIM, [[0.70] * len(am), [0.95] * len(am), [1.0] * len(am), [1.0] * len(am)], tone, turn=False, both=False)
            rows = [[at + np.array((np.sin(a) * (r - 0.035), q, np.cos(a) * (r - 0.035))) for a in am] for r, q in prof]
            h.strip(rows, PAINT, [[0.40] * len(am), [0.60] * len(am), [0.75] * len(am), [0.90] * len(am)], tone, turn=True, both=False)
        for q, r in ((0.055, 0.424), (0.285, 0.470)):
            h.lathe([(r - 0.012, q - 0.022), (r + 0.006, q - 0.020), (r + 0.010, q + 0.020), (r - 0.010, q + 0.022)], 32, IRON, [0.6, 1, 1, 0.7], 1.1, at)
    else:
        h.lathe([(0.405, -0.01), (0.482, 0.385), (0.44, 0.385), (0.38, 0.06)], 20, TRIM, [0.75, 1, 0.9, 0.5], 1.0, at)
    h.ring(at + UP_ * 0.392, 0.464, 0.028, UP_, TRIM, 34, 8, 1.0, 1.05)


def sprit(h):
    lod = h.level
    a, b = np.array((0, 1.62, -3.0)), np.array((0, 2.1, -5.0))
    d = unit(b - a)
    L = np.linalg.norm(b - a)
    s = np.linspace(-0.45, L, [9, 5, 3][lod])
    h.lathe([(np.interp(q, [-0.45, L], [0.095, 0.050]), q) for q in s] + [(0.001, L + 0.01)], 18, DARK, 1.0, 1.0, a, d)
    q = a + d * 0.42
    if lod < 2:
        h.wound(q, d, 0.084, 0.013, 6)
        for m in (1, -1):
            h.rope([q + d * 0.08 + (m * 0.090, 0.0, 0), q + (m * 0.080, -0.13, 0.0), (m * 0.045, 1.34, -3.47)], 0.013, ROPE, 8, 0.9, 1.0, 6)
        h.wound(a + d * 1.62, d, 0.057, 0.010, 4)
    e = a + d * (L - 0.10)
    h.lathe([(0.048, 0.0), (0.078, 0.008), (0.084, 0.050), (0.078, 0.092), (0.048, 0.100)], 18, GOLD, [0.6, 0.9, 1, 1, 0.7], 1.0, e, d)
    # A chain down to the stem, to stop it going up in the air.
    end = np.array((0, 0.37, -2.74))
    n = [34, 12, 2][lod]
    line = np.array([e + (end - e) * t + UP_ * -0.10 * np.sin(t * np.pi) + (0, -0.06 * (1 - t), 0) for t in np.linspace(0, 1, n)])
    if lod == 0:
        t = unit(np.gradient(line, axis=0))
        for i, p in enumerate(line):
            link(h, p, t[i], i % 2)
    else:
        h.tube(line, 0.011, 4, IRON, 0.9, 1.0, ends=False)


def link(h, p, t, turn_):
    side = np.array((1.0, 0, 0)) if turn_ else unit(np.cross(t, (1.0, 0, 0)))
    a = np.arange(9) / 8 * TAU
    pts = p + t * np.sin(a)[:, None] * 0.052 + side * np.cos(a)[:, None] * 0.024
    h.tube(pts, 0.0075, 4, IRON, 0.95, 1.1, ends=False)


def lamp_arm(h):
    lod = h.level
    y = sheer(2.8)
    k = [8, 6, 4][lod]
    h.lathe([(0.060, 0.0), (0.060, 0.03), (0.040, 0.045), (0.033, 0.10), (0.029, 0.95), (0.036, 1.0), (0.030, 1.03), (0.001, 1.07)], k * 2, IRON, [0.6, 0.9, 0.8, 0.95, 1, 1, 1, 1], 1.0, (0, y + 0.02, 2.86))
    arm = bendy([(0, y + 0.90, 2.87), (0, y + 1.08, 2.95), (0, y + 1.17, 3.10), (0, y + 1.14, 3.24), (0, y + 1.04, 3.27), (0, y + 1.02, 3.20), (0, y + 1.07, 3.18)], [24, 11, 5][lod])
    h.tube(arm, np.linspace(0.022, 0.012, len(arm)), k, IRON, 1.0)
    if lod < 2:
        curl = bendy([(0, y + 0.62, 2.88), (0, y + 0.76, 3.00), (0, y + 0.93, 3.04), (0, y + 0.97, 2.96), (0, y + 0.90, 2.93), (0, y + 0.86, 2.97)], [18, 8][lod])
        h.tube(curl, np.linspace(0.016, 0.009, len(curl)), k, IRON, 1.0)
        h.ring((0, y + 1.085, 3.245), 0.030, 0.007, (1, 0, 0), IRON, 14, 5)


def helm(h):
    """What the wheel's fixed to, and a compass on the top of it that's mostly right."""
    lod = h.level
    y = FLOOR + 0.30
    c = (0, 0, 1.64)
    h.block((0, y + 0.030, 1.64), (0.34, 0.060, 0.30), TRIM, 0.95, 0.014)
    h.block((0, y + 0.080, 1.64), (0.26, 0.050, 0.23), DARK, 1.2, 0.012)
    prof = [(0.105, 0.10), (0.105, 0.125), (0.075, 0.150), (0.088, 0.185), (0.066, 0.235), (0.066, 0.380), (0.094, 0.470), (0.098, 0.520), (0.075, 0.590), (0.066, 0.640), (0.088, 0.665), (0.088, 0.690)]
    lit = [0.6, 0.85, 0.75, 0.95, 0.85, 0.95, 1, 1, 1, 0.85, 0.95, 0.9]
    if lod == 1:
        prof, lit = prof[::2] + prof[-1:], lit[::2] + lit[-1:]
    h.lathe([(r, q + y) for r, q in prof], 20, DARK, lit, 1.25, c)
    h.lathe([(0.112, y + 0.105), (0.118, y + 0.115), (0.112, y + 0.127)], 20, GOLD, 1.0, 1.0, c)
    # A head for the axle to go through, a drum behind it with the ropes to the rudder on, and the two of them going down.
    top = 0.62 + 1.15
    h.block((0, top, 1.645), (0.190, 0.235, 0.110), DARK, 1.2, 0.016)
    h.lathe([(0.030, -0.10), (0.030, 0.36)], 12, IRON, 0.9, 1.0, (0, top, 1.52), (0, 0, 1))
    h.lathe([(0.105, 0.0), (0.105, 0.018), (0.070, 0.022), (0.070, 0.128), (0.105, 0.132), (0.105, 0.150), (0.001, 0.150)], 20, TRIM, [0.7, 0.95, 0.6, 0.6, 0.95, 1, 1], 1.0, (0, top, 1.705), (0, 0, 1))
    h.wound((0, top, 1.729), (0, 0, 1), 0.070, 0.0085, 6)
    if lod < 2:
        for m in (1, -1):
            h.rope([(m * 0.080, top, 1.76 + m * 0.02), (m * 0.115, y + 0.40, 1.80), (m * 0.150, y + 0.02, 1.86)], 0.0095, ROPE, 14, 0.95, 1.0, 6)
            h.lathe([(0.045, 0), (0.045, 0.012), (0.020, 0.014)], 12, GOLD, 1.0, 1.0, (m * 0.150, y, 1.86))
    b = top + 0.118
    h.lathe([(0.070, 0.0), (0.076, 0.012), (0.100, 0.020), (0.106, 0.034), (0.106, 0.072)], 24, TRIM, [0.6, 0.85, 0.9, 1, 0.95], 0.90, (0, b, 1.645))
    h.lathe([(0.106, 0.070), (0.115, 0.073), (0.115, 0.088), (0.107, 0.096), (0.098, 0.096), (0.096, 0.080)], 24, GOLD, [0.7, 1, 1, 1, 0.9, 0.5], 1.0, (0, b, 1.645))
    h.lathe([(0.098, 0.080), (0.001, 0.080)], 22, CREAM, 0.95, 1.05, (0, b, 1.645))
    if lod == 0:
        for i in range(8):
            a = i / 8 * TAU
            L = 0.082 if i % 2 == 0 else 0.050
            d, e = np.array((np.sin(a), 0, np.cos(a))), np.array((np.cos(a), 0, -np.sin(a)))
            m = np.array((0, b + 0.0815, 1.645))
            h.lay([m, m + d * L * 0.3 + e * 0.012, m + d * L, m + d * L * 0.3 - e * 0.012], [(0, 1, 2), (0, 2, 3)], RED if i == 0 else HOLE, 1.0, 1.4)


def cathead(h):
    """What the anchor hangs off."""
    z = -2.0
    x, y = wide(z), sheer(z)
    h.bar([(x - 0.42, y + 0.080, z), (x + 0.02, y + 0.105, z), (x + 0.36, y + 0.135, z)], 0.110, 0.110, UP_, DARK, [0.9, 1, 1], 1.25, 0.3)
    h.lathe([(0.062, 0.0), (0.066, 0.012), (0.050, 0.024), (0.001, 0.030)], 16, GOLD, [0.7, 1, 1, 1], 1.0, (x + 0.36, y + 0.135, z), (1, 0.088, 0))
    if h.level < 2:
        for q in (-0.10, 0.12):
            h.ring((x + q, y + 0.108 + q * 0.07, z), 0.074, 0.011, (1, 0.08, 0), IRON, 16, 5)
        h.wound((x + 0.20, y + 0.121, z), (1, 0.088, 0), 0.066, 0.011, 3)


def shrouds():
    h = Boat()
    for h.level in range(3):
        lod = h.level
        top = np.array((0, 0.62 + 5.32, MAST))
        for m in (1.0, -1.0):
            feet = [skin(z, 0.0, 0.045) * (m, 1, 1) + UP_ * 0.075 for z in SHROUD_Z]
            heads = [top + (m * 0.10, 0, (z - MAST) * 0.10) for z in SHROUD_Z]
            for f, t in zip(feet, heads):
                d = unit(t - f)
                a, b = f + d * 0.05, f + d * 0.36
                if lod < 2:
                    out = unit(np.cross(d, (0, 0, 1.0))) * m
                    for q in (a, b):
                        h.lathe([(0.030, -0.021), (0.050, -0.014), (0.052, 0.0), (0.050, 0.014), (0.030, 0.021), (0.001, 0.022)], 14, DARK, [0.7, 0.9, 0.8, 1, 1, 1], 1.4, q, out)
                        h.lathe([(0.001, -0.022), (0.030, -0.021)], 14, DARK, 0.8, 1.4, q, out)
                    if lod == 0:
                        for x in (-0.026, 0.0, 0.026):
                            for s in (1, -1):
                                e = np.array((0, 0, x)) + out * 0.018 * s
                                h.tube([a + e, b + e * (0.9, 1, 0.9)], 0.0062, 4, ROPE, 0.95, 1.05, ends=False)
                    h.wound(b + d * 0.055, d, 0.012, 0.0075, 5, ROPE)
                h.tube([b + d * 0.02, (b + t) / 2, t], [0.0175, 0.017, 0.016][lod], [7, 5, 3][lod], TAR, 1.0, 1.15, ends=False)
            # Something to put your feet on. They sag a bit in the middle, where the feet go.
            step_ = [0.33, 0.33, 0.99][lod]
            if lod < 2:
                for y in np.arange(1.62, 5.5, step_):
                    run = []
                    for f, t in zip(feet, heads):
                        k = (y - f[1]) / (t[1] - f[1])
                        run.append(f + (t - f) * k + (m * 0.004, 0, 0))
                    line = [run[0], (run[0] + run[1]) / 2 - UP_ * 0.016, run[1], (run[1] + run[2]) / 2 - UP_ * 0.016, run[2]]
                    h.rope(line, 0.0095, ROPE, [13, 5][lod] if lod == 0 else 13, 0.95, 0.90, 5)
                    if lod == 0:
                        for r in run:
                            h.ring(r, 0.019, 0.0085, UP_, ROPE, 7, 3, 0.9, 0.95)
        # Forward to the sprit, and aft either side of the wheel.
        head = np.array((0, 0.62 + 6.45, MAST))
        ends = [np.array((0, 2.13, -4.90)), np.array((0.93, sheer(2.35) + 0.10, 2.35)), np.array((-0.93, sheer(2.35) + 0.10, 2.35))]
        for e in ends:
            d = unit(e - head)
            stop = e - d * 0.24
            h.tube(np.linspace(head, stop, 3), [0.0165, 0.016, 0.015][lod], [7, 5, 3][lod], TAR, 1.0, 1.15, ends=False)
            if lod < 2:
                out = unit(np.cross(d, (1.0, 0, 0)) if abs(e[0]) < 0.1 else np.cross(d, (0, 0, 1.0)))
                for q in (stop, e - d * 0.05):
                    pulley(h, q, d, out)
                h.tube([stop, e - d * 0.05], 0.013, 5, ROPE, 0.9, 1.0, ends=False)
                h.wound(stop - d * 0.16, d, 0.012, 0.0075, 5)
        if lod < 2:
            h.wound(top - UP_ * 0.07, UP_, mast_r(5.9), 0.014, 5, TAR, 1.3)
            h.wound(head - UP_ * 0.03, UP_, mast_r(7.0), 0.013, 3, TAR, 1.3)
    h.done("my_shrouds", (0.012, 0.060))


def pulley(h, p, d, out):
    R = np.stack((np.cross(d, out), d, out), 1)
    k = [12, 6, 4][h.level]
    a = np.arange(k) / k * TAU
    prof = [(0.70, -0.026), (1.0, -0.017), (1.0, 0.017), (0.70, 0.026)]
    P = np.concatenate([np.stack((np.cos(a) * 0.036 * r, np.sin(a) * 0.056 * r, np.full(k, q)), 1) for r, q in prof] + [[(0, 0, -0.027), (0, 0, 0.027)]])
    T = np.vstack((grid((4, k), shut=True), [(4 * k, (i + 1) % k, i) for i in range(k)], [(4 * k + 1, 3 * k + i, 3 * k + (i + 1) % k) for i in range(k)]))
    h.lay(P @ R.T + p, T, TRIM, 0.98, 0.92)
    if h.level == 0:
        h.studs([p + out * 0.026, p - out * 0.026], [out, -out], 0.010, IRON, 1.2)


# ---------------------------------------------------------------- what moves

def yard():
    """Nought's where it's slung. The cloth hangs from here down, so nothing that isn't on the yard goes below it."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        s = np.linspace(-1, 1, [21, 9, 5][lod])
        h.lathe([(0.082 - 0.032 * abs(q) ** 1.5, q * 2.12) for q in s], 18, DARK, 1.0, 1.0 + 0.04 * np.sin(s * 9), (0, 0, 0), (1, 0, 0))
        for m in (1, -1):
            e = np.array((m * 2.10, 0, 0))
            h.lathe([(0.046, 0.0), (0.060, 0.010), (0.046, 0.024), (0.066, 0.048), (0.076, 0.080), (0.064, 0.112), (0.034, 0.132), (0.001, 0.138)], 18, GOLD, [0.6, 1, 0.7, 0.95, 1, 1, 1, 1], 1.0, e, (m, 0, 0))
            x = m * 1.18
            r = 0.082 - 0.032 * abs(x / 2.12) ** 1.5
            h.lathe([(r, -0.026), (r + 0.010, -0.024), (r + 0.010, 0.024), (r, 0.026)], 18, IRON, [0.6, 1, 1, 0.7], 1.0, (x, 0, 0), (1, 0, 0))
            if lod < 2:
                # A rope to stand on, out along it, and one up to the masthead to hold the end up.
                h.rope([(m * 0.10, -0.06, 0.07), (m * 0.55, -0.40, 0.10), (m * 1.15, -0.44, 0.10), (m * 1.70, -0.30, 0.08), (m * 2.02, -0.04, 0.05)], 0.0105, TAR, 40, 1.0, 1.2, 6)
                for x, y in ((0.60, -0.40), (1.35, -0.42)):
                    h.rope([(m * x, -0.02, 0.07), (m * x, y, 0.10)], 0.008, TAR, 4, 1.0, 1.2, 5)
        if lod < 2:
            h.wound((-0.115, 0, 0), (1, 0, 0), 0.083, 0.014, 8)
            for i in range(13):
                x = -1.86 + 3.72 * i / 12
                r = 0.082 - 0.032 * abs(x / 2.12) ** 1.5
                h.ring((x, -0.012, 0), r + 0.014, 0.0095, (1, 0, 0.15 * (-1) ** i), ROPE, 16, 5, 1.0, 1.05)
                if lod == 0:
                    h.rope([(x, r + 0.005, -0.02), (x + 0.03, r - 0.035, -r - 0.02), (x + 0.02, -r - 0.05, -r - 0.012)], 0.0065, ROPE, 6, 1.0, 1.05, 4)
    h.done("my_yard")


def furl():
    """And what's hung from it when the cloth's been put away: rolled up, not very well, and tied on."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        n, k = [(78, 26), (26, 12), (8, 6)][lod]
        x = np.linspace(-1.90, 1.90, n)
        a = np.arange(k) / k * TAU
        ties = np.linspace(-1.60, 1.60, 9)
        nip = np.min(np.abs(x[:, None] - ties[None]), 1)
        fat = (0.120 + 0.040 * (1 - (x / 1.9) ** 2)) * (0.74 + 0.26 * np.clip(nip / 0.14, 0, 1) ** 0.6) * np.clip((1.93 - abs(x)) / 0.12, 0.25, 1) ** 0.5
        P, S = [], []
        for q, r in zip(x, fat):
            fold = 1 + (0.055 * np.sin(a * 5 + q * 3.1) + 0.045 * np.sin(a * 9 - q * 4.3 + 1.0)) * (lod < 2) + 0.03 * np.sin(q * 11)
            P.append(np.stack((np.full(k, q), -0.10 - r * 0.55 + np.cos(a) * r * fold, np.sin(a) * r * 0.92 * fold), 1))
            S.append(0.80 + 0.20 * np.clip(np.sin(a * 5 + q * 3.1) + 0.6, 0, 1) - 0.10 * (np.cos(a) > 0.6))
        P = np.array(P)
        h.lay(P.reshape(-1, 3), grid((n, k), shut=True), CREAM, np.concatenate(S), 1.0)
        for e, flip in ((0, True), (n - 1, False)):
            T = np.array([(i, (i + 1) % k, k) for i in range(k)])
            h.lay(np.vstack((P[e], P[e].mean(0))), T[:, ::-1] if flip else T, CREAM, 0.8, 0.95)
        if lod < 2:
            for i, q in enumerate(ties):
                r = np.interp(q, x, fat)
                b = np.linspace(0, TAU, [17, 9][lod])
                for d in (-0.011, 0.011) if lod == 0 else (0.0,):
                    loop = np.stack((np.full(len(b), q + d), -0.045 - r * 0.50 + np.cos(b) * (r + 0.062), np.sin(b) * (r * 0.95 + 0.012)), 1)
                    h.tube(loop, 0.0095, [5, 4][lod], ROPE, 0.98, 1.0, ends=False)
                if lod == 0:
                    y = -0.045 - r * 1.5 - 0.060
                    h.rope([(q, y + 0.004, 0.0), (q + 0.02, y - 0.05, 0.015), (q + 0.012 * (-1) ** i, y - 0.115, 0.01)], 0.008, ROPE, 6, 1.0, 1.0, 5)
    h.done("my_furl")


def wheel():
    """Eight spokes. The one with the string on it's at the top when you're going straight. It says here."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        k = [48, 20, 10][lod]
        # The rim: two layers of it, with the joints not in the same place, and a brass band let in.
        sect = [(0.385, -0.026), (0.385, 0.026), (0.400, 0.036), (0.450, 0.036), (0.466, 0.024), (0.466, -0.024), (0.450, -0.036), (0.400, -0.036)] if lod < 2 else [(0.385, -0.036), (0.385, 0.036), (0.466, 0.036), (0.466, -0.036)]
        a = np.arange(k) / k * TAU
        j = len(sect)
        for q in range(j):
            (r0, z0), (r1, z1) = sect[q], sect[(q + 1) % j]
            P = np.concatenate([np.stack((np.sin(a) * r, np.cos(a) * r, np.full(k, z)), 1) for r, z in ((r0, z0), (r1, z1))])
            h.lay(P, grid((2, k), shut=True), TRIM, 0.72 if q == 0 else 1.0, np.tile(1.0 + 0.07 * np.sin(np.floor(a / TAU * 8 + 0.5 * (q > 3)) * 2.4), 2))
        if lod < 2:
            for z, t in ((0.0362, 1), (-0.0362, -1)):
                P = np.concatenate([np.stack((np.sin(a) * r, np.cos(a) * r, np.full(k, z + t * 0.0014)), 1) for r in (0.418, 0.432)])
                h.lay(P, grid((2, k), shut=True, turn=t < 0), GOLD, 1.0, 1.0)
        for i in range(8):
            b = i / 8 * TAU
            d = np.array((np.sin(b), np.cos(b), 0))
            prof = [(0.027, 0.080), (0.030, 0.110), (0.021, 0.135), (0.027, 0.165), (0.018, 0.200), (0.030, 0.270), (0.026, 0.330), (0.018, 0.355), (0.028, 0.380)]
            h.lathe(prof if lod < 2 else [(0.024, 0.08), (0.024, 0.39)], 12, DARK, [0.7, 0.95, 0.8, 1, 0.9, 1, 1, 0.8, 0.7] if lod < 2 else 0.95, 1.3, (0, 0, 0), d)
            prof = [(0.024, 0.460), (0.020, 0.480), (0.028, 0.500), (0.033, 0.545), (0.031, 0.595), (0.025, 0.622), (0.030, 0.640), (0.022, 0.662), (0.001, 0.668)]
            h.lathe(prof if lod < 2 else [(0.030, 0.46), (0.030, 0.66), (0.001, 0.668)], 14, TRIM, [0.6, 0.8, 0.95, 1, 1, 0.9, 1, 1, 1] if lod < 2 else 1.0, 1.05, (0, 0, 0), d)
            if lod == 0:
                h.studs([d * 0.408 + (0, 0, 0.0365), d * 0.442 + (0, 0, 0.0365), d * 0.408 - (0, 0, 0.0365), d * 0.442 - (0, 0, 0.0365)], [(0, 0, 1)] * 2 + [(0, 0, -1)] * 2, 0.0085, DARK, 1.4)
        h.wound((0, 0.505, 0), (0, 1, 0), 0.031, 0.0085, 5, RED)
        for z, t in ((-0.052, 1), (0.052, -1)):
            h.lathe([(0.108, 0.0), (0.108, 0.016), (0.088, 0.022), (0.088, 0.030)], 24, TRIM, [0.7, 1, 0.8, 0.7], 0.95, (0, 0, -z), (0, 0, -t))
            h.lathe([(0.086, 0.0), (0.090, 0.010), (0.070, 0.022), (0.040, 0.026), (0.036, 0.042), (0.018, 0.052), (0.001, 0.054)], 24, GOLD, [0.7, 1, 1, 0.8, 1, 1, 1], 1.0, (0, 0, -z - t * 0.012), (0, 0, -t))
        h.lathe([(0.094, -0.056), (0.094, 0.056)], 24, DARK, 0.7, 1.2, (0, 0, 0), (0, 0, 1))
    h.done("my_wheel", (0.016, 0.050))


def rudder():
    """Nought's the hinge. Three boards, three straps, and the tiller head."""
    h = Boat()
    out = lambda y: np.interp(y, [-0.72, -0.62, -0.25, 0.12, 0.42, 0.62, 0.90], [0.30, 0.62, 0.66, 0.50, 0.27, 0.17, 0.15])
    for h.level in range(3):
        lod = h.level
        ys = np.linspace(-0.70, 0.90, [18, 8, 4][lod])
        low = lambda y: np.interp(y, [-0.72, -0.60], [0.10, 0.0])
        cuts = [0.0, 0.36, 0.70, 1.0] if lod == 0 else [0.0, 1.0]
        for i, (a, b) in enumerate(zip(cuts[:-1], cuts[1:])):
            t0, t1 = 0.052 - 0.018 * a, 0.052 - 0.018 * b
            for m in (1, -1):
                c = 0.007 if lod == 0 else 0.0
                rows = [[(m * (t0 - c * 1.2), y, 0.06 + low(y) + (out(y) - low(y)) * a + 0.0015), (m * t0, y, 0.06 + low(y) + (out(y) - low(y)) * a + c), (m * t1, y, 0.06 + low(y) + (out(y) - low(y)) * b - c), (m * (t1 - c * 1.2), y, 0.06 + low(y) + (out(y) - low(y)) * b - 0.0015)] for y in ys]
                h.strip(rows, HULL, np.array([[0.5, 0.95, 0.95, 0.5]]) * np.interp(ys, [-0.7, 0.4], [0.65, 1.0])[:, None], 1.0 + 0.08 * (i - 1), turn=m > 0, both=False)
        t = 0.034
        edge = [(0, y, 0.06 + out(y) - 0.003) for y in ys]
        h.strip([[(t, p[1], p[2]), (-t, p[1], p[2])] for p in edge], HULL, 0.85, 1.05, turn=True, both=False)
        h.strip([[(t, ys[0], 0.06 + q), (-t, ys[0], 0.06 + q)] for q in np.linspace(low(ys[0]), out(ys[0]), 4)], HULL, 0.5, 1.0, turn=False, both=False)
        for y, L in ((0.45, 0.24), (-0.05, 0.50), (-0.45, 0.56)):
            for m in (1, -1):
                h.bar([(m * 0.054, y, -0.04), (m * 0.054, y, 0.10), (m * 0.044, y, 0.06 + L)], 0.052, 0.012, (m, 0, 0), IRON, 1.0, 1.0, 0.4)
                h.studs([(m * 0.062, y, 0.09), (m * (0.062 - 0.006 * L / 0.5), y, 0.06 + L * 0.55), (m * 0.052, y, 0.03 + L)], [(m, 0, 0)] * 3, 0.014, IRON, 1.25)
            h.lathe([(0.034, y - 0.045), (0.038, y - 0.035), (0.038, y + 0.035), (0.034, y + 0.045), (0.001, y + 0.046)], 14, IRON, [0.6, 0.9, 1, 1, 1], 1.0, (0, 0, -0.012))
        h.lathe([(0.075, 0.0), (0.082, 0.012), (0.082, 0.050), (0.070, 0.062), (0.001, 0.066)], 16, GOLD, [0.6, 1, 1, 1, 1], 1.0, (0, 0.88, 0.125))
    h.done("my_rudder")


def anchor():
    """Hung by the ring, so the ring's at the top."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        n = [9, 5, 3][lod]
        y = np.linspace(-0.50, 0.58, n)
        h.bar(np.stack((0 * y, y, 0 * y), 1), np.linspace(0.105, 0.070, n), np.linspace(0.095, 0.062, n), (0, 0, 1), IRON, np.linspace(0.85, 1.0, n), 1.0, 0.45)
        for s in (1, -1):
            m = [12, 6, 4][lod]
            b = np.linspace(0, 1, m)
            arm = np.stack((s * (0.44 * np.sin(b * 1.22)), -0.50 + 0.30 * (1 - np.cos(b * 1.32)) + 0.03 * b, 0 * b), 1)
            h.bar(arm, np.linspace(0.100, 0.046, m), np.linspace(0.115, 0.050, m), (0, 0, 1), IRON, 0.95, 1.0, 0.45)
            tip, d = arm[-1], unit(arm[-1] - arm[-3])
            nrm = np.array((-d[1] * s, d[0] * s, 0)) * s
            nrm = nrm if nrm[1] > 0 else -nrm
            z = np.array((0, 0, 1.0))
            pts = np.array([tip + d * 0.115, tip + d * 0.020 + z * 0.062, tip - d * 0.115 + z * 0.100, tip - d * 0.140, tip - d * 0.115 - z * 0.100, tip + d * 0.020 - z * 0.062])
            for up, turn_ in ((nrm * 0.030, False), (nrm * 0.012, True)):
                T = np.array([(0, 1, 5), (1, 2, 3), (1, 3, 5), (3, 4, 5)])
                f = np.cross(pts[1] - pts[0], pts[5] - pts[0]) @ nrm
                T = T if (f > 0) != turn_ else T[:, ::-1]
                h.lay(pts + up, T, IRON, 1.0 if not turn_ else 0.7, 1.08)
            e = np.vstack((pts, pts[:1]))
            R = np.stack((e + nrm * 0.030, e + nrm * 0.012), 1)
            c = np.cross(R[0, 1] - R[0, 0], R[1, 0] - R[0, 0]) @ (pts[0] - pts.mean(0))
            h.strip(R, IRON, 0.85, 1.0, turn=c > 0, both=False)
        # The stock's wood, in two halves, with hoops to stop it being four.
        x = np.linspace(-0.40, 0.40, [9, 5, 3][lod])
        h.bar(np.stack((x, np.full(len(x), 0.43), 0 * x), 1), 0.105 - 0.050 * (abs(x) / 0.4) ** 1.4, 0.115 - 0.055 * (abs(x) / 0.4) ** 1.4, UP_, TRIM, 1.0, 0.9, 0.4)
        if lod < 2:
            for q in (-0.27, -0.13, 0.13, 0.27):
                r = 0.060 - 0.027 * (abs(q) / 0.4) ** 1.4
                h.bar([(q - 0.016, 0.43, 0), (q + 0.016, 0.43, 0)], r * 2 + 0.010, r * 2.1 + 0.012, UP_, IRON, 1.0, 1.1, 0.3)
        h.ring((0, 0.655, 0), 0.090, 0.020, (0, 0, 1), IRON, 24, 8, 1.0, 1.1)
        if lod < 2:
            h.wound((-0.055, 0.728, 0), unit(np.array((1.0, 0.30, 0))), 0.021, 0.014, 4)
    h.done("my_anchor")


def cable():
    """Out through the bow, over the side, and down. The rest of it's the sea's business."""
    h = Boat()
    z = -2.32
    x = wide(z)
    pts = [(x - 0.14, sheer(z) + 0.110, z + 0.06), (x + 0.015, sheer(z) + 0.115, z - 0.01), (x + 0.085, sheer(z) - 0.02, z - 0.06), (x + 0.14, 0.55, z - 0.30), (x + 0.20, 0.0, z - 0.78), (x + 0.26, -0.80, z - 1.55), (x + 0.32, -1.9, z - 2.7)]
    for h.level in range(3):
        h.rope(pts, [0.027, 0.026, 0.026][h.level], ROPE, 110, 1.0, 0.95, 8)
        if h.level < 2:
            h.wound((x - 0.02, sheer(z) + 0.060, z), UP_, 0.022, 0.010, 1, TAR, 1.2)
    h.done("my_cable")


def oar():
    """Along z, blade forward, laid flat."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        n = [14, 7, 4][lod]
        q = np.linspace(-1.05, 1.32, n)
        r = np.interp(q, [-1.05, -0.8, 0.9, 1.12, 1.14, 1.32], [0.026, 0.034, 0.038, 0.034, 0.024, 0.026])
        h.lathe(list(zip(r, q)) + [(0.001, 1.325)], 12, TRIM, 1.0, 1.08, (0, 0, 0), (0, 0, 1))
        h.lathe([(0.039, 0.42), (0.044, 0.43), (0.044, 0.68), (0.039, 0.69)], 12, HIDE, [0.7, 1, 1, 0.7], 1.0, (0, 0, 0), (0, 0, 1))
        if lod < 2:
            h.wound((0, 0, 0.695), (0, 0, 1), 0.038, 0.010, 2)
        m = [14, 7, 4][lod]
        z = np.linspace(-1.75, -0.92, m)
        half = np.interp(z, [-1.75, -1.70, -1.45, -1.15, -0.92], [0.060, 0.082, 0.085, 0.060, 0.030])
        t = np.interp(z, [-1.75, -1.3, -0.92], [0.007, 0.013, 0.024])
        cup = 0.016 * np.interp(z, [-1.75, -1.4, -0.92], [1.0, 0.7, 0.0])
        for s in (1, -1):
            rows = [[(-w, c + s * 0.003, a), (-w * 0.5, s * k_ * 0.8 + c * 0.3, a), (0, s * k_, a), (w * 0.5, s * k_ * 0.8 + c * 0.3, a), (w, c + s * 0.003, a)] for a, w, k_, c in zip(z, half, t, cup)]
            h.strip(rows, TRIM, [[0.9, 1, 1, 1, 0.9]] * m, 1.05, turn=s < 0, both=False)
        band = [(-0.083, 0.010, -1.66), (0.0, 0.0125, -1.66), (0.083, 0.010, -1.66)]
        if lod < 2:
            h.strip([[np.array(p) + (0, 0.003, 0), np.array(p) + (0, 0.003, 0.075)] for p in band], PAINT, 1.0, 1.0, turn=False, both=False)
    h.done("my_oar")


def coil():
    """A rope put down by somebody tidy. Nought's the floor."""
    h = Boat()
    for h.level in range(3):
        lod = h.level
        r = 0.026
        if lod == 2:
            h.lathe([(0.30, 0.0), (0.315, 0.03), (0.29, 0.06), (0.27, 0.10), (0.20, 0.10), (0.15, 0.05)], 34, ROPE, [0.6, 0.9, 1, 1, 0.8, 0.5], 1.0)
            continue
        n = [22, 11][lod]
        pts = []
        for layer, (a, b) in enumerate(((0.285, 0.155), (0.160, 0.270), (0.262, 0.175))):
            turns = 3
            for i in range(turns * n):
                t = i / (turns * n)
                q = (layer * turns + i / n) * TAU
                rad = a + (b - a) * t
                pts.append((np.cos(q) * rad * 1.02, r + layer * r * 1.72 + 0.003 * np.sin(q * 3), np.sin(q) * rad))
        e = np.array(pts[-1])
        pts += [tuple(e + (0.05, 0.010, 0.07)), tuple(e + (0.13, -0.045, 0.13)), tuple(e + (0.20, -0.085, 0.13)), tuple(e + (0.27, -0.088, 0.09))]
        h.tube(pts, r, [8, 5][lod], ROPE, 1.0, 1.0, twist=36.0)
    h.done("my_coil", (0.012, 0.050))


# ---------------------------------------------------------------- lanterns, which everybody's got

class Plain(Boat):
    """One colour, whatever that is, with the light and dark on the points."""

    def lay(self, P, T, slot, shade=1.0, pale=1.0, N=None):
        P = np.asarray(P, float)
        n = len(P)
        lit = np.clip(np.broadcast_to(shade, (n,)), 0, 1)
        self.runs[self.level].append(len(self.T))
        self.put(P, T, np.stack((np.ones(n), lit, np.ones(n)), 1), N)

    def done(self, name, coarse=(0.006, 0.030)):
        self.alpha = 255
        Sculpt.done(self, name, coarse)


def lantern():
    h = Plain()
    six = lambda r, y, a=0.0: [(np.cos(i / 6 * TAU + a) * r, y, np.sin(i / 6 * TAU + a) * r) for i in range(6)]

    def flat(prof, lit):
        """Six-sided, and every side's flat."""
        for (r0, y0), (r1, y1), s in zip(prof[:-1], prof[1:], lit):
            A, B = np.array(six(r0, y0)), np.array(six(r1, y1))
            for i in range(6):
                j = (i + 1) % 6
                h.lay([A[i], B[i], B[j], A[j]], [(0, 1, 2), (0, 2, 3)], 0, s)
    for h.level in range(3):
        lod = h.level
        flat([(0.001, -0.205), (0.120, -0.205), (0.142, -0.195), (0.142, -0.178), (0.120, -0.168), (0.112, -0.150), (0.001, -0.150)] if lod == 0 else [(0.001, -0.205), (0.135, -0.205), (0.135, -0.160), (0.001, -0.150)], [0.5, 0.8, 1.0, 1.0, 0.85, 0.7])
        flat([(0.105, 0.150), (0.158, 0.146), (0.162, 0.160), (0.150, 0.172), (0.108, 0.212), (0.074, 0.262), (0.058, 0.272), (0.058, 0.300), (0.078, 0.306), (0.070, 0.322), (0.030, 0.342), (0.001, 0.348)] if lod == 0 else [(0.105, 0.150), (0.160, 0.150), (0.075, 0.262), (0.060, 0.300), (0.001, 0.348)], [0.5, 0.8, 1, 1, 1, 0.8, 0.45, 0.6, 0.9, 1, 1])
        for p, q in zip(six(0.120, -0.165), six(0.124, 0.160)):
            p, q = np.array(p), np.array(q)
            o = unit(p * (1, 0, 1))
            h.bar([p, q], 0.021, 0.021, o, 0, 0.95, 1.0, 0.3, ends=False)
        if lod < 2:
            A, B = np.array(six(0.119, -0.030)), np.array(six(0.119, -0.030, TAU / 6))
            for p, q in zip(A, B):
                h.bar([p, q], 0.010, 0.012, UP_, 0, 0.9, 1.0, 0.2, ends=False)
            h.ring((0, 0.385, 0), 0.043, 0.0085, (1, 0, 0), 0, 18, 6)
        else:
            h.ring((0, 0.385, 0), 0.043, 0.012, (1, 0, 0), 0, 12, 3)
    h.done("lantern_frame", (0.005, 0.020))
    h = Plain()
    for h.level in range(3):
        flat([(0.001, -0.155), (0.106, -0.155), (0.112, 0.0), (0.108, 0.155), (0.001, 0.155)], [1.0] * 4)
    h.done("lantern_glass", (0.005, 0.020))


def yoke():
    h = Plain()
    for h.level in range(3):
        n = [15, 8, 5][h.level]
        b = np.linspace(0, np.pi, n)
        path = np.stack((-0.172 * np.cos(b), -0.215 * np.sin(b) ** 0.8 - 0.02, 0 * b), 1)
        path = np.vstack(([(-0.172, 0.035, 0)], path, [(0.172, 0.035, 0)]))
        h.bar(path, 0.085, 0.042, (0, 0, 1), 0, np.linspace(0.9, 0.9, len(path)), 1.0, 0.5)
        h.lathe([(0.048, -0.30), (0.052, -0.27), (0.040, -0.235), (0.030, -0.21)], 14, 0, 0.85)
        for s in (1, -1):
            h.lathe([(0.030, 0.0), (0.034, 0.014), (0.026, 0.024), (0.001, 0.028)], 12, 0, 1.0, 1.0, (s * 0.190, 0.0, 0), (s, 0, 0))
            h.lathe([(0.026, 0.0), (0.026, 0.060)], 10, 0, 0.8, 1.0, (s * 0.135, 0.0, 0), (s, 0, 0))
    h.done("swivel_yoke", (0.005, 0.020))


if __name__ == "__main__":
    only = sys.argv[1:]
    for f in [f for f in (hull, deck, rails, rig, shrouds, yard, furl, wheel, rudder, anchor, cable, oar, coil, lantern, yoke) if not only or f.__name__ in only]:
        f()
