# Landmarks and clutter that give each of the older islands its own face (see sdfkit.py).
#   blender -b --python make_isles.py -- --only fallen_head,menhir
# Slots: 0 stone, 1 dark stone, 2 moss, 3 wood, 4 dark wood, 5 glow, 6 leaf, 7 red,
# 8 brass, 9 paint, 10 ink, 11 iron, 12 shell, 13 straw, 14 coral, 15 white.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import flat, tone, chunk, moss_on
from sdfkit import _n

STONE, DSTONE, MOSS, WOOD, DWOOD, GLOW, LEAF, RED, BRASS_, PAINT, INK, IRON, SHELL, STRAW, CORAL = range(15)


def grain(f, amp=0.008, s=30.0, axis=1):
    return f.plus(lambda p: -amp * np.sin(p[:, axis] * s + 3 * np.sin(p[:, (axis + 1) % 3] * 7)))


def rough(f, amp=0.02, s=9.0, seed=0.0):
    return f.plus(lambda p: amp * (np.sin(p[:, 0] * s + seed) * np.sin(p[:, 1] * s * 1.13 + seed * 2) * np.sin(p[:, 2] * s * 0.93 + seed * 3) + 0.5 * np.sin(p[:, 0] * s * 2.3 + 1) * np.sin(p[:, 1] * s * 2.1 + seed) * np.sin(p[:, 2] * s * 2.6)))


# ------------------------------------------------------------------ stone
def fallen_head():
    """A colossus, sunk to the cheek. Three units across; faces -z."""
    m = Model("fallen_head")
    c = np.array((0, 0.55, 0))
    skull = U(ell((0, 0.80, 0.10), (0.98, 1.10, 1.02)), ell((0, 0.20, -0.25), (0.78, 0.70, 0.78)), k=0.25)
    brow = lock([(-0.72, 0.92, -0.62), (-0.36, 1.02, -0.92), (0, 0.94, -0.98), (0.36, 1.02, -0.92), (0.72, 0.92, -0.62)], [0.10, 0.17, 0.12, 0.17, 0.10], n=26)
    nose = U(cap((0, 0.92, -0.90), (0, 0.46, -1.14), 0.11, 0.17), ell((0.11, 0.42, -1.06), (0.10, 0.09, 0.11)).sym(), k=0.06)
    lips = U(lock([(-0.34, 0.06, -0.86), (0, 0.13, -1.02), (0.34, 0.06, -0.86)], [0.05, 0.085, 0.05], n=14), lock([(-0.28, -0.03, -0.84), (0, -0.05, -0.98), (0.28, -0.03, -0.84)], [0.05, 0.10, 0.05], n=14), k=0.02)
    cheek = ell((0.46, 0.36, -0.66), (0.27, 0.26, 0.24)).sym()
    f = U(U(U(skull, brow, k=0.10), nose, k=0.08), U(cheek, lips, k=0.04), k=0.09)
    f = cut(f, ell((0.36, 0.72, -0.98), (0.23, 0.115, 0.20), (0, -18, 0)).sym(), k=0.05)
    f = U(f, ell((0.355, 0.715, -0.80), (0.19, 0.105, 0.12), (0, -18, 0)).sym(), k=0.012)
    f = U(f, cut(ell((1.00, 0.52, 0.06), (0.13, 0.32, 0.20), (0, -12, 6)), ell((1.10, 0.54, 0.0), (0.08, 0.20, 0.11), (0, -12, 6)), k=0.03).sym(), k=0.05)
    # A band of carved waves, a crack, and one side broken away.
    hair = both(ell((0, 0.86, 0.12), (1.06, 1.13, 1.08)), above(1.30, (0, 0.30)), k=0.03).plus(lambda p: -0.030 * np.cos(np.arctan2(p[:, 0], -p[:, 2]) * 15 + p[:, 1] * 6))
    f = U(f, hair, k=0.02)
    crack = lock([(0.50, 1.95, -0.30), (0.62, 1.40, -0.78), (0.44, 1.10, -1.02), (0.60, 0.72, -0.95), (0.52, 0.40, -1.0)], [0.055, 0.040, 0.034, 0.026, 0.012], n=26)
    f = cut(f, crack, k=0.02)
    f = cut(f, chunk((-0.95, 1.72, 0.35), (0.62, 0.48, 0.62), 3, 0.05, 0.03, (12, 20, 30)), k=0.02)
    f = rough(f, 0.018, 8.0, 1.0)
    turned = both(f.rot((-10, 0, 16), (0, 0.4, 0)), above(-0.10), k=0.01)
    lo, hi = (-1.6, -0.15, -1.6), (1.6, 2.3, 1.6)
    m.add(turned, STONE, None, 0.034, 6200, lo=lo, hi=hi, tone=tone(0.74, 1.06, -0.1, 1.9))
    m.add(both(moss_on(turned, 1.30, 0.045, 0.16, 2.0), above(0.9)), MOSS, None, 0.034, 2400, lo=lo, hi=hi)
    m.add(both(moss_on(turned, -0.04, 0.05, 0.10, 5.0), below(0.42)) & above(-0.10), MOSS, None, 0.036, 1500, lo=lo, hi=hi)
    m.bake(reach=0.9, ground=-0.05).save()


