# Things at sea that want you dead: cracked sea stacks, the Phantom Ship and
# wreckage for the whirlpool and waterspout (see sdfkit.py).
#   blender -b --python make_hazards.py -- --only stack_a,ghost_hull
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import flat, tone, chunk, moss_on, barnacle, crust
from sdfkit import _n, _poly2
from make_nature import weather


def ang(p):
    return np.arctan2(p[:, 0], -p[:, 2])


def wob(p, s, seed=0.0):
    return np.sin(p[:, 0] * s + seed) * np.sin(p[:, 1] * s * 1.17 + seed * 2.1) * np.sin(p[:, 2] * s * 0.91 + seed * 3.3)


# ------------------------------------------------------------------ sea stacks
# One unit is four metres in game. The sea lies at y = 0; pieces share one origin.
# Slots: 0 limestone, 1 wet foot, 2 grass, 3 weed, 4 fresh rock, 9 glow, 12 barnacle, 15 white.
ROCK, WET, GRASS, WEED, FRESH = range(5)
GLOW, SHELL_, WHITE_ = 9, 12, 15


def _pillar(layers, seed):
    """Weathered beds of limestone, each worn back a little more or less than the last."""
    beds = []
    for k, (x, y, z, rx, h, rz, yaw) in enumerate(layers):
        beds.append(chunk((x, y, z), (rx, h, rz), seed + k, 0.045, 0.0, (3 * math.sin(k * 2.1), yaw, 3 * math.cos(k * 1.7))))
    f, _, _ = weather(U(*beds, k=0.030).fn, seed, 9, 4, 30, 1.0, 0.014, (0.05, 0.16), about=0.34)
    # The sea has eaten a notch all round the foot.
    return f.plus(lambda p: 0.085 * np.exp(-((p[:, 1] - 0.09) / 0.085) ** 2) - 0.03 * np.exp(-((p[:, 1] + 0.10) / 0.09) ** 2))


def turf(f, t, thick=0.05, drip=0.17, seed=1.0):
    """Grass where it could lie: on top of it, and over the edge a bit, but not down the side of whatever's next door."""
    up = lambda p: (0.38 - (f(p + (0, 0.04, 0)) - f(p - (0, 0.04, 0))) / 0.08) * 0.09
    return both(moss_on(f, t, thick, drip, seed), F(up), k=0.03)


def _cracks(paths, wide=0.046):
    """Jagged splits drawn round the pillar as (turn, height) and driven straight in."""
    segs = []
    for path in paths:
        n = len(path)
        for k in range(n - 1):
            w0 = wide * (1 - 0.75 * k / (n - 1))
            w1 = wide * (1 - 0.75 * (k + 1) / (n - 1))
            segs.append((np.array(path[k], float), np.array(path[k + 1], float), w0, w1))

    def fn(p):
        a, y = ang(p), p[:, 1]
        r = np.maximum(np.hypot(p[:, 0], p[:, 2]), 0.12)
        best = np.full(len(p), 9.0)
        for (s, e, w0, w1) in segs:
            da = (a - s[0] + math.pi) % math.tau - math.pi
            q = np.stack((da * r, y - s[1]), 1)
            b = np.stack(((e[0] - s[0]) * r, np.full(len(p), e[1] - s[1])), 1)
            t = np.clip((q * b).sum(1) / np.maximum((b * b).sum(1), 1e-9), 0, 1)
            best = np.minimum(best, np.hypot(*(q - b * t[:, None]).T) - (w0 + (w1 - w0) * t))
        return best * 0.9
    return F(fn)


def _jag(start, end, n, seed, amp=0.20):
    g = np.random.default_rng(seed)
    out = []
    for k in range(n):
        t = k / (n - 1)
        out.append((start[0] + (end[0] - start[0]) * t + (amp * (1 if k % 2 else -1) * (0.6 + 0.6 * g.random()) if 0 < k < n - 1 else 0), start[1] + (end[1] - start[1]) * t + 0.05 * (g.random() - 0.5)))
    return out


