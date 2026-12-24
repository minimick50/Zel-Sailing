# What people have put on the isles over the years, and what's left of it: walls, steps, ruins,
# cottages, jetties, fences, and the bigger sort of tree. scripts/places.gd says what goes where.
#   blender -b --python make_places.py -- --only pl_wall,pl_croft
# Slots as in make_isles.py. Everything stands on y = 0 and, if it has a front, faces -z.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_isles import *
from make_beasts import flat, tone, chunk, moss_on
import sdfkit
from sdfkit import _n

WHITE_ = 15


sdfkit.FAR[0] = 0.5


class Place(Model):
    """The kit's bigger than people are, so look further for the edges of things."""

    def add(self, f, pal, bone=None, vox=0.012, tris=800, lo=None, hi=None, **more):
        if lo is None:
            lo, hi = bounds(f, (-3.9, -3.7, -8.7), (3.9, 7.7, 3.9), 0.16)
            lo, hi = bounds(f, lo, hi, max(0.05, float((hi - lo).max()) / 70))
        return super().add(f, pal, bone, vox, tris, lo=lo, hi=hi, **more)


def rock_(c, half, seed, r=0.05, rot=None):
    """One stone out of a wall: a box somebody's had an argument with."""
    g = np.random.default_rng(seed)
    t = tuple(g.uniform(-5, 5, 3) + (np.array(rot) if rot is not None else 0))
    h = np.array(half) * g.uniform(0.92, 1.04, 3)
    f = box(c, h, min(r, min(h) * 0.7), t)
    n = _n(g.normal(size=3))
    d = float(np.abs(n) @ h) * 0.86
    return both(f, F(lambda p, n=n, d=d, c=np.array(c, float): (p - c) @ n - d), k=0.03)


def courses(x0, x1, y0, y1, z, thick, seed, high=0.22, wide=(0.22, 0.46), r=0.045, end=None):
    """Rows of stones between x0 and x1, laid by somebody who knew how. end(y) can stop a row short."""
    g = np.random.default_rng(seed)
    out, y, k = [], y0, 0
    while y < y1 - 0.02:
        h = min(high * g.uniform(0.85, 1.15), y1 - y)
        x = x0 - g.uniform(0, wide[0])
        stop = x1 if end is None else min(x1, end(y))
        while x < stop:
            w = g.uniform(*wide)
            a, b = max(x, x0), min(x + w, stop + g.uniform(-0.04, 0.05))
            if b - a > 0.09:
                k += 1
                out.append(rock_(((a + b) / 2, y + h / 2, z + g.uniform(-0.02, 0.02)), ((b - a) / 2 + 0.012, h / 2 + 0.010, thick / 2 * g.uniform(0.93, 1.07)), seed * 100 + k, r))
            x += w
        y += h
    return out


def planks(x0, x1, n, y, z0, z1, thick, seed, gap=0.012, sag=0.0):
    """Boards laid side by side along x, each running z0 to z1."""
    g = np.random.default_rng(seed)
    w = (x1 - x0) / n
    return [box((x0 + w * (i + 0.5), y + g.uniform(-0.008, 0.008) - sag * math.sin(math.pi * (i + 0.5) / n), (z0 + z1) / 2 + g.uniform(-0.03, 0.03)), (w / 2 - gap, thick / 2, (z1 - z0) / 2), 0.012, (0, g.uniform(-0.8, 0.8), g.uniform(-1.2, 1.2))) for i in range(n)]


def post(a, b, r, r2=None, seed=0):
    f = cap(a, b, r, r2 if r2 is not None else r * 0.92)
    return f.plus(lambda p: -0.05 * r * np.sin(np.arctan2(p[:, 0] - a[0], p[:, 2] - a[2]) * 5 + seed + p[:, 1] * 2.0))


def rope(a, b, sag=0.10, r=0.018, n=14):
    a, b = np.array(a, float), np.array(b, float)
    pts = [tuple(a + (b - a) * t - np.array([0, sag * 4 * t * (1 - t), 0])) for t in np.linspace(0, 1, 7)]
    return lock(pts, [r, r], n=n)


def mossy(m, f, y, vox, tris, seed=0.0, lo=None, hi=None, over=0.0):
    m.add(both(moss_on(f, y, 0.035, 0.10, seed), above(over)), MOSS, None, vox, tris, lo=lo, hi=hi)


def done(m, reach=0.7):
    m.bake(rays=40, reach=reach, ground=-0.02).save()


# ------------------------------------------------------------------ stone
def pl_wall():
    """Three metres of dry-stone wall, chest high to a goat."""
    m = Place("pl_wall")
    st = courses(-1.5, 1.5, -0.12, 0.72, 0, 0.46, 3)
    g = np.random.default_rng(8)
    cope, x = [], -1.5
    while x < 1.42:
        w = g.uniform(0.14, 0.24)
        cope.append(rock_((x + w / 2, 0.82 + g.uniform(-0.02, 0.03), 0), (w / 2, 0.15 * g.uniform(0.85, 1.15), 0.25), int(x * 1000) + 5000, 0.05, (0, 0, g.uniform(-9, 9))))
        x += w
    every = st + cope
    body = U(*every)
    m.add(body, STONE, None, 0.030, 3000, tone=clumps(every, 0.17, 4, 0.92), crease=32)
    m.add(box((0, 0.36, 0), (1.46, 0.40, 0.17), 0.02), DSTONE, None, 0.06, 60)
    m.add(both(moss_on(body, 0.80, 0.030, 0.12, 1.0), F(lambda p: 0.25 - np.sin(p[:, 0] * 2.7 + 1.0) - 0.4 * np.sin(p[:, 0] * 7.0))), MOSS, None, 0.036, 700)
    done(m)


def pl_wall_end():
    """Where somebody stopped, or something sat on it."""
    m = Place("pl_wall_end")
    st = courses(-0.8, 0.9, -0.12, 0.74, 0, 0.46, 13, end=lambda y: 0.95 - max(y, 0) * 1.7)
    g = np.random.default_rng(2)
    for k in range(9):
        st.append(rock_((g.uniform(0.15, 1.25), g.uniform(0.02, 0.10), g.uniform(-0.62, 0.62)), (g.uniform(0.09, 0.19), g.uniform(0.07, 0.13), g.uniform(0.08, 0.17)), 700 + k, 0.05, tuple(g.uniform(-25, 25, 3))))
    m.add(U(*st), STONE, None, 0.030, 1900, tone=clumps(st, 0.17, 4, 0.92), crease=32)
    m.add(both(moss_on(U(*st), 0.42, 0.030, 0.12, 2.0), F(lambda p: -0.1 - np.sin(p[:, 0] * 3.1 + p[:, 2] * 2))), MOSS, None, 0.036, 400)
    done(m)


def pl_steps():
    """Seven steps, two metres up, worn in the middle. Going up toward +z."""
    m = Place("pl_steps")
    st = []
    for i in range(7):
        y = 2.0 / 7 * (i + 1)
        z = 0.02 + i * 0.40
        slab = box((0, y / 2 - 0.08, z + 0.24), (1.12, y / 2 + 0.08, 0.235), 0.045, (0, (-1) ** i * 0.8, 0)).plus(lambda p, y=y: 0.035 * np.exp(-(p[:, 0] / 0.45) ** 2) * (p[:, 1] > y - 0.12))
        st.append(slab)
    g = np.random.default_rng(5)
    for s in (-1, 1):
        for i in range(8):
            z = 0.02 + i * 0.36
            h = 0.30 + z * 0.74
            st.append(rock_((s * (1.30 + g.uniform(-0.03, 0.05)), h * 0.5 - 0.06, z + 0.16), (0.20, h * 0.5 + 0.06, 0.20), i + 20 * (s + 1), 0.06))
    f = U(*st)
    m.add(f, STONE, None, 0.036, 2600, tone=clumps(st, 0.13, 6, 0.95), crease=32)
    m.add(both(moss_on(f, 0.30, 0.028, 0.05, 1.0), F(lambda p: np.minimum(1.18 - np.abs(p[:, 0]), 0.0) + 0.02 + 0.10 * np.sin(p[:, 2] * 7))), MOSS, None, 0.040, 600)
    done(m)


def pl_flags():
    """Four flagstones, near enough level."""
    m = Place("pl_flags")
    g = np.random.default_rng(31)
    st = []
    for k, (x, z, w, d) in enumerate(((-0.52, -0.45, 0.50, 0.42), (0.55, -0.50, 0.46, 0.40), (-0.44, 0.48, 0.44, 0.44), (0.58, 0.46, 0.50, 0.46))):
        a = g.uniform(-14, 14)
        pts = [(math.cos(t) * w * g.uniform(0.92, 1.12), math.sin(t) * d * g.uniform(0.92, 1.12)) for t in np.linspace(0, math.tau, 7)[:-1]]
        st.append(ext((x, 0.0, z), pts, 0.055, 0.03, "y", (g.uniform(-1.5, 1.5), a, g.uniform(-1.5, 1.5))))
    m.add(both(U(*st), above(-0.03)), STONE, None, 0.030, 460, tone=clumps(st, 0.14, 2, 1.0), crease=32)
    done(m, 0.4)


def _column(x, z, h, seed, top=True):
    drum = []
    g = np.random.default_rng(seed)
    y = 0.42
    while y < h - 0.02:
        d = min(g.uniform(0.62, 0.86), h - y)
        drum.append(cyl((x + g.uniform(-0.02, 0.02), y + d / 2, z + g.uniform(-0.02, 0.02)), 0.36 - 0.05 * y / 4.0, d / 2 - 0.006, 0.025).plus(lambda p, x=x, z=z: 0.018 * np.maximum(np.cos(np.arctan2(p[:, 0] - x, p[:, 2] - z) * 12), 0.0)))
        y += d
    base = [box((x, 0.10, z), (0.52, 0.14, 0.52), 0.03), cyl((x, 0.32, z), 0.46, 0.11, 0.05)]
    if top:
        base += [cyl((x, h + 0.09, z), 0.35, 0.10, 0.03, rad2=0.50), box((x, h + 0.28, z), (0.54, 0.10, 0.54), 0.03)]
    return drum, base


def pl_colonnade():
    """Three columns and most of what they were holding up."""
    m = Place("pl_colonnade")
    st = []
    for x, h, t in ((-1.9, 3.5, True), (0.0, 3.5, True), (1.9, 1.75, False)):
        d, b = _column(x, 0, h, int(x * 10) + 60, t)
        st += d + b
    beam = [box((-0.95, 4.10, 0), (1.52, 0.24, 0.40), 0.035, (0, 0, 0.5)), box((-1.05, 4.44, 0), (1.62, 0.10, 0.50), 0.03, (0, 0, 0.5))]
    beam = [cut(q, chunk((0.78, 4.42, 0.05), (0.30, 0.34, 0.60), 5, 0.03, 0.03, (0, 10, 24)), k=0.02) for q in beam]
    fall = [cyl((2.55, 0.30, -1.25), 0.33, 0.44, 0.03, "x", (0, 32, 0)), cyl((1.50, 0.31, -1.62), 0.34, 0.36, 0.03, "x", (0, -14, 0)), rock_((0.55, 0.13, -1.25), (0.26, 0.18, 0.22), 4), box((0, 0.0, 0), (2.75, 0.10, 0.85), 0.04)]
    every = st + beam + fall
    f = rough(U(*every), 0.010, 9.0, 2.0)
    m.add(f, STONE, None, 0.036, 5200, tone=clumps(every, 0.08, 3, 1.0, lambda p: 0.10 * sm(0.0, 1.0, p[:, 1]) - 0.10), crease=34)
    carve_ = both(U(*beam).grow(0.006), F(lambda p: np.abs((p[:, 0] + 0.2) % 0.42 - 0.21) - 0.05 + np.abs(p[:, 1] - 4.10) * 0.25))
    m.add(both(carve_, F(lambda p: 0.36 - np.abs(p[:, 2]))), DSTONE, None, 0.026, 700)
    m.add(both(moss_on(f, 4.42, 0.05, 0.40, 1.0), F(lambda p: -np.sin(p[:, 0] * 2.0 + 0.6) - 0.2)), MOSS, None, 0.044, 800)
    m.add(both(moss_on(f, 0.40, 0.035, 0.20, 3.0), below(0.9)), MOSS, None, 0.044, 900)
    done(m, 1.1)