def statue_hand():
    """The same colossus, reaching up out of the sand."""
    m = Model("statue_hand")
    palm = U(ell((0, 0.92, 0), (0.42, 0.50, 0.20)), cap((0.02, -0.15, 0.03), (0, 0.62, 0), 0.27, 0.29), k=0.14)
    fing = []
    for k, (x, l, b) in enumerate(((-0.33, 0.62, 0.30), (-0.11, 0.78, 0.18), (0.12, 0.74, 0.24), (0.33, 0.30, 0.40))):
        fing.append(lock([(x * 0.95, 1.18, 0), (x * 1.15, 1.18 + l * 0.52, -0.03 - b * 0.2), (x * 1.22, 1.18 + l, -b * 0.8)], [0.125, 0.115, 0.095], n=10))
    thumb = lock([(0.30, 0.72, -0.04), (0.60, 0.92, -0.16), (0.68, 1.22, -0.22)], [0.17, 0.135, 0.095], n=10)
    f = U(U(palm, *fing, k=0.05), thumb, k=0.09)
    f = cut(f, chunk((0.40, 1.66, -0.12), (0.22, 0.20, 0.30), 5, 0.02, 0.02, (0, 0, 20)), k=0.01)
    f = both(rough(f.rot((8, -24, 12), (0, 0.2, 0)), 0.013, 11.0, 2.0), above(-0.16))
    m.add(f, STONE, None, 0.024, 3400, tone=tone(0.74, 1.06, -0.1, 1.9))
    m.add(both(moss_on(f, 0.10, 0.04, 0.12, 1.0), below(0.62)) & above(-0.16), MOSS, None, 0.026, 900)
    m.bake(reach=0.6, ground=-0.1).save()


def menhir():
    """A standing stone with a wind-spiral cut into it that still holds some light."""
    m = Model("menhir")
    f = loft([(-0.15, 0.42, 0.26, 0, 3.2), (0.5, 0.44, 0.27, 0, 3.0), (1.4, 0.38, 0.23, 0.02, 3.0), (2.1, 0.31, 0.19, 0.03, 2.8), (2.55, 0.17, 0.12, 0.05, 2.6)], 0.05, 3.0)
    f = rough(f, 0.022, 7.0, 3.0)
    sp = []
    q = np.linspace(0, 1, 40)
    pts = [(math.cos(t * 13.2) * (0.030 + 0.185 * t), 1.52 + math.sin(t * 13.2) * (0.030 + 0.185 * t)) for t in q]
    groove = U(*[cap((a[0], a[1], -0.24), (b[0], b[1], -0.24), 0.020) for a, b in zip(pts, pts[1:])])
    groove = F(lambda p, g=groove: g(np.stack((p[:, 0], p[:, 1], np.full(len(p), -0.24)), 1)))
    marks = U(*[cap((-0.16 + 0.08 * k, 0.94, -0.3), (-0.16 + 0.08 * k, 1.08 - 0.03 * (k % 2), -0.3), 0.016) for k in range(5)])
    marks = F(lambda p, g=marks: g(np.stack((p[:, 0], p[:, 1], np.full(len(p), -0.3)), 1)))
    gr = both(U(groove, marks), front(0.0))
    m.add(cut(f, both(gr, f.grow(0.05) - f.grow(-0.022))), STONE, None, 0.0175, 3000, tone=tone(0.74, 1.08, 0.0, 2.3))
    m.add(both(both(gr.grow(0.003), f.grow(-0.016)), F(lambda p: -f(p) - 0.036)), GLOW, None, 0.0125, 1500)
    m.add(moss_on(f, 2.20, 0.035, 0.18, 1.0), MOSS, None, 0.021, 700)
    m.add(both(moss_on(f, 0.02, 0.05, 0.10, 4.0), below(0.36)), MOSS, None, 0.024, 560)
    m.bake(reach=0.5, ground=0.0).save()