def _stack(name, f, paths, lo, hi, tops, crowns, sites, spots):
    C = _cracks(paths)
    body = cut(f, both(C, F(lambda p: -0.105 - f(p))), k=0.006)
    m = Model(name)
    dry = tone(0.80, 1.10, 0.1, 2.3)
    bed = lambda p: dry(p) * (1.0 + 0.07 * np.sin(np.floor(p[:, 1] * 6.5 + 0.35 * np.sin(p[:, 0] * 3)) * 2.4))
    m.add(both(body, above(0.20)), ROCK, None, 0.022, 7600, lo=lo, hi=hi, tone=bed)
    m.add(both(body, below(0.205)), WET, None, 0.028, 1300, lo=lo, hi=hi, tone=tone(0.55, 1.0, -0.5, 0.2))
    m.add(both(both(C.grow(0.012), F(lambda p: f(p) + 0.036)), F(lambda p: -0.115 - f(p))), GLOW, None, 0.026, 1000, lo=lo, hi=hi)
    _dress(m, body, f, lo, hi, tops, crowns, spots)
    m.bake(reach=0.55, ground=-0.45).save()
    # The same rock, already broken: 0 is the stump that stays, the rest come away.
    P = np.array(sites, float)
    g = np.random.default_rng(len(name) * 7 + len(sites))
    for i in range(len(P)):
        def cell(p, i=i):
            q = p + 0.05 * np.stack((np.sin(p[:, 1] * 11) + np.sin(p[:, 2] * 17), np.sin(p[:, 0] * 13 + 1) + np.sin(p[:, 2] * 9), np.sin(p[:, 0] * 10 + 2) + np.sin(p[:, 1] * 15)), 1)
            d = np.full(len(p), -9.0)
            for j in range(len(P)):
                if j != i:
                    n = P[j] - P[i]
                    L = np.linalg.norm(n)
                    d = np.maximum(d, (q - (P[i] + P[j]) / 2) @ (n / L))
            return d
        c = F(cell)
        part = both(f, c)
        b = Model("%s_%d" % (name, i), origin=(0, 0, 0) if i == 0 else tuple(P[i]))
        inner = lambda p, c=c: bed(p) * (1.0 + 0.32 * sm(0.03, 0.0, np.abs(c(p))) * sm(0.0, -0.05, f(p)))
        if i == 0:
            b.add(both(part, above(0.20)), ROCK, None, 0.026, 1600, lo=lo, hi=hi, tone=inner)
            b.add(both(part, below(0.205)), WET, None, 0.036, 900, lo=lo, hi=hi, tone=tone(0.55, 1.0, -0.5, 0.2))
        else:
            b.add(part, ROCK, None, 0.026, 1500, lo=lo, hi=hi, tone=inner)
            for t in tops:
                cap_ = both(turf(f, t, 0.045, 0.13, 1.0), c)
                try:
                    b.add(cap_, GRASS, None, 0.032, 380, lo=lo, hi=hi)
                except ValueError:
                    pass
        b.bake(reach=0.4).save()


def _dress(m, body, f, lo, hi, tops, crowns, spots):
    for t, at, r in crowns:
        near = F(lambda p, at=at, r=r: np.hypot(p[:, 0] - at[0], p[:, 2] - at[1]) - r)
        m.add(both(turf(f, t, 0.050, 0.17, 1.0 + t), near), GRASS, None, 0.024, 1500, lo=lo, hi=hi, tone=tone(0.80, 1.14, t - 0.2, t + 0.1))
        # What the gulls leave.
        run = lambda p, t=t: (t - 0.10 - 0.42 * np.abs(np.sin(ang(p) * 4 + t)) ** 2 * (0.5 + 0.5 * np.sin(ang(p) * 11))) - p[:, 1]
        streak = F(lambda p, t=t: np.maximum(np.maximum(run(p), p[:, 1] - t + 0.05), 0.16 - 0.30 * np.abs(np.sin(ang(p) * 9 + 1.3 * t))) * 0.5)
        m.add(both(both(f.grow(0.010) - f.grow(-0.02), streak), near), WHITE_, None, 0.029, 420, lo=lo, hi=hi)
    weed = lambda p: p[:, 1] - 0.225 - 0.060 * np.sin(ang(p) * 5 + 1) - 0.050 * np.abs(np.sin(ang(p) * 11))
    m.add(both(both(f.grow(0.022).plus(lambda p: -0.012 * np.sin(ang(p) * 23 + 2 * np.sin(p[:, 1] * 9))), F(weed), k=0.02), above(-0.16)), WEED, None, 0.024, 3200, lo=lo, hi=hi, tone=tone(0.55, 1.20, -0.05, 0.34))
    m.add(crust(f, spots, 0.042), SHELL_, None, 0.0150, 620)


def stack_a():
    """A leaning pillar with a narrow neck and a top-heavy crown."""
    f = _pillar([(0.0, -0.30, 0.0, 0.66, 0.34, 0.62, 10), (-0.02, 0.22, 0.02, 0.54, 0.26, 0.52, 34), (0.01, 0.62, 0.0, 0.50, 0.22, 0.46, 8), (0.06, 0.98, -0.02, 0.40, 0.22, 0.38, 52),
                 (0.10, 1.32, -0.03, 0.335, 0.20, 0.33, 20), (0.16, 1.64, -0.04, 0.42, 0.20, 0.40, 64), (0.20, 1.98, -0.06, 0.52, 0.22, 0.48, 30), (0.24, 2.26, -0.08, 0.44, 0.13, 0.42, 5)], 3)
    paths = []
    for k, a in enumerate((-0.5, 1.5, 3.6)):
        paths += [_jag((a, 1.95 - 0.2 * k), (a + 0.5, 0.42), 9, 20 + k), _jag((a + 0.22, 1.30), (a + 1.0, 1.72), 4, 30 + k, 0.12), _jag((a + 0.35, 0.86), (a - 0.6, 0.55), 4, 40 + k, 0.12)]
    _stack("stack_a", f, paths, (-1.0, -0.62, -1.0), (1.0, 2.62, 1.0), (2.36,), ((2.33, (0.24, -0.08), 0.62),),
           [(0, -0.25, 0), (-0.22, 0.95, 0.10), (0.30, 0.86, -0.12), (0.12, 1.50, 0.12), (0.02, 2.05, -0.22), (0.44, 2.05, 0.10)],
           [(0.66 * math.sin(a), y, -0.66 * math.cos(a), s) for a, y, s in ((0.3, 0.20, 1.2), (0.5, 0.30, 0.8), (0.38, 0.08, 0.9), (2.2, 0.26, 1.3), (2.42, 0.14, 0.9), (4.0, 0.24, 1.1), (4.2, 0.36, 0.7), (5.3, 0.18, 1.2), (5.5, 0.30, 0.8))])