def pl_arch():
    """The way into something that isn't there any more. There's a wind-spiral over it, and it's still going."""
    m = Place("pl_arch")
    st = []
    for s in (-1, 1):
        for i in range(6):
            st.append(rock_((s * 1.55, 0.26 + i * 0.52, 0), (0.42 + 0.03 * (i % 2), 0.268, 0.44), i + 9 * (s + 2), 0.045))
        st.append(box((s * 1.55, 3.30, 0), (0.56, 0.11, 0.55), 0.03))
    n = 9
    for i in range(n):
        a = math.pi * (i + 0.5) / n
        if i == 7:
            continue
        w = 0.40 if i != 4 else 0.50
        st.append(box((math.cos(a) * 1.55, 3.40 + math.sin(a) * 1.55, 0), (w, 0.268, 0.42 if i != 4 else 0.50), 0.04, (0, 0, math.degrees(a))))
    st += [rock_((1.45, 0.20, -1.25), (0.36, 0.24, 0.30), 91, 0.05, (0, 24, 8)), rock_((2.35, 0.14, 0.85), (0.24, 0.18, 0.26), 92, 0.05, (10, 50, 0))]
    f = rough(U(*st), 0.010, 8.0, 5.0)
    m.add(f, STONE, None, 0.036, 4200, tone=clumps(st, 0.10, 3, 1.0), crease=34)
    sp = [(math.cos(t * 9.5) * 0.27 * t, 4.98 + math.sin(t * 9.5) * 0.27 * t, -0.505) for t in np.linspace(0.16, 1, 26)]
    m.add(lock(sp, [0.022, 0.032, 0.018], n=60), GLOW, None, 0.020, 420, tone=flat(1.0))
    m.add(both(moss_on(f, 4.55, 0.05, 0.50, 2.0), F(lambda p: -0.6 - p[:, 0] - 0.5 * np.sin(p[:, 2] * 6))), MOSS, None, 0.044, 500)
    m.add(both(moss_on(f, 0.35, 0.035, 0.22, 0.0), below(0.9)), MOSS, None, 0.044, 700)
    vine = []
    g = np.random.default_rng(12)
    for k in range(7):
        x, y = -1.95 + g.uniform(-0.05, 0.35), g.uniform(2.6, 3.9)
        vine.append(lock([(x, y, -0.46), (x + g.uniform(-0.12, 0.12), y - 0.5, -0.52), (x + g.uniform(-0.15, 0.15), y - 1.0 - g.uniform(0, 0.7), -0.48)], [0.05, 0.085, 0.02], 0.45, (0, 0, -1), 10))
    m.add(U(*vine).plus(lambda p: -0.03 * np.sin(p[:, 1] * 22) * np.sin(p[:, 0] * 30)), LEAF, None, 0.034, 900, tone=clumps(vine, 0.16, 2, 0.95))
    done(m, 1.1)


def pl_corner():
    """Two walls of a room, and a window to look in at nothing through."""
    m = Place("pl_corner")
    g = np.random.default_rng(3)
    st = courses(-2.2, 2.2, -0.1, 3.0, 0, 0.50, 41, 0.34, (0.34, 0.70), 0.05, end=lambda y: 2.25 - max(y - 0.8, 0) * 1.25)
    side = courses(-2.4, 0.0, -0.1, 2.4, 0, 0.50, 57, 0.34, (0.34, 0.70), 0.05)
    side = [q.rot((0, 90, 0)).move((-1.98, 0, 0)) for q in side]
    side = [both(q, F(lambda p: p[:, 1] - 2.7 + 0.85 * np.maximum(p[:, 2] - 0.6, 0))) for q in side]
    hole = U(box((-0.35, 1.45, 0), (0.42, 0.52, 0.6), 0.02), cyl((-0.35, 1.97, 0), 0.42, 0.6, 0.02, "z"))
    f = U(*[cut(q, hole, k=0.015) for q in st], *side)
    m.add(f, STONE, None, 0.040, 5200, tone=clumps(st + side, 0.14, 4, 0.96), crease=34)
    ring = [box((-0.35 + math.cos(a) * 0.52, 1.97 + math.sin(a) * 0.52, 0), (0.13, 0.11, 0.30), 0.03, (0, 0, math.degrees(a))) for a in np.linspace(0.18, math.pi - 0.18, 7)] + [box((-0.35, 0.90, -0.02), (0.60, 0.07, 0.34), 0.02)]
    m.add(U(*ring), DSTONE, None, 0.032, 600, tone=clumps(ring, 0.1, 1, 1.35), crease=34)
    heap = [rock_((g.uniform(1.2, 2.9), g.uniform(0.04, 0.18), g.uniform(-0.8, 0.8)), (g.uniform(0.12, 0.28), g.uniform(0.1, 0.2), g.uniform(0.12, 0.24)), 300 + k, 0.05, tuple(g.uniform(-25, 25, 3))) for k in range(11)]
    m.add(U(*heap), STONE, None, 0.036, 700, tone=clumps(heap, 0.14, 5, 0.94), crease=34)
    m.add(both(moss_on(f, 2.35, 0.05, 0.45, 2.0), F(lambda p: -np.sin(p[:, 0] * 2.1) - 0.45)), MOSS, None, 0.050, 700)
    vine = []
    for k in range(13):
        x, y = g.uniform(-2.1, -0.9), g.uniform(1.3, 3.1)
        vine.append(lock([(x, y, -0.27), (x + g.uniform(-0.15, 0.15), y - 0.45, -0.33), (x + g.uniform(-0.2, 0.2), y - 0.8 - g.uniform(0, 0.6), -0.29)], [0.06, 0.11, 0.02], 0.45, (0, 0, -1), 10))
    m.add(U(*vine).plus(lambda p: -0.035 * np.sin(p[:, 1] * 20) * np.sin(p[:, 0] * 26)), LEAF, None, 0.040, 1200, tone=clumps(vine, 0.18, 2, 0.95))
    done(m, 1.1)


def pl_floor():
    """A round floor, six metres across, with the winds on it. The west one's missing."""
    m = Place("pl_floor")
    g = np.random.default_rng(17)
    st, blue, gold = [], [], []
    for r0, r1, n in ((2.30, 3.0, 22), (1.62, 2.28, 16)):
        for i in range(n):
            a0, a1 = math.tau * i / n + 0.012, math.tau * (i + 1) / n - 0.012
            if g.random() < (0.16 if r0 > 2 else 0.07):
                continue
            pts = [(math.sin(a) * r, math.cos(a) * r) for r, a in ((r0 + 0.02, a0), (r1, a0), (r1, (a0 + a1) / 2), (r1, a1), (r0 + 0.02, a1), (r0 + 0.02, (a0 + a1) / 2))]
            (blue if (i % 4 == 0 and r0 < 2) else st).append(ext((0, g.uniform(-0.03, 0.012), 0), pts, 0.075, 0.018, "y", (g.uniform(-0.7, 0.7), 0, g.uniform(-0.7, 0.7))))
    st.append(cyl((0, -0.005, 0), 1.60, 0.07, 0.015))
    for k in range(8):
        if k == 6:
            continue
        a = math.tau * k / 8
        ln, w = (1.50, 0.26) if k % 2 == 0 else (1.02, 0.17)
        d, q = np.array([math.sin(a), math.cos(a)]), np.array([math.cos(a), -math.sin(a)])
        (gold if k % 2 == 0 else blue).append(ext((0, 0.012, 0), [tuple(d * 0.10), tuple(d * 0.42 + q * w), tuple(d * ln), tuple(d * 0.42 - q * w)], 0.070, 0.010, "y"))
    m.add(both(U(*st), above(-0.05)), STONE, None, 0.030, 3200, tone=clumps(st, 0.15, 6, 1.0), crease=30)
    m.add(both(U(*blue), above(-0.02)), PAINT, None, 0.026, 800, tone=clumps(blue, 0.12, 1, 1.0), crease=30)
    m.add(both(U(*gold), above(-0.02)), BRASS_, None, 0.026, 700, tone=clumps(gold, 0.10, 1, 0.92), crease=30)
    m.add(cyl((0, 0.02, 0), 0.20, 0.075, 0.02), DSTONE, None, 0.026, 120)
    done(m, 0.4)


def pl_shrine():
    """Somewhere to leave something for whoever's out there. Somebody's kept the lamp in."""
    m = Place("pl_shrine")
    st = [rock_((0, 0.10, 0), (0.52, 0.16, 0.42), 1), rock_((0, 0.42, 0.02), (0.36, 0.20, 0.30), 2), box((0, 1.02, 0.18), (0.34, 0.46, 0.09), 0.03), box((-0.30, 1.00, 0), (0.07, 0.44, 0.24), 0.03), box((0.30, 1.00, 0), (0.07, 0.44, 0.24), 0.03)]
    roof = [box((s * 0.235, 1.62, 0), (0.34, 0.05, 0.36), 0.025, (0, 0, -s * 33)) for s in (-1, 1)] + [cap((0, 1.80, -0.34), (0, 1.80, 0.34), 0.055)]
    f = rough(U(*st), 0.008, 11.0, 1.0)
    m.add(f, STONE, None, 0.022, 1500, tone=clumps(st, 0.08, 2, 1.0), crease=34)
    m.add(U(*roof), DSTONE, None, 0.022, 420, tone=clumps(roof, 0.08, 2, 1.15), crease=34)
    m.add(moss_on(U(*st, *roof), 1.62, 0.03, 0.10, 3.0), MOSS, None, 0.028, 420)
    m.add(ell((0, 0.90, -0.02), (0.085, 0.11, 0.085)), GLOW, None, 0.020, 160, tone=flat(1.0))
    m.add(cyl((0, 0.76, -0.02), 0.10, 0.03, 0.01) | cyl((0, 1.03, -0.02), 0.08, 0.02, 0.01, rad2=0.02) | cap((0, 1.05, -0.02), (0, 1.36, -0.02), 0.010), IRON, None, 0.014, 260)
    cloth = [lock([(x, 1.44, -0.27), (x + 0.02, 1.32, -0.30), (x - 0.01, 1.18, -0.28)], [0.045, 0.042, 0.030], 0.25, (0, 0, -1), 8) for x in (-0.24, -0.08, 0.08, 0.24)]
    m.add(cloth[0] | cloth[2], RED, None, 0.016, 200)
    m.add(cloth[1] | cloth[3], PAINT, None, 0.016, 200)
    m.add(ell((-0.20, 0.66, -0.20), 0.055) | ell((-0.09, 0.655, -0.24), 0.050), CORAL, None, 0.018, 140)
    m.add(cyl((0.20, 0.66, -0.20), 0.08, 0.035, 0.012) | ell((0.20, 0.71, -0.20), (0.06, 0.03, 0.06)), SHELL, None, 0.016, 160)
    done(m)


def _boulders(name, spec, seed):
    m = Place(name)
    st = [chunk(c, h, seed + k, 0.16, 0.06, rot) for k, (c, h, rot) in enumerate(spec)]
    f = rough(U(*st), 0.030, 3.4, seed)
    m.add(f, STONE, None, 0.060, 2600, tone=clumps(st, 0.10, 3, 0.98, lambda p: 0.12 * sm(0, 1.6, p[:, 1]) - 0.08), crease=30)
    top = max(c[1] + h[1] * 0.55 for c, h, r in spec)
    m.add(both(moss_on(f, top * 0.80, 0.055, 0.45, seed), F(lambda p: -0.35 - np.sin(p[:, 0] * 1.9 + seed) - 0.5 * np.sin(p[:, 2] * 2.7))), MOSS, None, 0.070, 900)
    m.add(both(moss_on(f, 0.20, 0.05, 0.25, seed + 2), below(0.55)), MOSS, None, 0.070, 600)
    done(m, 1.2)


def pl_rocks_a():
    _boulders("pl_rocks_a", [((0, 0.85, 0), (0.95, 1.20, 0.80), (4, 20, -7)), ((1.25, 0.45, 0.35), (0.72, 0.68, 0.70), (0, 50, 6)), ((-1.15, 0.30, -0.45), (0.62, 0.50, 0.55), (0, -24, 4)), ((0.55, 0.18, -1.05), (0.42, 0.34, 0.40), (0, 12, 0))], 5)


def pl_rocks_b():
    _boulders("pl_rocks_b", [((0, 0.40, 0), (1.55, 0.62, 0.95), (0, 8, -5)), ((-0.75, 1.02, 0.12), (0.78, 0.42, 0.66), (0, 30, 7)), ((1.45, 0.24, -0.75), (0.50, 0.40, 0.48), (0, 40, 0)), ((-1.75, 0.20, -0.62), (0.42, 0.34, 0.38), (0, 70, 0))], 14)


def pl_needle():
    """A tall one, for the skyline."""
    _boulders("pl_needle", [((0, 1.6, 0), (0.85, 2.2, 0.75), (3, 14, 5)), ((0.45, 0.8, 0.5), (0.75, 1.2, 0.65), (0, 44, -6)), ((-0.65, 0.5, -0.4), (0.62, 0.8, 0.55), (0, -30, 5)), ((0.10, 3.45, 0.05), (0.52, 0.62, 0.46), (6, 60, -8))], 23)


# ------------------------------------------------------------------ wood
def pl_fence():
    m = Place("pl_fence")
    w = [post((x, -0.25, 0), (x + dx, 1.02 + dy, dz), 0.062, 0.055, x) for x, dx, dy, dz in ((-1.48, 0.02, 0.04, 0.02), (0.02, -0.03, -0.03, -0.02), (1.48, 0.0, 0.02, 0.03))]
    w += [cap((-1.60, 0.80, -0.055), (0.12, 0.76, -0.055), 0.040, 0.036), cap((-0.10, 0.78, -0.055), (1.60, 0.83, -0.055), 0.036, 0.042), cap((-1.62, 0.42, -0.05), (0.08, 0.45, -0.05), 0.038, 0.036), cap((-0.08, 0.43, -0.05), (1.62, 0.38, -0.05), 0.036, 0.040)]
    m.add(grain(U(*w), 0.004, 26.0, 0), WOOD, None, 0.024, 1000, tone=clumps(w, 0.12, 2, 1.0))
    done(m, 0.4)