def _pillar(h, r, g, lean=(0.0, 0.0), hidden=None):
    """One six-sided column: bevelled down its corners, split across every so often, and a top that broke where it liked.
    hidden: how high each side's got a neighbour against it."""
    corner = np.arange(6) * math.tau / 6 + g.uniform(-0.07, 0.07, 6)
    reach = r * g.uniform(0.955, 1.02, 6)
    pts = np.stack((np.sin(corner) * reach, np.cos(corner) * reach), 1)
    ring, face = [], []
    for k in range(6):
        for o in (5, 1):
            d = pts[(k + o) % 6] - pts[k]
            ring.append(pts[k] + d * 0.085)
    ring = np.array(ring)                       # each corner's two edges: end of the side before it, start of its own
    for k in range(6):
        for o in (5, 1):
            a, b = pts[k], pts[(k + o) % 6]
            n = np.array([(b - a)[1], -(b - a)[0]])
            n = n * np.sign(n @ (a + b))
            face.append(n / np.linalg.norm(n))
    face = np.array(face)
    rows = [(-0.10, 1.0, 0.0, 0, 0)]            # height, how wide, which way the normal tips, x and z off
    y = g.uniform(0.20, 0.55)
    ox = oz = 0.0
    wide = 1.0
    while y < h - 0.16:
        rows += [(y - 0.016, wide, 0.0, ox, oz), (y, wide * 0.945, -0.5, ox, oz)]
        wide, ox, oz = g.uniform(0.965, 1.015), g.uniform(-0.005, 0.005), g.uniform(-0.005, 0.005)
        rows += [(y + 0.003, wide * 0.950, 0.6, ox, oz), (y + 0.018, wide, 0.0, ox, oz)]
        y += g.uniform(0.24, 0.62)
    rows += [(h - 0.030, wide, 0.0, ox, oz), (h - 0.008, wide * 0.975, 0.8, ox, oz), (h, wide * 0.925, 2.5, ox, oz)]
    P, N, T = [], [], []
    for q, w, tip, x, z in rows:
        slope = np.clip((q - h + 0.20) / 0.20, 0, 1)
        up = q + slope * (ring @ np.array(lean))
        P += list(np.stack((ring[:, 0] * w + x, up, ring[:, 1] * w + z), 1))
        n = np.stack((face[:, 0], np.full(12, tip), face[:, 1]), 1)
        N += list(n / np.linalg.norm(n, axis=1, keepdims=True))
    for i in range(len(rows) - 1):
        for k in range(12):
            a, b = i * 12 + k, i * 12 + (k + 1) % 12
            if hidden is not None and k % 2 == 1 and hidden[(k - 1) // 2] > rows[i + 1][0] + 0.03:
                continue
            T += [(a, a + 12, b), (b, a + 12, b + 12)]
    # The top: a shallow dish, not quite flat.
    top = (len(rows) - 1) * 12
    m0 = len(P)
    tilt = np.array([-lean[0], 1.0, -lean[1]])
    tilt = tilt / np.linalg.norm(tilt)
    for w, dip in ((0.90, 0.0), (0.45, -0.010)):
        a = ring * w * wide
        lump = g.uniform(-0.006, 0.006, 12)
        P += list(np.stack((a[:, 0] + ox, h + dip + a @ np.array(lean) + lump, a[:, 1] + oz), 1))
        N += [tilt + g.normal(size=3) * 0.05 for _ in range(12)]
    P.append(np.array([ox, h - 0.014, oz]))
    N.append(tilt)
    for k in range(12):
        k2 = (k + 1) % 12
        T += [(top + k, m0 + k, top + k2), (top + k2, m0 + k, m0 + k2), (m0 + k, m0 + 12 + k, m0 + k2), (m0 + k2, m0 + 12 + k, m0 + 12 + k2), (m0 + 12 + k, m0 + 24, m0 + 12 + k2)]
    P, N, T = np.array(P), np.array(N), np.array(T)
    N = N / np.linalg.norm(N, axis=1, keepdims=True)
    # All the same way round: whichever way agrees with its own normals.
    f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    back = (f * N[T].sum(1)).sum(1) < 0
    T[back] = T[back][:, ::-1]
    return P, N, T


def basalt_columns():
    """Six-sided columns, stepped like organ pipes, with what's come off them lying about at the bottom."""
    m = Model("basalt_columns")
    g = np.random.default_rng(7)
    at = {}
    for ix in range(-3, 4):
        for iz in range(-2, 3):
            x, z = (ix + 0.5 * (iz % 2)) * 0.36, iz * 0.312
            d = math.hypot(x * 0.8, z)
            if d <= 1.05:
                at[(ix, iz)] = (x, z, max(0.22, 2.15 - d * 1.5 + 0.55 * (g.random() - 0.5)))
    P, N, T, B = [], [], [], []
    def put(p, n, t, b):
        T.append(t + sum(len(q) for q in P))
        P.append(p), N.append(n), B.append(b)
    for x, z, h in at.values():
        hidden = []
        for k in range(6):
            a = (k + 0.5) * math.tau / 6
            nx, nz = x + math.sin(a) * 0.36, z + math.cos(a) * 0.36
            hidden.append(max([q[2] - 0.08 for q in at.values() if math.hypot(q[0] - nx, q[1] - nz) < 0.09] or [0.0]))
        p, n, t = _pillar(h, 0.206, g, g.uniform(-0.34, 0.34, 2) * (g.random() < 0.6), hidden)
        tone_ = g.uniform(0.80, 1.06)
        put(p + (x, 0, z), n, t, tone_ + 0.18 * sm(0.2, 2.0, p[:, 1]))
    for x, z, turn, ln in ((-0.95, 0.98, 25, 0.55), (0.55, 1.12, 100, 0.42), (1.38, 0.55, 62, 0.62), (-1.45, 0.20, 140, 0.36), (0.98, -0.98, 10, 0.5)):
        p, n, t = _pillar(ln, 0.185, g, g.uniform(-0.3, 0.3, 2))
        a = math.radians(turn)
        flat_ = np.array(((1, 0, 0), (0, 0, 1), (0, -1, 0)), float)      # on its side
        roll = np.array(((math.cos(a), 0, math.sin(a)), (0, 1, 0), (-math.sin(a), 0, math.cos(a))))
        R = flat_ @ roll
        put(p @ R + (x, 0.13, z), n @ R, t, np.full(len(p), g.uniform(0.78, 0.98)))
    P, N, T, B = np.concatenate(P), np.concatenate(N), np.concatenate(T), np.concatenate(B)
    m.raw(P, N, T, DSTONE, tone=lambda p, B=B: B)
    m.bake(reach=0.5, ground=0.0).save()


def obsidian():
    m = Model("obsidian")
    g = np.random.default_rng(3)
    sh = []
    for k in range(7):
        a = k * 2.4
        r = 0.05 + 0.10 * k ** 0.5
        l = 1.25 - 0.13 * k
        d = _n((math.cos(a) * (0.12 + 0.09 * k), 1.0, math.sin(a) * (0.12 + 0.09 * k)))
        c = np.array((math.cos(a) * r, -0.1, math.sin(a) * r))
        f = cap(tuple(c), tuple(c + d * l), 0.17 - 0.008 * k, 0.10)
        for _ in range(7):
            n = _n(g.normal(size=3) * (1, 0.25, 1))
            f = both(f, F(lambda p, n=n, c=c, d=d, w=0.085 + 0.03 * g.random(): (p - c - ((p - c) @ d)[:, None] * d) @ n - w))
        tip = _n(d + g.normal(size=3) * 0.7)
        f = both(f, F(lambda p, c=c, d=d, l=l, t=tip: (p - (c + d * l * 0.93)) @ t))
        sh.append(f)
    m.add(U(*sh), INK, None, 0.0170, 1500, tone=lambda p: 1.0 + 1.5 * sm(0.3, 1.2, p[:, 1]), crease=20)
    m.bake(reach=0.4, ground=0.0).save()


def char_tree():
    """What the volcano left."""
    m = Model("char_tree")
    parts = [lock([(0, -0.1, 0), (0.06, 0.8, 0.02), (-0.05, 1.6, 0.05), (0.10, 2.35, 0.0)], [0.20, 0.145, 0.115, 0.060], n=20)]
    g = np.random.default_rng(12)
    for k in range(8):
        a = k * 2.4 + 0.4
        y = 1.05 + k * 0.17
        r = 0.62 - k * 0.035
        o = np.array((math.cos(a), 0, math.sin(a)))
        b = np.array((0.02, y, 0.03))
        parts.append(lock([tuple(b), tuple(b + o * r * 0.5 + (0, 0.12, 0)), tuple(b + o * r + (0, 0.42, 0)), tuple(b + o * r * 1.12 + (0, 0.72, 0))], [0.066, 0.048, 0.030, 0.008], n=12))
        t = np.array((-math.sin(a), 0, math.cos(a)))
        parts.append(lock([tuple(b + o * r * 0.62 + (0, 0.20, 0)), tuple(b + o * r * 0.8 + t * 0.20 + (0, 0.34, 0)), tuple(b + o * r * 0.85 + t * 0.30 + (0, 0.55, 0))], [0.030, 0.022, 0.006], n=8))
    for k in range(5):
        a = k * math.tau / 5
        parts.append(lock([(0, 0.18, 0), (math.cos(a) * 0.26, 0.02, math.sin(a) * 0.26), (math.cos(a) * 0.46, -0.08, math.sin(a) * 0.46)], [0.10, 0.065, 0.02], n=8))
    f = grain(U(*parts, k=0.035), 0.010, 22.0)
    m.add(f, DWOOD, None, 0.0190, 3400, tone=lambda p: 0.55 + 0.25 * sm(0.2, 2.6, p[:, 1]))
    ember = both(f.grow(-0.004), F(lambda p: 0.55 - np.sin(p[:, 1] * 17 + np.sin(p[:, 0] * 30) * 1.4) * np.sin(p[:, 2] * 23 + p[:, 1] * 8))) & below(1.1)
    m.add(cut(ember.grow(0.007), f.grow(-0.02)), GLOW, None, 0.0170, 620)
    m.bake(reach=0.5, ground=0.0).save()


def chalk_arch():
    """A sea arch of white chalk, banded with flint. Six by four in game."""
    m = Model("chalk_arch")
    f = U(lock([(-1.15, -0.4, 0), (-1.10, 0.7, 0.03), (-0.62, 1.52, 0.0), (0.05, 1.78, -0.03), (0.72, 1.50, 0.0), (1.05, 0.7, 0.04), (1.18, -0.4, 0)], [0.56, 0.42, 0.36, 0.35, 0.38, 0.44, 0.62], n=34), ell((-1.10, 1.45, 0.02), (0.34, 0.42, 0.32)), k=0.12)
    strata = lambda p: -0.020 * np.sin(p[:, 1] * 11 + 1.6 * np.sin(p[:, 0] * 3 + p[:, 2] * 2)) * (0.4 + 0.6 * np.sin(p[:, 1] * 3.1 + p[:, 0])) - 0.007 * np.sin(p[:, 1] * 41 + p[:, 0] * 3)
    f = rough(f.plus(strata), 0.050, 5.0, 2.0)
    lo, hi = (-1.72, -0.4, -0.9), (1.75, 2.3, 0.9)
    f = both(f, above(-0.36))
    m.add(f, 15, None, 0.030, 4600, lo=lo, hi=hi, tone=lambda p: 0.80 + 0.20 * sm(-0.2, 1.4, p[:, 1]) + 0.05 * np.sin(p[:, 1] * 17))
    turf = both(f.grow(0.035), F(lambda p: 1.80 - 0.10 * np.abs(np.sin(p[:, 0] * 7 + 1)) - 0.06 * np.abs(np.sin(p[:, 2] * 9)) - p[:, 1]), k=0.02)
    m.add(turf, LEAF, None, 0.028, 1100, lo=lo, hi=hi)
    m.bake(reach=0.8).save()


def gull_nest():
    m = Model("gull_nest")
    g = np.random.default_rng(1)
    tw = []
    for k in range(46):
        a = g.random() * math.tau
        r = 0.27 + 0.10 * g.random()
        y = 0.03 + 0.16 * g.random()
        d = 0.30 + 0.25 * g.random()
        tw.append(cap((math.cos(a) * r, y, math.sin(a) * r), (math.cos(a + d) * (r + 0.02), y + 0.05 * (g.random() - 0.3), math.sin(a + d) * (r + 0.02)), 0.015, 0.009))
    m.add(U(*tw), STRAW, None, 0.0115, 2200, tone=clumps(tw, 0.22, 2, 0.98))
    m.add(rev((0, 0, 0), [(0, 0), (0.33, 0.0), (0.37, 0.12), (0.28, 0.17), (0.20, 0.08), (0, 0.055)], 0.01), STRAW, None, 0.0140, 420, tone=flat(0.72))
    m.add(U(*[ell((x, 0.115, z), (0.062, 0.078, 0.062), (18, 0, r)) for x, z, r in ((-0.07, 0.03, 20), (0.075, 0.05, -14), (0.01, -0.08, 4))]), SHELL, None, 0.0110, 420)
    m.bake(reach=0.25).save()


# ------------------------------------------------------------------ wind
def pinwheel():
    """The post; the sails are pin_rotor, which spins about z at (0, 2.05, -0.16)."""
    m = Model("pinwheel")
    m.add(grain(lock([(0, -0.1, 0), (0.03, 1.0, 0), (0, 2.05, 0)], [0.062, 0.050, 0.040], n=12)), WOOD, None, 0.0130, 420, tone=tone(0.82, 1.05, 0, 2))
    m.add(U(cap((0, 2.05, 0.16), (0, 2.05, -0.15), 0.032), ext((0, 2.05, 0.36), [(-0.20, -0.02), (-0.05, -0.04), (0.14, -0.17), (0.08, 0), (0.14, 0.17), (-0.05, 0.04), (-0.20, 0.02)], 0.012, 0.006, "x")), PAINT, None, 0.0115, 420)
    m.add(tor((0, 1.90, 0), 0.055, 0.014, "y") | tor((0, 0.35, 0), 0.070, 0.016, "y"), BRASS_, None, 0.0100, 420)
    m.ribbon([(0.03, 1.88, 0.03), (0.20, 1.72, 0.16), (0.24, 1.50, 0.30), (0.40, 1.36, 0.40)], [0.015, 0.045, 0.045, 0.020], (0.6, 0.3, 0.7), RED, None, 0.010, 14)
    m.bake(reach=0.3).save()
    r = Model("pin_rotor")
    for k in range(6):
        a = k * math.tau / 6
        o, t = np.array((math.sin(a), math.cos(a), 0)), np.array((math.cos(a), -math.sin(a), 0))
        blade = lock([tuple(o * 0.05), tuple(o * 0.26 + t * 0.05 + (0, 0, -0.05)), tuple(o * 0.48 + t * 0.13 + (0, 0, -0.02))], [0.035, 0.125, 0.070], 0.13, tuple(np.array((0, 0, -1.0)) + t * 0.55), 12)
        r.add(blade, (RED, 15, PAINT)[k % 3], None, 0.0095, 240)
    r.add(ell((0, 0, -0.03), (0.062, 0.062, 0.050)), BRASS_, None, 0.0095, 160)
    r.bake(reach=0.2).save()


# ------------------------------------------------------------------ folk
def bleacher():
    """Three rows of rough benches. People sit at (x, 0.52/0.92/1.32, 0.45/-0.05/-0.55), facing +z."""
    m = Model("bleacher")
    b = []
    for r in range(3):
        y, z = 0.44 + 0.40 * r, 0.45 - 0.50 * r
        b.append(grain(box((0, y, z), (1.55, 0.035, 0.17), 0.012), 0.004, 40.0, 2))
        b.append(grain(box((0, y - 0.22, z + 0.02), (1.50, 0.13, 0.018), 0.008), 0.004, 40.0, 1))
    m.add(U(*b), WOOD, None, 0.0180, 1900, tone=clumps(b, 0.12, 2, 1.0))
    fr = []
    for x in (-1.40, 0, 1.40):
        fr += [cap((x, -0.5, 0.58), (x, 0.42, 0.56), 0.050), cap((x, -0.5, -0.66), (x, 1.24, -0.64), 0.050), cap((x, 0.24, 0.62), (x, 1.20, -0.66), 0.045), cap((x, -0.1, -0.64), (x, 0.40, 0.54), 0.038)]
    m.add(U(*fr), DWOOD, None, 0.0170, 1500)
    m.bake(reach=0.5).save()


def totem():
    """Two carved brutes, one on the other's head."""
    m = Model("totem")
    def face(y, s, slot_a, slot_b, horns):
        body = rough(cyl((0, y, 0), 0.34 * s, 0.42 * s, 0.05), 0.010, 9.0, y)
        eye = cyl((0.145 * s, y + 0.13 * s, -0.31 * s), 0.085 * s, 0.05, 0.01, "z").sym()
        mouth = box((0, y - 0.17 * s, -0.33 * s), (0.20 * s, 0.075 * s, 0.10), 0.03)
        nose = ext((0, y + 0.0, -0.36 * s), [(-0.075 * s, -0.07 * s), (0.075 * s, -0.07 * s), (0.030 * s, 0.12 * s), (-0.030 * s, 0.12 * s)], 0.055, 0.015)
        brow = lock([(0.02, y + 0.22 * s, -0.35 * s), (0.15 * s, y + 0.265 * s, -0.33 * s), (0.27 * s, y + 0.20 * s, -0.24 * s)], [0.040, 0.050, 0.030], n=8).sym()
        m.add(cut(cut(body, mouth, 0.012), eye.grow(0.012), 0.01), slot_a, None, 0.0165, 1500, tone=tone(0.80, 1.08, y - 0.4, y + 0.4))
        m.add(both(eye, F(lambda p: p[:, 2] + 0.285 * s)), 15, None, 0.0130, 320)
        m.add(ell((0.140 * s, y + 0.12 * s, -0.335 * s), (0.034 * s, 0.040 * s, 0.022)).sym(), INK, None, 0.0090, 160)
        m.add(U(nose, brow), slot_b, None, 0.0130, 620)
        m.add(U(*[cap((x * s, y - 0.10 * s, -0.315 * s), (x * s, y - 0.165 * s, -0.315 * s), 0.028 * s, 0.006) for x in (-0.13, -0.045, 0.045, 0.13)]), 15, None, 0.0090, 420)
        if horns:
            m.add(lock([(0.28 * s, y + 0.30 * s, 0), (0.52 * s, y + 0.36 * s, -0.02), (0.60 * s, y + 0.62 * s, -0.06)], [0.075, 0.060, 0.008], n=12), SHELL, None, 0.0130, 360, mirror=True)
    face(0.42, 1.06, WOOD, RED, False)
    face(1.26, 0.94, DWOOD, PAINT, True)
    m.add(rev((0, 1.66, 0), [(0, 0), (0.30, 0), (0.36, 0.10), (0.30, 0.16), (0.10, 0.12), (0, 0.12)], 0.01), BRASS_, None, 0.0140, 420)
    m.bake(reach=0.4, ground=0.0).save()


def cook_pot():
    m = Model("cook_pot")
    m.add(grain(U(*[cap((math.cos(a) * 0.62, 0, math.sin(a) * 0.62), (math.cos(a) * -0.05, 1.55, math.sin(a) * -0.05), 0.034, 0.028) for a in (0.4, 2.5, 4.6)])), WOOD, None, 0.0130, 620)
    pot = cut(U(ell((0, 0.62, 0), (0.29, 0.25, 0.29)), tor((0, 0.79, 0), 0.245, 0.030, "y"), k=0.02), cyl((0, 0.86, 0), 0.215, 0.12))
    m.add(U(pot, lock([(0.26, 0.78, 0), (0.17, 1.08, 0), (0, 1.20, 0), (-0.17, 1.08, 0), (-0.26, 0.78, 0)], [0.013] * 5, n=20), cap((0, 1.20, 0), (0, 1.46, 0), 0.010)), IRON, None, 0.0125, 1300)
    m.add(cyl((0, 0.745, 0), 0.222, 0.012), CORAL, None, 0.0120, 200)
    m.add(U(*[ell((x, 0.762, z), r) for x, z, r in ((0.08, 0.05, 0.045), (-0.09, 0.07, 0.038), (0.0, -0.10, 0.042))]), STRAW, None, 0.0100, 220)
    m.add(grain(U(*[cap((math.cos(a) * 0.36, 0.05, math.sin(a) * 0.36), (math.cos(a + 0.4) * 0.05, 0.13, math.sin(a + 0.4) * 0.05), 0.050, 0.042) for a in np.linspace(0, math.tau, 6)[:-1]])), DWOOD, None, 0.0140, 620, tone=flat(0.8))
    m.add(U(*[ell((math.cos(a) * 0.50, 0.03, math.sin(a) * 0.50), (0.095, 0.075, 0.085)) for a in np.linspace(0, math.tau, 11)[:-1]]), STONE, None, 0.0145, 620)
    m.bake(reach=0.3, ground=0.0).save()


def shot_stack():
    """Cannonballs in a frame, and powder kegs with a scrap of sail over them."""
    m = Model("shot_stack")
    b = [ell(((x - (n - 1) / 2) * 0.235 - 0.35, 0.16 + k * 0.175, (z - (n - 1) / 2) * 0.235), 0.120) for k, n in enumerate((4, 3, 2, 1)) for x in range(n) for z in range(n)]
    m.add(U(*b), IRON, None, 0.0165, 2600, tone=flat(0.82))
    m.add(cut(box((-0.35, 0.05, 0), (0.55, 0.05, 0.55), 0.012), box((-0.35, 0.08, 0), (0.48, 0.06, 0.48))), WOOD, None, 0.0165, 360)
    for x, z, y in ((0.62, 0.22, 0.32), (0.66, -0.36, 0.32)):
        m.add(rev((x, y, z), [(0, -0.31), (0.20, -0.31), (0.255, -0.10), (0.255, 0.10), (0.20, 0.31), (0, 0.31)], 0.012), DWOOD, None, 0.0165, 420)
        m.add(tor((x, y + 0.17, z), 0.245, 0.018, "y") | tor((x, y - 0.17, z), 0.245, 0.018, "y"), BRASS_, None, 0.0130, 520)
    m.add(box((0.40, 0.36, 0.22), (0.012, 0.085, 0.085), 0.01, (0, 0, 0)), RED, None, 0.0110, 120)
    m.bake(reach=0.35, ground=0.0).save()


def net_rack():
    m = Model("net_rack")
    m.add(grain(U(*[cap((x, 0, z), (x * 0.96, 1.62, 0), 0.044, 0.034) for x in (-1.15, 1.15) for z in (-0.42, 0.42)], cap((-1.28, 1.60, 0), (1.28, 1.60, 0), 0.040))), WOOD, None, 0.0150, 900)
    sag = lambda x: 0.20 * np.cos(x * 1.36)
    def web(p):
        x, y, z = p[:, 0], p[:, 1], p[:, 2]
        top = 1.58
        bot = 0.62 - sag(x) * 0.7 + 0.05 * np.sin(x * 7)
        surf = np.abs(z - 0.10 * np.sin(y * 3.2 + x * 2) + 0.02) - 0.011
        u, v = (x + y) * 5.2, (x - y) * 5.2
        cell = np.minimum(np.abs(u - np.round(u)), np.abs(v - np.round(v))) / 7.35 - 0.0105
        edge = np.minimum(np.abs(y - bot) - 0.018, np.abs(y - top) - 0.018)
        return np.maximum(np.maximum(surf, np.minimum(cell, edge)), np.maximum(np.maximum(bot - 0.018 - y, y - top - 0.018), np.abs(x) - 1.10))
    m.add(F(web), STRAW, None, 0.0125, 6500, lo=(-1.2, 0.25, -0.25), hi=(1.2, 1.7, 0.25))
    m.add(U(*[ell((x, 1.60, 0.0), (0.075, 0.060, 0.060)) for x in (-0.85, -0.42, 0.0, 0.42, 0.85)]), CORAL, None, 0.0120, 420)
    m.bake(reach=0.4, ground=0.0).save()


def well():
    m = Model("well")
    st = []
    g = np.random.default_rng(5)
    for r in range(4):
        for k in range(12):
            a = (k + 0.5 * (r % 2)) * math.tau / 12
            st.append(box((math.sin(a) * 0.66, 0.10 + 0.20 * r, math.cos(a) * 0.66), (0.155, 0.092, 0.115 + 0.02 * g.random()), 0.030, (0, math.degrees(a), 0)))
    m.add(U(*st), STONE, None, 0.0200, 3400, tone=clumps(st, 0.13, 3, 0.98))
    m.add(tor((0, 0.84, 0), 0.665, 0.075, "y", None, (1, 1)).plus(NOISE), DSTONE, None, 0.0190, 900, tone=flat(1.35))
    m.add(cyl((0, 0.34, 0), 0.56, 0.02), INK, None, 0.0230, 160)
    m.add(grain(U(cap((-0.72, 0.5, 0), (-0.72, 2.0, 0), 0.055), cap((0.72, 0.5, 0), (0.72, 2.0, 0), 0.055), cap((-0.80, 1.45, 0), (0.95, 1.45, 0), 0.050), cap((0.95, 1.45, 0), (0.95, 1.22, 0), 0.026), cap((0.95, 1.22, 0), (1.10, 1.22, 0), 0.030))), WOOD, None, 0.0160, 900)
    m.add(cyl((0, 1.45, 0), 0.085, 0.24, 0.01, "x").plus(lambda p: 0.006 * np.sin(p[:, 0] * 130)), STRAW, None, 0.0130, 420)
    m.add(cap((0.05, 1.40, 0.07), (0.05, 1.02, 0.07), 0.012), STRAW, None, 0.0110, 100)
    m.add(cut(rev((0.05, 0.86, 0.07), [(0, 0), (0.10, 0), (0.125, 0.18), (0, 0.18)], 0.01), rev((0.05, 0.89, 0.07), [(0, 0), (0.085, 0), (0.11, 0.18), (0, 0.18)], 0.0)), DWOOD, None, 0.0115, 360)
    roof = []
    for s in (-1, 1):
        for k in range(5):
            y = 2.42 - 0.115 * k
            roof.append(box((0, y, s * (0.07 + 0.155 * k)), (1.02, 0.022, 0.115), 0.010, (s * 38, 0, 0)))
    m.add(U(*roof), RED, None, 0.0165, 1500, tone=clumps(roof, 0.12, 4, 1.0))
    m.bake(reach=0.5, ground=0.0).save()


NOISE = lambda p: 0.012 * np.sin(p[:, 0] * 17) * np.sin(p[:, 2] * 19 + 1)


def veg_patch():
    """Two rows of cabbages, one of carrots, and a scare-pole."""
    m = Model("veg_patch")
    bed = F(lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - 1.30, np.abs(p[:, 2]) - 0.95), p[:, 1] - 0.05 - 0.075 * np.cos(p[:, 2] * 10.2) - 0.018 * np.sin(p[:, 0] * 23) * np.sin(p[:, 2] * 31)) * 0.7)
    m.add(both(bed, above(-0.1)), DWOOD, None, 0.0260, 1500, tone=flat(0.86))
    g = np.random.default_rng(9)
    lv, hearts = [], []
    for k in range(10):
        c = np.array((-1.05 + 0.52 * (k % 5), 0.14, -0.62 if k < 5 else 0.0))
        hearts.append(ell(tuple(c + (0, 0.07, 0)), 0.095))
        for j in range(6):
            a = j * math.tau / 6 + k
            o = np.array((math.cos(a), 0, math.sin(a)))
            lv.append(lock([tuple(c), tuple(c + o * 0.13 + (0, 0.05, 0)), tuple(c + o * 0.22 + (0, 0.14, 0))], [0.05, 0.105, 0.045], 0.22, tuple(-o + (0, 1.0, 0)), 7))
    m.add(U(*lv), LEAF, None, 0.0165, 3400, tone=clumps(lv, 0.13, 3, 1.0))
    m.add(U(*hearts), LEAF, None, 0.0170, 620, tone=flat(1.32))
    top = [lock([(x, 0.10, 0.62), (x + 0.05 * math.cos(j * 1.3), 0.27, 0.62 + 0.05 * math.sin(j * 1.3)), (x + 0.12 * math.cos(j * 1.3), 0.36, 0.62 + 0.12 * math.sin(j * 1.3))], [0.018, 0.034, 0.005], n=6) for x in np.linspace(-1.1, 1.1, 8) for j in range(5)]
    m.add(U(*top), MOSS, None, 0.0130, 1900)
    m.add(U(*[ell((x, 0.115, 0.62), (0.052, 0.045, 0.052)) for x in np.linspace(-1.1, 1.1, 8)]), CORAL, None, 0.0130, 420)
    m.add(grain(U(*[cap((x, -0.05, z), (x, 0.42, z), 0.030) for x in (-1.38, 0, 1.38) for z in (-1.02, 1.02)], *[cap((-1.42, y, z), (1.42, y, z), 0.022) for y in (0.18, 0.33) for z in (-1.02, 1.02)], *[cap((x, y, -1.02), (x, y, 1.02), 0.022) for y in (0.18, 0.33) for x in (-1.38, 1.38)])), WOOD, None, 0.0150, 1900)
    m.bake(reach=0.3).save()


