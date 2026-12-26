"""Hull, deck, rail and top strake for everything afloat that isn't yours: sloops, merchants, racers, friends. Each comes
out one unit wide, high and long, and toon.gd stretches it to fit; they're drawn here at the size of a sloop. The bow's
at -z, the deck at y = 0.5, the keel at y = -0.5. Light and dark goes in the points' green. Writes into sculpts/.

    python3 tools/make_ships.py && python3 tools/pack_models.py ship_hull ship_band ship_rail ship_deck galleon_hull galleon_band galleon_rail
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_leaves import unit  # noqa
from make_reef import Reef  # noqa

SIZE = np.array((2.3, 1.1, 6.4))
FULL = False
UP_ = np.array((0.0, 1.0, 0.0))


# How wide it is, how high the deck, and how low the keel, so far along: -0.5 is the stern and 0.5 the bow. All the same as
# they ever were, or nothing that's stood on one would still be.
def half_width(y):
    if FULL:
        if y > 0.32:
            return max(0.5 * max(1.0 - ((y - 0.32) / 0.18) ** 2, 0.0) ** 0.5, 0.02)
        return 0.5 - 0.06 * ((-0.35 - y) / 0.15) ** 2 if y < -0.35 else 0.5
    if y > -0.1:
        return max(0.5 * max(1.0 - ((y + 0.1) / 0.6) ** 2.2, 0.0) ** 0.6, 0.015)
    return 0.5 - 0.09 * ((-0.1 - y) / 0.4) ** 2


def deck_y(y):
    return 0.5 + 0.1 * max(0.0, (y - 0.15) / 0.35) ** 2 + 0.05 * max(0.0, (-0.25 - y) / 0.25) ** 2


def keel_y(y):
    return -0.5 + 0.55 * max(0.0, (y - 0.25) / 0.25) ** 2 + 0.12 * max(0.0, (-0.3 - y) / 0.2) ** 2


# Closer together towards the bow, where it bends.
ALONG = np.concatenate((np.linspace(-0.5, 0.20, 22), 0.20 + 0.30 * np.sin(np.linspace(0, np.pi / 2, 20))[1:]))


def skin(y, u):
    """A point on the side of it: u is 0 at the keel and 1 at the deck. Sloop-sized."""
    w, top, low = half_width(y), deck_y(y), keel_y(y)
    a = u * np.pi / 2
    return np.array((w * np.sin(a) ** 0.55, low + (top - low) * max(1 - np.cos(a), 0.0) ** 0.8, -y)) * SIZE


class Ship(Reef):
    """Sloop-sized in, one unit out."""

    def strip(self, rows, lit, turn=False, both=True):
        """A run of quads between rows of points, right side, and the same again on the left."""
        R = np.asarray(rows, float)
        m, n = R.shape[:2]
        lit = np.broadcast_to(np.asarray(lit, float), (m, n)).ravel()
        i, j = np.meshgrid(np.arange(m - 1), np.arange(n - 1), indexing="ij")
        a = i * n + j
        T = np.concatenate((np.stack((a, a + 1, a + n + 1), -1).reshape(-1, 3), np.stack((a, a + n + 1, a + n), -1).reshape(-1, 3)))
        if turn:
            T = T[:, ::-1]
        P = R.reshape(-1, 3)
        self.lay(P, T, lit)
        if both:
            self.lay(P * (-1, 1, 1), T[:, ::-1], lit)

    def lay(self, P, T, lit):
        lit = np.broadcast_to(np.asarray(lit, float), (len(P),))
        self.put(np.asarray(P, float) / SIZE, np.asarray(T), np.stack((np.ones(len(P)), np.clip(lit, 0, 1), np.ones(len(P))), 1))

    def bar(self, path, wide, deep, up, lit=1.0, bevel=0.25, ends=True):
        """A squared timber along a path. wide goes along `up` crossed with the way it's going, deep goes along up."""
        p = np.asarray(path, float)
        t = unit(np.gradient(p, axis=0)) if len(p) > 2 else np.repeat(unit(p[-1] - p[0])[None], len(p), 0)
        up = np.broadcast_to(np.asarray(up, float), p.shape)
        s = unit(np.cross(t, up))
        v = unit(np.cross(s, t))
        w, d = np.broadcast_to(wide, (len(p),)) * 0.5, np.broadcast_to(deep, (len(p),)) * 0.5
        b = bevel * np.minimum(w, d)
        c = [(w, -(d - b)), (w, d - b), (w - b, d), (-(w - b), d), (-w, d - b), (-w, -(d - b)), (-(w - b), -d), (w - b, -d)]
        R = np.stack([p + s * np.asarray(x)[:, None] + v * np.asarray(y)[:, None] for x, y in c], 1)
        n, k = len(p), 8
        for a in range(k):
            q = np.stack((R[:, a], R[:, (a + 1) % k]), 1)
            T = [f for i in range(n - 1) for f in ((2 * i, 2 * i + 1, 2 * i + 3), (2 * i, 2 * i + 3, 2 * i + 2))]
            self.lay(q.reshape(-1, 3), np.array(T)[:, ::-1], np.repeat(np.broadcast_to(lit, (n,)), 2))
        if ends:
            for e, flip in ((0, False), (-1, True)):
                T = np.array([(0, i, i + 1) for i in range(1, k - 1)])
                self.lay(R[e], T[:, ::-1] if flip else T, np.broadcast_to(lit, (n,))[e])