def pl_ropefence():
    m = Place("pl_ropefence")
    w = [post((x, -0.25, 0), (x, 0.98, 0), 0.065, 0.060, x) for x in (-1.5, 0.0, 1.5)]
    m.add(U(*w), WOOD, None, 0.024, 420, tone=clumps(w, 0.1, 1, 1.0))
    r = [rope((-1.5, 0.86, 0), (0, 0.86, 0), 0.14, 0.024), rope((0, 0.86, 0), (1.5, 0.86, 0), 0.14, 0.024), rope((-1.5, 0.50, 0), (0, 0.50, 0), 0.12, 0.022), rope((0, 0.50, 0), (1.5, 0.50, 0), 0.12, 0.022)]
    r += [tor((x, y, 0), 0.066, 0.018) for x in (-1.5, 0, 1.5) for y in (0.86, 0.50)]
    m.add(U(*r), STRAW, None, 0.020, 900, tone=lambda p: 0.86 + 0.14 * np.sin(p[:, 0] * 90))
    done(m, 0.4)


def pl_boardwalk():
    """Three metres of keeping your feet dry. Runs along z."""
    m = Place("pl_boardwalk")
    b = planks(-1.5, 1.5, 11, 0.44, -0.85, 0.85, 0.07, 7)
    b = [q.rot((0, 90, 0)) for q in b]
    m.add(grain(U(*b), 0.004, 24.0, 0), WOOD, None, 0.030, 1500, tone=clumps(b, 0.16, 3, 1.0), crease=30)
    w = [post((x, -0.6, z), (x, 0.42, z), 0.075) for x in (-0.72, 0.72) for z in (-1.2, 1.2)] + [cap((x, 0.36, -1.5), (x, 0.36, 1.5), 0.065) for x in (-0.62, 0.62)]
    m.add(U(*w), DWOOD, None, 0.034, 500)
    done(m, 0.6)


def pl_jetty():
    """Eight metres out over the water, from z = 0 to z = -8. The deck's at 0."""
    m = Place("pl_jetty")
    b = [q.rot((0, 90, 0)).move((0, 0, -4)) for q in planks(-4.0, 4.0, 27, -0.04, -1.05, 1.05, 0.08, 9)]
    m.add(grain(U(*b), 0.004, 24.0, 0), WOOD, None, 0.036, 3000, tone=clumps(b, 0.17, 3, 1.0), crease=30)
    w = []
    for z in (-0.6, -3.0, -5.4, -7.7):
        for s in (-1, 1):
            tall = 0.75 if (z < -7 or (z < -2.9 and z > -3.1 and s > 0)) else 0.10
            w.append(post((s * 1.02, -3.4, z), (s * 1.02 + s * 0.02, tall, z), 0.115, 0.105, z))
        w.append(cap((-1.15, -0.20, z), (1.15, -0.20, z), 0.085))
    w += [cap((s * 0.7, -0.15, -7.9), (s * 0.7, -0.15, 0.1), 0.075) for s in (-1, 1)]
    w += [cap((-1.0, -2.2, -3.0), (1.0, -0.35, -3.0), 0.055), cap((-1.0, -2.2, -5.4), (1.0, -0.35, -5.4), 0.055)]
    m.add(U(*w), DWOOD, None, 0.045, 1700, tone=lambda p: 0.72 + 0.34 * sm(-1.4, -0.3, p[:, 1]))
    r = [tor((s * 1.03, y, -7.7), 0.125, 0.030) for s in (-1, 1) for y in (0.36, 0.42)] + [rope((1.05, 0.40, -7.7), (1.05, 0.40, -3.0), 0.28, 0.030, 20), tor((1.03, 0.42, -3.0), 0.125, 0.030)]
    m.add(U(*r), STRAW, None, 0.026, 900)
    lad = [cap((-1.24, -1.9, -6.0 + d), (-1.24, 0.35, -6.0 + d), 0.040) for d in (-0.22, 0.22)] + [cap((-1.24, y, -6.22), (-1.24, y, -5.78), 0.030) for y in (-1.6, -1.25, -0.9, -0.55, -0.2, 0.15)]
    m.add(U(*lad), WOOD, None, 0.026, 500)
    done(m, 0.9)


def pl_rowboat():
    """Pulled up, turned on its side a bit, and not going anywhere today."""
    m = Place("pl_rowboat")
    hull_ = loft([(0.0, 0.10, 0.75), (0.12, 0.36, 1.25), (0.30, 0.56, 1.58), (0.52, 0.66, 1.80)], 0.02, 2.1)
    pinch = lambda p: np.stack((p[:, 0] / np.maximum(1 - (np.abs(p[:, 2]) / 1.95) ** 2.6, 0.06) ** 0.6, p[:, 1] - 0.16 * (p[:, 2] / 1.8) ** 2, p[:, 2]), 1)
    shell = F(lambda p: hull_(pinch(p)) * 0.55)
    skin_ = both(shell.shell(0.075), below(0.50)).plus(lambda p: -0.010 * np.maximum(np.sin(p[:, 1] * 52), 0))
    tilt = lambda f: f.rot((0, 0, 11), (0, 0, 0)).move((0, 0.02, 0))
    m.add(tilt(skin_), PAINT, None, 0.034, 2200, tone=lambda p: 0.86 + 0.2 * sm(0, 0.5, p[:, 1]))
    rim = both(shell.grow(0.03).shell(0.13), band(0.46, 0.53))
    m.add(tilt(rim), WOOD, None, 0.034, 700)
    seats = [both(box((0, 0.36, z), (0.8, 0.028, 0.14), 0.01), shell.grow(-0.04)) for z in (-0.75, 0.10, 0.95)]
    m.add(tilt(U(*seats)), WOOD, None, 0.030, 260, tone=flat(1.12))
    oar = [cap((0.36, 0.62, 1.4), (0.30, 0.56, -0.9), 0.026), box((0.285, 0.545, -1.15), (0.085, 0.016, 0.28), 0.01), cap((-0.36, 0.55, 1.3), (-0.42, 0.52, -1.0), 0.026), box((-0.43, 0.51, -1.25), (0.085, 0.016, 0.28), 0.01)]
    m.add(U(*oar), STRAW, None, 0.022, 420)
    done(m, 0.7)


def pl_pots():
    """Crab pots, floats, and rope that used to be in order."""
    m = Place("pl_pots")
    fr, net_ = [], []
    for (x, y, z, a) in ((-0.42, 0.0, 0.0, 8), (0.42, 0.0, 0.08, -12), (0.02, 0.50, 0.02, 22)):
        o = lambda f: f.rot((0, a, 0)).move((x, y, z))
        for zz in (-0.28, 0.0, 0.28):
            hoop = both(tor((0, 0.06, zz), 0.36, 0.022, "z"), above(0.04)) | cap((-0.36, 0.05, zz), (0.36, 0.05, zz), 0.022)
            fr.append(hoop.rot((0, a, 0)).move((x, y, z)))
        fr += [cap(p0, p1, 0.018).rot((0, a, 0)).move((x, y, z)) for p0, p1 in (((-0.36, 0.05, -0.30), (-0.36, 0.05, 0.30)), ((0.36, 0.05, -0.30), (0.36, 0.05, 0.30)), ((0, 0.42, -0.30), (0, 0.42, 0.30)))]
        mesh = both(cyl((0, 0.06, 0), 0.355, 0.29, 0.01, "z").shell(0.020), above(0.05))
        holes = F(lambda p: np.minimum(np.abs(np.sin(np.arctan2(p[:, 1] - 0.06, p[:, 0]) * 9 + p[:, 2] * 22)), np.abs(np.sin(np.arctan2(p[:, 1] - 0.06, p[:, 0]) * 9 - p[:, 2] * 22))) * 0.045 - 0.012)
        net_.append(both(mesh, holes).rot((0, a, 0)).move((x, y, z)))
    m.add(U(*fr), WOOD, None, 0.020, 1500)
    m.add(U(*net_), PAINT, None, 0.018, 2400)
    fl = [ell((0.95, 0.15, -0.35), (0.15, 0.17, 0.15)), ell((0.78, 0.13, -0.62), (0.14, 0.15, 0.14)), ell((1.12, 0.12, -0.60), (0.13, 0.14, 0.13))]
    m.add(fl[0] | fl[2], RED, None, 0.026, 280)
    m.add(fl[1], WHITE_, None, 0.026, 140)
    coil = [tor((-0.95, 0.05 + 0.055 * i, -0.42), 0.27 - 0.018 * i, 0.034, "y", (i * 2, 0, 0)) for i in range(4)]
    m.add(U(*coil), STRAW, None, 0.024, 700)
    done(m, 0.5)


def pl_dryrack():
    m = Place("pl_dryrack")
    w = []
    for x in (-1.35, 1.35):
        w += [cap((x, -0.1, -0.55), (x, 1.75, 0.03), 0.050), cap((x, -0.1, 0.55), (x, 1.75, -0.03), 0.050), cap((x, 0.85, -0.28), (x, 0.85, 0.28), 0.036)]
    w += [cap((-1.55, y, 0), (1.55, y - 0.02, 0), 0.038) for y in (1.66, 1.05)]
    m.add(U(*w), WOOD, None, 0.028, 900, tone=clumps(w, 0.1, 1, 1.0))
    fish = []
    g = np.random.default_rng(4)
    for k in range(9):
        x, y = -1.15 + k * 0.29, 1.62 if k % 2 == 0 else 1.01
        ln = g.uniform(0.32, 0.46)
        body_ = lock([(x, y, 0), (x + 0.01, y - ln * 0.45, 0.01), (x, y - ln, 0)], [0.022, 0.070, 0.026], 0.45, (1, 0, 0.25), 10)
        fish.append(U(body_, lock([(x, y - ln * 0.98, 0), (x, y - ln * 1.22, 0)], [0.016, 0.062], 0.25, (1, 0, 0.25), 5), k=0.01))
    m.add(U(*fish), SHELL, None, 0.020, 1300, tone=clumps(fish, 0.22, 3, 0.86))
    done(m, 0.5)


def pl_cart():
    """A handcart, and somebody's shopping."""
    m = Place("pl_cart")
    bed = [box((x, 0.62, 0), (0.115, 0.026, 0.72), 0.008) for x in np.linspace(-0.46, 0.46, 5)]
    side = [box((s * 0.60, 0.80, 0), (0.022, 0.15, 0.74), 0.008) for s in (-1, 1)] + [box((0, 0.80, 0.74), (0.62, 0.15, 0.022), 0.008)]
    arm = [cap((s * 0.50, 0.58, 0.7), (s * 0.46, 0.66, -1.65), 0.034) for s in (-1, 1)] + [cap((-0.46, 0.66, -1.58), (0.46, 0.66, -1.58), 0.028), cap((-0.42, 0.02, -0.72), (-0.42, 0.60, -0.66), 0.032), cap((0.42, 0.02, -0.72), (0.42, 0.60, -0.66), 0.032)]
    m.add(grain(U(*bed, *side, *arm), 0.003, 24.0, 2), WOOD, None, 0.022, 1500, tone=clumps(bed + side + arm, 0.12, 2, 1.0), crease=30)
    wh = []
    for s in (-1, 1):
        wh.append(tor((s * 0.74, 0.43, 0.10), 0.38, 0.042, "x"))
        wh += [cap((s * 0.74, 0.43, 0.10), (s * 0.74, 0.43 + math.cos(a) * 0.37, 0.10 + math.sin(a) * 0.37), 0.022) for a in np.linspace(0, math.tau, 9)[:-1]]
        wh.append(cyl((s * 0.74, 0.43, 0.10), 0.075, 0.07, 0.015, "x"))
    m.add(U(*wh, cap((-0.74, 0.43, 0.10), (0.74, 0.43, 0.10), 0.030)), DWOOD, None, 0.024, 1500)
    m.add(ell((-0.22, 0.86, 0.32), (0.26, 0.26, 0.24)) | ell((0.25, 0.82, 0.40), (0.24, 0.22, 0.22)), STRAW, None, 0.030, 420)
    ap = [ell((0.05 + 0.13 * math.cos(k * 2.4) * (k % 3) * 0.6, 0.72 + 0.05 * (k % 2), -0.30 + 0.13 * math.sin(k * 2.4) * (k % 3) * 0.7), 0.075) for k in range(12)]
    m.add(U(*ap[::2]), RED, None, 0.022, 420)
    m.add(U(*ap[1::2]), CORAL, None, 0.022, 420)
    done(m, 0.5)