def stack_b():
    """A broad stack with a lower shoulder broken off beside it."""
    main = _pillar([(0.0, -0.30, 0.0, 0.70, 0.34, 0.64, 24), (0.06, 0.24, 0.0, 0.52, 0.26, 0.54, 50), (0.10, 0.66, 0.02, 0.44, 0.24, 0.44, 14), (0.12, 1.06, 0.03, 0.40, 0.22, 0.38, 66),
                    (0.08, 1.42, 0.04, 0.44, 0.20, 0.42, 30), (0.02, 1.76, 0.04, 0.50, 0.19, 0.44, 8)], 17)
    side = _pillar([(-0.42, -0.10, -0.10, 0.36, 0.34, 0.38, 40), (-0.46, 0.42, -0.10, 0.27, 0.26, 0.29, 12), (-0.50, 0.84, -0.12, 0.25, 0.18, 0.26, 55)], 41)
    f = U(main, side, k=0.05)
    paths = []
    for k, a in enumerate((0.2, 2.3, 4.2)):
        paths += [_jag((a, 1.72 - 0.12 * k), (a - 0.45, 0.40), 8, 60 + k), _jag((a - 0.2, 1.10), (a - 1.0, 1.42), 4, 70 + k, 0.12), _jag((a - 0.3, 0.75), (a + 0.6, 0.52), 4, 80 + k, 0.12)]
    _stack("stack_b", f, paths, (-1.05, -0.62, -1.0), (1.0, 2.2, 1.0), (1.86, 0.98), ((1.85, (0.02, 0.04), 0.66), (0.94, (-0.50, -0.12), 0.34)),
           [(-0.05, -0.25, 0), (-0.50, 0.84, -0.12), (0.30, 0.86, -0.14), (0.0, 1.00, 0.22), (-0.16, 1.66, -0.06), (0.32, 1.60, 0.12)],
           [(0.7 * math.sin(a), y, -0.7 * math.cos(a), s) for a, y, s in ((0.1, 0.22, 1.2), (0.32, 0.32, 0.8), (1.9, 0.16, 1.2), (2.1, 0.30, 0.9), (3.3, 0.24, 1.3), (3.5, 0.12, 0.8), (5.0, 0.26, 1.1), (5.2, 0.14, 0.9))])


# ------------------------------------------------------------------ wreckage
# Slots as in beasts.gd DRIFT: 0 wood, 1 dark wood, 2 canvas, 4 rope, 11 iron, 14 weed.
def _splinter(tip, base, r, seed, n=7):
    """The torn end of a timber: a bundle of spikes."""
    g = np.random.default_rng(seed)
    tip, base = np.array(tip, float), np.array(base, float)
    d = _n(tip - base)
    u = _n(np.cross(d, (0.3, 1, 0.2)))
    v = np.cross(d, u)
    L = np.linalg.norm(tip - base)
    out = []
    for k in range(n):
        a = k * math.tau / n
        o = (u * math.cos(a) + v * math.sin(a)) * r * 0.62
        out.append(cap(tuple(base + o - d * r), tuple(base + o * 1.15 + d * L * (0.35 + 0.65 * g.random())), r * 0.46, r * 0.06))
    return U(*out)


def wreck_mast():
    """A mast snapped off short, with its yard and a rag of sail. Lies along z."""
    m = Model("wreck_mast")
    wood = U(cap((0, 0.05, -1.05), (0.03, 0.02, 1.00), 0.095, 0.075), _splinter((0.0, 0.10, -1.50), (0, 0.05, -1.05), 0.095, 4), k=0.01)
    m.add(wood.plus(lambda p: -0.006 * np.sin(p[:, 2] * 7 + 9 * np.arctan2(p[:, 0], p[:, 1])) * 1.0), 0, None, 0.0170, 1300, tone=tone(0.72, 1.12, -0.1, 0.16))
    yard = U(cap((-0.86, 0.02, 0.30), (0.60, 0.20, 0.62), 0.050, 0.045), _splinter((0.86, 0.25, 0.68), (0.60, 0.20, 0.62), 0.045, 9, 5), k=0.006)
    m.add(yard, 1, None, 0.0150, 620)
    m.add(U(*[tor((0.015, 0.035, z), 0.092, 0.020, "z") for z in (0.36, 0.40, 0.44, 0.48, -0.42, -0.46)], lock([(0.0, 0.12, -0.44), (0.25, 0.02, -0.55), (0.42, -0.05, -0.28), (0.66, -0.06, -0.42)], [0.018, 0.016, 0.016, 0.010], n=16)), 4, None, 0.0125, 900)
    ys = lambda p: 0.05 + 0.10 * p[:, 0] + 0.045 * np.sin(p[:, 0] * 9 + p[:, 2] * 5) - 0.10 * (p[:, 2] - 0.5)
    rag = F(lambda p: np.maximum(np.abs(p[:, 1] - ys(p)) - 0.012, np.maximum(np.abs(p[:, 0] + 0.10) - 0.56, np.maximum(0.46 + 0.2 * (p[:, 0] + 0.1) - p[:, 2], p[:, 2] - 0.98 - 0.16 * np.sin(p[:, 0] * 13) - 0.08 * np.sin(p[:, 0] * 31)))) * 0.8)
    m.add(rag, 2, None, 0.0170, 900, lo=(-0.8, -0.3, 0.3), hi=(0.6, 0.4, 1.4))
    m.add(U(*[lock([(0.05, 0.10, z), (0.12, 0.0, z + 0.04), (0.10, -0.16, z + 0.02)], [0.026, 0.022, 0.006], 0.4, (1, 0, 0), 8) for z in (-0.9, -0.7, 0.1, 0.8)]), 14, None, 0.0120, 480)
    m.bake(reach=0.4).save()