def planks(h, first, last, count, lap):
    """Clinker: each laps over the one below, and it's dark where it tucks in under the one above."""
    for k in range(first, last):
        ua, ub = 1 - k / count, 1 - (k + 1) / count
        rows, lits, lips = [], [], []
        for y in ALONG:
            thin = min(half_width(y) / 0.12, 1.0)
            row = []
            for t in (0.0, 0.22, 0.6, 1.0):
                u = ua + (ub - ua) * t
                p = skin(y, u)
                along = skin(y, min(u + 0.01, 1.0)) - skin(y, max(u - 0.01, 0.0))
                n = unit(np.array((along[1], -along[0], 0.0)))
                n = n if n[0] >= 0 else -n
                row.append(p + n * lap * t * thin)
            rows.append(row)
            lips.append([row[-1], skin(y, ub)])
            deep = 1.0 - 0.30 * (k / count) ** 2
            lits.append([deep * v for v in (0.60, 0.90, 1.0, 1.0)])
        h.strip(rows, lits)
        if k + 1 < count:
            h.strip(lips, [[0.45, 0.30]] * len(rows))


def hull(name):
    h = Ship()
    count = 9
    planks(h, 1, count, count, 0.040)
    # A rubbing strake, where it'd rub.
    for u, w in ((1 - 2 / count, 0.055), (1 - 4 / count, 0.040)):
        path = np.array([skin(y, u) for y in ALONG if half_width(y) > 0.05])
        out = unit(np.array([skin(y, u) - np.array((0, skin(y, u)[1], -y * SIZE[2])) for y in ALONG if half_width(y) > 0.05]))
        for s in (1, -1):
            h.bar((path + out * 0.030) * (s, 1, 1), 0.050, w, UP_, 0.96, 0.5)
    # Keel, stem and a head to it.
    low = [(0, keel_y(y) * SIZE[1] - 0.03, -y * SIZE[2]) for y in np.linspace(-0.49, 0.24, 7)]
    bow = [(0, keel_y(y) * SIZE[1] - 0.03 * (1 - (y - 0.25) * 3), -y * SIZE[2] - 0.05 * (y - 0.24) * 3.6) for y in np.linspace(0.28, 0.495, 8)]
    top = deck_y(0.5) * SIZE[1]
    head = [(0, top * 0.35, -3.265), (0, top * 0.75, -3.285), (0, top + 0.12, -3.315), (0, top + 0.24, -3.375), (0, top + 0.31, -3.455)]
    path = np.array(low + bow + head)
    t = unit(np.gradient(path, axis=0))
    ahead = np.cross(t, (1.0, 0.0, 0.0))
    ahead = ahead * np.sign((ahead * (0, -1, -1)).sum(1))[:, None]
    n = len(path)
    h.bar(path, 0.085, np.linspace(0.13, 0.15, n), ahead, np.interp(np.arange(n), (0, 8, n - 1), (0.60, 0.72, 1.0)), 0.35)
    # The stern: planked across, with a frame round it.
    y = -0.5
    us = np.linspace(1.0, 0.06, 8)
    for a, b in zip(us[:-1], us[1:]):
        p, q = skin(y, a), skin(y, b)
        back = (0, 0, 0.022)
        h.lay([p * (-1, 1, 1), p, q + back, q * (-1, 1, 1) + back], [(0, 2, 1), (0, 3, 2)], [0.66, 0.66, 1.0, 1.0])
        h.lay([q * (-1, 1, 1) + back, q + back, q, q * (-1, 1, 1)], [(0, 2, 1), (0, 3, 2)], 0.4)
    edge = np.array([skin(y, u) for u in np.linspace(1.0, 0.03, 12)])
    for s in (1, -1):
        h.bar(edge * (s, 1, 1) * (0.985, 1, 1) + (0, 0, 0.028), 0.075, 0.060, (0, 0, 1), 0.95, 0.4)
    # Rudder, on three straps.
    blade = np.array([(0, -0.46, 3.44), (0, -0.20, 3.45), (0, 0.10, 3.40), (0, 0.38, 3.35), (0, 0.66, 3.33)])
    h.bar(blade, 0.055, [0.36, 0.38, 0.28, 0.18, 0.12], (0, 0, 1), 0.92, 0.45)
    for v, w in ((-0.30, 0.42), (0.02, 0.34), (0.30, 0.24)):
        h.bar([(0, v, 3.22), (0, v, 3.22 + w)], 0.085, 0.045, (0, 1, 0), 0.6, 0.2)
    # Timbers, standing up inside.
    for y in np.linspace(-0.44, 0.36, 13):
        w = half_width(y) * SIZE[0] - 0.075
        for s in (1, -1):
            h.bar([(s * w, deck_y(y) * SIZE[1] - 0.09, -y * SIZE[2]), (s * w, deck_y(y) * SIZE[1] + 0.105, -y * SIZE[2])], 0.075, 0.055, (s, 0, 0), 0.82, 0.3)
    h.save(name)