def pl_haystack():
    m = Place("pl_haystack")
    f = loft([(0.0, 1.10, 1.10), (0.5, 1.22, 1.22), (1.1, 1.00, 1.00), (1.7, 0.55, 0.55), (2.1, 0.12, 0.12)], 0.06, 2.0)
    f = f.plus(lambda p: -0.05 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 19 + p[:, 1] * 5) * sm(2.1, 1.2, p[:, 1]) - 0.03 * np.sin(p[:, 1] * 24 + np.arctan2(p[:, 0], p[:, 2]) * 3))
    m.add(f, STRAW, None, 0.050, 1500, tone=lambda p: 0.84 + 0.24 * sm(0.0, 1.9, p[:, 1]) + 0.05 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 23))
    m.add(cap((0, 1.8, 0), (0.03, 2.55, 0), 0.040) | cap((0.95, 0.0, -0.95), (0.62, 1.55, -0.42), 0.026), WOOD, None, 0.024, 200)
    m.add(tor((0, 1.45, 0), 0.76, 0.030) | tor((0, 0.85, 0), 1.10, 0.030), DWOOD, None, 0.030, 700)
    done(m)


def pl_washing():
    """You can tell a lot about people."""
    m = Place("pl_washing")
    w = [post((-2.0, -0.2, 0), (-2.02, 2.15, 0), 0.060), post((2.0, -0.2, 0), (2.03, 2.10, 0), 0.060), cap((-2.35, 2.05, 0), (-1.68, 2.08, 0), 0.032), cap((1.68, 2.02, 0), (2.36, 2.0, 0), 0.032), cap((0.1, -0.05, 0.35), (0.0, 1.80, 0), 0.026)]
    m.add(U(*w), WOOD, None, 0.026, 600)
    m.add(rope((-2.0, 2.06, 0), (0, 1.84, 0), 0.05, 0.012) | rope((0, 1.84, 0), (2.0, 2.02, 0), 0.05, 0.012), STRAW, None, 0.018, 260)

    def hung(x, y, wd, ht, sway):
        return box((x, y - ht / 2, 0), (wd / 2, ht / 2, 0.016), 0.010).warp(lambda p: np.stack((p[:, 0], p[:, 1], p[:, 2] - sway * np.sin((y - p[:, 1]) * 2.6) - 0.020 * np.sin(p[:, 0] * 22) * np.clip((y - p[:, 1]) * 2, 0, 1)), 1))
    m.add(hung(-1.35, 1.95, 0.80, 0.98, 0.12), WHITE_, None, 0.024, 420)
    shirt = U(hung(-0.45, 1.86, 0.48, 0.62, 0.08), box((-0.78, 1.72, 0.02), (0.14, 0.085, 0.016), 0.01, (0, 0, 24)), box((-0.12, 1.72, 0.02), (0.14, 0.085, 0.016), 0.01, (0, 0, -24)))
    m.add(shirt, RED, None, 0.022, 420)
    m.add(hung(0.55, 1.86, 0.62, 0.74, 0.10), PAINT, None, 0.024, 360)
    legs_ = U(hung(1.18, 1.92, 0.19, 0.80, 0.07), hung(1.40, 1.93, 0.19, 0.82, 0.10), hung(1.29, 1.93, 0.42, 0.20, 0.02))
    m.add(legs_, STRAW, None, 0.022, 360)
    done(m, 0.4)


def pl_lamp():
    """A ship's lamp on a post that's been leaned on."""
    m = Place("pl_lamp")
    w = [post((0, -0.2, 0), (0.05, 2.35, 0), 0.075, 0.060), cap((0.05, 2.28, 0), (0.05, 2.36, -0.52), 0.045), cap((0.05, 1.92, 0), (0.05, 2.30, -0.32), 0.030)]
    m.add(grain(U(*w), 0.005, 9.0, 1), WOOD, None, 0.024, 420)
    c = (0.05, 1.98, -0.48)
    cage = [cyl((c[0], c[1] - 0.15, c[2]), 0.115, 0.022, 0.008), cyl((c[0], c[1] + 0.15, c[2]), 0.12, 0.035, 0.008, rad2=0.05), tor((c[0], c[1] + 0.24, c[2]), 0.045, 0.012, "x")]
    cage += [cap((c[0] + math.cos(a) * 0.095, c[1] - 0.14, c[2] + math.sin(a) * 0.095), (c[0] + math.cos(a) * 0.095, c[1] + 0.13, c[2] + math.sin(a) * 0.095), 0.010) for a in (0.4, 1.97, 3.54, 5.11)]
    m.add(U(*cage), IRON, None, 0.013, 700)
    m.add(ell(c, (0.070, 0.105, 0.070)), GLOW, None, 0.018, 160, tone=flat(1.0))
    done(m, 0.4)


def pl_bunting():
    """Five metres of somebody making an effort."""
    m = Place("pl_bunting")
    m.add(post((-2.5, -0.2, 0), (-2.5, 2.7, 0), 0.055) | post((2.5, -0.2, 0), (2.5, 2.7, 0), 0.055) | ell((-2.5, 2.76, 0), 0.085) | ell((2.5, 2.76, 0), 0.085), WOOD, None, 0.028, 420)
    m.add(rope((-2.5, 2.60, 0), (2.5, 2.60, 0), 0.42, 0.014, 22), STRAW, None, 0.020, 300)
    fl = {RED: [], PAINT: [], STRAW: [], WHITE_: []}
    n = 13
    for k in range(n):
        t = (k + 0.8) / (n + 0.6)
        x, y = -2.5 + 5.0 * t, 2.60 - 0.42 * 4 * t * (1 - t)
        fl[(RED, WHITE_, PAINT, STRAW)[k % 4]].append(ext((x, y, 0), [(-0.13, 0.0), (0.13, 0.0), (0.0, -0.32)], 0.012, 0.004, "z", (((-1) ** k) * 9, 0, 0)))
    for s, q in fl.items():
        m.add(U(*q), s, None, 0.018, 60 * len(q))
    done(m, 0.3)


def pl_watchtower():
    """Six metres up, with a roof, because it rains."""
    m = Place("pl_watchtower")
    w, top = [], 4.3
    for sx in (-1, 1):
        for sz in (-1, 1):
            w.append(post((sx * 1.25, -0.3, sz * 1.25), (sx * 0.92, top + 1.75, sz * 0.92), 0.115, 0.085, sx + sz))
    for y, r in ((1.35, 1.17), (2.85, 1.05)):
        w += [cap((-r, y, s * r), (r, y, s * r), 0.060) for s in (-1, 1)] + [cap((s * r, y, -r), (s * r, y, r), 0.060) for s in (-1, 1)]
    w += [cap((-1.2, 0.2, s * 1.2), (1.05, 2.8, s * 1.05), 0.045) for s in (-1, 1)] + [cap((s * 1.2, 0.2, 1.2), (s * 1.05, 2.8, -1.05), 0.045) for s in (-1, 1)]
    w += [cap((-1.45, top - 0.10, s * 0.95), (1.45, top - 0.10, s * 0.95), 0.080) for s in (-1, 1)]
    m.add(U(*w), DWOOD, None, 0.044, 2200, tone=clumps(w, 0.1, 1, 1.1))
    fl = planks(-1.4, 1.4, 11, top, -1.4, 1.4, 0.07, 3)
    rail = []
    for s in (-1, 1):
        rail += [box((s * 1.38, top + 0.62, 0), (0.035, 0.05, 1.40), 0.012), box((0, top + 0.62, s * 1.38 if s > 0 else -1.38), (1.40, 0.05, 0.035), 0.012)]
        rail += [box((s * 1.38, top + 0.32, z), (0.026, 0.30, 0.11), 0.010, (0, 0, 0)) for z in np.linspace(-1.2, 1.2, 9)]
        rail += [box((x, top + 0.32, s * 1.38), (0.11, 0.30, 0.026), 0.010) for x in np.linspace(-1.2, 1.2, 9) if not (s < 0 and abs(x) < 0.42)]
    m.add(U(*fl, *rail), WOOD, None, 0.036, 3200, tone=clumps(fl + rail, 0.15, 5, 1.0), crease=30)
    ro = []
    for i in range(5):
        r0, y = 1.62 - i * 0.36, top + 1.70 + i * 0.27
        ro.append(both(rev((0, 0, 0), [(max(r0 - 0.46, 0.0), y + 0.32), (r0, y), (r0 + 0.015, y + 0.055), (max(r0 - 0.44, 0.0), y + 0.40)], 0.012, (0, 45, 0)), F(lambda p: -1.0 + 0 * p[:, 0])))
    m.add(U(*ro).plus(lambda p: -0.025 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 13))), RED, None, 0.040, 2200, tone=lambda p: 0.90 + 0.12 * np.sin(p[:, 1] * 23))
    lad = [cap((s * 0.24, 0, -1.72), (s * 0.24, top + 0.7, -1.30), 0.042) for s in (-1, 1)] + [cap((-0.24, y, -1.72 + 0.42 * y / (top + 0.7)), (0.24, y, -1.72 + 0.42 * y / (top + 0.7)), 0.030) for y in np.arange(0.3, top + 0.5, 0.36)]
    m.add(U(*lad), WOOD, None, 0.028, 900)
    m.add(ell((0.9, top + 1.25, -1.10), (0.10, 0.13, 0.10)), GLOW, None, 0.024, 140, tone=flat(1.0))
    done(m, 1.0)


def pl_gate():
    """Two posts and a beam with a gull on it. It's not to keep anybody out."""
    m = Place("pl_gate")
    w = [post((s * 1.7, -0.4, 0), (s * 1.66, 3.55, 0), 0.17, 0.14, s) for s in (-1, 1)] + [cap((-2.35, 3.36, 0), (2.35, 3.36, 0), 0.13, 0.13).plus(lambda p: 0.05 * (np.abs(p[:, 0]) / 2.3) ** 3), cap((-1.95, 2.92, 0), (1.95, 2.92, 0), 0.075)]
    w += [cap((s * 1.66, 2.35, 0), (s * 1.02, 2.90, 0), 0.060) for s in (-1, 1)]
    m.add(grain(U(*w), 0.008, 7.0, 1), DWOOD, None, 0.036, 1700, tone=clumps(w, 0.1, 1, 1.15))
    bird = U(lock([(-0.95, 3.62, -0.04), (-0.45, 3.92, -0.05), (0, 3.62, -0.08)], [0.03, 0.11, 0.07], 0.5, (0, 0, -1), 14), lock([(0.95, 3.62, -0.04), (0.45, 3.92, -0.05), (0, 3.62, -0.08)], [0.03, 0.11, 0.07], 0.5, (0, 0, -1), 14), ell((0, 3.60, -0.08), (0.12, 0.17, 0.12)), ell((0, 3.80, -0.13), 0.085), k=0.03)
    m.add(bird, WHITE_, None, 0.026, 800)
    m.add(cap((0, 3.79, -0.20), (0, 3.76, -0.31), 0.026, 0.008), BRASS_, None, 0.014, 60)
    r = [tor((s * 1.67, y, 0), 0.175, 0.034) for s in (-1, 1) for y in (2.70, 2.78, 0.95, 1.03)]
    m.add(U(*r), STRAW, None, 0.026, 900)
    m.add(ell((-1.12, 2.55, 0), (0.09, 0.12, 0.09)) | ell((1.12, 2.55, 0), (0.09, 0.12, 0.09)), GLOW, None, 0.022, 220, tone=flat(1.0))
    m.add(U(*[cap((s * 1.12, 2.66, 0), (s * 1.12, 2.90, 0), 0.012) for s in (-1, 1)], *[cyl((s * 1.12, y, 0), 0.10, 0.018, 0.006) for s in (-1, 1) for y in (2.42, 2.68)]), IRON, None, 0.016, 300)
    st = [rock_((s * 1.68 + dx, 0.10, dz), (0.24, 0.20, 0.24), k + 60, 0.06) for k, (s, dx, dz) in enumerate(((-1, -0.22, 0.18), (-1, 0.20, -0.16), (1, 0.22, 0.14), (1, -0.18, -0.20)))]
    m.add(U(*st), STONE, None, 0.036, 420, tone=clumps(st, 0.1, 2, 1.0))
    done(m, 0.8)