def wreck_plank():
    m = Model("wreck_plank")
    def board(c, half, yaw, seed):
        b = box(c, half, 0.008, (4, yaw, 6))
        e = F(lambda p: np.abs((p[:, 2] - c[2]) * math.cos(math.radians(yaw)) + (p[:, 0] - c[0]) * math.sin(math.radians(yaw))) - half[2] + 0.10 * np.abs(np.sin(p[:, 0] * 31 + seed)) + 0.05 * np.abs(np.sin(p[:, 0] * 73 + seed)))
        return both(b, e).plus(lambda p: 0.003 * np.sin(p[:, 0] * 90 + 2 * np.sin(p[:, 2] * 5)))
    bs = [board((0, 0.03, 0), (0.125, 0.028, 0.86), 0, 1), board((0.22, 0.02, 0.12), (0.110, 0.026, 0.60), 3, 5), None]
    bs[2] = both(box((0.08, 0.075, 0.24), (0.42, 0.024, 0.075), 0.006, (4, 0, 6)), F(lambda p: np.abs(p[:, 0] - 0.08) - 0.42 + 0.09 * np.abs(np.sin(p[:, 2] * 40 + 1))))
    m.add(U(bs[0], bs[1]), 0, None, 0.0140, 900, tone=clumps(bs[:2], 0.14, 2, 0.96))
    m.add(bs[2], 1, None, 0.0130, 340)
    m.add(U(*[ell((x, 0.099 + 0.105 * (x - 0.08), 0.24), (0.018, 0.010, 0.018)) for x in (-0.05, 0.05, 0.20, 0.28)]), 11, None, 0.0085, 200)
    m.bake(reach=0.3).save()


# ------------------------------------------------------------------ the Phantom Ship
# One unit is 3.3 m before the game's own scale. Bow at -z; the sea lies at y = 0.
# Slots: 0 planks, 1 ribs and timbers, 2 rope, 3 iron, 4 weed, 5 glow, 6 bone, 7 barnacle.
G_PLANK, G_RIB, G_ROPE, G_IRON, G_WEED, G_GLOW, G_BONE, G_SHELL = range(8)
BOW, STERN = -1.60, 1.46
ROWS = 9


def _s(z):
    return np.clip((z - BOW) / (STERN - BOW), 0.0, 1.0)


def _top(z):
    s = _s(z)
    return 0.40 + 0.17 * (1 - s) ** 2.4 + 0.10 * sm(0.55, 0.62, s) + 0.26 * sm(0.72, 0.76, s) + 0.10 * s ** 3


def _bot(z):
    s = _s(z)
    return -0.30 + 0.62 * sm(0.24, 0.0, s) ** 1.5 + 0.05 * s


def _beam(z):
    s = _s(z)
    return 0.485 * np.minimum(1.0, (s / 0.40)) ** 0.62 * (1 - 0.24 * sm(0.55, 1.0, s)) + 0.004


def _hull(g=0.0):
    def fn(p):
        z = p[:, 2]
        t, b, w = _top(z), _bot(z), _beam(z)
        k = np.clip((p[:, 1] - b) / (t - b), 0, 1.15)
        tumble = 1.0 - 0.10 * sm(0.55, 1.0, k)
        half = w * np.maximum(1 - (1 - np.clip(k, 0, 1)) ** 2.6, 0) ** 0.62 * tumble
        d = (np.abs(p[:, 0]) - half) * 0.72
        return np.maximum(np.maximum(d, b - p[:, 1]), np.maximum(BOW - z, z - STERN)) - g
    return F(fn)


def _row(p):
    t, b = _top(p[:, 2]), _bot(p[:, 2])
    return (p[:, 1] - b) / (t - b) * ROWS


def _missing(seed, count, zone=(-1.1, 1.25), rows=(3, 8)):
    """Planks that have dropped off: (side, row, from z, to z) as one field."""
    g = np.random.default_rng(seed)
    gaps = []
    for k in range(count):
        z = zone[0] + (zone[1] - zone[0]) * g.random()
        gaps.append((1 if k % 2 else -1, int(g.integers(rows[0], rows[1])), z - 0.10 - 0.22 * g.random(), z + 0.10 + 0.22 * g.random()))

    def fn(p):
        r = _row(p)
        h = (_top(p[:, 2]) - _bot(p[:, 2])) / ROWS
        out = np.full(len(p), 9.0)
        for (side, row, a, b) in gaps:
            rag = 0.035 * np.sin(p[:, 1] * 70 + row)
            d = np.maximum((np.abs(r - row - 0.5) - 0.47) * h, np.maximum(a + rag - p[:, 2], p[:, 2] - b - rag))
            out = np.minimum(out, np.maximum(d, -side * p[:, 0]))
        return out
    return F(fn)


def _breach(c, r, seed):
    """A ragged hole a cannonball left."""
    return ell(c, r).plus(lambda p: 0.045 * np.sin(np.arctan2(p[:, 1] - c[1], p[:, 2] - c[2]) * 7 + seed) + 0.03 * np.sin(np.arctan2(p[:, 1] - c[1], p[:, 2] - c[2]) * 13 + seed * 2))


