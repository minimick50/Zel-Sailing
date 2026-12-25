"""The big toadstools at Lanternmire, the haystack, a roof for the well, and a floor for the temple on Ruin Isle. Which paint a point has goes in its red (slot
times sixteen, and eight), how much light gets to it in its green, and how pale it is in its blue. Writes into sculpts/.

    python3 tools/make_shrooms.py && python3 tools/pack_models.py shroom_tall shroom_wide shroom_cluster pl_haystack well kn_temple
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import pack_models  # noqa
from make_leaves import OUT, unit  # noqa
from make_reef import Reef, bendy, frames, rings  # noqa

TAU = 2 * np.pi
CAP, SPOT, GILL, STALK = 2, 3, 4, 5
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))


class Sculpt(Reef):
    """Three goes at everything: close to, across the clearing, and from the sea. (How coarse the second and third are, in
    metres: the bigger that is, the further off you have to be before the game puts up with it.)"""

    def __init__(self):
        super().__init__()
        self.level, self.runs = 0, {0: [], 1: [], 2: []}

    def lay(self, P, T, slot, shade=1.0, pale=1.0, N=None):
        P = np.asarray(P, float)
        n = len(P)
        rgb = np.stack((np.full(n, (slot * 16 + 8) / 255.0), np.clip(np.broadcast_to(shade, (n,)), 0, 1), np.clip(np.broadcast_to(pale, (n,)) * 128 / 255.0, 0, 1)), 1)
        self.runs[self.level].append(len(self.T))
        self.put(P, T, rgb, N)

    def done(self, name, coarse=(0.010, 0.050)):
        T = [np.vstack([self.T[i] for i in self.runs[k]]) for k in range(3) if self.runs[k]]
        self.T = [T[0]]
        Reef.save(self, name, [(e, t) for e, t in zip(coarse, T[1:])])


def grid(R, turn=False, shut=False):
    """Triangles for rows of points: R is rows by along."""
    m, n = R
    i, j = np.meshgrid(np.arange(m - 1), np.arange(n if shut else n - 1), indexing="ij")
    a, b = i * n + j, i * n + (j + 1) % n
    T = np.concatenate((np.stack((a, b, b + n), -1).reshape(-1, 3), np.stack((a, b + n, a + n), -1).reshape(-1, 3)))
    return T[:, ::-1] if turn else T


def lump(a, seed, n=4):
    """Round and round, never the same twice, and it meets up."""
    g = np.random.default_rng(seed)
    return sum(g.uniform(0.4, 1.0) / (k + 1) * np.sin(a * (k + 2) + g.uniform(0, TAU)) for k in range(n)) * 0.6


def toadstool(h, foot, tall, R, seed, lean, squash=0.55, curl=0.0, stem=0.22, skirt=0.0, warts=15, fine=1.0):
    foot = np.asarray(foot, float)
    g = np.random.default_rng(seed + 40)
    top = foot + (lean[0], tall, lean[1])
    lod = h.level
    k = max(int([60, 26, 12][lod] * fine), 7)
    a = np.arange(k) / k * TAU
    # Out from the middle, over the edge, and back in underneath.
    s = np.linspace(0.0, 1.0, max(int([13, 6, 4][lod] * min(fine, 1.0)), 4))[1:]
    prof = [(np.sin(q * np.pi / 2), squash * np.cos(q * np.pi / 2)) for q in s]
    prof += [(1.030, -0.050 - curl), (1.010, -0.100 - curl), (0.965, -0.115 - curl), (0.925, -0.075 - curl * 0.8)][: 4 if lod < 2 else 3]

    def at(r, y, a):
        """A point on the cap: how far out and how high, as a share of how big it is."""
        edge = sm(0.45, 1.0, r)
        rr = r * (1 + 0.055 * edge * lump(a, seed)) * R
        yy = (y + 0.050 * edge * lump(a, seed + 7, 3) + 0.018 * lump(a * 1.0 + r * 5, seed + 3, 5) * sm(0.05, 0.4, r) * (y > -0.02)) * R
        return np.stack((top[0] + np.sin(a) * rr, top[1] + yy, top[2] + np.cos(a) * rr), -1)
    P = np.concatenate([at(np.full(k, r), np.full(k, y), a) for r, y in prof])
    P = np.vstack((P, at(np.zeros(1), np.full(1, squash), np.zeros(1))))
    T = np.vstack((grid((len(prof), k), shut=True, turn=True), [(len(P) - 1, i, (i + 1) % k) for i in range(k)]))
    r_ = np.repeat([p[0] for p in prof], k)
    under = np.repeat([1.0 if i < len(prof) - 2 else 0.62 for i in range(len(prof))], k)
    streak = np.tile(0.5 + 0.5 * lump(a * 3, seed + 11, 5), len(prof))
    h.lay(P, T, CAP, np.append((0.80 + 0.20 * sm(1.02, 0.55, r_)) * under, 1.0), np.append(1.06 - 0.20 * sm(0.55, 1.0, r_) * (0.45 + 0.75 * streak), 1.10))
    # What it hangs its gills from.
    roof = [(0.935, -0.078 - curl * 0.8), (0.60, -0.020), (0.30, 0.010), (0.14, 0.0)]
    P = np.concatenate([at(np.full(k, r), np.full(k, y), a) for r, y in roof])
    h.lay(P, grid((len(roof), k), shut=True, turn=True), GILL, np.repeat([0.40, 0.20, 0.10, 0.05] if lod < 2 else [0.80, 0.66, 0.50, 0.40], k), 0.92)
    if lod < 2:
        blades = int((R * 88 if lod == 0 else R * 44) * (fine if fine > 1 else 1) ** 0.5)
        blades = max(blades, 16 if lod == 0 else 10)
        for i in range(blades * (2 if lod == 0 else 1)):
            short = lod == 0 and i % 2 == 1
            ang = (i + g.uniform(-0.12, 0.12)) / (blades * (2 if lod == 0 else 1)) * TAU
            t = np.linspace(0.42 if short else 0.0, 1.0, 6 if lod == 0 else 4)
            out = 0.155 + t * 0.775
            hi = np.interp(out, [q[0] for q in roof[::-1]], [q[1] for q in roof[::-1]]) + 0.012
            deep = 0.150 * np.sin(np.pi * np.clip(0.10 + 0.86 * t if not short else (t - 0.42) / 0.58 * 0.94 + 0.03, 0, 1)) ** 0.62 * (0.80 if short else 1.0)
            A = np.full(len(t), ang)
            sway = 0.035 * np.sin(t * 5 + i) * (1 if lod == 0 else 0)
            E = np.vstack((at(out, hi, A), at(out, hi - deep * 0.55, A + sway * 0.5), at(out, hi - deep, A + sway)))
            lit = np.repeat([0.10, 0.46, 1.0], len(t)) * (0.55 + 0.45 * np.tile(sm(0.0, 0.6, t), 3))
            side = np.array((np.cos(ang), 0.0, -np.sin(ang)))
            for turn in (False, True):
                h.lay(E, grid((3, len(t)), turn=turn), GILL, lit, np.repeat([0.9, 1.0, 1.12], len(t)), np.tile(side * (1 if turn else -1) - (0, 0.35, 0), (len(E), 1)))
    # What holds it up.
    w = R * stem
    n = [15, 7, 4][lod]
    m = max(int([22, 10, 6][lod] * min(fine, 1.0)), 6)
    line = bendy([foot - (0, 0.06, 0), foot + (lean[0] * 0.10, tall * 0.22, lean[1] * 0.10), foot + (lean[0] * 0.40, tall * 0.60, lean[1] * 0.40), top + (0, 0.02 * R, 0)], n)
    u = np.linspace(0, 1, n)
    fat = w * np.interp(u, [0, 0.07, 0.20, 0.55, 0.88, 1.0], [1.25, 1.62, 1.28, 0.94, 0.98, 1.30])
    _, S, U = frames(line)
    b = np.arange(m) / m * TAU
    flute = 1 + (0.030 * np.cos(b * 9 + seed) + 0.020 * lump(b, seed + 5))[None, :] * (0.4 + 0.6 * sm(0.05, 0.4, u))[:, None]
    P, T = rings(line, S, U, fat[:, None] * flute)
    ao = np.interp(u, [0, 0.05, 0.25, 0.80, 0.93, 1.0], [0.50, 0.70, 0.94, 0.96, 0.66, 0.40])
    h.lay(P, T, STALK, np.repeat(ao, m) * (0.90 + 0.10 * np.tile(np.cos(b * 9 + seed), n)), np.repeat(np.interp(u, [0, 0.25, 1.0], [0.84, 1.0, 1.06]), m))
    if lod == 0 and R > 0.2:
        # Scales on the bottom half, curling off.
        for i in range(int(64 * min(R / 0.6, 1.6))):
            q, ang = g.uniform(0.08, 0.52), g.uniform(0, TAU)
            j = q * (n - 1)
            c = np.array([np.interp(j, np.arange(n), line[:, x]) for x in range(3)])
            out = np.array((np.sin(ang), 0, np.cos(ang)))
            r = np.interp(j, np.arange(n), fat)
            side, z = np.cross((0, 1, 0), out), g.uniform(0.10, 0.19) * R * 0.30
            P = [c + out * r * 0.99 + side * z * 0.5 + (0, z * 0.7, 0), c + out * r * 0.99 - side * z * 0.5 + (0, z * 0.7, 0), c + out * (r * 1.02 + z * 0.10) + side * z * 0.36 - (0, z * 0.1, 0), c + out * (r * 1.02 + z * 0.10) - side * z * 0.36 - (0, z * 0.1, 0), c + out * (r + z * 0.34) - (0, z * 0.62, 0)]
            h.lay(P, [(0, 1, 2), (1, 3, 2), (2, 3, 4)], STALK, [0.90, 0.90, 0.96, 0.96, 1.0], [0.95, 0.95, 0.92, 0.92, 0.90], np.tile(out + (0, 0.25, 0), (5, 1)))
            h.lay(P, [(0, 2, 1), (1, 2, 3), (2, 4, 3)], STALK, 0.66, 0.86, np.tile(-out - (0, 0.4, 0), (5, 1)))
    if skirt > 0 and lod < 2:
        # It had a veil on when it came up. This is what's left of it.
        c = np.array([np.interp(skirt, u, line[:, x]) for x in range(3)])
        r = np.interp(skirt, u, fat)
        m2 = [54, 20][lod]
        b = np.arange(m2) / m2 * TAU
        torn = 0.5 + 0.5 * np.abs(np.sin(b * 6.5 + 1.0)) ** 0.7 + 0.18 * lump(b * 2, seed + 21)
        rows = [(1.00, 0.040, 0), (1.28, 0.030, 0.0), (1.66, -0.020, 0.15), (1.92, -0.085, 1.0)]
        V = np.concatenate([np.stack((c[0] + np.sin(b) * r * q, c[1] + R * (y - 0.075 * f * torn), c[2] + np.cos(b) * r * q), 1) for q, y, f in rows])
        for turn in (False, True):
            h.lay(V, grid((4, m2), shut=True, turn=not turn), STALK, np.repeat([0.72, 0.92, 1.0, 1.0] if turn else [0.34, 0.44, 0.56, 0.66], m2), np.repeat([1.0, 1.06, 1.10, 1.14], m2) * (0.95 + 0.05 * np.tile(np.cos(b * 13), 4)))
    # The bits of it that stuck to the top.
    if lod < 2:
        spots = []
        for i in range(400):
            if len(spots) >= warts:
                break
            r, ang = np.sqrt(g.uniform(0.0, 0.86)), g.uniform(0, TAU)
            z = g.uniform(0.105, 0.200) * (1.12 - 0.5 * r)
            q = np.array((r * np.sin(ang), r * np.cos(ang)))
            if all(np.hypot(*(q - p)) > (z + y) * 1.18 for p, y in spots):
                spots.append((q, z))
        e = [9, 6][lod]
        b = np.arange(e) / e * TAU
        for q, z in spots:
            rag = 1 + g.uniform(-0.20, 0.20, e)
            P, up = [], []
            for f, hi in ((1.0, -0.010), (0.86, 0.050), (0.0, 0.078)):
                v = q + np.stack((np.sin(b), np.cos(b)), 1) * (z * f * rag)[:, None] if f > 0 else q[None]
                r = np.hypot(v[:, 0], v[:, 1])
                r = np.minimum(r, 0.985)
                w_ = np.arctan2(v[:, 0], v[:, 1])
                y = squash * np.sqrt(np.maximum(1 - r * r, 0))
                nn = unit(np.stack((np.sin(w_) * r * squash, np.sqrt(np.maximum(1 - r * r, 0.02)), np.cos(w_) * r * squash), 1))
                P.append(at(r, y, w_) + nn * hi * R)
            P = np.vstack(P)
            T = np.vstack((grid((2, e), shut=True, turn=True), [(2 * e, e + i, e + (i + 1) % e) for i in range(e)]))
            h.lay(P, T, SPOT, np.concatenate((np.full(e, 0.80), np.full(e + 1, 1.0))), np.concatenate((np.full(e, 0.96), np.full(e + 1, 1.05))))


def shroom_tall():
    h = Sculpt()
    for h.level in range(3):
        toadstool(h, (0, 0, 0), 1.55, 0.62, 1, (0.10, 0.04), curl=0.06, skirt=0.72)
        toadstool(h, (0.24, 0, 0.16), 0.72, 0.30, 4, (0.12, 0.06), warts=11, fine=0.55, skirt=0.66)
        toadstool(h, (-0.20, 0, 0.18), 0.46, 0.21, 7, (-0.08, 0.06), warts=8, fine=0.45)
    h.done("shroom_tall")


def shroom_wide():
    """Flat-topped: you can stand on it."""
    h = Sculpt()
    for h.level in range(3):
        toadstool(h, (0, 0, 0), 0.78, 0.98, 2, (0, 0), squash=0.16, curl=-0.03, stem=0.24, warts=20, fine=1.35)
    h.done("shroom_wide")


def shroom_cluster():
    h = Sculpt()
    for h.level in range(3):
        for k, (a, d, tall, r) in enumerate(((0.2, 0.05, 0.62, 0.24), (1.8, 0.24, 0.40, 0.18), (3.3, 0.26, 0.48, 0.17), (4.8, 0.25, 0.30, 0.15), (5.7, 0.30, 0.22, 0.12))):
            toadstool(h, (np.cos(a) * d, 0, np.sin(a) * d), tall, r, k + 1, (np.cos(a) * 0.08, np.sin(a) * 0.08), warts=9, fine=0.42, skirt=0.70 if k == 0 else 0.0)
    h.done("shroom_cluster")


# ---------------------------------------------------------------- hay

STRAW, ROPE, POLE = 13, 4, 3


def tube(h, pts, r, k, slot, shade=1.0, pale=1.0):
    p = np.asarray(pts, float)
    _, S, U = frames(p)
    P, T = rings(p, S, U, np.repeat(np.broadcast_to(r, (len(p),))[:, None], k, 1))
    m = (len(p) - 1) * k
    T = np.vstack((T, [(m + j, m + (j + 1) % k, len(P)) for j in range(k)]))
    h.lay(np.vstack((P, p[-1])), T, slot, shade, pale)


def haystack(slots):
    """Built by somebody who's built a lot of them: laid in rounds from the bottom, combed down, and tied."""
    straw, rope, pole = slots
    h = Sculpt()
    wide = lambda y: np.interp(y, [0.0, 0.25, 0.55, 1.10, 1.55, 1.90, 2.12, 2.26], [1.06, 1.17, 1.20, 1.00, 0.70, 0.38, 0.15, 0.03])
    for h.level in range(3):
        g = np.random.default_rng(3)
        lod = h.level
        k, n = [40, 26, 12][lod], [16, 11, 6][lod]
        y = np.linspace(-0.05, 2.26, n)
        a = np.arange(k) / k * TAU
        r = wide(y)[:, None] * (1 + 0.03 * lump(a, 5)[None, :]) * (0.965 if lod == 0 else 1.0)
        if lod == 1:
            r = r * (1 + 0.035 * np.sin(np.arange(n) * 3.1)[:, None] + g.uniform(-0.02, 0.02, r.shape))
        P = np.stack((np.sin(a)[None] * r, np.repeat(y[:, None], k, 1), np.cos(a)[None] * r), -1).reshape(-1, 3)
        comb = g.uniform(0.86, 1.08, (n, k)).ravel()
        h.lay(P, grid((n, k), shut=True), straw, (0.42 if lod == 0 else 1.0) * np.repeat(0.74 + 0.26 * sm(0.0, 1.2, y), k), comb * (0.86 if lod == 0 else 1.0))
        if lod == 0:
            # Every round hangs over the one below.
            for row in range(17):
                y0 = 0.16 + 2.06 * (row / 16.0) ** 0.94
                many = max(int(TAU * wide(y0) / 0.062), 9)
                for i in range(many):
                    ang = (i + g.uniform(-0.45, 0.45)) / many * TAU
                    long_ = g.uniform(0.24, 0.40)
                    yy = y0 + g.uniform(-0.05, 0.05)
                    drift = g.uniform(-0.16, 0.16)
                    q = np.array([0.0, 0.5, 1.0])
                    ys = yy - long_ * q
                    aa = ang + drift * q * 0.5
                    rr = wide(np.maximum(ys, 0.02)) + np.array([0.000, 0.045, 0.055]) + g.uniform(-0.01, 0.045) * q ** 2
                    c = np.stack((np.sin(aa) * rr, np.maximum(ys, -0.02), np.cos(aa) * rr), 1)
                    out = np.stack((np.sin(aa), np.full(3, 0.35), np.cos(aa)), 1)
                    side = np.stack((np.cos(aa), np.zeros(3), -np.sin(aa)), 1)
                    w = np.array([0.044, 0.040])[:, None] * g.uniform(0.7, 1.25)
                    V = np.vstack((c[:2] - side[:2] * w, c[:2] + side[:2] * w, c[2:]))
                    pale = g.choice([0.80, 0.92, 1.0, 1.08, 1.18]) * g.uniform(0.96, 1.04)
                    lit = np.array([0.60, 0.94, 0.60, 0.94, 1.0]) * (0.80 + 0.20 * sm(0.0, 1.0, yy))
                    h.lay(V, [(0, 1, 3), (0, 3, 2), (1, 4, 3)], straw, lit, pale, np.vstack((out[:2], out[:2], out[2:])))
            # And what's come off it.
            for i in range(46):
                ang, r0 = g.uniform(0, TAU), g.uniform(1.05, 1.55)
                c, t = np.array((np.sin(ang) * r0, 0.025, np.cos(ang) * r0)), g.uniform(0, TAU)
                d = np.array((np.sin(t), g.uniform(-0.02, 0.10), np.cos(t))) * g.uniform(0.10, 0.22)
                s = unit(np.cross(d, (0, 1, 0))) * 0.012
                h.lay([c - s, c + s, c + d], [(0, 1, 2)], straw, 0.95, g.uniform(0.85, 1.1), np.tile((0, 1, 0), (3, 1)))
        # Tied twice round, and weighted.
        for y0, off in ((0.86, 0.02), (1.44, 0.5)):
            m = [44, 20, 8][lod]
            b = np.linspace(0, TAU, m + 1) + off
            rr = wide(y0) + 0.052
            pts = np.stack((np.sin(b) * rr, y0 + 0.022 * np.sin(b * 5 + off * 9), np.cos(b) * rr), 1)
            tube(h, pts, 0.026 if lod < 2 else 0.036, [6, 4, 3][lod], rope, 0.9, 1.0)
        tube(h, [(0.0, 1.9, 0.0), (0.012, 2.25, 0.006), (0.03, 2.62, 0.0)], [0.046, 0.042, 0.030], [8, 5, 4][lod], pole, 0.92, 1.0)
        tube(h, bendy([(1.30, -0.03, -1.10), (1.02, 0.62, -0.86), (0.66, 1.60, -0.40)], 5), [0.030, 0.030, 0.028, 0.026, 0.022], [7, 4, 3][lod], pole, 0.92, 1.0)
    h.done("pl_haystack", (0.026, 0.110))