def pl_table():
    """Somebody's had their dinner outside, and will be back for the rest of it."""
    m = Place("pl_table")
    top = [box((x, 0.76, 0), (0.115, 0.030, 0.98), 0.010, (0, 0, 0)) for x in np.linspace(-0.48, 0.48, 5)]
    be = [box((s * 0.98, 0.44, 0), (0.15, 0.030, 0.98), 0.010) for s in (-1, 1)]
    leg = [cap((s * 0.75, -0.05, z), (-s * 0.12, 0.74, z), 0.050) for s in (-1, 1) for z in (-0.72, 0.72)] + [cap((-1.05, 0.40, z), (1.05, 0.40, z), 0.045) for z in (-0.72, 0.72)]
    m.add(grain(U(*top, *be, *leg), 0.003, 22.0, 2), WOOD, None, 0.026, 1500, tone=clumps(top + be + leg, 0.13, 2, 1.0), crease=30)
    mug = [cyl((0.30, 0.86, -0.42), 0.055, 0.070, 0.012), cyl((-0.28, 0.86, 0.30), 0.055, 0.070, 0.012)]
    m.add(U(*mug), DWOOD, None, 0.016, 240)
    m.add(cyl((-0.10, 0.80, -0.36), 0.17, 0.014, 0.006) | cyl((0.22, 0.80, 0.34), 0.17, 0.014, 0.006), PAINT, None, 0.014, 260)
    m.add(ell((-0.10, 0.85, -0.36), (0.13, 0.065, 0.08)) | ell((0.0, 0.84, 0.05), (0.20, 0.08, 0.10)), STRAW, None, 0.018, 240)
    m.add(ell((0.22, 0.84, 0.34), (0.09, 0.05, 0.07)) | ell((0.14, 0.83, 0.40), 0.035), CORAL, None, 0.016, 160)
    done(m, 0.5)


def pl_crane():
    """For lifting things off boats. It's never been asked how it feels about it."""
    m = Place("pl_crane")
    w = [post((0, -0.3, 0), (0, 3.5, 0), 0.17, 0.14), cap((0, 3.15, 0.55), (0, 4.75, -2.75), 0.115, 0.085), cap((0, 1.75, -0.05), (0, 3.95, -1.35), 0.075), cap((-0.85, 0.02, 0), (0, 1.35, 0), 0.070), cap((0.85, 0.02, 0), (0, 1.35, 0), 0.070), cap((0, 0.02, 0.95), (0, 1.35, 0), 0.070), box((0, 0.05, 0), (1.05, 0.08, 0.14), 0.02), box((0, 0.05, 0.3), (0.14, 0.08, 0.85), 0.02)]
    m.add(U(*w), DWOOD, None, 0.036, 1500, tone=clumps(w, 0.1, 1, 1.1))
    drum = [cyl((0, 1.0, 0.26), 0.17, 0.28, 0.02, "x"), cyl((0.36, 1.0, 0.26), 0.24, 0.025, 0.008, "x"), cyl((-0.36, 1.0, 0.26), 0.24, 0.025, 0.008, "x")]
    m.add(U(*drum), WOOD, None, 0.024, 420)
    m.add(cap((0.40, 1.0, 0.26), (0.58, 1.0, 0.26), 0.020) | cap((0.58, 1.0, 0.26), (0.58, 1.26, 0.40), 0.020) | cyl((0, 4.68, -2.68), 0.14, 0.05, 0.012, "x") | lock([(0, 2.42, -2.80), (0, 2.28, -2.86), (0, 2.20, -2.74), (0, 2.28, -2.66)], [0.030, 0.030, 0.022, 0.012], n=14), IRON, None, 0.018, 500)
    m.add(cap((0, 4.62, -2.80), (0, 2.46, -2.80), 0.018) | cap((0, 4.74, -2.60), (0, 3.44, 0.10), 0.018) | cap((0, 3.40, 0.14), (0, 1.16, 0.28), 0.018), STRAW, None, 0.020, 360)
    bundle = [box((0, 1.72, -2.80), (0.42, 0.36, 0.42), 0.02)]
    m.add(U(*bundle), WOOD, None, 0.030, 200, tone=flat(1.1))
    m.add(U(*[tor((0, 1.72, -2.80), 0.0, 0.0)]) if False else U(cap((-0.43, 1.36, -2.80), (-0.43, 2.09, -2.80), 0.024), cap((0.43, 1.36, -2.80), (0.43, 2.09, -2.80), 0.024), cap((-0.43, 2.09, -2.80), (0, 2.30, -2.80), 0.022), cap((0.43, 2.09, -2.80), (0, 2.30, -2.80), 0.022), cap((-0.43, 1.36, -2.80), (0.43, 1.36, -2.80), 0.024)), STRAW, None, 0.022, 300)
    done(m, 0.9)


# ------------------------------------------------------------------ houses you can't go in
def _thatch(w, d, y, rise, over=0.34, thick=0.26):
    """A straw roof along z, w wide and d deep (half sizes), eaves at y."""
    pts = [(-w - over, y - 0.10), (0, y + rise), (w + over, y - 0.10), (w + over - 0.10, y - 0.10 - thick), (0, y + rise - thick * 1.5), (-w - over + 0.10, y - 0.10 - thick)]
    f = ext((0, 0, 0), pts, d + over, 0.09, "z")
    return f.plus(lambda p: -0.022 * np.sin(p[:, 2] * 27 + 2 * np.sin(p[:, 1] * 6)) - 0.035 * np.maximum(np.sin(p[:, 1] * 8.6 + 0.5 * np.sin(p[:, 2] * 2.0)), 0))


def pl_croft():
    """Two rooms and a chimney. There's somebody in; there's always somebody in."""
    m = Place("pl_croft")
    W, D, H = 1.9, 2.7, 2.05
    st = []
    for z, s in ((-D, 1), (D, 2)):
        st += courses(-W, W, -0.2, H, z, 0.42, 20 + s, 0.27, (0.30, 0.62), 0.05)
    for x, s in ((-W, 3), (W, 4)):
        st += [q.rot((0, 90, 0)).move((x, 0, 0)) for q in courses(-D + 0.15, D - 0.15, -0.2, H, 0, 0.42, 20 + s, 0.27, (0.30, 0.62), 0.05)]
    for z, s in ((-D, 5), (D, 6)):
        st += [both(q, F(lambda p: np.abs(p[:, 0]) * 0.92 + (p[:, 1] - H) - W * 0.92 + 0.10)) for q in courses(-W, W, H, H + 1.55, z, 0.40, 20 + s, 0.27, (0.30, 0.62), 0.05)]
    holes = U(box((0.55, 0.92, -D), (0.44, 0.98, 0.5), 0.02), box((-0.95, 1.25, -D), (0.32, 0.36, 0.5), 0.02), box((-W, 1.25, 0.9), (0.5, 0.36, 0.34), 0.02), box((W, 1.25, -0.9), (0.5, 0.36, 0.34), 0.02), box((W, 1.25, 1.1), (0.5, 0.36, 0.34), 0.02))
    f = U(*[cut(q, holes, k=0.01) for q in st])
    m.add(f, STONE, None, 0.055, 6200, lo=(-2.5, -0.3, -3.2), hi=(2.5, 3.8, 3.2), tone=clumps(st, 0.13, 4, 1.02), crease=34)
    m.add(box((0, 1.0, 0), (W - 0.12, 1.1, D - 0.12), 0.02), DSTONE, None, 0.12, 60)
    m.add(_thatch(W, D, H, 1.85), STRAW, None, 0.055, 3400, tone=lambda p: 0.84 + 0.22 * sm(1.7, 3.9, p[:, 1]))
    rope_ = [box((0, H + 1.86, 0), (0.17, 0.10, D + 0.38), 0.05)]
    m.add(U(*rope_).plus(lambda p: -0.03 * np.sin(p[:, 2] * 14)), DWOOD, None, 0.045, 420)
    door = [box((0.55 + x, 0.90, -D - 0.02), (0.098, 0.94, 0.045), 0.012) for x in (-0.31, -0.105, 0.105, 0.31)]
    m.add(U(*door), PAINT, None, 0.026, 420, tone=clumps(door, 0.08, 1, 1.0), crease=30)
    fr = [box((0.55, 1.96, -D - 0.06), (0.66, 0.11, 0.24), 0.03), box((0.06, 0.92, -D - 0.04), (0.06, 1.0, 0.20), 0.02), box((1.04, 0.92, -D - 0.04), (0.06, 1.0, 0.20), 0.02)]
    win = []
    for (x, z, ax) in ((-0.95, -D - 0.02, 0), (-W - 0.02, 0.9, 90), (W + 0.02, -0.9, 90), (W + 0.02, 1.1, 90)):
        q = [box((0, 1.25 + s * 0.36, 0), (0.42, 0.045, 0.20), 0.015) for s in (-1, 1)] + [box((s * 0.35, 1.25, 0), (0.04, 0.36, 0.15), 0.012) for s in (-1, 1)] + [box((0, 1.25, 0), (0.020, 0.34, 0.05), 0.006), box((0, 1.25, 0), (0.32, 0.020, 0.05), 0.006)]
        win += [k.rot((0, ax, 0)).move((x, 0, z)) for k in q]
    m.add(U(*fr, *win), WOOD, None, 0.028, 2000, crease=30)
    gl = [box((-0.95, 1.25, -D + 0.03), (0.34, 0.36, 0.02), 0.0), box((-W + 0.03, 1.25, 0.9), (0.02, 0.36, 0.34), 0.0), box((W - 0.03, 1.25, -0.9), (0.02, 0.36, 0.34), 0.0), box((W - 0.03, 1.25, 1.1), (0.02, 0.36, 0.34), 0.0)]
    m.add(U(*gl), BRASS_, None, 0.05, 120, tone=flat(0.95))
    ch = courses(-0.42, 0.42, H + 0.9, H + 2.45, 0, 0.74, 33, 0.24, (0.24, 0.40), 0.04)
    ch = [q.move((0, 0, D - 0.42)) for q in ch] + [box((0, H + 2.50, D - 0.42), (0.52, 0.07, 0.46), 0.03)]
    m.add(U(*ch), STONE, None, 0.045, 900, tone=clumps(ch, 0.12, 2, 0.95), crease=34)
    m.add(cyl((0, H + 2.72, D - 0.42), 0.15, 0.17, 0.02), CORAL, None, 0.035, 140)
    m.add(both(moss_on(_thatch(W, D, H, 1.85), H + 0.9, 0.04, 0.6, 2.0), F(lambda p: p[:, 0] * 1.0 + 0.6 + 0.6 * np.sin(p[:, 2] * 2.2))), MOSS, None, 0.070, 700)
    m.add(ell((1.35, 0.20, -D - 0.45), (0.22, 0.22, 0.22)) - above(0.30), CORAL, None, 0.030, 200)
    m.add(ell((1.35, 0.48, -D - 0.45), (0.27, 0.22, 0.27)).plus(lambda p: -0.05 * np.sin(p[:, 0] * 24) * np.sin(p[:, 1] * 22) * np.sin(p[:, 2] * 23)), LEAF, None, 0.036, 420)
    done(m, 1.2)


def pl_barn():
    """Boards, a big door, and hay coming out of the top of it."""
    m = Place("pl_barn")
    W, D, H = 2.3, 3.1, 2.5
    wall = []
    for x in np.linspace(-W, W, 17):
        y1 = H + (W - abs(x)) * 0.86
        for z in (-D, D):
            wall.append(box((x, y1 / 2 - 0.05, z), (W / 16 - 0.010, y1 / 2 + 0.05, 0.045), 0.010))
    for z in np.linspace(-D, D, 23):
        for x in (-W, W):
            wall.append(box((x, H / 2, z), (0.045, H / 2 + 0.05, D / 22 - 0.010), 0.010))
    hole = U(box((0, 1.10, -D), (0.98, 1.12, 0.3), 0.0), box((0, 3.10, -D), (0.42, 0.40, 0.3), 0.0))
    m.add(grain(U(*[cut(q, hole) for q in wall]), 0.004, 3.0, 1), WOOD, None, 0.046, 4600, lo=(-2.5, -0.2, -3.3), hi=(2.5, 4.7, 3.3), tone=clumps(wall, 0.18, 7, 0.98), crease=30)
    m.add(box((0, 1.2, 0), (W - 0.1, 1.25, D - 0.1), 0.0), INK, None, 0.15, 60)
    fr = [box((s * 1.06, 1.12, -D - 0.05), (0.08, 1.16, 0.06), 0.012) for s in (-1, 1)] + [box((0, 2.30, -D - 0.05), (1.22, 0.09, 0.07), 0.012)] + [box((sx * W, H / 2, sz * D), (0.10, H / 2 + 0.1, 0.10), 0.015) for sx in (-1, 1) for sz in (-1, 1)]
    fr += [box((0, 2.66, -D - 0.05), (0.52, 0.05, 0.06), 0.01), box((0, 3.54, -D - 0.05), (0.52, 0.05, 0.06), 0.01), box((0, 3.95, -D - 0.42), (0.06, 0.06, 0.45), 0.012)]
    m.add(U(*fr), DWOOD, None, 0.034, 900, crease=30)
    door = [box((-1.62, 1.08, -D - 0.13), (0.62, 1.06, 0.035), 0.012), box((1.62, 1.08, -D - 0.13), (0.62, 1.06, 0.035), 0.012)]
    brace = [box((s * 1.62, y, -D - 0.18), (0.62, 0.07, 0.022), 0.008) for s in (-1, 1) for y in (0.30, 1.86)] + [box((s * 1.62, 1.08, -D - 0.18), (0.95, 0.06, 0.020), 0.008, (0, 0, s * 52)) for s in (-1, 1)]
    m.add(U(*door), RED, None, 0.034, 300, crease=30)
    m.add(U(*brace), WHITE_, None, 0.026, 420, crease=30)
    ro = []
    for s in (-1, 1):
        for i in range(6):
            t = i / 6
            x, y = s * (W + 0.35) * (1 - t) , H - 0.28 + t * (W + 0.35) * 0.86
            ro.append(box((x - s * 0.22, y + 0.20, 0), (0.30, 0.040, D + 0.34), 0.012, (0, 0, -s * 40.7 + s * 3)))
    m.add(U(*ro).plus(lambda p: 0.015 * np.maximum(np.cos(p[:, 2] * 15 + np.floor(p[:, 1] * 3) * 1.5), 0.6)), DWOOD, None, 0.046, 2600, tone=clumps(ro, 0.12, 3, 1.25), crease=30)
    m.add(ell((0, 3.02, -D - 0.10), (0.44, 0.30, 0.34)).plus(lambda p: -0.05 * np.sin(p[:, 0] * 25) * np.sin(p[:, 1] * 23 + p[:, 2] * 20)), STRAW, None, 0.040, 420)
    m.add(ell((0.55, 0.05, -D + 0.25), (0.62, 0.34, 0.50)).plus(lambda p: -0.04 * np.sin(p[:, 0] * 20) * np.sin(p[:, 2] * 23)), STRAW, None, 0.045, 300)
    done(m, 1.2)