def hives():
    m = Model("hives")
    m.add(grain(U(box((0, 0.36, 0), (0.80, 0.030, 0.30), 0.01), *[cap((x, 0, z), (x, 0.35, z), 0.032) for x in (-0.7, 0.7) for z in (-0.2, 0.2)])), WOOD, None, 0.0150, 460)
    sk = [ripple_y(rev((x, 0.39, 0), [(0, 0), (0.25, 0), (0.285, 0.14), (0.25, 0.32), (0.14, 0.45), (0, 0.49)], 0.01), 92.0, 0.010) for x in (-0.36, 0.36)]
    m.add(U(*[cut(s, ell((x, 0.48, -0.27), (0.055, 0.050, 0.08))) for s, x in zip(sk, (-0.36, 0.36))]), STRAW, None, 0.0130, 2200, tone=tone(0.86, 1.08, 0.4, 0.85))
    m.add(U(*[ell((x, 0.48, -0.215), (0.056, 0.050, 0.03)) for x in (-0.36, 0.36)]), INK, None, 0.0100, 120)
    m.bake(reach=0.3, ground=0.0).save()


def ripple_y(f, s, amp):
    return f.plus(lambda p: -amp * np.abs(np.sin(p[:, 1] * s * 0.5)))


# ------------------------------------------------------------------ beach
def drift_log():
    m = Model("drift_log")
    f = U(lock([(-1.0, 0.13, 0.05), (-0.3, 0.16, -0.05), (0.45, 0.14, 0.03), (1.05, 0.20, -0.06)], [0.15, 0.175, 0.145, 0.10], n=20), lock([(0.25, 0.20, 0.0), (0.45, 0.46, 0.10), (0.42, 0.68, 0.16)], [0.075, 0.052, 0.012], n=9), lock([(-0.55, 0.22, -0.03), (-0.72, 0.40, -0.18), (-0.70, 0.52, -0.30)], [0.06, 0.042, 0.010], n=8), k=0.05)
    f = cut(f.plus(lambda p: -0.010 * np.sin(np.arctan2(p[:, 1] - 0.15, p[:, 2]) * 9 + p[:, 0] * 4)), ell((-1.16, 0.13, 0.05), (0.12, 0.10, 0.09)))
    m.add(f, WOOD, None, 0.0165, 1300, tone=lambda p: 0.92 + 0.12 * np.sin(p[:, 0] * 11))
    m.bake(reach=0.3, ground=0.0).save()