def _chain(a, b, sag, n, r=0.022):
    a, b = np.array(a, float), np.array(b, float)
    out = []
    pts = [a + (b - a) * t - np.array((0, sag * 4 * t * (1 - t), 0)) for t in np.linspace(0, 1, n)]
    for k in range(n - 1):
        d = _n(pts[k + 1] - pts[k])
        rx = math.degrees(math.asin(max(-1, min(1, -d[1]))))
        ry = math.degrees(math.atan2(d[0], d[2]))
        out.append(tor(tuple((pts[k] + pts[k + 1]) / 2), r, r * 0.34, "x" if k % 2 else "y", (rx, ry, 0), (1, 1.0)))
    return U(*out)


def ghost_hull():
    m = Model("ghost_hull")
    lo, hi = (-0.62, -0.42, -1.75), (0.62, 1.25, 1.62)
    H = _hull()
    th = 0.040
    hollow = both(_hull(-th * 0.72), F(lambda p: np.maximum(-9.0, p[:, 2] - STERN + 0.05)))
    skin = F(lambda p: np.maximum(H(p) + 0.009 * (np.abs(_row(p) - np.round(_row(p))) < 0.09), -hollow(p)))
    open_top = F(lambda p: p[:, 1] - _top(p[:, 2]) + 0.02)
    skin = both(skin, open_top)
    # The bulwark is chewed down along the waist, and whole lengths of plank are gone.
    chew = F(lambda p: np.maximum(np.abs(p[:, 2] + 0.35) - 0.62, _top(p[:, 2]) - 0.13 - 0.07 * np.sin(p[:, 2] * 9 + np.sign(p[:, 0])) - 0.035 * np.sin(p[:, 2] * 31) - p[:, 1]))
    holes = U(_missing(5, 22), _breach((0.44, 0.16, -0.36), (0.22, 0.17, 0.25), 1), _breach((-0.44, 0.20, 0.42), (0.22, 0.19, 0.27), 3), _breach((-0.30, 0.22, -1.10), (0.20, 0.13, 0.17), 5), _breach((0.40, 0.42, 1.0), (0.20, 0.12, 0.16), 2))
    wins = U(*[box((x, 0.72, STERN), (0.085, 0.095, 0.10), 0.03) for x in (-0.23, 0, 0.23)], *[box((x, 0.44, STERN), (0.075, 0.065, 0.10), 0.02) for x in (-0.25, 0.25)])
    sidewin = U(*[box((0.42, 0.72, z), (0.20, 0.060, 0.055), 0.015) for z in (0.92, 1.18)]).sym()
    ports = U(*[box((0.46, 0.20, z), (0.20, 0.052, 0.058), 0.008) for z in (-0.62, -0.12, 0.22)]).sym()
    shell_ = skin - chew - holes - wins - sidewin - ports
    row = lambda p: 0.86 + 0.14 * np.sin(np.floor(_row(p)) * 2.7 + np.floor(p[:, 2] * 2.6 + np.floor(_row(p)) * 0.37) * 1.9)
    m.add(shell_, G_PLANK, None, 0.0225, 5200, lo=lo, hi=hi, tone=row)
    # Frames: they show through every gap and stand up past the broken rail like a ribcage.
    ribs = []
    for k, z in enumerate(np.linspace(-1.22, 1.22, 13)):
        extra = 0.05 + (0.20 + 0.10 * math.sin(k * 2.3) if -1.0 < z < 0.3 else 0.0)
        ribs.append(F(lambda p, z=z, extra=extra: np.maximum(np.abs(p[:, 2] - z - 0.02 * np.sign(p[:, 0])) - 0.022, p[:, 1] - _top(p[:, 2]) - extra + 0.02 + 0.10 * np.abs(np.sin(z * 9 + p[:, 0] * 1.3)))))
    tall = F(lambda p: np.abs(_hull_open(p) + 0.062) - 0.026)
    m.add(both(U(*ribs), tall), G_RIB, None, 0.0205, 2000, lo=lo, hi=(0.62, 1.30, 1.62))
    # Keel, stem, wales, quarter posts and what is left of the deck.
    keel = lock([(0, 0.60, BOW - 0.055), (0, 0.20, BOW - 0.02), (0, -0.16, BOW + 0.30), (0, -0.315, BOW + 0.80), (0, -0.31, 0.4), (0, -0.26, STERN)], [0.036, 0.040, 0.040, 0.036, 0.036, 0.036], n=30)
    wale = both(both(_hull(0.018), F(lambda p: np.abs(_row(p) - 6.0) - 0.16)), open_top) - _hull(-0.01) - holes
    wale2 = both(both(_hull(0.022), F(lambda p: np.abs(p[:, 1] - _top(p[:, 2]) + 0.02) - 0.020)), F(lambda p: -p[:, 2] + 0.30)) - _hull(-0.03)
    post = U(*[cap((x, -0.02, STERN + 0.01), (x * 1.0, 1.04, STERN + 0.03), 0.032, 0.028) for x in (-0.33, 0.33)], box((0, 0.575, STERN + 0.012), (0.34, 0.022, 0.03), 0.006), box((0, 0.90, STERN + 0.012), (0.35, 0.026, 0.035), 0.006), box((0, 0.30, STERN + 0.012), (0.33, 0.018, 0.028), 0.006),
             *[box((x, 0.72, STERN + 0.012), (0.012, 0.11, 0.02)) for x in (-0.115, 0.115)], *[box((x, 0.72, STERN + 0.005), (0.006, 0.10, 0.012)) for x in (-0.23, 0, 0.23)], *[box((x, 0.72, STERN + 0.005), (0.085, 0.006, 0.012)) for x in (-0.23, 0, 0.23)])
    m.add(U(keel, post), G_RIB, None, 0.0175, 1700)
    m.add(U(wale, wale2), G_RIB, None, 0.0205, 1300, lo=lo, hi=hi)
    deck_y = lambda p: _top(p[:, 2]) - 0.125 - 0.04 * sm(0.72, 0.76, _s(p[:, 2]))
    gone = U(_breach((0.05, 0.3, -0.62), (0.24, 0.5, 0.25), 2), _breach((-0.16, 0.3, 0.14), (0.20, 0.5, 0.22), 4), _breach((0.24, 0.8, 1.18), (0.15, 0.5, 0.16), 6))
    plank = F(lambda p: np.abs(p[:, 1] - deck_y(p)) - 0.016 + 0.006 * (np.abs(np.sin(p[:, 0] * 36)) < 0.16))
    m.add(both(both(plank, _hull(-0.022)), F(lambda p: BOW + 0.14 - p[:, 2])) - gone, G_PLANK, None, 0.0205, 1500, lo=lo, hi=hi, tone=lambda p: 0.72 + 0.12 * np.sin(np.floor(p[:, 0] * 36 / math.pi) * 2.9))
    # The step up to the sterncastle, with a door hanging open on the glow.
    wall = both(both(F(lambda p: np.abs(p[:, 2] - 0.665) - 0.018), _hull(-0.01)), F(lambda p: np.maximum(0.28 - p[:, 1], p[:, 1] - 0.84))) - box((0.05, 0.50, 0.665), (0.085, 0.155, 0.06))
    m.add(wall.plus(lambda p: 0.006 * (np.abs(np.sin(p[:, 0] * 30)) < 0.16)), G_PLANK, None, 0.0170, 700, lo=lo, hi=hi)
    rail = [cap((0.36 * s, 0.90, z), (0.37 * s, 1.02, z), 0.013) for s in (-1, 1) for z in (0.74, 0.90, 1.06, 1.30)] + [cap((0.37, 1.02, 0.72), (0.36, 1.05, 1.34), 0.018), cap((-0.37, 1.02, 0.72), (-0.37, 1.00, 1.00), 0.018), cap((-0.34, 1.06, 1.46), (0.34, 1.06, 1.46), 0.020)]
    rail += [cap((x, 0.94, 1.46), (x, 1.05, 1.46), 0.012) for x in (-0.22, -0.11, 0.0, 0.22)]
    m.add(U(*rail), G_RIB, None, 0.0135, 1200)
    # Lantern irons on the taffrail and at the bow.
    m.add(U(lock([(-0.30, 1.04, 1.46), (-0.32, 1.22, 1.50), (-0.32, 1.30, 1.60)], [0.014, 0.012, 0.010], n=10), lock([(0.30, 1.04, 1.46), (0.32, 1.22, 1.50), (0.32, 1.30, 1.60)], [0.014, 0.012, 0.010], n=10)), G_IRON, None, 0.0110, 420)
    guns = [U(cyl((0.50 * s, 0.205, z), 0.036, 0.13, 0.008, "x"), tor((0.625 * s, 0.205, z), 0.036, 0.010, "x"), tor((0.54 * s, 0.205, z), 0.038, 0.007, "x"), k=0.004) - cyl((0.66 * s, 0.205, z), 0.022, 0.06, 0, "x") for s in (-1, 1) for z in (-0.62, -0.12, 0.22)]
    m.add(U(*guns), G_IRON, None, 0.0120, 1100)
    ch = [_chain((0.40, 0.50, -0.98), (0.46, 0.28, 0.06), 0.24, 17, 0.032), _chain((-0.36, 0.52, -1.06), (-0.47, 0.34, -0.14), 0.30, 17, 0.032), _chain((0.36, 0.86, 0.80), (0.44, -0.10, 0.70), 0.02, 14, 0.032), _chain((-0.36, 0.86, 1.10), (-0.40, -0.12, 1.16), 0.02, 14, 0.032)]
    m.add(U(*ch), G_IRON, None, 0.0130, 1400)
    g = np.random.default_rng(12)
    weed = []
    for k in range(26):
        z = -1.2 + 2.5 * g.random()
        s = 1 if k % 2 else -1
        y = float(_top(np.array([z]))[0]) * (0.55 + 0.45 * g.random())
        x = 0.0
        pr = np.array([[0.7 * s, y, z]])
        while H(pr)[0] > 0.004 and abs(pr[0, 0]) > 0.02:
            pr[0, 0] -= 0.006 * s
        x = pr[0, 0]
        l = 0.14 + 0.24 * g.random()
        weed.append(lock([(x, y, z), (x + 0.022 * s, y - l * 0.5, z + 0.02 * math.sin(k)), (x + 0.004 * s, y - l, z + 0.05 * math.sin(k * 2.0))], [0.022, 0.018, 0.004], 0.4, (1, 0, 0), 8))
    m.add(U(*weed), G_WEED, None, 0.0125, 1300, tone=clumps(weed, 0.2, 4, 0.95))
    m.add(crust(H, [(0.6 * (1 if k % 2 else -1), -0.12 + 0.20 * g.random(), -1.1 + 2.3 * g.random(), 0.6 + 0.7 * g.random()) for k in range(26)], 0.030), G_SHELL, None, 0.0120, 800)
    m.bake(rays=40, reach=0.45).save()
    # The fire that lives in the hold.
    b = Model("ghost_fire")
    b.add(both(_hull(-0.085), F(lambda p: np.maximum(np.maximum(p[:, 1] - _top(p[:, 2]) + 0.17, p[:, 2] - STERN + 0.05), BOW + 0.35 - p[:, 2]))), G_GLOW, None, 0.0330, 900, lo=lo, hi=hi)
    b.save()