def pl_shed():
    """A net loft: stone at the bottom because of the sea, wood at the top because of the money."""
    m = Place("pl_shed")
    W, D = 1.6, 2.0
    st = []
    for z, s in ((-D, 1), (D, 2)):
        st += courses(-W, W, -0.3, 1.25, z, 0.40, 60 + s, 0.28, (0.30, 0.60), 0.05)
    for x, s in ((-W, 3), (W, 4)):
        st += [q.rot((0, 90, 0)).move((x, 0, 0)) for q in courses(-D + 0.15, D - 0.15, -0.3, 1.25, 0, 0.40, 60 + s, 0.28, (0.30, 0.60), 0.05)]
    hole = box((0, 0.6, -D), (0.72, 0.62, 0.4), 0.0)
    m.add(U(*[cut(q, hole) for q in st]), STONE, None, 0.050, 3000, tone=clumps(st, 0.13, 4, 1.0), crease=34)
    wall = []
    for y in np.arange(1.30, 2.75, 0.20):
        wall += [box((0, y + 0.10, s * (D + 0.05)), (W + 0.10, 0.112, 0.035), 0.008, (s * 5, 0, 0)) for s in (-1, 1)] + [box((s * (W + 0.05), y + 0.10, 0), (0.035, 0.112, D + 0.10), 0.008, (0, 0, -s * 5)) for s in (-1, 1)]
    gab = []
    for y in np.arange(2.70, 3.95, 0.20):
        w = (W + 0.06) * max(1 - (y - 2.65) / 1.42, 0.03)
        gab += [box((0, y + 0.10, s * (D + 0.05)), (w, 0.112, 0.035), 0.008, (s * 5, 0, 0)) for s in (-1, 1)]
    win = box((0, 2.35, -D), (0.44, 0.44, 0.4), 0.0)
    m.add(U(*[cut(q, win) for q in wall + gab]), PAINT, None, 0.044, 3400, tone=clumps(wall + gab, 0.13, 5, 1.0), crease=30)
    m.add(box((0, 1.4, 0), (W - 0.08, 1.4, D - 0.08), 0.0), INK, None, 0.12, 60)
    ro = [box((s * (0.98 - 0.0), 3.36, 0), (1.34, 0.055, D + 0.36), 0.015, (0, 0, -s * 40)) for s in (-1, 1)]
    m.add(U(*ro).plus(lambda p: -0.020 * np.maximum(np.sin(p[:, 1] * 21), 0) + 0.012 * np.maximum(np.cos(p[:, 2] * 16 + np.floor(p[:, 1] * 3.3) * 1.5), 0.5)), DSTONE, None, 0.040, 2200, tone=lambda p: 1.1 + 0.14 * np.sin(np.floor(p[:, 2] * 5) * 2.3 + np.floor(p[:, 1] * 3.3) * 4.1), crease=30)
    fr = [box((s * 0.48, 2.35, -D - 0.10), (0.05, 0.50, 0.05), 0.010) for s in (-1, 1)] + [box((0, y, -D - 0.10), (0.56, 0.05, 0.06), 0.010) for y in (1.88, 2.84)] + [box((0, 2.35, -D - 0.09), (0.020, 0.46, 0.03), 0.005), box((0, 2.35, -D - 0.09), (0.46, 0.020, 0.03), 0.005)]
    fr += [box((s * 0.80, 0.62, -D - 0.08), (0.07, 0.68, 0.07), 0.012) for s in (-1, 1)] + [box((0, 1.28, -D - 0.10), (0.96, 0.08, 0.10), 0.015)]
    m.add(U(*fr), WHITE_, None, 0.028, 900, crease=30)
    m.add(box((0, 2.35, -D + 0.02), (0.46, 0.46, 0.02), 0.0), BRASS_, None, 0.05, 40, tone=flat(0.95))
    nets = [lock([(x, 1.92, -D - 0.17), (x + 0.04, 1.50, -D - 0.24), (x - 0.02, 1.02 - 0.12 * k, -D - 0.18)], [0.05, 0.12, 0.05], 0.4, (0, 0, -1), 10) for k, x in enumerate((-1.32, -1.12, 1.18, 1.36))]
    m.add(U(*nets).plus(lambda p: -0.02 * np.sin(p[:, 0] * 50 + p[:, 1] * 40) * np.sin(p[:, 0] * 50 - p[:, 1] * 40)), STRAW, None, 0.030, 900)
    m.add(ell((-1.22, 0.95, -D - 0.26), 0.13) | ell((1.27, 0.80, -D - 0.26), 0.13), RED, None, 0.028, 220)
    done(m, 1.1)


def pl_stilt():
    """Up out of the wet, on legs it's borrowed from something."""
    m = Place("pl_stilt")
    F0 = 1.55
    leg = [post((sx * 1.35, -1.6, sz * 1.35), (sx * 1.15, F0, sz * 1.15), 0.12, 0.10, sx * 2 + sz) for sx in (-1, 1) for sz in (-1, 1)]
    leg += [cap((-1.30, 0.2, s * 1.26), (1.18, F0 - 0.1, s * 1.18), 0.050) for s in (-1, 1)] + [cap((s * 1.26, 0.2, -1.30), (s * 1.18, F0 - 0.1, 1.18), 0.050) for s in (-1, 1)]
    m.add(U(*leg), DWOOD, None, 0.042, 1200)
    fl = planks(-1.75, 1.75, 13, F0, -2.15, 1.45, 0.08, 5)
    m.add(U(*fl), WOOD, None, 0.036, 1500, tone=clumps(fl, 0.16, 3, 1.0), crease=30)
    wall = []
    for x in np.linspace(-1.25, 1.25, 12):
        wall += [box((x, F0 + 0.95 + (0.0 if z > 0 else 0.10), z), (0.108, 0.98 + (0.0 if z > 0 else 0.10), 0.035), 0.008) for z in (-1.0, 1.25)]
    for z in np.linspace(-0.95, 1.20, 10):
        wall += [box((x, F0 + 1.0, z), (0.035, 1.0, 0.108), 0.008) for x in (-1.32, 1.32)]
    hole = U(box((0.45, F0 + 0.92, -1.0), (0.40, 0.90, 0.3), 0.0), box((-0.65, F0 + 1.20, -1.0), (0.30, 0.30, 0.3), 0.0))
    m.add(grain(U(*[cut(q, hole) for q in wall]), 0.004, 3.0, 1), WOOD, None, 0.040, 3000, tone=clumps(wall, 0.20, 4, 0.9), crease=30)
    m.add(box((0, F0 + 0.95, 0.12), (1.22, 0.9, 1.02), 0.0), INK, None, 0.12, 60)
    roof = both(rev((0, 0, 0.12), [(0.0, F0 + 3.30), (2.05, F0 + 1.72), (1.95, F0 + 1.55), (0.0, F0 + 2.95)], 0.05, (0, 45, 0), (1.0, 1.0)), above(0))
    roof = roof.plus(lambda p: -0.035 * np.maximum(np.sin(p[:, 1] * 11), 0) - 0.02 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 34))
    m.add(roof, STRAW, None, 0.050, 2400, tone=lambda p: 0.80 + 0.25 * sm(F0 + 1.5, F0 + 3.2, p[:, 1]))
    lad = [cap((0.10 + s * 0.22, -0.2, -2.75), (0.10 + s * 0.22, F0 + 0.1, -2.18), 0.040) for s in (-1, 1)] + [cap((-0.12, y, -2.72 + 0.32 * y), (0.32, y, -2.72 + 0.32 * y), 0.028) for y in (0.15, 0.48, 0.81, 1.14, 1.44)]
    ra = [post((x, F0, -2.05), (x, F0 + 0.85, -2.05), 0.045) for x in (-1.65, -0.55, 0.65, 1.65)] + [cap((-1.7, F0 + 0.80, -2.05), (-0.5, F0 + 0.80, -2.05), 0.034), cap((0.6, F0 + 0.80, -2.05), (1.7, F0 + 0.80, -2.05), 0.034)]
    m.add(U(*lad, *ra), WOOD, None, 0.028, 1000)
    m.add(ell((-1.05, F0 + 1.35, -1.35), (0.09, 0.12, 0.09)), GLOW, None, 0.022, 140, tone=flat(1.0))
    m.add(cap((-1.05, F0 + 1.48, -1.35), (-1.05, F0 + 1.80, -1.35), 0.012) | cyl((-1.05, F0 + 1.22, -1.35), 0.09, 0.016, 0.005) | cyl((-1.05, F0 + 1.49, -1.35), 0.09, 0.016, 0.005), IRON, None, 0.016, 200)
    done(m, 1.1)


def pl_hut():
    """Logs, turf, and a door you have to mean."""
    m = Place("pl_hut")
    W, D = 1.7, 2.1
    logs = []
    for i in range(7):
        y = 0.12 + i * 0.27
        e = 0.32
        logs += [cap((-W - e, y, s * D), (W + e, y, s * D), 0.145) for s in (-1, 1)] + [cap((s * W, y + 0.135, -D - e), (s * W, y + 0.135, D + e), 0.145) for s in (-1, 1)]
    for i in range(6):
        y = 2.0 + i * 0.25
        w = W * (1 - (i + 0.6) / 6.6)
        logs += [cap((-w, y, s * D), (w, y, s * D), 0.135) for s in (-1, 1)]
    hole = U(box((0, 0.86, -D), (0.44, 0.90, 0.5), 0.02), box((W, 1.15, 0.2), (0.5, 0.28, 0.34), 0.02))
    m.add(grain(U(*[cut(q, hole) for q in logs]), 0.006, 8.0, 0), WOOD, None, 0.046, 4200, tone=clumps(logs, 0.15, 5, 0.95))
    m.add(box((0, 0.95, 0), (W - 0.05, 1.0, D - 0.05), 0.0), INK, None, 0.12, 60)
    pts = [(-W - 0.62, 1.58), (0, 3.78), (W + 0.62, 1.58), (W + 0.50, 1.38), (0, 3.42), (-W - 0.50, 1.38)]
    turf = ext((0, 0, 0), pts, D + 0.55, 0.07, "z").plus(lambda p: -0.05 * np.sin(p[:, 0] * 5.0 + 1) * np.sin(p[:, 2] * 4.4) - 0.02 * np.sin(p[:, 0] * 23) * np.sin(p[:, 2] * 21))
    m.add(turf, WHITE_, None, 0.055, 2600, tone=lambda p: 0.94 + 0.08 * sm(1.5, 3.6, p[:, 1]))
    fr = [box((s * 0.54, 0.88, -D - 0.10), (0.085, 0.96, 0.13), 0.02) for s in (-1, 1)] + [box((0, 1.84, -D - 0.10), (0.74, 0.10, 0.15), 0.02)]
    cross = [cap((s * 1.05, 2.30, -D - 0.62), (-s * 0.62, 4.55, -D - 0.62), 0.070, 0.055) for s in (-1, 1)]
    m.add(U(*fr, *cross), DWOOD, None, 0.034, 900)
    door = [box((x, 0.86, -D - 0.02), (0.098, 0.88, 0.04), 0.01) for x in (-0.31, -0.105, 0.105, 0.31)]
    m.add(U(*door), RED, None, 0.028, 300, crease=30)
    m.add(box((W + 0.02, 1.15, 0.2), (0.02, 0.28, 0.34), 0.0), BRASS_, None, 0.05, 30)
    m.add(tor((0.0, 2.45, -D - 0.20), 0.24, 0.045, "z") | lock([(0, 2.70, -D - 0.20), (0.02, 2.2, -D - 0.22)], [0.03, 0.03], n=6), BRASS_, None, 0.028, 260)
    done(m, 1.1)