# ---------------------------------------------------------------- a roof on the well

RED_, WOOD_ = 7, 3


def well():
    """The rest of it's fine (make_isles.py). This takes its lid off and puts a proper one on."""
    path, was = os.path.join(OUT, "well.glb"), os.path.join(OUT, "well_old.glb")
    if not os.path.exists(was):
        os.rename(path, was)
    m, far = pack_models.read_glb(was)
    P, N, T = m["POSITION"].astype(float), m["NORMAL"].astype(float), m["I"].astype(int)
    C = m["COLOR_0"].astype(float)
    slot = C[:, 0].astype(int) // 16
    keep = T[slot[T[:, 0]] != RED_]
    used = np.unique(keep)
    to = np.full(len(P), -1)
    to[used] = np.arange(len(used))
    h = Sculpt()
    for h.level in range(3):
        g = np.random.default_rng(8)
        lod = h.level
        if lod == 0:
            body = to[keep]
        else:
            goal = [None, 0.30, 0.09][lod]
            lv = pack_models.lods(P[used], N[used], slot[used][:, None].astype(np.uint8), to[keep].astype(np.uint32))
            body = min((t for _, t in lv), key=lambda t: abs(len(t) - goal * len(keep)))
        h.runs[lod].append(len(h.T))
        if lod == 0:
            h.put(P[used], body, C[used][:, :3] / 255.0, N[used])      # the first thing in, so its points count from nought
        else:
            h.T.append(body.astype(np.uint32))
        ridge, eave, out, end = 2.44, 1.90, 0.80, 1.00
        slope = unit(np.array((0.0, eave - ridge, out)))
        for side in (1.0, -1.0):
            d = slope * (1, 1, side)                      # down the slope
            nn = unit(np.array((0.0, out, (ridge - eave) * side)))
            long_ = np.hypot(out, ridge - eave)
            top = np.array((0.0, ridge, 0.0))
            quad = lambda x0, x1, a0, a1, lift0, lift1: [top + (x0, 0, 0) + d * a0 + nn * lift0, top + (x1, 0, 0) + d * a0 + nn * lift0, top + (x1, 0, 0) + d * a1 + nn * lift1, top + (x0, 0, 0) + d * a1 + nn * lift1]
            face = [(0, 3, 2), (0, 2, 1)] if side > 0 else [(0, 2, 3), (0, 1, 2)]
            # Boards underneath.
            for b in range([5, 1, 1][lod]):
                n = [5, 1, 1][lod]
                a0, a1 = long_ * b / n + (0.008 if lod == 0 else 0), long_ * (b + 1) / n - (0.008 if lod == 0 else 0)
                q = quad(-end + 0.02, end - 0.02, a0, a1, -0.030, -0.030)
                h.lay(q, [f[::-1] for f in face], WOOD_, 0.50, g.uniform(0.84, 1.0), np.tile(-nn, (4, 1)))
            if lod == 2:
                h.lay(quad(-end, end, 0.0, long_ + 0.03, 0.03, 0.03), face, RED_, 1.0, 1.0, np.tile(nn, (4, 1)))
                continue
            rows = [7, 4][lod]
            for r in range(rows):
                a0, a1 = long_ * r / rows - 0.02, long_ * (r + 1) / rows + 0.045
                many = [11, 1][lod]
                x = -end - (0.09 if r % 2 and lod == 0 else 0.0)
                while x < end - 0.02:
                    w = (2 * end / many) * (g.uniform(0.82, 1.18) if lod == 0 else 1.0)
                    x0, x1 = max(x, -end - 0.02) + 0.006, min(x + w, end + 0.02) - 0.006
                    x += w
                    if x1 - x0 < 0.03:
                        continue
                    drop, lift, lean = (g.uniform(-0.022, 0.030), g.uniform(0.0, 0.016), g.uniform(-0.012, 0.012)) if lod == 0 else (0, 0, 0)
                    q = np.array(quad(x0, x1, a0, a1 + drop, 0.004, 0.034 + lift))
                    q[2] += d * lean
                    q[3] -= d * lean
                    pale = g.uniform(0.86, 1.12) if lod == 0 else 1.0
                    if lod == 0 and g.random() < 0.07:
                        pale *= 0.72
                    h.lay(q, face, RED_, [0.62, 0.62, 1.0, 1.0], pale, np.tile(nn, (4, 1)))
                    if lod == 0:
                        # They've a thickness, and you can see it from here.
                        t = nn * 0.026
                        for i, j_ in ((3, 2), (2, 1), (0, 3)):
                            e = [q[i], q[j_], q[j_] - t, q[i] - t]
                            f = [(0, 2, 1), (0, 3, 2)] if side < 0 else [(0, 1, 2), (0, 2, 3)]
                            h.lay(e, [k[::-1] for k in f], RED_, 0.52, pale * 0.92)
        # Barge boards up the ends, crossed at the top, and a pole along the ridge.
        for x in (-end - 0.015, end + 0.015):
            for side in (1.0, -1.0):
                d = slope * (1, 1, side)
                a = np.array((x, ridge, 0.0)) - d * 0.13 + (0, 0.02, 0)
                b = np.array((x, ridge, 0.0)) + d * (np.hypot(out, ridge - eave) + 0.05) + (0, 0.02, 0)
                beam(h, a, b, 0.036, 0.095, WOOD_, 0.95, 1.05)
        tube(h, [(-end - 0.09, ridge + 0.045, 0), (0.0, ridge + 0.035, 0.004), (end + 0.09, ridge + 0.05, 0)], 0.042, [8, 5, 4][lod], WOOD_, 0.96, 1.08)
        tube(h, [(end + 0.09, ridge + 0.05, 0), (0.0, ridge + 0.035, 0.004), (-end - 0.09, ridge + 0.045, 0)], 0.0415, [8, 5, 4][lod], WOOD_, 0.96, 1.08)
    h.done("well", (0.022, 0.090))