def shells():
    """A starfish, a whelk, a fan shell and some pebbles."""
    m = Model("shells")
    arms = [lock([(-0.25, 0.045, 0.05), (-0.25 + 0.14 * math.sin(a), 0.045, 0.05 + 0.14 * math.cos(a)), (-0.25 + 0.27 * math.sin(a + 0.1), 0.020, 0.05 + 0.27 * math.cos(a + 0.1))], [0.066, 0.050, 0.012], 0.7, (0, 1, 0), 8) for a in np.linspace(0.3, 0.3 + math.tau, 6)[:-1]]
    m.add(both(U(*arms, k=0.03).plus(lambda p: -0.004 * np.sin(p[:, 0] * 90) * np.sin(p[:, 2] * 90)), above(0.0)), CORAL, None, 0.0110, 900, tone=tone(0.86, 1.12, 0.0, 0.1))
    c = np.array((0.25, 0.085, -0.10))
    whelk = [ell(tuple(c + (0.085 * k, 0.012 * k, 0.02 * k)), (0.062 - 0.008 * k, 0.092 - 0.013 * k, 0.092 - 0.013 * k)) for k in range(6)]
    m.add(cut(U(*whelk, k=0.010), ell(tuple(c + (-0.07, -0.01, -0.05)), (0.07, 0.045, 0.045))), SHELL, None, 0.0095, 900, tone=clumps(whelk, 0.10, 2, 0.98))
    fan = both(ell((0.10, 0.012, 0.30), (0.155, 0.065, 0.145)).plus(lambda p: -0.009 * np.cos(np.arctan2(p[:, 0] - 0.10, p[:, 2] - 0.18) * 17)), above(0.0))
    m.add(fan, 15, None, 0.0095, 700)
    m.add(both(U(*[ell((x, 0.01, z), (r, r * 0.62, r * 0.85), (0, x * 300, 0)) for x, z, r in ((0.45, 0.22, 0.075), (0.56, 0.10, 0.050), (-0.52, -0.22, 0.085), (-0.05, -0.34, 0.055), (0.42, 0.36, 0.045))]), above(-0.01)), STONE, None, 0.0120, 460)
    m.bake(reach=0.15, ground=0.0).save()


def dune_grass():
    m = Model("dune_grass")
    g = np.random.default_rng(6)
    bl = []
    for k in range(26):
        a = g.random() * math.tau
        r = 0.04 + 0.12 * g.random()
        l = 0.55 + 0.45 * g.random()
        o = np.array((math.cos(a), 0, math.sin(a)))
        b = o * r
        bl.append(lock([tuple(b - (0, 0.05, 0)), tuple(b + o * 0.10 + (0, l * 0.55, 0)), tuple(b + o * (0.24 + 0.14 * g.random()) + (0.05, l * 0.92, 0))], [0.020, 0.018, 0.003], 0.4, tuple(np.cross(o, (0, 1, 0))), 7))
    m.add(U(*bl), STRAW, None, 0.0120, 2200, tone=clumps(bl, 0.16, 3, 0.98, lambda p: 0.14 * sm(0.2, 0.9, p[:, 1])))
    m.bake(reach=0.2).save()


CAST = (fallen_head, statue_hand, menhir, basalt_columns, obsidian, char_tree, chalk_arch, gull_nest, pinwheel, bleacher, totem, cook_pot, shot_stack, net_rack, well, veg_patch, hives, drift_log, shells, dune_grass)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("ISLES DONE")