def pl_towerstump():
    """It went a good deal higher. Some of the rest of it's in people's walls."""
    m = Place("pl_towerstump")
    st = []
    g = np.random.default_rng(77)
    y, k = -0.2, 0
    while y < 6.4:
        h = g.uniform(0.34, 0.46)
        n = 15
        off = g.uniform(0, 1)
        for i in range(n):
            a = math.tau * (i + off) / n
            top = 6.2 - 2.9 * (0.5 + 0.5 * math.sin(a * 1.0 + 0.6)) - 0.7 * (0.5 + 0.5 * math.sin(a * 3 + 1))
            if y + h > top:
                continue
            k += 1
            R = 2.05 - 0.05 * y
            st.append(box((math.sin(a) * R, y + h / 2, math.cos(a) * R), (math.pi * R / n * 0.985, h / 2 * 0.985, 0.25 * g.uniform(0.92, 1.10)), 0.045, (0, math.degrees(a), 0)))
        y += h
    hole = U(box((0, 0.95, -2.0), (0.52, 1.0, 0.9), 0.02), cyl((0, 1.95, -2.0), 0.52, 0.9, 0.02, "z"), box((1.9, 3.2, 0.3), (0.7, 0.42, 0.13), 0.02), box((-1.5, 2.6, -1.3), (0.6, 0.42, 0.6), 0.02, (0, 45, 0)))
    f = U(*[cut(q, hole, k=0.01) for q in st])
    m.add(f, STONE, None, 0.060, 6400, lo=(-2.6, -0.3, -2.6), hi=(2.6, 6.8, 2.6), tone=clumps(st, 0.14, 4, 0.98), crease=34)
    m.add(both(cyl((0, 0.0, 0), 1.85, 0.06, 0.01), above(-0.1)), DSTONE, None, 0.06, 160)
    ring = [box((math.cos(a) * 0.62, 1.95 + math.sin(a) * 0.62, -2.06), (0.14, 0.115, 0.32), 0.03, (0, 0, math.degrees(a))) for a in np.linspace(0.2, math.pi - 0.2, 8)]
    m.add(U(*ring), DSTONE, None, 0.036, 700, tone=clumps(ring, 0.1, 1, 1.35), crease=34)
    m.add(both(moss_on(f, 3.0, 0.06, 1.2, 1.0), F(lambda p: -0.3 - np.sin(np.arctan2(p[:, 0], p[:, 2]) * 2 + 1.5))), MOSS, None, 0.080, 900)
    vine = []
    for q in range(24):
        a, y = g.uniform(0.6, 2.6), g.uniform(1.0, 4.2)
        d = np.array([math.sin(a), 0, math.cos(a)])
        R = 2.33 - 0.05 * y
        vine.append(lock([tuple(d * R + (0, y, 0)), tuple(d * (R + 0.07) + (g.uniform(-0.15, 0.15), y - 0.5, 0)), tuple(d * R + (g.uniform(-0.2, 0.2), y - 1.1, 0))], [0.09, 0.15, 0.03], 0.45, tuple(d), 9))
    m.add(U(*vine).plus(lambda p: -0.04 * np.sin(p[:, 1] * 18) * np.sin((p[:, 0] + p[:, 2]) * 22)), LEAF, None, 0.050, 2000, tone=clumps(vine, 0.18, 2, 0.95))
    rub = [rock_((math.sin(a) * r, 0.12, math.cos(a) * r), (g.uniform(0.15, 0.34), g.uniform(0.12, 0.24), g.uniform(0.15, 0.30)), 900 + i, 0.05, tuple(g.uniform(-20, 20, 3))) for i, (a, r) in enumerate((g.uniform(0, 6.3), g.uniform(2.6, 3.5)) for _ in range(14))]
    m.add(U(*rub), STONE, None, 0.045, 800, tone=clumps(rub, 0.14, 5, 0.94), crease=34)
    done(m, 1.4)


# ------------------------------------------------------------------ trees
def tr_oak():
    """The sort of tree that has a name. The leaves go on in the game."""
    m = Place("tr_oak")
    trunk = lock([(0, -0.3, 0), (0.05, 0.9, 0.02), (-0.08, 2.0, 0.04), (0.02, 2.9, 0)], [0.78, 0.52, 0.46, 0.50], n=16)
    br = []
    for (a, y0, out, y1, r) in ((0.3, 2.6, 2.5, 4.5, 0.26), (1.7, 2.3, 2.7, 3.9, 0.25), (2.9, 2.7, 2.3, 4.8, 0.24), (4.1, 2.4, 2.8, 4.0, 0.26), (5.3, 2.8, 2.2, 4.9, 0.22), (0.9, 2.9, 0.7, 5.6, 0.24)):
        d = np.array([math.sin(a), 0, math.cos(a)])
        br.append(lock([tuple(d * 0.10 + (0, y0 - 0.3, 0)), tuple(d * out * 0.45 + (0, y0 + (y1 - y0) * 0.35, 0)), tuple(d * out + (0.1, y1, 0.1))], [r * 1.25, r, r * 0.40], n=10))
    root = []
    for k in range(7):
        a = k * 0.92 + 0.3
        d = np.array([math.sin(a), 0, math.cos(a)])
        root.append(lock([tuple(d * 0.35 + (0, 0.75, 0)), tuple(d * 0.90 + (0, 0.20, 0)), tuple(d * (1.55 + 0.25 * (k % 3)) + (0, -0.12, 0))], [0.26, 0.19, 0.07], n=9))
    f = U(trunk, *br, *root, k=0.22)
    f = f.plus(lambda p: -0.045 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9 + p[:, 1] * 1.4 + 1.6 * np.sin(p[:, 1] * 1.7)) - 0.018 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 23 + p[:, 1] * 3.0))
    f = U(f, tor((0.36, 1.55, -0.30), 0.13, 0.055, "z", (0, -48, 0)), k=0.06)
    m.add(f, DWOOD, None, 0.060, 4600, tone=lambda p: 0.86 + 0.26 * sm(0.0, 3.5, p[:, 1]))
    m.add(both(moss_on(U(*root, k=0.1), 0.30, 0.05, 0.25, 1.0), above(-0.05)), MOSS, None, 0.070, 700)
    done(m, 1.2)


def tr_palmtrunk():
    m = Place("tr_palmtrunk")
    pts = [(0, -0.3, 0), (0.20, 1.2, 0), (0.62, 2.7, 0), (1.25, 4.1, 0), (1.95, 5.2, 0)]
    f = lock(pts, [0.27, 0.19, 0.155, 0.145, 0.17], n=24)
    m.add(f.plus(lambda p: -0.022 * np.maximum(np.sin(p[:, 1] * 17 + p[:, 0] * 6), 0)), WOOD, None, 0.044, 1100, tone=lambda p: 0.92 + 0.10 * np.sin(p[:, 1] * 17 + p[:, 0] * 6))
    nut = [ell((1.95 + math.sin(a) * 0.20, 5.05, math.cos(a) * 0.20), 0.13) for a in (0.4, 2.2, 4.0)]
    m.add(U(*nut), DWOOD, None, 0.036, 300)
    done(m, 0.8)


def tr_fronds():
    """The top of a palm, the middle of it at nought."""
    m = Place("tr_fronds")
    P, N, T = [], [], []
    g = np.random.default_rng(6)
    for k in range(13):
        a = k * 2.39996
        up = 0.75 - 0.075 * k
        ln = g.uniform(2.1, 2.7)
        d = np.array([math.sin(a), 0, math.cos(a)])
        s = np.array([math.cos(a), 0, -math.sin(a)])
        spine_ = [d * ln * t + np.array([0, up * ln * 0.55 * t * 2.0 - 1.75 * ln * 0.55 * t * t * (1.0 + 0.10 * k * 0.3), 0]) for t in np.linspace(0, 1, 10)]
        for side in (-1, 1):
            base = len(P)
            for i, c in enumerate(spine_):
                t = i / 9
                w = 0.52 * math.sin(math.pi * min(t * 0.92 + 0.08, 1.0)) ** 0.7
                droop = np.array([0, -0.30 * w, 0])
                jag = 1.0 if i % 2 else 0.62
                P += [c, c + s * side * w * jag + droop + d * 0.16 * w]
                nn = _n(np.array([0, 1, 0]) + s * side * 0.5)
                N += [nn, nn]
            for i in range(9):
                q = base + i * 2
                T += [(q, q + 1, q + 3), (q, q + 3, q + 2)]
    P, N, T = np.array(P), np.array(N), np.array(T)
    fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    flip_ = (fn * N[T].mean(1)).sum(1) < 0
    T[flip_] = T[flip_][:, ::-1]
    m.raw(P, N, T, LEAF, None, lambda p: 0.82 + 0.28 * sm(-1.4, 0.6, p[:, 1]))
    m.bake(rays=24, reach=0.8).save()


def tr_leafy():
    """A big lump of leaves with holes in it, for the ends of branches."""
    m = Place("tr_leafy")
    g = np.random.default_rng(9)
    P, N, T = [], [], []
    for k in range(230):
        d = _n(g.normal(size=3) * np.array([1, 0.8, 1]))
        r = g.uniform(0.72, 1.0)
        c = d * r * np.array([1.25, 0.86, 1.25])
        n = _n(d + g.normal(size=3) * 0.42)
        t = _n(np.cross(n, g.normal(size=3)))
        b = np.cross(n, t)
        s = g.uniform(0.17, 0.30)
        base = len(P)
        for (u, v, h) in ((0, -1.0, 0.0), (0.62, -0.1, -0.10), (0, 1.15, -0.05), (-0.62, -0.1, -0.10), (0, 0.05, 0.10)):
            P.append(c + (t * u + b * v) * s + n * h * s)
            N.append(_n(n * 0.55 + d * 0.9))
        T += [(base, base + 1, base + 4), (base + 1, base + 2, base + 4), (base + 2, base + 3, base + 4), (base + 3, base, base + 4)]
    P, N, T = np.array(P), np.array(N), np.array(T)
    fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    flip_ = (fn * N[T].mean(1)).sum(1) < 0
    T[flip_] = T[flip_][:, ::-1]
    core = ell((0, 0, 0), (1.02, 0.66, 1.02)).plus(lambda p: -0.10 * np.sin(p[:, 0] * 5) * np.sin(p[:, 1] * 6) * np.sin(p[:, 2] * 5))
    m.add(core, LEAF, None, 0.11, 420, tone=flat(0.70))
    m.raw(P, N, T, LEAF, None, lambda p: 0.80 + 0.32 * sm(-0.7, 0.8, p[:, 1]))
    m.bake(rays=30, reach=0.9, strength=0.7).save()


def tr_slim():
    """A birch: thin, pale, and always looks as if it's about to say something."""
    m = Place("tr_slim")
    f = lock([(0, -0.3, 0), (0.06, 1.5, 0.02), (-0.04, 3.2, -0.03), (0.05, 5.4, 0.02)], [0.17, 0.125, 0.095, 0.03], n=18)
    br = [lock([(0, y, 0), (math.sin(a) * 0.55, y + 0.42, math.cos(a) * 0.55), (math.sin(a) * 1.0, y + 0.62, math.cos(a) * 1.0)], [0.050, 0.034, 0.012], n=7) for a, y in ((0.5, 2.5), (2.4, 2.9), (4.4, 3.3), (1.4, 3.7), (3.4, 4.1), (5.5, 4.4))]
    m.add(U(f, *br, k=0.05), WHITE_, None, 0.036, 1100, tone=lambda p: 1.0 - 0.45 * (np.sin(p[:, 1] * 9 + 2 * np.sin(p[:, 0] * 30 + p[:, 2] * 20)) > 0.86))
    done(m, 0.6)


def tr_cypress():
    """Tall, dark, and best seen in a row."""
    m = Place("tr_cypress")
    f = loft([(0.35, 0.22, 0.22), (0.9, 0.62, 0.62), (2.2, 0.80, 0.80), (4.2, 0.62, 0.62), (6.0, 0.30, 0.30), (7.1, 0.04, 0.04)], 0.05, 2.0)
    f = f.plus(lambda p: -0.085 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 7 + p[:, 1] * 1.7) - 0.05 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 15 - p[:, 1] * 6.0) - 0.03 * np.sin(p[:, 1] * 13 + np.arctan2(p[:, 0], p[:, 2]) * 4))
    m.add(f, LEAF, None, 0.075, 2200, tone=lambda p: 0.78 + 0.30 * sm(0.5, 6.5, p[:, 1]))
    m.add(cap((0, -0.3, 0), (0, 0.9, 0), 0.15, 0.12), DWOOD, None, 0.04, 120)
    done(m, 0.9)