def band(name):
    """The painted one at the top, with a bead along each edge of it."""
    h = Ship()
    planks(h, 0, 1, 9, 0.034)
    for u, w in ((1.0, 0.030), (1 - 1 / 9, 0.036)):
        path = np.array([skin(y, u) for y in ALONG if half_width(y) > 0.045])
        out = unit(np.array([p - (0, p[1], p[2]) for p in path]))
        for s in (1, -1):
            h.bar((path + out * (0.012 if u == 1.0 else 0.036)) * (s, 1, 1), 0.036, w, UP_, 1.0, 0.6)
    h.save(name)


def rail(name):
    """Two boards on edge with a cap along the top, and something to tie a rope to."""
    h = Ship()
    line = np.array([(half_width(y) * SIZE[0], deck_y(y) * SIZE[1], -y * SIZE[2]) for y in ALONG])
    t = unit(np.gradient(line * (1, 0, 1), axis=0))
    out = np.stack((-t[:, 2], np.zeros(len(t)), t[:, 0]), 1)
    out = out * np.sign(out[:, :1] + 1e-9)

    def at(off, up):
        p = line + out * off
        p[:, 0] = np.maximum(p[:, 0], 0.006)
        return p + UP_ * up
    face = lambda *q: np.stack([at(a, b) for a, b in q], 1)
    # Outside, two boards, with a dark line between.
    h.strip(face((0.032, -0.105), (0.034, 0.000)), [[0.88, 0.94]] * len(line), True)
    h.strip(face((0.034, 0.000), (0.020, 0.006), (0.020, 0.012), (0.032, 0.018)), [[0.5, 0.35, 0.35, 0.5]] * len(line), True)
    h.strip(face((0.032, 0.018), (0.030, 0.118)), [[0.96, 0.62]] * len(line), True)
    # Inside, one.
    h.strip(face((-0.040, 0.118), (-0.040, -0.085)), [[0.55, 0.62]] * len(line), True)
    # The cap.
    h.strip(face((0.030, 0.112), (0.058, 0.112)), [[0.42, 0.5]] * len(line), True)
    h.strip(face((0.058, 0.112), (0.066, 0.120), (0.066, 0.142), (0.056, 0.154), (-0.062, 0.154), (-0.072, 0.142), (-0.072, 0.120), (-0.064, 0.112)), 1.0, True)
    h.strip(face((-0.064, 0.112), (-0.040, 0.112)), [[0.5, 0.42]] * len(line), True)
    # Across the stern, and a bit of a curve to it.
    w, z, top = line[0][0], line[0][2], line[0][1]
    x = np.linspace(-w - 0.03, w + 0.03, 15)
    lift = 0.16 * (1 - (x / w) ** 2).clip(0, 1)
    h.bar(np.stack((x, top + 0.02 + lift * 0.5, np.full(15, z + 0.012)), 1), 0.05, 0.19 + lift, UP_, 0.95, 0.2)
    h.bar(np.stack((x, top + 0.135 + lift, np.full(15, z + 0.012)), 1), 0.13, 0.045, UP_, 1.0, 0.5)
    # Cleats.
    for y in (-0.34, -0.06, 0.20):
        i = int(np.abs(ALONG - y).argmin())
        p, d = at(-0.004, 0.154)[i], t[i]
        for s in (1, -1):
            q, e = p * (s, 1, 1), d * (s, 1, 1)
            h.bar([q - e * 0.03, q - e * 0.03 + UP_ * 0.045], 0.022, 0.022, e, 0.8, 0.3)
            h.bar([q + e * 0.03, q + e * 0.03 + UP_ * 0.045], 0.022, 0.022, e, 0.8, 0.3)
            h.bar([q - e * 0.115 + UP_ * 0.062, q - e * 0.05 + UP_ * 0.050, q + e * 0.05 + UP_ * 0.050, q + e * 0.115 + UP_ * 0.062], [0.012, 0.030, 0.030, 0.012], [0.012, 0.026, 0.026, 0.012], UP_, 1.0, 0.5)
    h.save(name)