def _hull_open(p):
    """The hull's sides carried on upward past the rail, for the frames."""
    z = p[:, 2]
    t, b, w = _top(z), _bot(z), _beam(z)
    k = np.clip((p[:, 1] - b) / (t - b), 0, 1)
    half = w * np.maximum(1 - (1 - k) ** 2.6, 0) ** 0.62 * (1.0 - 0.10 * sm(0.55, 1.0, k)) - 0.10 * np.maximum(p[:, 1] - t, 0)
    return np.maximum((np.abs(p[:, 0]) - half) * 0.72, b - p[:, 1])


def ghost_rig():
    """Masts, yards, rope and the wheel. Same origin as ghost_hull."""
    m = Model("ghost_rig")
    wood = [cap((0, 0.0, -0.22), (0.05, 1.55, -0.16), 0.048, 0.040), cap((0.05, 1.55, -0.16), (0.10, 2.55, -0.06), 0.032, 0.020)]
    mast = U(*wood, _splinter((0.115, 2.74, -0.03), (0.10, 2.55, -0.06), 0.022, 3, 5))
    m.add(mast, G_RIB, None, 0.0145, 1500)
    yards = [cap((-0.80, 1.52, -0.24), (0.86, 1.36, -0.20), 0.026, 0.026), cap((-0.56, 2.24, -0.16), (0.40, 2.05, -0.10), 0.020), _splinter((0.60, 2.01, -0.09), (0.40, 2.05, -0.10), 0.020, 8, 5)]
    # The mizzen went over the side and is still tied on.
    yards += [cap((0, 0.4, 0.98), (-0.02, 1.32, 1.04), 0.036, 0.032), _splinter((-0.03, 1.50, 1.05), (-0.02, 1.32, 1.04), 0.032, 5, 6), cap((-0.06, 1.30, 1.10), (-0.86, 0.06, 1.24), 0.030, 0.020), _splinter((0.02, 1.44, 1.09), (-0.06, 1.30, 1.10), 0.030, 6, 5), cap((-0.70, 0.62, 0.92), (-0.50, 0.50, 1.52), 0.014)]
    # A bowsprit that ends too soon, and its tip hanging by a line.
    yards += [cap((0, 0.50, -1.45), (0.02, 0.76, -1.98), 0.036, 0.030), _splinter((0.03, 0.86, -2.16), (0.02, 0.76, -1.98), 0.030, 7, 6), cap((0.05, 0.40, -2.06), (0.09, 0.06, -2.16), 0.022, 0.012)]
    m.add(U(*yards), G_RIB, None, 0.0130, 2200)
    # Crow's nest with half its staves gone.
    nest = [tor((0.052, y, -0.155), r, 0.012, "y") for y, r in ((1.60, 0.105), (1.76, 0.130))] + [cap((0.052 + 0.105 * math.sin(a), 1.60, -0.155 + 0.105 * math.cos(a)), (0.052 + 0.130 * math.sin(a), 1.76 - (0.07 if k % 3 == 0 else 0), -0.155 + 0.130 * math.cos(a)), 0.011) for k, a in enumerate(np.linspace(0, math.tau, 12)[:-2])]
    m.add(U(*nest, cyl((0.052, 1.60, -0.155), 0.10, 0.010)), G_PLANK, None, 0.0110, 1500)
    ropes = []
    for s in (-1, 1):
        for k, z in enumerate((-0.42, -0.20, 0.02)):
            ropes.append(cap((0.43 * s, 0.42, z), (0.052 + 0.05 * s, 1.58, -0.155), 0.0065))
        for y in (0.60, 0.74, 0.88, 1.02, 1.16, 1.30):
            t = (y - 0.42) / 1.16
            a = np.array((0.43 * s, 0.42, -0.42)) * (1 - t) + np.array((0.052 + 0.05 * s, 1.58, -0.155)) * t
            b = np.array((0.43 * s, 0.42, 0.02)) * (1 - t) + np.array((0.052 + 0.05 * s, 1.58, -0.155)) * t
            if not (s > 0 and y in (0.88, 1.16)):
                ropes.append(cap(tuple(a), tuple(b - np.array((0, 0.02, 0))), 0.0055))
    ropes += [lock([(0.02, 0.74, -1.94), (0.06, 1.20, -1.15), (0.09, 2.30, -0.14)], [0.006] * 3, n=16), lock([(0.09, 2.30, -0.10), (0.02, 1.70, 0.50), (-0.02, 1.30, 1.04)], [0.006] * 3, n=16), lock([(0.03, 0.78, -2.02), (0.05, 0.60, -2.06), (0.05, 0.40, -2.06)], [0.007] * 3, n=8), lock([(-0.02, 1.36, 1.04), (-0.10, 1.38, 1.09), (-0.10, 1.26, 1.10)], [0.012] * 3, n=8)]
    ropes += [lock([(x, y, z), (x + 0.03, y - l * 0.6, z + 0.02), (x - 0.01, y - l, z)], [0.006, 0.006, 0.009], n=8) for x, y, z, l in ((-0.70, 1.50, -0.24, 0.55), (0.74, 1.37, -0.20, 0.42), (-0.40, 2.20, -0.15, 0.45), (0.30, 2.06, -0.10, 0.62))]
    m.add(U(*ropes), G_ROPE, None, 0.0085, 2600)
    c = np.array((0, 0.93, 0.80))
    wheel = [tor(tuple(c), 0.090, 0.010, "z"), cyl(tuple(c), 0.022, 0.02, 0.004, "z")] + [cap(tuple(c), tuple(c + np.array((0.125 * math.sin(a), 0.125 * math.cos(a), 0))), 0.0075) for a in np.linspace(0, math.tau, 9)[:-2]] + [cap((0, 0.70, 0.83), (0, 0.93, 0.83), 0.022, 0.018)]
    m.add(U(*wheel), G_RIB, None, 0.0095, 1300)
    m.bake(rays=32, reach=0.3).save()