def pl_fallentree():
    """It came down in the big wind, and it's a bench now, and three other things' house."""
    m = Place("pl_fallentree")
    f = lock([(-2.6, 0.42, 0), (-0.8, 0.40, 0.05), (1.2, 0.34, 0.0), (2.9, 0.30, -0.15)], [0.44, 0.40, 0.34, 0.24], n=18)
    root = [lock([(-2.5, 0.45, 0), (-2.95, 0.45 + 0.55 * math.sin(a), 0.55 * math.cos(a)), (-3.05, 0.45 + 1.05 * math.sin(a + 0.2), 1.05 * math.cos(a + 0.2))], [0.24, 0.14, 0.04], n=8) for a in np.linspace(0, math.tau, 9)[:-1]]
    stub = [lock([(0.4, 0.55, 0), (0.55, 1.05, 0.12), (0.75, 1.40, 0.20)], [0.15, 0.10, 0.06], n=7), lock([(1.9, 0.4, 0), (2.2, 0.75, -0.35)], [0.12, 0.05], n=5)]
    w = both(U(f, *root, *stub, k=0.12), above(-0.15)).plus(lambda p: -0.030 * np.sin(np.arctan2(p[:, 1] - 0.38, p[:, 2]) * 11 + p[:, 0] * 1.3))
    m.add(w, DWOOD, None, 0.050, 3000, tone=flat(1.05))
    m.add(both(moss_on(f, 0.62, 0.05, 0.22, 1.0), F(lambda p: -0.35 - np.sin(p[:, 0] * 2.1))), MOSS, None, 0.060, 900)
    fun = [ell((x, y, z), (0.17, 0.035, 0.12)) for x, y, z in ((-1.4, 0.45, -0.42), (-1.2, 0.60, -0.38), (-1.62, 0.30, -0.44), (0.9, 0.42, -0.34))]
    m.add(U(*fun), CORAL, None, 0.024, 420)
    done(m, 0.8)


# ------------------------------------------------------------------ the middles of three isles, and a volcano
def kn_knoll():
    """The hill in the middle: rock where it's been left, grass where it's been walked up. For an isle
    fifteen across; the top's at 2.0. Painted by the land's own shader, so it has to say where it's trodden."""
    def high(x, z):
        r = np.hypot(x, z)
        a = np.arctan2(z, x)
        wob = 0.30 * np.sin(a * 3 + 1.0) + 0.18 * np.sin(a * 5 + 2.2) + 0.10 * np.sin(a * 9)
        # Three ways up it on grass; in between, two ledges.
        ramp = np.zeros_like(r)
        for c in (1.45, 3.75, 5.60):
            d = np.abs((a - c + math.pi) % math.tau - math.pi)
            ramp = np.maximum(ramp, 1 - sm(0.34, 0.62, d))
        slope = 2.0 * (1 - sm(4.6, 7.9, r + wob * 0.5))
        q = r + wob
        ledge = 0.95 * (1 - sm(6.55, 6.80, q)) + 0.12 * (1 - sm(5.4, 6.5, q)) + 0.93 * (1 - sm(5.10, 5.36, q - 0.35 * np.sin(a * 4 + 0.7)))
        h = slope * ramp + ledge * (1 - ramp)
        return h + 0.035 * np.sin(x * 1.3) * np.sin(z * 1.1) * (r < 7)
    f = F(lambda p: (p[:, 1] - high(p[:, 0], p[:, 2]) + 0.10 * np.sin(p[:, 1] * 9 + p[:, 0] * 1.7) * np.sin(p[:, 2] * 2.1 + p[:, 1] * 3) * (np.abs(p[:, 1] - 1.0) < 0.86)) * 0.45)
    P, Q = net(f, (-9.0, -0.6, -9.0), (9.0, 2.7, 9.0), 0.15, 2)
    keep = (np.hypot(P[Q].mean(1)[:, 0], P[Q].mean(1)[:, 2]) < 8.4) & (P[Q].mean(1)[:, 1] > -0.22)
    Q = Q[keep]
    used = np.unique(Q)
    back = np.full(len(P), -1)
    back[used] = np.arange(len(used))
    P, T = thin(P[used], back[Q], 5200)
    P, N, T = shade(f, P, T, 44.0)
    r = np.hypot(P[:, 0], P[:, 2])
    a = np.arctan2(P[:, 2], P[:, 0])
    trod = np.zeros(len(P), np.uint8)
    d = np.abs((a - 1.45 + math.pi) % math.tau - math.pi)
    trod[(d < 0.11 + 0.05 * np.sin(r * 2)) & (r > 3.4)] = 1
    m = Model("kn_knoll")
    m.raw(P, N, T, trod)
    m.bake(rays=40, reach=2.0, strength=0.85).save()


def kn_temple():
    """Ten steps all the way round, up to where the middle of things was. Some have gone home with people."""
    m = Model("kn_temple")
    g = np.random.default_rng(23)
    st, dark = [], []
    n = 10
    for i in range(n):
        r1 = 9.0 - i * 0.306
        y0, y1 = i * 0.2, (i + 1) * 0.2
        k = 26 - i
        off = g.uniform(0, 1)
        for j in range(k):
            a0, a1 = math.tau * (j + off) / k, math.tau * (j + 1 + off) / k
            mid = (a0 + a1) / 2
            gone = g.random() < (0.10 if i < 8 else 0.03)
            drop = g.uniform(0.10, 0.22) if gone else g.uniform(-0.012, 0.012)
            w = (r1 - 0.42) * (a1 - a0) / 2 + 0.05
            q = box((math.sin(mid) * (r1 - 0.42), (y0 + y1) / 2 - drop - 0.12, math.cos(mid) * (r1 - 0.42)), (w - 0.022, 0.22, 0.42), 0.035, (g.uniform(-1, 1) * (3 if gone else 0.6), math.degrees(mid), g.uniform(-1, 1) * (3 if gone else 0.6)))
            (dark if i in (2, 6) else st).append(q)
    groups = [st[i::4] for i in range(4)]
    for k, q in enumerate(groups):
        m.add(U(*q), STONE, None, 0.085, 3000, lo=(-9.3, -0.5, -9.3), hi=(9.3, 2.3, 9.3), tone=clumps(q, 0.13, 3 + k, 1.0), crease=30)
    m.add(U(*dark), DSTONE, None, 0.085, 1800, lo=(-9.3, -0.5, -9.3), hi=(9.3, 2.3, 9.3), tone=clumps(dark, 0.10, 5, 1.25), crease=30)
    top = cyl((0, 1.92, 0), 5.98, 0.10, 0.03)
    paving = F(lambda p: 0.012 - np.minimum(np.abs(((np.hypot(p[:, 0], p[:, 2]) + 0.45) % 0.95) - 0.475), np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * (4 + np.floor((np.hypot(p[:, 0], p[:, 2]) + 0.45) / 0.95) * 3))) * np.hypot(p[:, 0], p[:, 2]) / (4 + np.floor((np.hypot(p[:, 0], p[:, 2]) + 0.45) / 0.95) * 3)))
    m.add(top, STONE, None, 0.16, 900, tone=lambda p: 1.0 - 0.32 * (paving(p) > -0.028) + 0.07 * np.sin(np.floor((np.hypot(p[:, 0], p[:, 2]) + 0.45) / 0.95) * 5.0 + np.floor(np.arctan2(p[:, 0], p[:, 2]) * 3) * 3.7))
    tufts = [ell((math.sin(a) * r, 0.2 * int((9.0 - r) / 0.306) + 0.02, math.cos(a) * r), (g.uniform(0.25, 0.6), 0.07, g.uniform(0.2, 0.4)), (0, math.degrees(a), 0)) for a, r in ((g.uniform(0, 6.28), g.uniform(6.2, 8.9)) for _ in range(34))]
    m.add(U(*tufts), MOSS, None, 0.080, 1500, lo=(-9.4, -0.3, -9.4), hi=(9.4, 2.4, 9.4), tone=clumps(tufts, 0.14, 4, 1.0))
    m.bake(rays=30, reach=1.0, ground=-0.02).save()


def em_cone():
    """It went off once, and it's been thinking about it ever since. Nine metres; the crater's at 8.3."""
    m = Model("em_cone")
    runs = [(0.72, 0.42), (2.5, 0.36), (4.3, 0.46), (5.5, 0.32)]       # which way each river comes down, and how wide

    def out(y, a):
        t = np.clip(y / 9.0, 0, 1)
        r = 7.25 * (1 - t) ** 1.25 + 1.75 * t ** 0.8 + 0.35
        r = r + 0.36 * np.sin(a * 5 + 1.2 + y * 0.35) * (1 - t * 0.6) + 0.20 * np.sin(a * 11 + y * 0.8) + 0.10 * np.sin(a * 23 + y * 1.7)
        # Old flows stand proud in tongues, one over the other.
        r = r + 0.30 * np.maximum(np.sin(y * 1.9 + 1.3 * np.sin(a * 3) + a), 0.0) ** 2 * (1 - t)
        return r

    def gully(a, y):
        g = np.zeros_like(a)
        for c, w in runs:
            b = c + 0.13 * np.sin(y * 0.9 + c * 3) + 0.06 * np.sin(y * 2.3)
            d = np.abs((a - b + math.pi) % math.tau - math.pi)
            g = np.maximum(g, np.exp(-(d / (w * (0.32 + 0.30 * np.clip(1 - y / 9.0, 0, 1)))) ** 2))
        return g

    def body(p):
        r = np.hypot(p[:, 0], p[:, 2])
        a = np.arctan2(p[:, 0], p[:, 2])
        y = p[:, 1]
        rim = 8.55 + 0.42 * np.sin(a * 4 + 1) + 0.25 * np.sin(a * 9 + 2)
        side = r - out(np.clip(y, 0, 9), a) + 0.55 * gully(a, y)
        side = side + 0.10 * np.sin(p[:, 0] * 3.1 + y) * np.sin(y * 2.7) * np.sin(p[:, 2] * 2.9)
        d = np.maximum(side, y - rim)
        bowl = 1.45 - r + 0.55 * np.clip(y - 7.7, 0, 3) - 0.10 * np.sin(a * 7)
        return np.maximum(d, np.where(y > 7.55, bowl, -9.0)) * 0.55
    f = F(body)
    lo, hi = (-8.6, -0.5, -8.6), (8.6, 9.5, 8.6)
    ash = lambda p: 0.72 + 0.34 * sm(0.0, 8.0, p[:, 1]) + 0.08 * np.sin(p[:, 1] * 3.2 + 1.5 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3))
    m.add(f, STONE, None, 0.15, 11000, lo=lo, hi=hi, tone=ash, crease=26)
    crust = both(f.grow(0.05), F(lambda p: 0.30 - gully(np.arctan2(p[:, 0], p[:, 2]), p[:, 1])), k=0.02)
    m.add(both(crust, below(8.6)), DSTONE, None, 0.13, 4200, lo=lo, hi=hi, tone=flat(0.62), crease=26)
    hot = both(f.grow(0.10), F(lambda p: 0.62 + 0.16 * np.sin(p[:, 1] * 3.1 + 5 * np.arctan2(p[:, 0], p[:, 2])) - gully(np.arctan2(p[:, 0], p[:, 2]), p[:, 1])), k=0.02)
    m.add(both(hot, below(8.55)), GLOW, None, 0.11, 3600, lo=lo, hi=hi, tone=lambda p: 0.80 + 0.30 * np.sin(p[:, 1] * 2.2 + 4 * np.arctan2(p[:, 0], p[:, 2])) ** 2)
    core = both(f.grow(0.13), F(lambda p: 0.90 + 0.05 * np.sin(p[:, 1] * 4.0) - gully(np.arctan2(p[:, 0], p[:, 2]), p[:, 1])), k=0.02)
    m.add(both(core, below(8.5)), BRASS_, None, 0.10, 2200, lo=lo, hi=hi, tone=flat(1.0))
    g = np.random.default_rng(8)
    crag = []
    for k in range(15):
        a, y = g.uniform(0, 6.28), g.uniform(0.2, 5.4)
        if float(gully(np.array([a]), np.array([y]))[0]) > 0.35:
            continue
        r = float(out(np.array([y]), np.array([a]))[0]) - 0.15
        s = g.uniform(0.45, 1.05)
        crag.append(chunk((math.sin(a) * r, y, math.cos(a) * r), (s * 0.8, s * 1.15, s * 0.7), 40 + k, 0.10, 0.05, (g.uniform(-20, 20), math.degrees(a), g.uniform(-20, 20))))
    m.add(U(*crag), DSTONE, None, 0.10, 3000, lo=lo, hi=hi, tone=clumps(crag, 0.16, 2, 0.95), crease=28)
    m.bake(rays=36, reach=2.4, ground=-0.1).save()


ALL = [kn_knoll, kn_temple, em_cone, pl_wall, pl_wall_end, pl_steps, pl_flags, pl_colonnade, pl_arch, pl_corner, pl_floor, pl_shrine, pl_rocks_a, pl_rocks_b, pl_needle, pl_fence, pl_ropefence, pl_boardwalk, pl_jetty,
       pl_rowboat, pl_pots, pl_dryrack, pl_cart, pl_haystack, pl_washing, pl_lamp, pl_bunting, pl_watchtower, pl_gate, pl_table, pl_crane, pl_croft, pl_barn, pl_shed, pl_stilt, pl_hut, pl_towerstump,
       tr_oak, tr_palmtrunk, tr_fronds, tr_leafy, tr_slim, tr_cypress, pl_fallentree]

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in ALL:
            f()
    print("PLACES DONE")