# ---------------------------------------------------------------- the floor of the temple on Ruin Isle

STONE, DSTONE, MOSS = 0, 1, 2


def slab(h, r0, r1, a0, a1, y, slot, pale, gap=0.022, tip=0.0, lean=(0.0, 0.0), bev=0.030):
    """A flagstone out of a ring: r0 to r1 out, a0 to a1 round."""
    n = max(int((a1 - a0) * r1 / 0.42) + 1, 2)
    ga = gap / max((r0 + r1) / 2, 0.2)
    ring = lambda d: np.array([(np.sin(a) * (r1 - gap - d), np.cos(a) * (r1 - gap - d)) for a in np.linspace(a0 + ga + d / r1, a1 - ga - d / r1, n)] +
                              ([(np.sin(a) * (r0 + gap + d), np.cos(a) * (r0 + gap + d)) for a in np.linspace(a1 - ga - d / max(r0, 0.3), a0 + ga + d / max(r0, 0.3), n)] if r0 > 0.05 else [(0.0, 0.0)]))
    top, edge = ring(bev), ring(0.0)
    mid = top.mean(0)
    yy = lambda q, d: y - d + (q[:, 0] - mid[0]) * lean[0] + (q[:, 1] - mid[1]) * lean[1]
    T = np.column_stack((top[:, 0], yy(top, 0.0), top[:, 1]))
    E = np.column_stack((edge[:, 0], yy(edge, bev * 0.9), edge[:, 1]))
    B = np.column_stack((edge[:, 0], yy(edge, 0.10), edge[:, 1]))
    m = len(top)
    c = np.array([[mid[0], y, mid[1]]])
    h.lay(np.vstack((T, c)), [(m, i, (i + 1) % m) for i in range(m)], slot, np.append(np.full(m, 0.94), 1.0), pale)
    h.lay(np.vstack((T, E)), [f for i in range(m) for f in ((i, m + i, m + (i + 1) % m), (i, m + (i + 1) % m, (i + 1) % m))], slot, np.repeat([0.92, 0.66], m), pale * 1.05)
    if h.level == 0:
        h.lay(np.vstack((E, B)), [f for i in range(m) for f in ((i, m + i, m + (i + 1) % m), (i, m + (i + 1) % m, (i + 1) % m))], slot, np.repeat([0.60, 0.30], m), pale * 0.9)