def ghost_figure():
    """A drowned seabird for a figurehead: skull, spine and wing bones. Unit scale; faces -z."""
    m = Model("ghost_figure")
    skull = U(ell((0, 0.62, -0.62), (0.165, 0.17, 0.22)), ell((0, 0.60, -0.42), (0.11, 0.12, 0.14)), k=0.06)
    beak = lock([(0, 0.62, -0.76), (0, 0.63, -1.05), (0, 0.55, -1.30), (0, 0.42, -1.36)], [0.105, 0.080, 0.048, 0.010], n=18)
    top = U(skull, beak, k=0.05)
    top = cut(top, ell((0.135, 0.65, -0.68), (0.085, 0.080, 0.085)).sym(), k=0.02)
    top = cut(top, ell((0.055, 0.665, -0.93), (0.030, 0.018, 0.060)).sym(), k=0.01)
    top = U(top, cap((0.10, 0.76, -0.66), (0.20, 0.71, -0.60), 0.032, 0.020).sym(), k=0.03)
    jaw = lock([(0.09, 0.47, -0.50), (0.075, 0.38, -0.76), (0.03, 0.30, -1.02), (0, 0.28, -1.12)], [0.036, 0.034, 0.026, 0.012], n=14).sym()
    m.add(U(top, jaw), G_BONE, None, 0.0165, 2600, tone=tone(0.74, 1.12, 0.3, 0.8))
    m.add(ell((0.118, 0.65, -0.68), 0.044).sym(), G_GLOW, None, 0.0130, 240)
    spine = [ell((0, 0.60 - 0.02 * k - 0.010 * k * k, -0.34 + 0.13 * k), (0.060, 0.066, 0.052)) for k in range(8)]
    spine += [cap((0, 0.62 - 0.02 * k - 0.010 * k * k, -0.34 + 0.13 * k), (0, 0.72 - 0.02 * k - 0.010 * k * k, -0.30 + 0.13 * k), 0.022, 0.010) for k in range(8)]
    ribs = [lock([(0.03, 0.52 - 0.09 * k, 0.02 + 0.12 * k), (0.22 - 0.02 * k, 0.40 - 0.10 * k, -0.02 + 0.12 * k), (0.17, 0.18 - 0.10 * k, -0.04 + 0.12 * k)], [0.024, 0.022, 0.012], n=10).sym() for k in range(4)]
    wing = [cap((0.10, 0.50, 0.02), (0.40, 0.74, 0.30), 0.040, 0.034), cap((0.40, 0.74, 0.30), (0.52, 0.98, 0.95), 0.034, 0.024)]
    wing += [lock([(0.40 + 0.024 * k, 0.74 + 0.048 * k, 0.30 + 0.13 * k), (0.46 + 0.02 * k, 0.60 + 0.045 * k, 0.60 + 0.15 * k), (0.44 + 0.02 * k, 0.40 + 0.05 * k, 0.86 + 0.17 * k)], [0.024, 0.020, 0.006], n=9) for k in range(6)]
    m.add(U(U(*spine), U(*ribs), U(*wing).sym(), k=0.012), G_BONE, None, 0.0175, 4200, tone=tone(0.70, 1.10, 0.1, 0.9))
    m.bake(rays=40, reach=0.4).save()