def deck():
    """Planks, laid fore and aft, butted anyhow, and a board round the edge to finish them off."""
    rnd = np.random.default_rng(3)
    h = Ship()
    level = lambda y: deck_y(y) * SIZE[1] - 0.077
    edge = lambda y: half_width(y) * SIZE[0] - 0.046
    ys = np.array([y for y in ALONG if edge(y) > 0.05])
    # What you'd see down the cracks.
    h.strip([[(edge(y), level(y) - 0.016, -y * SIZE[2]), (-edge(y), level(y) - 0.016, -y * SIZE[2])] for y in ys], 0.30, True, False)
    wide = 0.196
    for j in range(-6, 6):
        x0, x1 = j * wide + 0.005, (j + 1) * wide - 0.005
        stops = [-0.6 + rnd.uniform(0, 0.25)]
        while stops[-1] < 0.6:
            stops.append(stops[-1] + rnd.uniform(0.26, 0.46))
        for a, b in zip(stops[:-1], stops[1:]):
            run = np.unique(np.clip(np.concatenate(([a + 0.001], ys[(ys > a) & (ys < b)], [b - 0.001])), ys[0], ys[-1]))
            rows = []
            for y in run:
                w = edge(y) - 0.05
                p, q = np.clip((x0, x1), -w, w)
                if q - p < 0.012:
                    continue
                rows.append((p, q, level(y), -y * SIZE[2]))
            if len(rows) < 2:
                continue
            tone = rnd.uniform(0.86, 1.0)
            c = 0.006
            R = np.array([[(q, v - 0.014, z), (q, v - c, z), (q - c, v, z), (p + c, v, z), (p, v - c, z), (p, v - 0.014, z)] for p, q, v, z in rows])
            shade = np.array([[0.4, 0.62, 1.0, 1.0, 0.62, 0.4]] * len(rows)) * tone
            wall = np.array([[np.clip((edge(-r[3] / SIZE[2]) - abs(x)) / 0.22, 0, 1) for x in (r[1], r[1], r[1], r[0], r[0], r[0])] for r in rows])
            h.strip(R, shade * (0.66 + 0.34 * wall), True, False)
    ring = [[(edge(y) + 0.02, level(y) + 0.008, -y * SIZE[2]), (max(edge(y) - 0.085, 0.004), level(y) + 0.008, -y * SIZE[2]), (max(edge(y) - 0.093, 0.004), level(y) - 0.012, -y * SIZE[2])] for y in ys]
    h.strip(ring, [[0.55, 0.92, 0.5]] * len(ys), True)
    h.save("ship_deck")


if __name__ == "__main__":
    for FULL, what in ((False, "ship"), (True, "galleon")):
        hull(what + "_hull")
        band(what + "_band")
        rail(what + "_rail")
    FULL = False
    deck()