def temple():
    """The steps are fine (make_places.py). The floor at the top of them never got further than the middle, so here's all of it."""
    path, was = os.path.join(OUT, "kn_temple.glb"), os.path.join(OUT, "kn_temple_old.glb")
    if not os.path.exists(was):
        os.rename(path, was)
    m, _ = pack_models.read_glb(was)
    P, N, T, C = m["POSITION"].astype(float), m["NORMAL"].astype(float), m["I"].astype(int), m["COLOR_0"].astype(float)
    slot = C[:, 0].astype(int) // 16
    mid = P[T].mean(1)
    keep = T[~((np.hypot(mid[:, 0], mid[:, 2]) < 3.0) & (mid[:, 1] > 1.7))]
    used = np.unique(keep)
    to = np.full(len(P), -1)
    to[used] = np.arange(len(used))
    h = Sculpt()
    lv = pack_models.lods(P[used], N[used], slot[used][:, None].astype(np.uint8), to[keep].astype(np.uint32))
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(31)
        h.runs[lod].append(len(h.T))
        if lod == 0:
            h.put(P[used], to[keep], C[used][:, :3] / 255.0, N[used])
        else:
            h.T.append(min((t for _, t in lv), key=lambda t: abs(len(t) - [0, 0.17, 0.05][lod] * len(keep))).astype(np.uint32))
        # What's under it: earth, and what grows in that.
        k = [48, 32, 20][lod]
        a = np.arange(k) / k * TAU
        rr = [0.0, 1.5, 3.0, 4.5, 5.86]
        D = np.concatenate([np.stack((np.sin(a) * r, np.full(k, 1.935 if lod < 2 else 1.985), np.cos(a) * r), 1) for r in rr[1:]] + [np.array([[0, 1.935 if lod < 2 else 1.985, 0]])])
        F = np.vstack((grid((4, k), shut=True, turn=True), [(4 * k, i, (i + 1) % k) for i in range(k)]))
        h.lay(D, F, MOSS if lod < 2 else STONE, 0.62 if lod < 2 else 0.90, np.append(np.tile(0.92 + 0.10 * lump(a * 2, 4), 4), 1.0) if lod < 2 else 1.0)
        if lod == 2:
            continue
        # In the middle, a rose: eight points, let in in the darker stone. It's how they knew which wind it was.
        slab(h, 0.0, 0.46, 0.0, TAU - 1e-4, 2.030, DSTONE, 1.12)
        for i in range(16):
            a0, a1 = (i - 0.5) * TAU / 16, (i + 0.5) * TAU / 16
            point = i % 2 == 0
            slab(h, 0.46, 1.42 if point else 1.02, a0, a1, 2.020 + g.uniform(-0.006, 0.006), DSTONE if i % 4 == 0 else STONE, (1.02 if i % 4 == 0 else 1.10) * g.uniform(0.96, 1.04))
            if not point:
                slab(h, 1.02, 1.42, a0, a1, 2.014, DSTONE, 0.90)
        for i in range(24):
            slab(h, 1.42, 1.74, i * TAU / 24, (i + 1) * TAU / 24, 2.016 + g.uniform(-0.006, 0.006), DSTONE if i % 3 == 0 else STONE, g.uniform(0.92, 1.06))
        # And rings of flags out to the top step, less the ones that have gone home with people.
        r0 = 1.74
        for ring, deep in enumerate((0.92, 0.84, 0.90, 0.80, 0.66)):
            r1 = r0 + deep
            many = int(TAU * (r0 + r1) / 2 / 1.22)
            cuts = (np.arange(many) + g.uniform(-0.16, 0.16, many)) / many * TAU + g.uniform(0, 1)
            cuts = np.append(cuts, cuts[0] + TAU)
            for i in range(many):
                gone = g.random() < 0.07 and ring > 0
                if gone:
                    continue
                y = 2.004 + g.uniform(-0.014, 0.012)
                slab(h, r0, r1, cuts[i], cuts[i + 1], y, DSTONE if g.random() < 0.10 else STONE, g.uniform(0.88, 1.08), lean=(g.uniform(-0.010, 0.010), g.uniform(-0.010, 0.010)) if lod == 0 else (0, 0))
            r0 = r1
    h.done("kn_temple", (0.030, 0.140))


def beam(h, a, b, wide, deep, slot, shade, pale):
    """A squared bit of wood, standing on its narrow edge."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    t = unit(b - a)
    s = unit(np.cross(t, (0, 1, 0)))
    v = np.cross(s, t)
    c = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
    ring = lambda p: [p + s * x * wide / 2 + v * y * deep / 2 for x, y in c]
    A, B = ring(a), ring(b)
    for i in range(4):
        j = (i + 1) % 4
        h.lay([A[i], A[j], B[j], B[i]], [(0, 1, 2), (0, 2, 3)], slot, shade if i != 0 else shade * 0.6, pale)
    h.lay(A, [(0, 2, 1), (0, 3, 2)], slot, shade * 0.9, pale)
    h.lay(B, [(0, 1, 2), (0, 2, 3)], slot, shade * 0.9, pale)


if __name__ == "__main__":
    want = sys.argv[1:]
    for f in (shroom_tall, shroom_wide, shroom_cluster, well, temple):
        if not want or f.__name__ in want:
            f()
    if not want or "pl_haystack" in want:
        haystack((STRAW, ROPE, POLE))