def ghost_shot():
    """What the Phantom's guns throw. Faces -z, about 0.7 across."""
    m = Model("ghost_shot")
    skull = U(ell((0, 0.05, 0.02), (0.33, 0.32, 0.35)), ell((0, -0.16, -0.16), (0.21, 0.20, 0.20)), k=0.07)
    skull = U(skull, ell((0.20, -0.04, -0.20), (0.11, 0.075, 0.10)).sym(), k=0.05)
    skull = cut(skull, ell((0.125, 0.045, -0.31), (0.092, 0.088, 0.11), (0, 0, -10)).sym(), k=0.02)
    skull = cut(skull, ext((0, -0.105, -0.36), [(-0.045, -0.04), (0.045, -0.04), (0, 0.05)], 0.09), k=0.015)
    teeth = F(lambda p: np.maximum(np.abs(((p[:, 0] + 0.022) % 0.044) - 0.022) - 0.006, np.maximum(np.abs(p[:, 1] + 0.262) - 0.045, p[:, 2] + 0.16)))
    skull = skull - teeth - box((0, -0.262, -0.34), (0.12, 0.007, 0.12))
    m.add(skull, G_BONE, None, 0.0165, 2200, tone=tone(0.72, 1.12, -0.35, 0.3))
    m.add(ell((0.118, 0.042, -0.235), 0.055).sym(), G_GLOW, None, 0.0140, 220)
    m.bake(reach=0.3).save()


CAST = (stack_a, stack_b, wreck_mast, wreck_plank, ghost_hull, ghost_rig, ghost_figure, ghost_shot)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("HAZARDS DONE")
