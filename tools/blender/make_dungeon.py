# The three dungeons: a windsmith's cave workshop, a flooded powder vault and a hold
# knocked together from dead ships (see sdfkit.py and scripts/dungeonkit.gd).
#   blender -b --python make_dungeon.py -- --only dg_arch,dg_door_c
# Wall pieces stand on y = 0 with the wall face at z = 0 and look out along -z.
# Slots: 0 stone, 1 dark stone, 2 moss, 3 wood, 4 dark wood, 5 glow, 6 rope, 7 red paint,
# 8 brass, 9 blue paint, 10 ink, 11 iron, 12 pale, 13 copper, 14 coral, 15 white.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import flat, tone, chunk, moss_on, barnacle
from sdfkit import _n

STONE, DSTONE, MOSS, WOOD, DWOOD, GLOW, ROPE, RED, BRASS_, BLUE, INK, IRON, PALE, COPPER, CORAL = range(15)
WHITE_ = 15
ARCH_R, ARCH_Y = 2.31, 1.845     # the doorway arch: springs at (2.0, 3.0), crown at 4.155


def grain(f, amp=0.006, s=30.0, axis=1):
    return f.plus(lambda p: -amp * np.sin(p[:, axis] * s + 3 * np.sin(p[:, (axis + 1) % 3] * 7)))


def rough(f, amp=0.02, s=9.0, seed=0.0):
    return f.plus(lambda p: amp * (np.sin(p[:, 0] * s + seed) * np.sin(p[:, 1] * s * 1.13 + seed * 2) * np.sin(p[:, 2] * s * 0.93 + seed * 3) + 0.5 * np.sin(p[:, 0] * s * 2.3 + 1) * np.sin(p[:, 1] * s * 2.1 + seed) * np.sin(p[:, 2] * s * 2.6)))


def drop(m, axis, sign, lim=0.6):
    """Throw away faces nobody can see (the backs of wall pieces, floor undersides)."""
    for p in m.pieces:
        T = p["T"]
        fn = np.cross(p["P"][T[:, 1]] - p["P"][T[:, 0]], p["P"][T[:, 2]] - p["P"][T[:, 0]])
        fn /= np.maximum(np.linalg.norm(fn, axis=1), 1e-12)[:, None]
        T = T[fn[:, axis] * sign < lim]
        used = np.unique(T)
        back = np.full(len(p["P"]), -1)
        back[used] = np.arange(len(used))
        p["P"], p["N"], p["T"] = p["P"][used], p["N"][used], back[T]
    return m


def wedge(a0, a1, r0, r1, z, half, r=0.03, cy=ARCH_Y, cx=0.0):
    """One arch stone between two angles measured from straight up."""
    a0, a1 = math.radians(a0), math.radians(a1)
    pts = [(cx + math.sin(a) * q, cy + math.cos(a) * q) for a, q in ((a0, r0), (a0, r1), ((a0 + a1) / 2, r1 * 1.004), (a1, r1), (a1, r0), ((a0 + a1) / 2, r0))]
    return ext((0, 0, z), pts, half, r)


def bolt(x, y, z, r=0.035):
    return ell((x, y, z), (r, r, r * 0.7))


# ------------------------------------------------------------------ masonry
def _brick(name, seed, w=1.1, h=0.6, d=0.42, tris=96, amp=0.030, r=0.050):
    m = Model(name)
    f = chunk((0, 0, d / 2 - 0.03), (w / 2 - 0.010, h / 2 - 0.010, d / 2), seed, r, amp)
    m.add(f, STONE, None, 0.030, tris, lo=(-w / 2 - 0.1, -h / 2 - 0.1, -0.15), hi=(w / 2 + 0.1, h / 2 + 0.1, d + 0.05), tone=tone(0.86, 1.08, -h / 2, h / 2))
    drop(m, 2, 1).bake(reach=0.1).save()


def dg_block_a(): _brick("dg_block_a", 1)
def dg_block_b(): _brick("dg_block_b", 5)
def dg_block_c(): _brick("dg_block_c", 9)


def dg_ash_a():
    """Dressed sea-stone: a chiselled margin round a soft pillow face."""
    m = Model("dg_ash_a")
    f = box((0, 0, 0.18), (0.740, 0.365, 0.18), 0.025) | rough(box((0, 0, 0.16), (0.665, 0.290, 0.215), 0.045), 0.010, 6.0, 1.0)
    m.add(f, STONE, None, 0.030, 130, lo=(-0.85, -0.5, -0.15), hi=(0.85, 0.5, 0.42), tone=tone(0.88, 1.07, -0.35, 0.35))
    drop(m, 2, 1).bake(reach=0.1).save()


def dg_ash_b():
    m = Model("dg_ash_b")
    f = cut(rough(box((0, 0, 0.17), (0.740, 0.365, 0.19), 0.040), 0.012, 5.0, 4.0), U(chunk((0.72, 0.36, -0.05), (0.16, 0.10, 0.10), 3), cap((-0.5, -0.34, -0.03), (-0.28, 0.02, -0.035), 0.022, 0.006)), k=0.01)
    m.add(f, STONE, None, 0.030, 120, lo=(-0.85, -0.5, -0.15), hi=(0.85, 0.5, 0.42), tone=tone(0.88, 1.07, -0.35, 0.35))
    drop(m, 2, 1).bake(reach=0.1).save()


def dg_brick():
    m = Model("dg_brick")
    m.add(box((0, 0, 0.12), (0.735, 0.360, 0.14), 0.045), STONE, None, 0.036, 44, lo=(-0.85, -0.5, -0.12), hi=(0.85, 0.5, 0.36), tone=tone(0.90, 1.05, -0.35, 0.35))
    drop(m, 2, 1).bake(reach=0.1).save()


def dg_arch():
    """The cave's doorway: quoins, nine voussoirs and a keystone with a windsmith's mark."""
    m = Model("dg_arch")
    z, h = 0.43, 0.60
    st = []
    for s in (-1, 1):
        y = 0.0
        for k, q in enumerate((0.66, 0.58, 0.62, 0.56, 0.60)):
            w = 0.42 if k % 2 else 0.31
            st.append(chunk((s * (2.0 + w), y + q / 2, z), (w, q / 2 - 0.010, h), 20 + k + (s > 0) * 7, 0.045, 0.022))
            y += q
    arch = []
    A = np.linspace(-60, 60, 10)
    for k in range(9):
        if k == 4:
            continue
        arch.append(wedge(A[k] + 0.35, A[k + 1] - 0.35, ARCH_R, ARCH_R + (0.72 if k % 2 else 0.62), z, h, 0.040))
    lo, hi = (-3.1, -0.02, -0.4), (3.1, 5.2, 1.2)
    f = rough(U(*st, *arch), 0.012, 6.0, 2.0)
    m.add(f, STONE, None, 0.046, 2300, lo=lo, hi=hi, tone=clumps(st + arch, 0.12, 4, 0.98))
    key = wedge(A[4] + 0.2, A[5] - 0.2, ARCH_R - 0.10, ARCH_R + 0.98, z - 0.05, h + 0.06, 0.045)
    ky = ARCH_Y + ARCH_R + 0.44
    fz = z - 0.05 - h - 0.06
    ring = tor((0, ky, fz), 0.175, 0.026, "z")
    vane = U(*[lock([(math.sin(a) * 0.03, ky + math.cos(a) * 0.03, fz), (math.sin(a + 0.35) * 0.09, ky + math.cos(a + 0.35) * 0.09, fz), (math.sin(a + 0.9) * 0.145, ky + math.cos(a + 0.9) * 0.145, fz)], [0.018, 0.026, 0.008], n=7) for a in np.linspace(0, math.tau, 4)[:-1] + 0.3])
    m.add(rough(key, 0.010, 7.0), STONE, None, 0.034, 420, lo=lo, hi=hi, tone=flat(1.14))
    m.add(ring | vane, BRASS_, None, 0.016, 620, lo=(-0.3, ky - 0.3, fz - 0.1), hi=(0.3, ky + 0.3, fz + 0.1))
    m.bake(reach=0.35, ground=0.0).save()


def dg_ring():
    """One metre of tunnel vault over a corridor."""
    m = Model("dg_ring")
    A = np.linspace(-62, 62, 8)
    w = [wedge(A[k] + 0.3, A[k + 1] - 0.3, ARCH_R + 0.05, ARCH_R + 0.40, 0, 0.490, 0.045) for k in range(7)]
    m.add(rough(U(*w), 0.022, 5.0, 3.0), STONE, None, 0.050, 620, lo=(-2.7, 2.6, -0.6), hi=(2.7, 4.8, 0.6), tone=clumps(w, 0.14, 6, 0.96))
    for p in m.pieces:   # keep only what faces the walkway
        c = p["P"][p["T"]].mean(1) - (0, ARCH_Y, 0)
        fn = np.cross(p["P"][p["T"][:, 1]] - p["P"][p["T"][:, 0]], p["P"][p["T"][:, 2]] - p["P"][p["T"][:, 0]])
        p["T"] = p["T"][(fn[:, :2] * c[:, :2]).sum(1) < 0.35 * np.linalg.norm(fn, axis=1) * np.linalg.norm(c[:, :2], axis=1)]
    m.bake(reach=0.2).save()


def _tiles(name, cells, seed, vox=0.034, tris=280, amp=0.016, lift=0.010):
    m = Model(name)
    g = np.random.default_rng(seed)
    st = []
    for k, (x0, z0, x1, z1) in enumerate(cells):
        c = ((x0 + x1) / 2 - 1, -0.10 + lift * (g.random() - 0.5) * 2, (z0 + z1) / 2 - 1)
        st.append(chunk(c, ((x1 - x0) / 2 - 0.018, 0.115, (z1 - z0) / 2 - 0.018), seed * 10 + k, 0.030, amp))
    m.add(U(*st), STONE, None, vox, tris, lo=(-1.1, -0.12, -1.1), hi=(1.1, 0.08, 1.1), tone=clumps(st, 0.11, seed, 1.0))
    drop(m, 1, -1, 0.3).bake(reach=0.12).save()


def dg_flag_a(): _tiles("dg_flag_a", [(0, 0, 1.15, 0.9), (1.15, 0, 2, 1.25), (0, 0.9, 0.7, 2), (0.7, 0.9, 1.15, 2), (1.15, 1.25, 2, 2)], 2)
def dg_flag_b(): _tiles("dg_flag_b", [(0, 0, 0.8, 1.1), (0.8, 0, 2, 0.75), (0.8, 0.75, 2, 1.55), (0, 1.1, 0.8, 2), (0.8, 1.55, 2, 2)], 3)
def dg_flag_c(): _tiles("dg_flag_c", [(0, 0, 1.3, 1.3), (1.3, 0, 2, 0.6), (1.3, 0.6, 2, 1.3), (0, 1.3, 0.6, 2), (0.6, 1.3, 2, 2)], 4)
def dg_slab_b(): _tiles("dg_slab_b", [(0, 0, 1, 1), (1, 0, 2, 1), (0, 1, 1, 2), (1, 1, 2, 2)], 6, amp=0.008, lift=0.004, tris=220)


def dg_slab_a():
    """A single two-metre paving slab with a cut border."""
    m = Model("dg_slab_a")
    f = rough(box((0, -0.10, 0), (0.982, 0.105, 0.982), 0.030), 0.007, 4.0)
    sq = lambda s: F(lambda p: np.maximum(np.abs(p[:, 0]), np.abs(p[:, 2])) - s)
    f = cut(f, both(both(sq(0.80), F(lambda p: -sq(0.72)(p))), above(-0.022)), k=0.008)
    m.add(f, STONE, None, 0.030, 260, lo=(-1.1, -0.12, -1.1), hi=(1.1, 0.08, 1.1), tone=lambda p: 1.0 + 0.05 * np.sin(p[:, 0] * 2 + p[:, 2] * 3))
    drop(m, 1, -1, 0.3).bake(reach=0.12).save()


def _deck(name, seed):
    """Four metres of deck, five planks wide, butted and pegged."""
    m = Model(name)
    g = np.random.default_rng(seed)
    pl = []
    pegs = []
    for k in range(5):
        z = -0.8 + 0.4 * k
        j = -1.1 + 2.2 * g.random()
        for a, b in ((-2, j), (j, 2)):
            pl.append(box(((a + b) / 2, -0.06 + 0.012 * (g.random() - 0.5), z), ((b - a) / 2 - 0.008, 0.075, 0.186), 0.018))
            pegs += [(q, 0.013, z + s * 0.10) for q in (a + 0.09, b - 0.09) for s in (-1, 1)]
    m.add(grain(U(*pl), 0.004, 34.0, 2), WOOD, None, 0.028, 420, lo=(-2.1, -0.06, -1.1), hi=(2.1, 0.08, 1.1), tone=clumps(pl, 0.15, seed, 1.0))
    m.add(U(*[ell(q, (0.022, 0.008, 0.022)) for q in pegs]), DWOOD, None, 0.012, 240, lo=(-2.1, -0.02, -1.1), hi=(2.1, 0.05, 1.1), tone=flat(0.7))
    drop(m, 1, -1, 0.3).bake(reach=0.1).save()


def dg_deck_a(): _deck("dg_deck_a", 1)
def dg_deck_b(): _deck("dg_deck_b", 2)


# ------------------------------------------------------------------ living rock
def lumps(p, seed=0):
    """Smooth lumps, one to the metre, from 0 to 1."""
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = 0.0
    for d in np.ndindex(2, 2, 2):
        q = i + np.array(d)
        h = (q[:, 0] * 374761393 + q[:, 1] * 668265263 + q[:, 2] * 2147483647 + seed * 974711) & 0xFFFFFFFF
        h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
        out = out + np.prod(np.where(d, f, 1 - f), 1) * (((h ^ (h >> 16)) & 0xFFFF) / 65535.0)
    return out


def keen(a, b, k=0.018):
    """The outer of two, with the corner between them just taken off."""
    h = np.clip(0.5 + 0.5 * (a - b) / k, 0, 1)
    return b + (a - b) * h + k * h * (1 - h)


def crag(wide, high, seed, face, proud=0.26, lie=0.20):
    """Living rock: beds of it, broken across into blocks, each standing out or back a bit and facing its own way, and a
    dark gap between. wide, high: from and to. face(u, v): how far out it all comes there. Blocks, and the lot of them, in
    (across, up, out)."""
    g = np.random.default_rng(seed)
    v, beds = high[0], [high[0]]
    while v < high[1] - 0.35:
        v += g.choice((0.42, 0.75, 1.15, 1.70)) * g.uniform(0.85, 1.15)
        beds.append(v)
    slope, bow = g.uniform(-lie, lie), g.uniform(0, 6)
    at = lambda u, k: beds[k] + slope * u + 0.13 * math.sin(u * 1.1 + bow + k * 1.3)
    blocks = []
    for k in range(len(beds) - 1):
        u = wide[0] - g.uniform(0.0, 0.7)
        while u < wide[1] - 0.25:
            w = g.choice((0.5, 0.9, 1.4, 2.2)) * g.uniform(0.85, 1.15)
            lean0, lean1 = g.uniform(-0.24, 0.24, 2) * min(beds[k + 1] - beds[k], 1.0)
            q = np.array([(u + lean0, at(u, k)), (u + w + lean1, at(u + w, k)), (u + w - lean1, at(u + w, k + 1)), (u - lean0, at(u, k + 1))])
            q = q + g.uniform(-0.06, 0.06, (4, 2))
            u += w
            mid = q.mean(0)
            off = face(*mid) + g.uniform(-1, 1) * proud
            tilt = g.uniform(-0.30, 0.30, 2)
            gap = g.uniform(-0.020, 0.014)
            sides = []
            for a, b in zip(q, np.roll(q, -1, 0)):
                n = np.array((b[1] - a[1], a[0] - b[0]))
                n = n / np.linalg.norm(n)
                sides.append((n, float(n @ a) - gap))
            bites = []
            for _ in range(g.integers(2, 6)):
                # Off a corner, or right along an edge.
                c = q[g.integers(4)] if g.random() < 0.6 else (q[g.integers(4)] + q[g.integers(4)]) / 2
                away = unit2(c - mid + g.normal(size=2) * 0.15)
                n = _n(np.array((*(away * g.uniform(0.5, 1.2)), g.uniform(0.35, 1.2))))
                bites.append((n, float(n @ np.array((c[0], c[1], off))) - g.uniform(0.06, 0.30)))

            def block(p, sides=sides, off=off, tilt=tilt, mid=mid, bites=bites, k=len(blocks)):
                d = p[:, 2] - off - (p[:, 0] - mid[0]) * tilt[0] - (p[:, 1] - mid[1]) * tilt[1]
                for n, h in sides:
                    d = keen(d, p[:, 0] * n[0] + p[:, 1] * n[1] - h, 0.030)
                for n, h in bites:
                    d = keen(d, p @ n - h, 0.016)
                return d
            blocks.append(F(block))

    def whole(p):
        d = p[:, 2] - np.array([face(a, b) for a, b in zip(p[:, 0], p[:, 1])]) + 0.24
        for b in blocks:
            d = np.minimum(d, b.fn(p))
        return d - 0.12 * (lumps(p * 1.1, seed) - 0.5) - 0.040 * (lumps(p * 4.1, seed + 1) - 0.5) - 0.014 * (lumps(p * 11.0, seed + 2) - 0.5)
    return blocks, F(whole)


def unit2(v):
    return v / max(np.linalg.norm(v), 1e-9)


def _rock(name, seed):
    """Rough cave wall, 4.6 wide and 5.6 tall, leaning out over the room as it climbs."""
    m = Model(name)
    st, f = crag((-2.35, 2.35), (-0.25, 5.75), seed, lambda u, v: 0.02 + 0.135 * v)
    turned = lambda p: np.stack((p[:, 0], p[:, 1], -p[:, 2]), 1)
    st = [F(lambda p, b=b: b.fn(turned(p))) for b in st]
    m.add(both(F(lambda p: f(turned(p))), box((0, 2.75, 0), (2.42, 3.05, 1.5), 0.02)), DSTONE, None, 0.034, 6400, lo=(-2.6, -0.4, -1.3), hi=(2.6, 5.95, 0.42), tone=clumps(st, 0.10, seed, 1.0, lambda p: 0.10 * sm(0.5, -0.6, p[:, 2])), crease=32)
    drop(m, 2, 1, 0.3).bake(reach=0.6, strength=1.0).save()


def dg_rock_a(): _rock("dg_rock_a", 1)
def dg_rock_b(): _rock("dg_rock_b", 2)
def dg_rock_c(): _rock("dg_rock_c", 3)


def _spike(x, z, l, r, y=0.0, seed=0):
    f = rev((x, y, z), [(0, 0.2), (r, 0.2), (r * 0.78, -l * 0.12), (r * 0.50, -l * 0.38), (r * 0.26, -l * 0.70), (0.012, -l), (0, -l)], 0.012)
    return f.plus(lambda p: -0.018 * np.sin(p[:, 1] * 15 + seed + 2 * np.sin(np.arctan2(p[:, 0] - x, p[:, 2] - z) * 2)))


def _ceil(name, seed, spikes):
    m = Model(name)
    st, f = crag((-2.62, 2.62), (-2.62, 2.62), seed + 40, lambda u, v: 0.16, 0.19)
    turned = lambda p: np.stack((p[:, 0], p[:, 2], -p[:, 1]), 1)
    st = [F(lambda p, b=b: b.fn(turned(p))) for b in st]
    f = both(F(lambda p, f=f: f(turned(p))), box((0, 0, 0), (2.66, 0.9, 2.66), 0.02))
    if spikes:
        f = U(f, *[_spike(x, z, l, r, -0.25, x * 3) for x, z, l, r in spikes], k=0.10)
    m.add(f, DSTONE, None, 0.038, 4600, lo=(-2.9, -2.4, -2.9), hi=(2.9, 0.4, 2.9), tone=clumps(st, 0.14, seed, 0.96), crease=32)
    drop(m, 1, 1, 0.3).bake(reach=0.6, strength=1.0).save()


def dg_ceil_a(): _ceil("dg_ceil_a", 4, ())
def dg_ceil_b(): _ceil("dg_ceil_b", 5, ((0.3, 0.2, 1.7, 0.34), (-0.5, 0.7, 1.05, 0.22), (0.9, -0.5, 0.75, 0.18), (-0.9, -0.9, 1.3, 0.25)))


def dg_rubble():
    m = Model("dg_rubble")
    g = np.random.default_rng(8)
    st = []
    for k in range(17):
        a, d = g.random() * math.tau, g.random() ** 0.6
        s = 0.36 - 0.24 * d + 0.06 * g.random()
        st.append(chunk((math.cos(a) * d * 1.0, s * 0.6 + 0.25 * (1 - d) * g.random(), math.sin(a) * d * 0.6), (s, s * 0.72, s * 0.8), 300 + k, 0.035, 0.03, tuple(g.random(3) * 80)))
    m.add(U(*st), STONE, None, 0.030, 1100, lo=(-1.6, -0.02, -1.2), hi=(1.6, 1.0, 1.2), tone=clumps(st, 0.14, 2, 0.95), crease=30)
    m.bake(reach=0.3, ground=0.0).save()


def dg_roots():
    """Roots that have found their way down through the ceiling."""
    m = Model("dg_roots")
    g = np.random.default_rng(14)
    r = []
    for k in range(9):
        x, z = -0.9 + 0.22 * k + 0.15 * g.random(), 0.35 * (g.random() - 0.5)
        l = 0.9 + 2.0 * g.random()
        p = [(x, 0.3, z)]
        for j in range(1, 6):
            p.append((x + 0.16 * (g.random() - 0.5) * j, 0.3 - l * j / 5, z + 0.14 * (g.random() - 0.5) * j))
        r.append(lock(p, [0.085 - 0.003 * k, 0.060, 0.034, 0.008], n=16))
        if k % 2 == 0:
            q = p[2]
            r.append(lock([q, (q[0] + 0.20, q[1] - 0.22, q[2] + 0.06), (q[0] + 0.26, q[1] - 0.62, q[2] + 0.10)], [0.035, 0.022, 0.005], n=8))
    m.add(grain(U(*r, k=0.02), 0.008, 24.0), DWOOD, None, 0.024, 1500, lo=(-1.5, -3.0, -0.8), hi=(1.7, 0.35, 0.8), tone=lambda p: 1.15 - 0.35 * sm(-0.5, -2.5, p[:, 1]))
    m.add(U(*[ell((-0.9 + 0.25 * k, 0.05 - 0.1 * (k % 2), 0.05), (0.20, 0.12, 0.16)) for k in range(8)]).plus(lambda p: -0.02 * np.sin(p[:, 0] * 30) * np.sin(p[:, 2] * 30)), MOSS, None, 0.032, 500, lo=(-1.4, -0.3, -0.4), hi=(1.3, 0.3, 0.4))
    m.bake(reach=0.25).save()


def _gems(name, seed, n, size, spread):
    m = Model(name)
    g = np.random.default_rng(seed)
    gems = []
    for k in range(n):
        a = k * 2.4 + 0.3
        q = spread * (k / n) ** 0.6
        l = size * (1.0 - 0.62 * k / n) * (0.85 + 0.3 * g.random())
        w = 0.135 * size * (1.0 - 0.45 * k / n)
        d = _n((math.cos(a) * (0.10 + 0.55 * k / n), 1.0, math.sin(a) * (0.10 + 0.55 * k / n)))
        c = np.array((math.cos(a) * q, -0.12, math.sin(a) * q))
        u = _n(np.cross(d, (0.3, 0, 1)))
        v = np.cross(d, u)

        def fn(p, c=c, d=d, u=u, v=v, l=l, w=w, t=g.random()):
            r = p - c
            h = r @ d
            x, y = r @ u, r @ v
            e = np.full(len(p), -9.0)
            for i in range(6):
                b = i * math.tau / 6 + t
                e = np.maximum(e, x * math.cos(b) + y * math.sin(b))
            body = e - w * (0.80 + 0.20 * np.clip(h / l, 0, 1))
            tip = (e * 0.90 + (h - l) * 0.55 - w * 0.10) * 0.95
            return np.maximum(np.maximum(body, tip), -h)
        gems.append(F(fn))
    m.add(U(*gems), GLOW, None, 0.026, 90 * n, lo=(-1.5, -0.1, -1.5), hi=(1.5, 2.6, 1.5), tone=clumps(gems, 0.10, seed, 0.78, lambda p: 0.42 * sm(0.1, size, p[:, 1])), crease=18)
    st = [chunk((math.cos(a) * (spread + 0.12), 0.02, math.sin(a) * (spread + 0.12)), (0.22, 0.13, 0.18), 400 + int(a * 9), 0.03, 0.03, (0, math.degrees(-a), 0)) for a in np.linspace(0, math.tau, 8)[:-1]]
    m.add(U(*st), DSTONE, None, 0.032, 420, lo=(-1.5, -0.05, -1.5), hi=(1.5, 0.5, 1.5), crease=30)
    m.bake(reach=0.25, strength=0.6, ground=0.0).save()


def dg_crystal_a(): _gems("dg_crystal_a", 2, 8, 1.75, 0.42)
def dg_crystal_b(): _gems("dg_crystal_b", 6, 6, 0.95, 0.36)


# ------------------------------------------------------------------ cave workshop
def dg_pillar():
    """Nine metres: a masonry foot, drums turned from the living rock, a brass belt."""
    m = Model("dg_pillar")
    lo, hi = (-1.5, -0.02, -1.5), (1.5, 9.2, 1.5)
    st = []
    for r in range(2):
        for k in range(8):
            a = (k + 0.5 * (r % 2)) * math.tau / 8
            st.append(chunk((math.sin(a) * 0.62, 0.26 + 0.46 * r, math.cos(a) * 0.62), (0.325 - 0.02 * r, 0.222, 0.24 - 0.04 * r), 40 + k + r * 9, 0.035, 0.02, (0, math.degrees(a), 0)))
    m.add(U(*st), STONE, None, 0.044, 900, lo=lo, hi=(1.5, 1.3, 1.5), tone=clumps(st, 0.12, 3, 1.0))
    drums = []
    y = 0.90
    for k, h in enumerate((0.95, 1.10, 0.92, 1.05, 1.0, 1.1)):
        rr = 0.66 - 0.02 * k
        drums.append(rough(cyl((0.015 * math.sin(k * 2.0), y + h / 2, 0.015 * math.cos(k * 3.0)), rr, h / 2 - 0.006, 0.040, rot=(0, k * 37, 0)), 0.022, 5.0, k))
        y += h
    m.add(U(*drums), STONE, None, 0.044, 1100, lo=lo, hi=hi, tone=clumps(drums, 0.10, 5, 0.94))
    cap_ = U(*[chunk((math.sin(a) * 0.42 * q, yy, math.cos(a) * 0.42 * q), (0.50 * q, 0.42, 0.46 * q), 90 + i, 0.06, 0.05, (0, math.degrees(a), 8)) for i, (a, yy, q) in enumerate([(t + j, 7.15 + 0.62 * j, 0.95 + 0.32 * j) for j in range(4) for t in np.linspace(0, math.tau, 5)[:-1]])], k=0.05)
    m.add(cap_, DSTONE, None, 0.056, 900, lo=(-1.7, 6.5, -1.7), hi=(1.7, 9.2, 1.7), crease=30)
    m.add(U(rev((0, 2.82, 0), [(0.55, -0.13), (0.705, -0.13), (0.725, -0.09), (0.705, -0.05), (0.705, 0.05), (0.725, 0.09), (0.705, 0.13), (0.55, 0.13)], 0.006), *[bolt(math.sin(a) * 0.712, 2.82, math.cos(a) * 0.712, 0.040) for a in np.linspace(0, math.tau, 13)[:-1]]), BRASS_, None, 0.020, 900, lo=(-0.8, 2.6, -0.8), hi=(0.8, 3.0, 0.8))
    m.bake(reach=0.45, ground=0.0).save()


def dg_sconce():
    """A wrought bracket and fire basket. The flame stands at (0, 0.28, -0.42)."""
    m = Model("dg_sconce")
    m.add(U(ext((0, -0.16, -0.02), [(-0.10, -0.34), (0, -0.44), (0.10, -0.34), (0.10, 0.30), (0, 0.40), (-0.10, 0.30)], 0.022, 0.012), bolt(0, 0.10, -0.045), bolt(0, -0.40, -0.045)), IRON, None, 0.014, 260, tone=flat(1.15))
    m.add(U(lock([(0, -0.42, -0.03), (0, -0.44, -0.22), (0, -0.26, -0.40), (0, -0.06, -0.42)], [0.026, 0.024, 0.026, 0.030], n=14), lock([(0, -0.02, -0.03), (0, -0.05, -0.20), (0, -0.20, -0.30), (0, -0.30, -0.22), (0, -0.24, -0.15)], [0.020, 0.020, 0.018, 0.015, 0.012], n=16)), IRON, None, 0.013, 420)
    bars = [lock([(math.cos(a) * 0.05, -0.05, -0.42 + math.sin(a) * 0.05), (math.cos(a) * 0.155, 0.05, -0.42 + math.sin(a) * 0.155), (math.cos(a) * 0.205, 0.26, -0.42 + math.sin(a) * 0.205)], [0.018, 0.016, 0.014], n=7) for a in np.linspace(0, math.tau, 9)[:-1]]
    m.add(U(*bars, tor((0, 0.10, -0.42), 0.175, 0.016), tor((0, 0.25, -0.42), 0.205, 0.019)), IRON, None, 0.0125, 1000)
    m.add(rough(U(*[ell((math.cos(a) * 0.075, 0.08 + 0.03 * math.sin(a * 3), -0.42 + math.sin(a) * 0.075), (0.085, 0.070, 0.085)) for a in np.linspace(0, math.tau, 6)[:-1]]), 0.012, 30.0), GLOW, None, 0.017, 320, tone=lambda p: 0.55 + 0.5 * sm(0.05, 0.15, p[:, 1]))
    m.bake(reach=0.25).save()


def dg_portcullis():
    """Bars for a doorway four metres square, standing on their points."""
    m = Model("dg_portcullis")
    b = [cap((x, 0.20, 0), (x, 4.02, 0), 0.055) for x in np.linspace(-1.80, 1.80, 7)] + [rev((x, 0, 0), [(0, 0.0), (0.085, 0.22), (0.055, 0.30), (0, 0.30)], 0.004) for x in np.linspace(-1.80, 1.80, 7)]
    c = [box((0, y, -0.03 * (1 if k % 2 else -1)), (2.08, 0.060, 0.030), 0.012) for k, y in enumerate((0.72, 1.62, 2.52, 3.42))]
    lo, hi = (-2.2, -0.02, -0.2), (2.2, 4.1, 0.2)
    m.add(U(*b), IRON, None, 0.026, 1300, lo=lo, hi=hi, tone=tone(0.84, 1.10, 0, 4))
    m.add(U(*c), IRON, None, 0.026, 420, lo=lo, hi=hi, tone=flat(1.18))
    m.add(U(*[bolt(x, y, s * 0.075, 0.045) for x in np.linspace(-1.80, 1.80, 7) for y in (0.72, 1.62, 2.52, 3.42) for s in (-1, 1)]), IRON, None, 0.020, 1100, lo=lo, hi=hi, tone=flat(1.4))
    m.bake(reach=0.2).save()


def _lockplate(m, z, slot=BRASS_, r=0.33, y=2.0):
    m.add(cut(U(cyl((0, y, z), r, 0.040, 0.012, "z"), tor((0, y, z - 0.035), r * 0.80, 0.022, "z")), U(cyl((0, y + 0.05, z), 0.058, 0.2, axis="z"), ext((0, y, z), [(-0.030, 0.05), (0.030, 0.05), (0.050, -0.13), (-0.050, -0.13)], 0.2))), slot, None, 0.016, 700, lo=(-0.5, y - 0.5, z - 0.2), hi=(0.5, y + 0.5, z + 0.2))
    m.add(cyl((0, y, z + 0.03), r * 0.6, 0.030, axis="z"), INK, None, 0.030, 60, lo=(-0.5, y - 0.5, z - 0.2), hi=(0.5, y + 0.5, z + 0.2))


def _both_sides(m):
    """Repeat a door's face on its back."""
    for p in list(m.pieces):
        S = np.array([-1.0, 1, -1.0])
        m.raw(p["P"] * S, p["N"] * S, p["T"], p["pal"], None, (lambda q, t=p["tone"]: t(q * S)) if p["tone"] else None)


def dg_door_c():
    """Oak planks, iron straps with leaf ends and a brass lock. Four metres square, front at -z."""
    m = Model("dg_door_c")
    pl = [box((-1.75 + 0.50 * k, 2.0, -0.10), (0.243, 1.99, 0.10), 0.022) for k in range(8)]
    lo, hi = (-2.1, -0.02, -0.5), (2.1, 4.1, 0.05)
    m.add(grain(U(*pl), 0.007, 26.0, 0), WOOD, None, 0.036, 700, lo=lo, hi=hi, tone=clumps(pl, 0.14, 4, 1.0, lambda p: 0.10 * sm(0.0, 1.2, p[:, 1]) - 0.08))
    st = []
    for y in (0.72, 3.18):
        for s in (-1, 1):
            st += [box((s * 1.22, y, -0.215), (0.80, 0.105, 0.026), 0.012), lock([(s * 0.46, y, -0.215), (s * 0.30, y + 0.13, -0.215), (s * 0.18, y + 0.22, -0.215)], [0.05, 0.055, 0.012], 0.5, n=8), lock([(s * 0.46, y, -0.215), (s * 0.30, y - 0.13, -0.215), (s * 0.18, y - 0.22, -0.215)], [0.05, 0.055, 0.012], 0.5, n=8), ell((s * 0.24, y, -0.215), (0.12, 0.055, 0.026))]
    m.add(U(*st), IRON, None, 0.022, 1300, lo=lo, hi=hi, tone=flat(1.15))
    m.add(U(*[bolt(s * x, y, -0.245, 0.042) for s in (-1, 1) for x in (0.62, 1.00, 1.38, 1.76) for y in (0.72, 3.18)]), IRON, None, 0.018, 700, lo=lo, hi=hi, tone=flat(1.5))
    _lockplate(m, -0.24)
    _both_sides(m)
    m.bake(reach=0.25, ground=0.0).save()


def dg_windrose():
    """A brass wind rose let into the floor, 2.2 m across the radius."""
    m = Model("dg_windrose")
    lo, hi = (-2.35, -0.05, -2.35), (2.35, 0.10, 2.35)
    lid = below(0.020)
    m.add(both(U(tor((0, 0, 0), 2.10, 0.055), tor((0, 0, 0), 1.55, 0.030), tor((0, 0, 0), 0.42, 0.036)), lid), BRASS_, None, 0.024, 2200, lo=lo, hi=hi)
    def ray(a, l, w):
        d, t = np.array((math.sin(a), 0, -math.cos(a))), np.array((math.cos(a), 0, math.sin(a)))
        return ext((0, 0.0, 0), [tuple((d * 0.46 + t * w)[[0, 2]]), tuple((d * l)[[0, 2]]), tuple((d * 0.46 - t * w)[[0, 2]])], 0.016, 0.004, "y")
    m.add(U(*[ray(k * math.pi / 2, 2.05, 0.30) for k in range(4)]), BRASS_, None, 0.024, 420, lo=lo, hi=hi, tone=flat(1.1))
    m.add(U(*[ray((k + 0.5) * math.pi / 2, 1.52, 0.20) for k in range(4)]), COPPER, None, 0.024, 360, lo=lo, hi=hi)
    m.add(both(ell((0, -0.02, 0), (0.36, 0.045, 0.36)), above(-0.01)), BLUE, None, 0.020, 160, lo=lo, hi=hi)
    drop(m, 1, -1, 0.3).bake(reach=0.05, strength=0.4).save()


def dg_fanframe():
    """A round air duct in the wall: stone collar, brass lip. Radius 1.6 about the origin."""
    m = Model("dg_fanframe")
    st = [wedge(a + 1, a + 23.0, 1.58, 1.98 + 0.05 * (k % 2), 0.05, 0.22, 0.040, 0.0) for k, a in enumerate(range(0, 360, 24))]
    lo, hi = (-2.2, -2.2, -0.4), (2.2, 2.2, 0.8)
    m.add(rough(U(*st), 0.014, 7.0), STONE, None, 0.044, 1500, lo=lo, hi=hi, tone=clumps(st, 0.12, 2, 1.0))
    m.add(cut(cyl((0, 0, 0.30), 1.62, 0.50, 0.02, "z"), cyl((0, 0, 0.30), 1.46, 0.60, axis="z")), COPPER, None, 0.040, 700, lo=lo, hi=hi, tone=lambda p: 1.0 - 0.5 * sm(-0.1, 0.7, p[:, 2]))
    m.add(U(tor((0, 0, -0.20), 1.53, 0.055, "z"), *[bolt(math.sin(a) * 1.53, math.cos(a) * 1.53, -0.25, 0.050) for a in np.linspace(0, math.tau, 13)[:-1]]), BRASS_, None, 0.026, 1100, lo=lo, hi=hi)
    drop(m, 2, 1).bake(reach=0.3).save()


def dg_fan():
    """Five swept brass blades on a riveted hub, radius 1.4, turning about z."""
    m = Model("dg_fan")
    bl = []
    for k in range(5):
        a = k * math.tau / 5
        rot = lambda x, y, a=a: (x * math.cos(a) + y * math.sin(a), -x * math.sin(a) + y * math.cos(a))
        pts = [(*rot(0.0, 0.16), 0.02), (*rot(0.10, 0.60), -0.04), (*rot(0.24, 1.02), -0.02), (*rot(0.42, 1.30), 0.06)]
        t = np.array((*rot(1, 0), 0.0))
        bl.append(lock(pts, [0.10, 0.27, 0.32, 0.12], 0.085, tuple(np.array((0, 0, -1.0)) + t * 0.55), 18))
    lo, hi = (-1.6, -1.6, -0.5), (1.6, 1.6, 0.5)
    m.add(U(*bl), BRASS_, None, 0.024, 1700, lo=lo, hi=hi, tone=lambda p: 0.80 + 0.30 * sm(0.3, 1.3, np.hypot(p[:, 0], p[:, 1])))
    m.add(U(rev((0, 0, 0), [(0, -0.20), (0.10, -0.19), (0.17, -0.10), (0.20, 0.0), (0.20, 0.12), (0, 0.12)], 0.01, (-90, 0, 0)).rot((0, 180, 0)), *[bolt(math.sin(a) * 0.145, math.cos(a) * 0.145, -0.13, 0.024) for a in np.linspace(0, math.tau, 7)[:-1]]), COPPER, None, 0.018, 420, lo=(-0.4, -0.4, -0.4), hi=(0.4, 0.4, 0.4))
    m.bake(reach=0.25).save()


def dg_pipe():
    """Two metres of copper pipe along x with a flange at each end."""
    m = Model("dg_pipe")
    lo, hi = (-1.1, -0.3, -0.3), (1.1, 0.3, 0.3)
    m.add(cyl((0, 0, 0), 0.115, 1.0, 0, "x"), COPPER, None, 0.026, 200, lo=lo, hi=hi, tone=lambda p: 1.0 + 0.10 * np.sin(p[:, 0] * 5) + 0.12 * sm(0, 0.1, p[:, 1]))
    m.add(U(*[cyl((x, 0, 0), 0.165, 0.030, 0.008, "x") for x in (-0.965, 0.965)], *[bolt(x, math.sin(a) * 0.14, math.cos(a) * 0.14, 0.024) for x in (-0.93, 0.93) for a in np.linspace(0, math.tau, 7)[:-1]]), BRASS_, None, 0.018, 620, lo=lo, hi=hi)
    m.add(U(tor((0.25, 0, 0), 0.125, 0.020, "x"), box((0.25, 0, 0.16), (0.022, 0.03, 0.10), 0.005)), IRON, None, 0.016, 200, lo=lo, hi=hi)
    m.bake(reach=0.12).save()


def dg_elbow():
    """Quarter bend: comes in along -x, leaves down -y. Radius 0.4 about (-0.4, -0.4)."""
    m = Model("dg_elbow")
    a = np.linspace(0, math.pi / 2, 9)
    m.add(lock([(-0.4 + 0.4 * math.sin(t), -0.4 + 0.4 * math.cos(t), 0) for t in a], [0.118, 0.118], n=14), COPPER, None, 0.024, 340)
    m.add(U(cyl((-0.42, 0, 0), 0.165, 0.030, 0.008, "x"), cyl((0, -0.42, 0), 0.165, 0.030, 0.008, "y")), BRASS_, None, 0.018, 320)
    m.bake(reach=0.12).save()


def dg_valve():
    """Hand wheel and a pressure gauge, made to sit on a pipe at the origin."""
    m = Model("dg_valve")
    m.add(U(cyl((0, 0, 0), 0.165, 0.16, 0.02, "x"), cyl((0, 0, -0.16), 0.060, 0.12, 0.01, "z"), cyl((0.0, 0.20, -0.02), 0.050, 0.10, 0.01)), BRASS_, None, 0.016, 420)
    m.add(U(tor((0, 0, -0.28), 0.215, 0.026, "z"), *[cap((0, 0, -0.28), (math.sin(a) * 0.21, math.cos(a) * 0.21, -0.28), 0.018) for a in np.linspace(0, math.tau, 6)[:-1]], ell((0, 0, -0.29), 0.048)), RED, None, 0.014, 620)
    m.add(cut(cyl((0, 0.42, -0.05), 0.165, 0.050, 0.012, "z"), cyl((0, 0.42, -0.11), 0.140, 0.040, axis="z")), BRASS_, None, 0.014, 420)
    m.add(cyl((0, 0.42, -0.075), 0.142, 0.010, axis="z"), WHITE_, None, 0.016, 90)
    m.add(U(cap((0, 0.42, -0.090), (0.080, 0.500, -0.090), 0.011, 0.005), *[cap((math.sin(a) * 0.112, 0.42 + math.cos(a) * 0.112, -0.088), (math.sin(a) * 0.128, 0.42 + math.cos(a) * 0.128, -0.088), 0.007) for a in np.linspace(-2.2, 2.2, 8)]), INK, None, 0.0085, 260)
    m.bake(reach=0.15).save()


def dg_forge():
    """The windsmith's hearth: brick mouth, copper hood, embers that never quite went out.
    Sits in a niche: 2.7 wide, 3.1 tall, reaching back to z = 0.9."""
    m = Model("dg_forge")
    lo, hi = (-1.5, -0.02, -0.55), (1.5, 3.4, 1.05)
    st = []
    for r in range(3):
        for k in range(5):
            x = -1.08 + 0.54 * k + (0.13 if r % 2 else -0.0)
            st.append(chunk((min(max(x, -1.10), 1.10), 0.15 + 0.29 * r, 0.22), (0.262, 0.138, 0.55), 500 + r * 7 + k, 0.03, 0.02))
    for s in (-1, 1):
        for k in range(4):
            st.append(chunk((s * (1.10 + 0.04 * (k % 2)), 1.02 + 0.29 * k, 0.30), (0.22, 0.138, 0.44), 540 + k + s, 0.03, 0.02))
    m.add(U(*st), STONE, None, 0.034, 2100, lo=lo, hi=hi, tone=clumps(st, 0.14, 3, 0.95))
    m.add(box((0, 1.4, 0.92), (1.3, 1.5, 0.05)), INK, None, 0.05, 40, lo=lo, hi=hi)
    lip = box((0, 0.93, -0.26), (1.30, 0.045, 0.10), 0.02)
    m.add(lip, IRON, None, 0.026, 120, lo=lo, hi=hi)
    hood = lambda g: ext((0, 0, 0.30), [(-1.34, 2.02), (1.34, 2.02), (1.34, 2.20), (0.52, 3.05), (0.52, 3.4), (-0.52, 3.4), (-0.52, 3.05), (-1.34, 2.20)], 0.62, 0.03).grow(g)
    m.add(cut(hood(0.0), hood(-0.06).move((0, -0.09, 0.0))), COPPER, None, 0.032, 900, lo=lo, hi=hi, tone=lambda p: 0.92 + 0.12 * np.sin(p[:, 0] * 3 + p[:, 1] * 4))
    m.add(U(*[bolt(x, 2.11, -0.325, 0.036) for x in np.linspace(-1.2, 1.2, 9)]), BRASS_, None, 0.018, 420, lo=lo, hi=hi)
    g = np.random.default_rng(3)
    co = [ell((-0.75 + 1.5 * g.random(), 0.93 + 0.13 * g.random(), 0.02 + 0.55 * g.random()), 0.085 + 0.055 * g.random()) for _ in range(40)]
    coal = rough(U(*co), 0.012, 22.0)
    m.add(coal, INK, None, 0.030, 900, lo=lo, hi=hi, tone=flat(1.6))
    m.add(cut(both(coal.grow(-0.012), F(lambda p: 0.10 - np.sin(p[:, 0] * 11) * np.sin(p[:, 2] * 13) - 0.45 * sm(0.75, 0.0, np.abs(p[:, 0])))).grow(0.022), coal.grow(-0.05)), GLOW, None, 0.026, 700, lo=lo, hi=hi)
    m.bake(reach=0.5, ground=0.0).save()


def dg_anvil():
    m = Model("dg_anvil")
    m.add(grain(cyl((0, 0.26, 0), 0.30, 0.27, 0.03, rad2=0.27), 0.008, 20.0, 0), DWOOD, None, 0.022, 260, tone=flat(1.15))
    m.add(tor((0, 0.40, 0), 0.280, 0.018), IRON, None, 0.016, 160)
    body = U(box((0, 0.58, 0), (0.17, 0.05, 0.14), 0.02), box((0, 0.68, 0), (0.095, 0.09, 0.085), 0.02), box((0.02, 0.83, 0), (0.26, 0.085, 0.115), 0.018), k=0.05)
    m.add(U(body, cap((-0.20, 0.85, 0), (-0.55, 0.88, 0), 0.080, 0.012), k=0.03), IRON, None, 0.017, 700, tone=tone(0.95, 1.5, 0.6, 0.92))
    m.add(U(cap((0.10, 0.95, 0.10), (0.34, 1.02, -0.32), 0.019, 0.016)), WOOD, None, 0.012, 90)
    m.add(box((0.09, 0.965, 0.12), (0.055, 0.050, 0.105), 0.014, (0, -30, 0)), IRON, None, 0.013, 120, tone=flat(1.3))
    m.bake(reach=0.3, ground=0.0).save()


def _boomer(c, s, yaw, half=0.018):
    """A half-shaped boomerang blank lying flat."""
    a = math.radians(yaw)
    R = lambda x, z: (c[0] + (x * math.cos(a) + z * math.sin(a)) * s, c[1], c[2] + (-x * math.sin(a) + z * math.cos(a)) * s)
    return lock([R(-0.34, 0.16), R(-0.17, -0.02), R(0, -0.12), R(0.17, -0.02), R(0.34, 0.16)], [0.030 * s, 0.062 * s, 0.075 * s, 0.062 * s, 0.030 * s], half / (0.07 * s), (0, 1, 0), 22)


def dg_bench():
    """Workbench, 2.7 wide: a vise, shavings, boomerangs in three stages of finished."""
    m = Model("dg_bench")
    lo, hi = (-1.5, -0.02, -0.75), (1.5, 1.5, 0.45)
    top = [box((0, 0.93, -0.40 + 0.21 * k), (1.35, 0.040, 0.102), 0.012) for k in range(4)]
    m.add(grain(U(*top), 0.004, 34, 2), WOOD, None, 0.024, 420, lo=lo, hi=hi, tone=clumps(top, 0.10, 2, 1.05))
    m.add(grain(U(*[box((x, 0.45, z), (0.060, 0.46, 0.060), 0.015) for x in (-1.22, 1.22) for z in (-0.40, 0.20)], *[box((0, y, z), (1.25, 0.055, 0.03), 0.01) for y, z in ((0.80, -0.44), (0.25, 0.20))], box((0, 0.24, -0.10), (1.22, 0.022, 0.32), 0.008)), 0.004, 30), DWOOD, None, 0.024, 700, lo=lo, hi=hi)
    m.add(_boomer((-0.15, 1.000, -0.20), 1.0, 12), PALE, None, 0.013, 420, lo=lo, hi=hi)
    m.add(_boomer((0.55, 1.000, -0.05), 1.0, -64), BLUE, None, 0.013, 420, lo=lo, hi=hi)
    m.add(U(*[both(_boomer((0.55, 1.004, -0.05), 1.0, -64), ell(q, 0.10)) for q in ((0.555 + 0.29, 1.0, 0.18), (0.24 + 0.33, 1.0, 0.30))]).grow(0.004), BRASS_, None, 0.012, 160, lo=lo, hi=hi)
    m.add(U(box((-0.98, 1.03, -0.38), (0.10, 0.09, 0.06), 0.015), box((-0.98, 1.03, -0.56), (0.10, 0.09, 0.035), 0.015), cap((-0.98, 0.99, -0.30), (-0.98, 0.99, -0.72), 0.026), cap((-1.10, 0.99, -0.70), (-0.86, 0.99, -0.70), 0.014)), IRON, None, 0.016, 420, lo=lo, hi=hi, tone=flat(1.2))
    m.add(lock([(-0.98, 1.10, -0.47), (-0.98, 1.30, -0.44), (-0.84, 1.46, -0.40)], [0.060, 0.070, 0.030], 0.28, (0, 0, 1), 12), PALE, None, 0.014, 220, lo=lo, hi=hi)
    g = np.random.default_rng(5)
    m.add(U(*[tor((-0.5 + 0.8 * g.random(), 0.985, -0.42 + 0.4 * g.random()), 0.030, 0.008, "xz"[k % 2]) for k in range(12)]), PALE, None, 0.0095, 420, lo=lo, hi=hi, tone=flat(1.15))
    m.add(U(cut(cyl((1.08, 1.05, 0.10), 0.085, 0.085, 0.006), cyl((1.08, 1.10, 0.10), 0.072, 0.085)), box((0.85, 1.0, -0.33), (0.12, 0.030, 0.035), 0.01)), COPPER, None, 0.013, 260, lo=lo, hi=hi)
    m.add(U(*[cap((1.06 + 0.02 * k, 1.02, 0.08 + 0.02 * k), (1.00 + 0.07 * k, 1.36 - 0.05 * k, 0.05 + 0.05 * k), 0.012, 0.018) for k in range(4)]), RED, None, 0.012, 260, lo=lo, hi=hi)
    m.add(U(cut(box((-0.55, 0.42, -0.10), (0.36, 0.17, 0.24), 0.012), box((-0.55, 0.48, -0.10), (0.33, 0.17, 0.21)))), DWOOD, None, 0.022, 220, lo=lo, hi=hi, tone=flat(1.3))
    m.add(U(*[_boomer((-0.62 + 0.06 * k, 0.50 + 0.04 * k, -0.12), 0.80, 40 * k) for k in range(3)]), PALE, None, 0.018, 420, lo=lo, hi=hi, tone=flat(0.85))
    m.bake(reach=0.35, ground=0.0).save()


def dg_pegboard():
    """Patterns and tools hung over the bench: 2.6 by 1.3 about the origin."""
    m = Model("dg_pegboard")
    lo, hi = (-1.5, -0.9, -0.3), (1.5, 0.9, 0.12)
    m.add(grain(U(*[box((0, -0.50 + 0.25 * k, 0.02), (1.30, 0.121, 0.03), 0.010) for k in range(5)]), 0.003, 40), DWOOD, None, 0.024, 420, lo=lo, hi=hi, tone=flat(1.1))
    up = lambda x, y, s, r: F(lambda p, f=_boomer((0, 0, 0), s, 0, 0.016), c=np.array((x, y, -0.045)), a=math.radians(r): f(np.stack(((p[:, 0] - c[0]) * math.cos(a) + (p[:, 1] - c[1]) * math.sin(a), p[:, 2] - c[2], (p[:, 0] - c[0]) * math.sin(a) - (p[:, 1] - c[1]) * math.cos(a)), 1)))
    m.add(up(-0.85, 0.20, 1.05, 0), PALE, None, 0.014, 420, lo=lo, hi=hi)
    m.add(up(-0.85, -0.18, 1.05, 0), COPPER, None, 0.014, 420, lo=lo, hi=hi)
    m.add(up(0.0, 0.16, 1.25, 180), WHITE_, None, 0.014, 420, lo=lo, hi=hi, tone=flat(0.9))
    m.add(U(cap((0.62, 0.40, -0.05), (0.62, -0.05, -0.05), 0.022), cap((0.92, 0.40, -0.05), (0.92, 0.12, -0.05), 0.026), cap((1.15, 0.40, -0.05), (1.15, 0.10, -0.05), 0.024)), WOOD, None, 0.014, 260, lo=lo, hi=hi, tone=flat(1.1))
    m.add(U(box((0.62, 0.42, -0.05), (0.13, 0.050, 0.045), 0.014), ext((0.92, -0.08, -0.05), [(-0.035, 0.22), (0.035, 0.22), (0.060, -0.22), (-0.060, -0.22)], 0.012, 0.004), tor((1.15, -0.10, -0.05), 0.12, 0.018, "z"), cap((1.15, 0.12, -0.05), (1.15, 0.0, -0.05), 0.016)), IRON, None, 0.013, 420, lo=lo, hi=hi, tone=flat(1.35))
    m.add(U(*[ell((x, y, -0.02), 0.022) for x, y in ((-0.85, 0.36), (-0.85, -0.02), (0, 0.0), (0.62, 0.50), (0.92, 0.43), (1.15, 0.43))]), BRASS_, None, 0.012, 260, lo=lo, hi=hi)
    drop(m, 2, 1).bake(reach=0.2).save()


def dg_chime():
    """Tuned pipes hung from a wooden ring. Origin is the ceiling hook."""
    m = Model("dg_chime")
    lo, hi = (-0.7, -3.0, -0.7), (0.7, 0.2, 0.7)
    y = -1.15
    m.add(U(cap((0, 0.05, 0), (0, -0.55, 0), 0.014), *[cap((0, -0.55, 0), (math.cos(a) * 0.42, y, math.sin(a) * 0.42), 0.010) for a in (0.3, 2.4, 4.5)], *[cap((math.cos(a) * 0.42, y, math.sin(a) * 0.42), (math.cos(a) * 0.42, y - 0.24, math.sin(a) * 0.42), 0.008) for a in np.linspace(0, math.tau, 8)[:-1]], cap((0, -0.55, 0), (0, -2.35, 0), 0.008)), ROPE, None, 0.013, 700, lo=lo, hi=hi)
    m.add(tor((0, y, 0), 0.42, 0.036), WOOD, None, 0.018, 420, lo=lo, hi=hi)
    tb = [cap((math.cos(a) * 0.42, y - 0.24, math.sin(a) * 0.42), (math.cos(a) * 0.42, y - 0.24 - (0.62 + 0.085 * k), math.sin(a) * 0.42), 0.036) for k, a in enumerate(np.linspace(0, math.tau, 8)[:-1])]
    m.add(U(*tb), COPPER, None, 0.017, 900, lo=lo, hi=hi, tone=clumps(tb, 0.14, 3, 1.05))
    m.add(cyl((0, -1.85, 0), 0.16, 0.022, 0.01), DWOOD, None, 0.018, 120, lo=lo, hi=hi)
    m.add(ext((0, -2.55, 0), [(0, 0.24), (0.15, 0.05), (0.03, -0.26), (-0.03, -0.26), (-0.15, 0.05)], 0.014, 0.005), BRASS_, None, 0.014, 160, lo=lo, hi=hi)
    m.bake(reach=0.2).save()


def dg_nest():
    """The Bogtoad Mother's bed: mud, reeds and a clutch of glowing spawn. 3.4 wide."""
    m = Model("dg_nest")
    lo, hi = (-2.0, -0.02, -1.4), (2.0, 1.0, 1.4)
    bank = rev((0, 0, 0), [(0, 0), (1.62, 0), (1.55, 0.22), (1.28, 0.46), (1.02, 0.40), (0.80, 0.16), (0, 0.10)], 0.03, squash=(1, 0.70), wave=lambda a, r: 0.09 * np.sin(a * 5) + 0.05 * np.sin(a * 11 + 1))
    m.add(rough(bank, 0.03, 9.0), DWOOD, None, 0.036, 1100, lo=lo, hi=hi, tone=flat(0.85))
    g = np.random.default_rng(11)
    tw = []
    for k in range(60):
        a = g.random() * math.tau
        r = 1.12 + 0.36 * g.random()
        y = 0.14 + 0.32 * g.random()
        d = 0.25 + 0.30 * g.random()
        tw.append(cap((math.cos(a) * r, y, math.sin(a) * r * 0.70), (math.cos(a + d) * (r + 0.08), y + 0.20 * (g.random() - 0.3), math.sin(a + d) * (r + 0.08) * 0.70), 0.030, 0.012))
    m.add(U(*tw), ROPE, None, 0.022, 2200, lo=lo, hi=hi, tone=clumps(tw, 0.22, 2, 0.8))
    eg = [ell((math.cos(k * 2.4) * 0.17 * k ** 0.62, 0.26 + 0.10 * (k % 3) * (k < 9), math.sin(k * 2.4) * 0.13 * k ** 0.62), 0.165 - 0.004 * k) for k in range(16)]
    m.add(U(*eg), GLOW, None, 0.024, 1600, lo=lo, hi=hi, tone=lambda p: 0.70 + 0.35 * sm(0.2, 0.5, p[:, 1]))
    m.bake(reach=0.3, strength=0.7, ground=0.0).save()


# ------------------------------------------------------------------ flooded vault
def dg_arch_v():
    """The vault's doorway: engaged columns, a moulded arch, a scallop on the keystone."""
    m = Model("dg_arch_v")
    lo, hi = (-3.1, -0.02, -0.45), (3.1, 5.3, 1.2)
    A = np.linspace(-60, 60, 12)
    w = [wedge(A[k] + 0.25, A[k + 1] - 0.25, ARCH_R, ARCH_R + 0.62, 0.45, 0.56, 0.030) for k in range(11)]
    jam = [box((s * 2.36, 0.375 + 0.75 * k, 0.45), (0.36, 0.366, 0.56), 0.035) for s in (-1, 1) for k in range(4)]
    m.add(rough(U(*w, *jam), 0.007, 5.0), STONE, None, 0.046, 1700, lo=lo, hi=hi, tone=clumps(w + jam, 0.10, 4, 1.0))
    roll = lambda r, z, t: F(lambda p: np.where(p[:, 1] > 3.0, np.hypot(np.hypot(p[:, 0], p[:, 1] - ARCH_Y) - r, p[:, 2] - z) - t, 9.0))
    m.add(both(U(roll(ARCH_R + 0.10, -0.13, 0.085), roll(ARCH_R + 0.58, -0.10, 0.075)), F(lambda p: 3.02 - p[:, 1])), CORAL, None, 0.036, 1200, lo=lo, hi=hi)
    col = [rev((s * 2.36, 0, -0.10), [(0, 0), (0.33, 0), (0.33, 0.16), (0.27, 0.22), (0.29, 0.30), (0.215, 0.36), (0.200, 1.6), (0.190, 2.52), (0.235, 2.58), (0.21, 2.64), (0.34, 2.90), (0.36, 3.04), (0, 3.04)], 0.012) for s in (-1, 1)]
    m.add(U(*col), PALE, None, 0.036, 1300, lo=lo, hi=hi, tone=tone(0.72, 1.06, 0.0, 1.8))
    ky, kz = ARCH_Y + ARCH_R + 0.34, -0.16
    fan = lambda p: (lambda a, r: r - 0.44 * (0.86 + 0.14 * np.cos(a * 11)) - 0.03)(np.arctan2(p[:, 0], p[:, 1] - ky + 0.30), np.hypot(p[:, 0], p[:, 1] - ky + 0.30))
    shell = F(lambda p: np.maximum(np.maximum(fan(p) * 0.6, np.abs(p[:, 2] - kz) - 0.09 - 0.035 * np.cos(np.arctan2(p[:, 0], p[:, 1] - ky + 0.30) * 11)), np.abs(np.arctan2(p[:, 0], p[:, 1] - ky + 0.30)) - 1.35) * 0.8)
    m.add(wedge(-6.5, 6.5, ARCH_R - 0.10, ARCH_R + 0.86, 0.40, 0.60, 0.04), STONE, None, 0.036, 260, lo=lo, hi=hi, tone=flat(1.08))
    m.add(shell, WHITE_, None, 0.024, 1100, lo=(-0.7, ky - 0.5, kz - 0.25), hi=(0.7, ky + 0.5, kz + 0.25))
    m.bake(reach=0.35, ground=0.0).save()


def dg_niche_v():
    """A blind arch 2.9 wide and 3.3 tall to frame a powder alcove."""
    m = Model("dg_niche_v")
    lo, hi = (-1.9, -0.02, -0.3), (1.9, 3.6, 1.3)
    A = np.linspace(-90, 90, 10)
    w = [wedge(A[k] + 0.6, A[k + 1] - 0.6, 1.22, 1.64, 0.05, 0.17, 0.028, 1.75) for k in range(9)]
    j = [box((s * 1.43, 0.29 + 0.583 * k, 0.05), (0.21, 0.284, 0.17), 0.028) for s in (-1, 1) for k in range(3)]
    m.add(U(*w, *j), PALE, None, 0.034, 1000, lo=lo, hi=hi, tone=clumps(w + j, 0.10, 3, 0.96))
    room = lambda r, zb: F(lambda p: np.maximum(np.where(p[:, 1] > 1.75, np.hypot(p[:, 0], p[:, 1] - 1.75), np.abs(p[:, 0])) - r, p[:, 2] - zb))
    sh = cut(both(room(1.36, 1.24), F(lambda p: 0.12 - p[:, 2])), room(1.22, 1.10))
    m.add(both(sh.plus(lambda p: 0.012 * (np.abs(np.sin(p[:, 1] * 6.2)) < 0.06)), F(lambda p: -p[:, 1] + 0.0)), STONE, None, 0.046, 900, lo=lo, hi=hi, tone=lambda p: 0.72 - 0.20 * sm(0.3, 1.1, p[:, 2]))
    m.bake(reach=0.6, ground=0.0).save()


def dg_pilaster():
    """Half column for the vault ribs to land on, 6.2 tall."""
    m = Model("dg_pilaster")
    lo, hi = (-0.8, -0.02, -0.75), (0.8, 6.4, 0.4)
    prof = [(0, 0), (0.62, 0), (0.62, 0.34), (0.52, 0.42), (0.54, 0.54), (0.42, 0.64), (0.38, 3.0), (0.355, 5.30), (0.43, 5.36), (0.40, 5.46), (0.47, 5.62), (0.66, 5.96), (0.68, 6.20), (0, 6.20)]
    f = rev((0, 0, 0.12), prof, 0.015).plus(lambda p: 0.020 * np.cos(np.arctan2(p[:, 0], p[:, 2] - 0.12) * 14) * sm(0.75, 0.95, p[:, 1]) * sm(5.25, 5.05, p[:, 1]))
    m.add(f, PALE, None, 0.040, 1500, lo=lo, hi=hi, tone=tone(0.66, 1.06, 0.2, 2.4))
    m.add(tor((0, 5.40, 0.12), 0.435, 0.050), CORAL, None, 0.030, 300, lo=lo, hi=hi)
    drop(m, 2, 1).bake(reach=0.4, ground=0.0).save()


def dg_pillar_v():
    """The den's piers: stout enough to stop a charging Ironshell. 9.7 tall."""
    m = Model("dg_pillar_v")
    lo, hi = (-1.3, -0.02, -1.3), (1.3, 9.8, 1.3)
    sq = F(lambda p: (np.maximum(np.abs(p[:, 0]), np.abs(p[:, 2]))))
    base = U(box((0, 0.24, 0), (0.86, 0.25, 0.86), 0.04), box((0, 0.60, 0), (0.78, 0.12, 0.78), 0.05), k=0.02)
    m.add(rough(base, 0.012, 6.0), STONE, None, 0.044, 420, lo=lo, hi=(1.3, 1.0, 1.3), tone=flat(0.9))
    prof = [(0, 0.70), (0.76, 0.70), (0.78, 0.84), (0.68, 0.94), (0.66, 3.2), (0.61, 6.9), (0.70, 6.98), (0.66, 7.10), (0.74, 7.35), (1.02, 7.85), (1.06, 8.15), (0, 8.15)]
    f = rev((0, 0, 0), prof, 0.02).plus(lambda p: 0.026 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 12) * sm(1.0, 1.25, p[:, 1]) * sm(6.85, 6.6, p[:, 1]))
    m.add(f, PALE, None, 0.046, 2300, lo=lo, hi=hi, tone=tone(0.66, 1.08, 0.4, 2.6))
    m.add(U(tor((0, 7.02, 0), 0.70, 0.065), tor((0, 0.90, 0), 0.72, 0.055)), CORAL, None, 0.034, 620, lo=lo, hi=hi)
    m.add(box((0, 8.95, 0), (1.02, 0.82, 1.02), 0.05), STONE, None, 0.06, 160, lo=lo, hi=hi)
    bars = [rev((0, y, 0), [(0.60, -0.11), (0.715, -0.11), (0.715, 0.11), (0.60, 0.11)], 0.008) for y in (1.75, 4.6)]
    m.add(U(*bars, *[bolt(math.sin(a) * 0.72, y, math.cos(a) * 0.72, 0.045) for y in (1.75, 4.6) for a in np.linspace(0, math.tau, 9)[:-1]]), BRASS_, None, 0.024, 900, lo=lo, hi=(1.3, 5.0, 1.3))
    m.bake(reach=0.5, ground=0.0).save()


def dg_lamp():
    """A powder-store lamp: the flame is shut behind thick glass, for obvious reasons.
    Light at (0, 0.0, -0.42)."""
    m = Model("dg_lamp")
    m.add(U(cyl((0, 0.18, -0.02), 0.19, 0.030, 0.01, "z"), lock([(0, 0.18, -0.03), (0, 0.24, -0.22), (0, 0.42, -0.38), (0, 0.36, -0.42)], [0.034, 0.030, 0.028, 0.028], n=12), *[bolt(math.sin(a) * 0.14, 0.18 + math.cos(a) * 0.14, -0.05, 0.026) for a in np.linspace(0.4, math.tau + 0.4, 6)[:-1]]), BRASS_, None, 0.015, 620)
    m.add(U(rev((0, 0, -0.42), [(0, 0.36), (0.05, 0.36), (0.09, 0.28), (0.20, 0.22), (0.215, 0.17), (0, 0.17)], 0.008), rev((0, 0, -0.42), [(0, -0.30), (0.10, -0.29), (0.20, -0.22), (0.21, -0.17), (0, -0.17)], 0.008), *[cap((math.cos(a) * 0.195, -0.19, -0.42 + math.sin(a) * 0.195), (math.cos(a) * 0.195, 0.19, -0.42 + math.sin(a) * 0.195), 0.014) for a in np.linspace(0.4, math.tau + 0.4, 7)[:-1]], tor((0, 0, -0.42), 0.20, 0.013)), BRASS_, None, 0.014, 1100)
    m.add(rev((0, 0, -0.42), [(0, -0.18), (0.135, -0.18), (0.165, 0), (0.135, 0.18), (0, 0.18)], 0.01), GLOW, None, 0.017, 320, tone=lambda p: 1.15 - 0.5 * np.abs(p[:, 1]) / 0.18)
    m.bake(reach=0.2, strength=0.6).save()


def _keg(c, r, h, axis="y", rot=None):
    q = [(0, -h), (r * 0.80, -h), (r * 0.96, -h * 0.45), (r, 0), (r * 0.96, h * 0.45), (r * 0.80, h), (0, h)]
    f = rev((0, 0, 0), q, 0.010)
    hoop = U(*[tor((0, y * h, 0), r * k, 0.020) for y, k in ((-0.80, 0.87), (-0.40, 0.975), (0.40, 0.975), (0.80, 0.87))])
    if axis == "z":
        f, hoop = f.rot((90, 0, 0)), hoop.rot((90, 0, 0))
    return f.move(c), hoop.move(c)


def dg_keg():
    """A powder keg with a rope lift and a red mark that means no."""
    m = Model("dg_keg")
    f, h = _keg((0, 0.44, 0), 0.34, 0.44)
    m.add(f.plus(lambda p: 0.006 * (np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 8)) < 0.10)), WOOD, None, 0.020, 620, tone=tone(0.84, 1.06, 0, 0.8))
    m.add(h, BRASS_, None, 0.016, 700)
    m.add(both(both(f.grow(0.008), cyl((0, 0.44, -0.34), 0.13, 0.2, axis="z")), F(lambda p: p[:, 2] + 0.2)), RED, None, 0.018, 120)
    m.add(lock([(-0.24, 0.80, 0), (-0.16, 1.00, 0), (0.16, 1.00, 0), (0.24, 0.80, 0)], [0.022] * 4, n=14), ROPE, None, 0.014, 220)
    m.bake(reach=0.25, ground=0.0).save()


def dg_kegrack():
    """Eight kegs on their sides in an oak rack, 2.3 wide, 2.3 tall. Front at z = 0."""
    m = Model("dg_kegrack")
    lo, hi = (-1.3, -0.02, -0.15), (1.3, 2.7, 1.1)
    fs, hs, reds = [], [], []
    for row, (y, xs) in enumerate(((0.44, (-0.72, 0, 0.72)), (1.23, (-0.72, 0, 0.72)), (2.00, (-0.36, 0.36)))):
        for x in xs:
            f, h = _keg((x, y, 0.45), 0.315, 0.42, "z")
            fs.append(f), hs.append(h)
            if (row * 3 + int(x * 2)) % 2 == 0:
                reds.append(cyl((x, y, 0.028), 0.095, 0.016, 0.004, "z"))
    m.add(U(*fs), WOOD, None, 0.028, 2300, lo=lo, hi=hi, tone=clumps(fs, 0.16, 3, 1.0))
    m.add(U(*hs), BRASS_, None, 0.024, 2100, lo=lo, hi=hi)
    m.add(U(*reds), RED, None, 0.020, 240, lo=lo, hi=hi)
    fr = [box((x, 1.18, z), (0.055, 1.18, 0.055), 0.012) for x in (-1.12, 1.12) for z in (0.12, 0.80)] + [box((0, y, z), (1.12, 0.055, 0.045), 0.010) for y in (0.075, 0.855, 1.63) for z in (0.14, 0.78)]
    m.add(grain(U(*fr), 0.004, 34), DWOOD, None, 0.026, 900, lo=lo, hi=hi)
    drop(m, 2, 1).bake(reach=0.4, ground=0.0).save()


def dg_sacks():
    """Powder sacks, a copper scoop and a funnel."""
    m = Model("dg_sacks")
    sk = []
    for x, y, z, r, a in ((-0.42, 0.24, 0.05, 1.0, 10), (0.18, 0.24, 0.10, 1.05, -14), (-0.12, 0.60, 0.08, 0.92, 30), (0.70, 0.22, -0.06, 0.9, 40)):
        s = U(ell((0, 0, 0), (0.33 * r, 0.235 * r, 0.25 * r)), box((0, 0, 0), (0.27 * r, 0.17 * r, 0.19 * r), 0.10), k=0.08)
        s = U(s, cap((0.24 * r, 0.06, 0), (0.38 * r, 0.12, 0), 0.06, 0.09), k=0.05).rot((0, a, 0)).move((x, y, z))
        sk.append(s.plus(lambda p: 0.008 * np.sin(p[:, 0] * 22 + p[:, 2] * 15) * np.sin(p[:, 1] * 18)))
    m.add(U(*sk), PALE, None, 0.022, 1300, tone=clumps(sk, 0.12, 2, 0.96), lo=(-1.0, -0.02, -0.6), hi=(1.3, 1.1, 0.6))
    m.add(U(cut(rev((0.52, 0.02, -0.38), [(0, 0), (0.05, 0), (0.22, 0.26), (0, 0.26)], 0.008), rev((0.52, 0.05, -0.38), [(0, 0), (0.03, 0), (0.20, 0.26), (0, 0.26)], 0.0))), COPPER, None, 0.014, 420)
    m.add(ell((-0.5, 0.03, -0.42), (0.26, 0.05, 0.16)), INK, None, 0.018, 160, tone=flat(1.6))
    m.bake(reach=0.3, ground=0.0).save()


def dg_spout():
    """A bronze grouper with a permanent leak. The mouth is at (0, 0, -0.75)."""
    m = Model("dg_spout")
    lo, hi = (-1.2, -1.1, -1.2), (1.2, 1.3, 0.3)
    head = U(ell((0, 0.05, 0.0), (0.66, 0.62, 0.62)), ell((0, -0.02, -0.42), (0.50, 0.42, 0.42)), k=0.16)
    lips = tor((0, -0.02, -0.74), 0.30, 0.095, "z", None, (1.15, 0.9))
    brow = lock([(0.14, 0.42, -0.60), (0.36, 0.44, -0.48), (0.55, 0.26, -0.22)], [0.05, 0.10, 0.04], n=10).sym()
    f = cut(U(U(head, lips, k=0.05), brow, k=0.05), cap((0, -0.02, -1.1), (0, 0.0, -0.30), 0.27, 0.16), k=0.03)
    m.add(both(f, front(0.05)), BRASS_, None, 0.028, 2300, lo=lo, hi=hi, tone=lambda p: 0.70 + 0.40 * sm(-0.5, 0.6, p[:, 1]))
    m.add(ell((0.385, 0.265, -0.555), 0.105).sym(), WHITE_, None, 0.020, 260, lo=lo, hi=hi)
    m.add(ell((0.415, 0.265, -0.635), 0.055).sym(), INK, None, 0.015, 160, lo=lo, hi=hi)
    fins = U(*[lock([(0.52, -0.10 + 0.08 * k, -0.10), (0.86, -0.18 + 0.20 * k, -0.06), (1.06, -0.30 + 0.34 * k, 0.02)], [0.05, 0.065, 0.02], 0.6, (0, 0, 1), 9) for k in range(4)], k=0.03).sym()
    crest = U(*[lock([(0.12 * k, 0.55, -0.25), (0.17 * k, 0.86 - 0.03 * abs(k), -0.16), (0.21 * k, 1.12 - 0.07 * abs(k), -0.02)], [0.055, 0.060, 0.015], 0.6, (0, 0, 1), 9) for k in range(-3, 4)], k=0.03)
    m.add(both(U(fins, crest), front(0.08)), COPPER, None, 0.024, 1500, lo=lo, hi=hi)
    m.bake(reach=0.4).save()


def dg_coral_a():
    """Fan coral, growing out of the wall foot."""
    m = Model("dg_coral_a")
    g = np.random.default_rng(3)
    br = []
    def grow(p, a, l, r, d):
        q = p + np.array((math.sin(a) * l, math.cos(a) * l, 0.10 * (g.random() - 0.5)))
        br.append(cap(tuple(p), tuple(q), r, r * 0.78))
        if d > 0:
            for s in (-1, 1):
                grow(q, a + s * (0.30 + 0.25 * g.random()), l * (0.72 + 0.16 * g.random()), r * 0.76, d - 1)
    for a in (-0.55, 0.05, 0.6):
        grow(np.array((a * 0.25, 0.0, 0.0)), a, 0.34, 0.062, 4)
    m.add(U(*br, k=0.012), CORAL, None, 0.020, 2100, lo=(-1.5, -0.02, -0.5), hi=(1.5, 1.7, 0.5), tone=lambda p: 0.72 + 0.42 * sm(0.0, 1.1, p[:, 1]))
    m.bake(reach=0.2, ground=0.0).save()


def dg_coral_b():
    """Brain coral, tube sponges and an anemone or two."""
    m = Model("dg_coral_b")
    brain = ell((-0.25, 0.10, 0.0), (0.42, 0.36, 0.36)).plus(lambda p: 0.022 * np.sin(p[:, 0] * 34 + 3 * np.sin(p[:, 1] * 13)) * np.sin(p[:, 2] * 30 + 2.5 * np.sin(p[:, 1] * 17)))
    m.add(both(brain, above(-0.01)), CORAL, None, 0.018, 1300, tone=tone(0.75, 1.1, 0, 0.45))
    tb = [cut(cap((x, -0.05, z), (x + dx, h, z + dz), 0.075, 0.105), cap((x + dx, h - 0.05, z + dz), (x + dx * 1.2, h + 0.3, z + dz), 0.055, 0.08)) for x, z, dx, dz, h in ((0.32, 0.05, 0.05, 0.0, 0.62), (0.50, -0.05, 0.12, -0.04, 0.44), (0.24, -0.16, -0.03, -0.09, 0.36), (0.42, 0.18, 0.06, 0.05, 0.84))]
    m.add(both(U(*tb), above(-0.01)), BLUE, None, 0.018, 1300, tone=tone(0.75, 1.25, 0, 0.8))
    an = [lock([(0.05 + math.cos(a) * 0.05, 0.08, -0.32 + math.sin(a) * 0.05), (0.05 + math.cos(a) * 0.14, 0.22, -0.32 + math.sin(a) * 0.14), (0.05 + math.cos(a) * 0.19, 0.27, -0.32 + math.sin(a) * 0.19)], [0.024, 0.022, 0.020], n=6) for a in np.linspace(0, math.tau, 12)[:-1]]
    m.add(U(*an, cap((0.05, 0, -0.32), (0.05, 0.12, -0.32), 0.10, 0.08)), WHITE_, None, 0.015, 900)
    m.bake(reach=0.2, ground=0.0).save()


def dg_crust():
    """A patch of barnacles for the tide line, about 1.6 wide, flat to the wall."""
    m = Model("dg_crust")
    g = np.random.default_rng(9)
    b = []
    for k in range(34):
        x, y = g.normal() * 0.38, g.normal() * 0.13
        b.append(barnacle((x, y, 0.0), (g.normal() * 0.25, 0.15 + g.normal() * 0.2, -1), 0.050 + 0.05 * g.random()))
    m.add(both(U(*b), front(0.03)), WHITE_, None, 0.017, 1500, lo=(-1.4, -0.7, -0.3), hi=(1.4, 0.7, 0.1), tone=clumps(b, 0.12, 3, 0.92))
    drop(m, 2, 1).bake(reach=0.12).save()


def dg_weed():
    """Hanging weed left by the last high water. Hangs 1.3 from y = 0."""
    m = Model("dg_weed")
    g = np.random.default_rng(4)
    for k in range(11):
        x = -0.75 + 0.15 * k + 0.06 * g.random()
        l = 0.5 + 0.8 * g.random()
        m.ribbon([(x, 0.05, -0.05), (x + 0.05 * math.sin(k), -l * 0.4, -0.10), (x - 0.05 * math.sin(k * 2), -l * 0.75, -0.07), (x + 0.03, -l, -0.09)], [0.035, 0.060, 0.050, 0.010], (0.3 * math.sin(k * 3), 0.1, -1), MOSS, None, 0.008, 9, tone=lambda p, q=0.80 + 0.35 * g.random(): q + 0.1 * p[:, 1])
    m.bake(reach=0.1, strength=0.5).save()


def dg_bridge():
    """The folding bridge: 3.6 wide, 8.4 long, deck at y = 0.02, half a metre deep."""
    m = Model("dg_bridge")
    lo, hi = (-2.0, -0.7, -4.4), (2.0, 0.35, 4.4)
    pl = [box((0.02 * math.sin(k * 5), -0.050 + 0.008 * math.sin(k * 3), -4.0 + 0.40 * k), (1.62, 0.065, 0.190), 0.018) for k in range(21)]
    m.add(grain(U(*pl), 0.005, 30, 2), WOOD, None, 0.042, 1300, lo=lo, hi=hi, tone=clumps(pl, 0.16, 2, 1.0))
    m.add(grain(U(*[box((s * x, -0.27, 0), (0.13, 0.17, 4.18), 0.03) for s in (-1, 1) for x in (1.52, 0.55)]), 0.006, 20), DWOOD, None, 0.044, 420, lo=lo, hi=hi)
    m.add(U(*[box((s * 1.72, -0.10, 0), (0.075, 0.17, 4.18), 0.025) for s in (-1, 1)]), CORAL, None, 0.044, 200, lo=lo, hi=hi, tone=flat(0.85))
    st = [U(box((s * 1.72, -0.10, z), (0.095, 0.195, 0.09), 0.02), bolt(s * 1.72, 0.10, z, 0.04)) for s in (-1, 1) for z in (-3.9, -1.95, 0, 1.95, 3.9)]
    m.add(U(*st), BRASS_, None, 0.032, 900, lo=lo, hi=hi)
    m.add(U(*[tor((s * 1.72, 0.17, z), 0.095, 0.022, "z") for s in (-1, 1) for z in (-3.9, 3.9)]), IRON, None, 0.018, 420, lo=lo, hi=hi)
    m.bake(reach=0.3).save()


def dg_door_v():
    """A bronze powder door: riveted plates, a wheel, a lock. Flood-tight in theory."""
    m = Model("dg_door_v")
    lo, hi = (-2.1, -0.02, -0.5), (2.1, 4.1, 0.05)
    pn = [box((s * 0.985, y, -0.10), (0.975, h, 0.10), 0.030) for s in (-1, 1) for y, h in ((0.66, 0.65), (2.00, 0.67), (3.35, 0.66))]
    m.add(U(*pn), COPPER, None, 0.040, 620, lo=lo, hi=hi, tone=clumps(pn, 0.10, 3, 0.95, lambda p: 0.14 * sm(0.0, 2.0, p[:, 1]) - 0.10))
    m.add(U(*[box((0, y, -0.205), (1.98, 0.085, 0.030), 0.012) for y in (0.09, 1.33, 2.68, 3.92)], *[box((x, 2.0, -0.205), (0.085, 1.98, 0.030), 0.012) for x in (-1.90, 1.90)]), BRASS_, None, 0.030, 700, lo=lo, hi=hi)
    m.add(U(*[bolt(x, y, -0.24, 0.042) for x in np.linspace(-1.6, 1.6, 7) for y in (0.09, 1.33, 2.68, 3.92)], *[bolt(x, y, -0.24, 0.042) for x in (-1.9, 1.9) for y in np.linspace(0.35, 3.65, 8)]), BRASS_, None, 0.020, 1500, lo=lo, hi=hi, tone=flat(1.25))
    wv = [lock([(-1.3 + 0.2 * k, y + 0.10 * math.sin(k * math.pi / 3.25 + ph), -0.205) for k in range(14)], [0.032, 0.032], n=40) for y, ph in ((0.70, 0), (3.30, 1.5))]
    m.add(U(*wv), BRASS_, None, 0.022, 900, lo=lo, hi=hi, tone=flat(1.05))
    _lockplate(m, -0.26, r=0.34)
    m.add(U(tor((0, 2.0, -0.33), 0.62, 0.045, "z"), *[cap((math.sin(a) * 0.38, 2.0 + math.cos(a) * 0.38, -0.30), (math.sin(a) * 0.74, 2.0 + math.cos(a) * 0.74, -0.33), 0.034) for a in np.linspace(0, math.tau, 7)[:-1]]), CORAL, None, 0.026, 900, lo=lo, hi=hi)
    _both_sides(m)
    m.bake(reach=0.25, ground=0.0).save()


def dg_plaque():
    """The powder store's one rule, for sailors who can't read."""
    m = Model("dg_plaque")
    m.add(rough(box((0, 0, 0), (0.46, 0.46, 0.045), 0.05), 0.006, 9), PALE, None, 0.018, 220)
    fl = ext((0, -0.04, -0.050), [(0, 0.30), (0.09, 0.14), (0.15, 0.17), (0.19, 0.0), (0.13, -0.15), (0, -0.21), (-0.13, -0.15), (-0.19, -0.01), (-0.12, 0.07), (-0.07, 0.04)], 0.016, 0.006)
    m.add(fl, INK, None, 0.013, 320)
    m.add(U(tor((0, 0, -0.058), 0.345, 0.034, "z"), cap((-0.24, 0.24, -0.066), (0.24, -0.24, -0.066), 0.032)), RED, None, 0.014, 520)
    m.add(U(*[bolt(x, y, -0.05, 0.03) for x in (-0.39, 0.39) for y in (-0.39, 0.39)]), BRASS_, None, 0.012, 200)
    m.bake(reach=0.15).save()


def dg_grate():
    """A round light well in the ceiling, radius 1.7, looking down."""
    m = Model("dg_grate")
    lo, hi = (-2.2, -0.35, -2.2), (2.2, 0.5, 2.2)
    m.add(rough(rev((0, 0, 0), [(1.62, -0.20), (2.02, -0.16), (2.08, 0.10), (2.0, 0.4), (1.62, 0.4)], 0.02), 0.012, 6.0), STONE, None, 0.044, 900, lo=lo, hi=hi)
    bars = [box((x, 0.02, 0), (0.040, 0.05, math.sqrt(1.66 ** 2 - x * x)), 0.01) for x in np.linspace(-1.3, 1.3, 6)] + [box((0, 0.02, z), (math.sqrt(1.66 ** 2 - z * z), 0.05, 0.040), 0.01) for z in np.linspace(-1.3, 1.3, 6)]
    m.add(U(*bars), IRON, None, 0.030, 900, lo=lo, hi=hi)
    m.bake(reach=0.3).save()


# ------------------------------------------------------------------ rigger's hold
def _strake(name, seed):
    """One hull plank, 2.4 long and 0.44 wide, face at z = 0."""
    m = Model(name)
    f = grain(box((0, 0, 0.045), (1.193, 0.212, 0.055), 0.020), 0.005, 38.0, 1)
    if seed % 2:
        f = cut(f, U(ell((0.42, 0.05, -0.01), (0.09, 0.028, 0.02)), cap((-1.25, -0.04, -0.012), (-0.72, 0.0, -0.012), 0.016, 0.004)), k=0.01)
    m.add(f, WOOD, None, 0.022, 90, lo=(-1.3, -0.3, -0.06), hi=(1.3, 0.3, 0.15), tone=lambda p: 1.0 + 0.05 * np.sin(p[:, 0] * 3 + seed) + 0.10 * sm(-0.2, 0.2, p[:, 1]) - 0.05)
    m.add(U(*[ell((x, y, -0.012), (0.020, 0.020, 0.010)) for x in (-1.10, 1.10) for y in (-0.11, 0.11)]), IRON, None, 0.011, 56, lo=(-1.3, -0.3, -0.06), hi=(1.3, 0.3, 0.15))
    drop(m, 2, 1).bake(reach=0.08).save()


def dg_strake_a(): _strake("dg_strake_a", 1)
def dg_strake_b(): _strake("dg_strake_b", 2)


def hull_z(y):
    """How far the hold's planking stands off the wall at a height (out is negative)."""
    return -0.20 * sm(1.5, 0.0, y) - 1.05 * sm(5.4, 9.6, y) ** 1.35


def dg_frame():
    """One of a ship's ribs, nine metres of grown oak following the hull."""
    m = Model("dg_frame")
    lo, hi = (-0.4, -0.02, -1.6), (0.4, 9.1, 0.3)
    f = F(lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - 0.165 - 0.02 * np.sin(p[:, 1] * 1.7), np.abs(p[:, 2] - hull_z(p[:, 1]) + 0.13) - 0.16 - 0.05 * sm(1.2, 0.0, p[:, 1])) * 0.92, p[:, 1] - 9.05))
    f = both(f.grow(0.0), above(-0.02), k=0.01)
    f = F(lambda p, q=f: q(p) + 0.0).plus(lambda p: 0.012 * np.sin(p[:, 1] * 9 + 2 * np.sin(p[:, 0] * 12)) * 0.5 + 0.020 * (np.abs(p[:, 1] - 3.3 - p[:, 0]) < 0.02) + 0.020 * (np.abs(p[:, 1] - 6.4 + p[:, 0]) < 0.02))
    m.add(f, DWOOD, None, 0.036, 760, lo=lo, hi=hi, tone=lambda p: 0.98 + 0.12 * np.sin(p[:, 1] * 2.2))
    m.add(U(*[ell((s * 0.075, y, float(hull_z(np.array([y]))[0]) - 0.295 - 0.045 * float(sm(1.2, 0.0, np.array([y]))[0])), (0.034, 0.034, 0.018)) for y in np.arange(0.5, 6.8, 0.62) for s in (-1, 1)]), IRON, None, 0.017, 420, lo=lo, hi=hi)
    drop(m, 2, 1).bake(reach=0.2, ground=0.0).save()


def dg_beam():
    """Deck beam, 4 long, chamfered between its ends; stretched to span a room."""
    m = Model("dg_beam")
    lo, hi = (-2.1, -0.4, -0.4), (2.1, 0.4, 0.4)
    f = box((0, 0, 0), (2.0, 0.21, 0.18), 0.02)
    ch = F(lambda p: (np.abs(p[:, 1]) + np.abs(p[:, 2]) - 0.315) * 0.707)
    f = F(lambda p, a=f, b=both(f, ch): np.where(np.abs(p[:, 0]) < 1.90, b(p), a(p)))
    m.add(grain(f, 0.008, 22, 1), DWOOD, None, 0.034, 260, lo=lo, hi=hi, tone=lambda p: 1.0 + 0.08 * np.sin(p[:, 0] * 5))
    m.bake(reach=0.1).save()


def dg_knee():
    """Grown knee bracing a beam to a rib: runs 1.5 out along -z and 1.5 down."""
    m = Model("dg_knee")
    f = ext((0, 0, 0), [(0.10, 0.0), (-1.55, 0.0), (-1.50, -0.20), (-0.86, -0.34), (-0.44, -0.62), (-0.22, -1.10), (-0.14, -1.60), (0.10, -1.62)], 0.13, 0.03, "x")
    m.add(grain(f, 0.008, 20, 0), DWOOD, None, 0.030, 360, tone=flat(1.08))
    m.add(U(*[ell((s * 0.13, y, z), (0.016, 0.040, 0.040)) for s in (-1, 1) for y, z in ((-0.11, -1.25), (-0.13, -0.80), (-0.62, -0.18), (-1.2, -0.06))]), IRON, None, 0.017, 320)
    m.bake(reach=0.25).save()


def dg_portal():
    """The hold's doorway: two old stem posts, a cambered head and hanging knees.
    Same opening as the stone arches; a nameboard goes at (0, 4.75, -0.22)."""
    m = Model("dg_portal")
    lo, hi = (-3.1, -0.02, -0.6), (3.1, 5.4, 1.2)
    post = U(*[box((s * 2.27, 2.25, 0.42), (0.27, 2.26, 0.62), 0.05) for s in (-1, 1)])
    head = F(lambda p: np.maximum(np.maximum(np.abs(p[:, 1] - 4.42 - 0.16 * np.cos(p[:, 0] * 0.55)) - 0.30, np.abs(p[:, 0]) - 2.95), np.abs(p[:, 2] - 0.42) - 0.66) * 0.95)
    kn = F(lambda p: np.maximum(np.maximum(np.hypot(np.minimum(p[:, 0], 0) * 0 + p[:, 0], p[:, 1] - ARCH_Y) * -1 + ARCH_R, np.maximum(np.abs(p[:, 0]) - 2.05, np.maximum(p[:, 1] - 4.3, 2.7 - p[:, 1]))), np.abs(p[:, 2] - 0.42) - 0.40))
    m.add(grain(post, 0.010, 14, 0), WOOD, None, 0.048, 620, lo=lo, hi=hi, tone=tone(0.80, 1.08, 0, 3))
    m.add(grain(head, 0.010, 18, 1), WOOD, None, 0.048, 620, lo=lo, hi=hi, tone=flat(1.08))
    m.add(grain(kn, 0.008, 16, 1), DWOOD, None, 0.044, 900, lo=lo, hi=hi)
    rope = U(*[F(lambda p, y=y, s=s: np.hypot(np.maximum(np.abs(p[:, 0] - s * 2.27) - 0.24, np.abs(p[:, 2] - 0.42) - 0.59) - 0.055, p[:, 1] - y) - 0.036) for s in (-1, 1) for y in (1.02, 1.09, 1.16, 1.23, 3.30, 3.37, 3.44)])
    m.add(rope, ROPE, None, 0.030, 1900, lo=lo, hi=hi)
    m.add(U(*[ell((x, 4.42 + 0.16 * math.cos(x * 0.55), z), (0.07, 0.07, 0.03)) for x in (-2.6, -2.05, 2.05, 2.6) for z in (-0.25, 1.09)]), IRON, None, 0.022, 420, lo=lo, hi=hi)
    m.bake(reach=0.35, ground=0.0).save()


def dg_nameboard():
    """A salvaged nameboard, 2.6 wide, scrolled at both ends. Lettering is added in game."""
    m = Model("dg_nameboard")
    lo, hi = (-1.6, -0.5, -0.2), (1.6, 0.5, 0.15)
    f = U(box((0, 0, 0), (1.12, 0.235, 0.040), 0.03), ell((1.18, 0, 0), (0.22, 0.27, 0.050)).sym(), k=0.02)
    m.add(f, BLUE, None, 0.024, 360, lo=lo, hi=hi)
    ed = U(*[box((0, y, -0.045), (1.08, 0.022, 0.020), 0.010) for y in (-0.20, 0.20)])
    sc = lock([(1.10 + math.cos(t) * (0.19 - 0.022 * t), math.sin(t) * (0.19 - 0.022 * t), -0.05) for t in np.linspace(-1.6, 6.4, 22)], [0.034, 0.030, 0.026], n=60).sym()
    m.add(U(ed, sc), BRASS_, None, 0.016, 1100, lo=lo, hi=hi)
    drop(m, 2, 1).bake(reach=0.1).save()


def dg_gunport():
    """An open gunport, a metre square about the origin, lid propped up on a rope."""
    m = Model("dg_gunport")
    lo, hi = (-0.9, -0.8, -1.1), (0.9, 1.1, 0.5)
    m.add(cut(box((0, 0, 0.12), (0.62, 0.62, 0.20), 0.02), box((0, 0, 0), (0.48, 0.48, 1.0))), RED, None, 0.026, 420, lo=lo, hi=hi)
    m.add(box((0, 0, 0.34), (0.55, 0.55, 0.02)), GLOW, None, 0.04, 30, lo=lo, hi=hi)
    lid = U(box((0, 0.62, -0.50), (0.50, 0.040, 0.46), 0.015, (-14, 0, 0)))
    m.add(lid, RED, None, 0.026, 160, lo=lo, hi=hi, tone=flat(0.85))
    m.add(U(*[box((x, 0.60, -0.50), (0.045, 0.060, 0.44), 0.010, (-14, 0, 0)) for x in (-0.30, 0.30)], *[cap((x - 0.06, 0.58, -0.06), (x + 0.06, 0.58, -0.06), 0.035) for x in (-0.30, 0.30)]), IRON, None, 0.020, 360, lo=lo, hi=hi)
    m.add(U(*[cap((x, 0.70, -0.90), (x, 1.02, 0.02), 0.014) for x in (-0.42, 0.42)]), ROPE, None, 0.016, 160, lo=lo, hi=hi)
    drop(m, 2, 1, 0.8).bake(reach=0.3).save()


def dg_sternlight():
    """A stern window with lamplight behind it: 1.5 wide, 1.9 tall, foot at y = 0."""
    m = Model("dg_sternlight")
    lo, hi = (-1.0, -0.2, -0.4), (1.0, 2.3, 0.3)
    hole = lambda g: F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.60 - g, np.maximum(-p[:, 1] + 0.10 - g, np.where(p[:, 1] > 1.30, np.hypot(p[:, 0] * 0.70, p[:, 1] - 1.30) - 0.42 - g, p[:, 1] - 1.9))))
    m.add(cut(both(hole(0.13), F(lambda p: np.abs(p[:, 2]) - 0.10), k=0.02), hole(0.0)), BRASS_, None, 0.022, 700, lo=lo, hi=hi)
    m.add(both(hole(0.02), F(lambda p: np.abs(p[:, 2] - 0.05) - 0.02)), GLOW, None, 0.030, 120, lo=lo, hi=hi, tone=lambda p: 0.80 + 0.25 * np.sin(p[:, 0] * 9 + 1) * np.sin(p[:, 1] * 7))
    m.add(both(U(*[box((x, 1.0, 0), (0.020, 1.0, 0.035), 0.006) for x in (-0.30, 0, 0.30)], *[box((0, y, 0), (0.62, 0.020, 0.035), 0.006) for y in (0.50, 0.90, 1.30)]), hole(0.02)), DWOOD, None, 0.018, 620, lo=lo, hi=hi)
    m.add(U(box((0, -0.03, -0.10), (0.82, 0.075, 0.16), 0.03), *[ell((x, -0.14, -0.06), (0.08, 0.10, 0.08)) for x in (-0.6, 0.6)]), WOOD, None, 0.022, 260, lo=lo, hi=hi, tone=flat(1.1))
    drop(m, 2, 1).bake(reach=0.25).save()


def dg_lantern():
    """A swinging ship's lantern. Origin is the hook; the light sits at (0, -0.78, 0)."""
    m = Model("dg_lantern")
    m.add(U(cap((0, 0.02, 0), (0, -0.36, 0), 0.014), tor((0, -0.42, 0), 0.070, 0.015, "z")), IRON, None, 0.012, 220)
    m.add(U(rev((0, -0.78, 0), [(0, 0.33), (0.045, 0.33), (0.075, 0.26), (0.19, 0.20), (0.205, 0.155), (0, 0.155)], 0.008), rev((0, -0.78, 0), [(0, -0.25), (0.17, -0.25), (0.20, -0.20), (0.19, -0.155), (0, -0.155)], 0.008), *[cap((sx * 0.135, -0.95, sz * 0.135), (sx * 0.135, -0.60, sz * 0.135), 0.017) for sx in (-1, 1) for sz in (-1, 1)], *[box((0, -0.78, 0), h, 0.004) for h in ((0.150, 0.011, 0.150),)]), BRASS_, None, 0.013, 900)
    m.add(box((0, -0.78, 0), (0.125, 0.165, 0.125), 0.03), GLOW, None, 0.016, 200, tone=lambda p: 1.15 - 0.5 * np.abs(p[:, 1] + 0.78) / 0.17)
    m.bake(reach=0.2, strength=0.5).save()


def dg_coil():
    """Rope, coiled down the way the rigger liked it: flat."""
    m = Model("dg_coil")
    def spiral(p):
        a = np.arctan2(p[:, 2], p[:, 0])
        r = np.hypot(p[:, 0], p[:, 2])
        d = np.full(len(p), 9.0)
        for lay in range(4):
            for k in range(3):
                R = 0.52 - 0.092 * k - 0.012 * lay
                y = 0.050 + 0.088 * lay + 0.010 * np.sin(a * 2 + lay + k)
                d = np.minimum(d, np.hypot(r - R, p[:, 1] - y) - 0.050)
        return d - 0.006 * np.sin(a * 60 + p[:, 1] * 50 + r * 40)
    m.add(F(spiral), ROPE, None, 0.018, 2100, lo=(-0.65, -0.02, -0.65), hi=(0.65, 0.45, 0.65), tone=lambda p: 0.98 + 0.12 * np.sin(np.arctan2(p[:, 2], p[:, 0]) * 30 + p[:, 1] * 30))
    m.add(lock([(0.50, 0.35, 0.10), (0.30, 0.44, 0.40), (0.60, 0.20, 0.66), (0.95, 0.045, 0.55), (1.20, 0.045, 0.80)], [0.048] * 5, n=26), ROPE, None, 0.018, 420, lo=(0, -0.02, -0.2), hi=(1.4, 0.6, 1.1))
    m.bake(reach=0.15, ground=0.0).save()


def dg_tackle():
    """Block and tackle, 3 metres from beam to hook. Origin at the beam."""
    m = Model("dg_tackle")
    lo, hi = (-0.5, -3.6, -0.5), (0.5, 0.2, 0.5)
    def blk(y):
        return U(*[ell((0, y, z), (0.185, 0.25, 0.034)) for z in (-0.080, 0.080)]), U(cyl((0, y, 0), 0.150, 0.030, 0.008, "z"), cap((0, y, -0.13), (0, y, 0.13), 0.030))
    a, sa = blk(-0.42)
    b, sb = blk(-2.55)
    m.add(a | b, WOOD, None, 0.020, 900, lo=lo, hi=hi, tone=flat(1.1))
    m.add(U(sa, sb, cap((0, 0.05, 0), (0, -0.20, 0), 0.026), tor((0, -0.20, 0), 0.060, 0.020, "z"), lock([(0, -2.78, 0), (0, -2.98, 0), (0.12, -3.14, 0), (0.0, -3.30, 0), (-0.13, -3.18, 0)], [0.034, 0.034, 0.038, 0.032, 0.012], n=20)), IRON, None, 0.018, 900, lo=lo, hi=hi)
    m.add(U(cap((-0.145, -0.42, 0), (-0.145, -2.55, 0), 0.020), cap((0.145, -0.42, 0), (0.145, -2.55, 0), 0.020), lock([(0.10, -0.32, 0.02), (0.30, -1.2, 0.08), (0.34, -2.2, 0.05), (0.28, -3.1, 0.12)], [0.020] * 4, n=14)), ROPE, None, 0.018, 700, lo=lo, hi=hi)
    m.bake(reach=0.2).save()


def dg_net():
    """A cargo net slung from the beams, 3.2 wide, sagging 2.6. Hangs from y = 0."""
    m = Model("dg_net")
    g = np.random.default_rng(2)
    W, H = 1.6, 2.6
    def at(u, v):
        x = u * W * (1.0 - 0.16 * v + 0.10 * v * v)
        y = -v * H * (0.80 + 0.20 * math.cos(u * 1.5)) - 0.14 * (1 - u * u) * (1 - v)
        z = 0.24 * math.sin(v * 2.6 + u * 1.3) * v + 0.06 * math.sin(u * 7 + v * 3)
        return (x, y, z)
    n, k = 9, 8
    rows = []
    for i in range(-k, n + 1):
        pts = [at(-1 + 2 * (i + j) / n, j / k) for j in range(k + 1) if 0 <= i + j <= n]
        if len(pts) > 1:
            rows.append(pts)
        pts = [at(-1 + 2 * (i + k - j) / n, j / k) for j in range(k + 1) if 0 <= i + k - j <= n]
        if len(pts) > 1:
            rows.append(pts)
    P, N, T = [], [], []
    def tube(pts, r):
        pts = np.array(pts, float)
        for a, b in zip(pts, pts[1:]):
            d = _n(b - a)
            u = _n(np.cross(d, (0.2, 0.1, 1)))
            v = np.cross(d, u)
            o = len(P)
            for q in (a, b):
                for s in range(3):
                    c = math.cos(s * math.tau / 3) * u + math.sin(s * math.tau / 3) * v
                    P.append(q + c * r), N.append(c)
            for s in range(3):
                t = (s + 1) % 3
                T.append((o + s, o + 3 + t, o + 3 + s)), T.append((o + s, o + t, o + 3 + t))
    for pts in rows:
        tube(pts, 0.020)
    for v in (0.0, 1.0):
        tube([at(u, v) for u in np.linspace(-1, 1, 15)], 0.036)
    for u in (-1.0, 1.0):
        tube([at(u, v) for v in np.linspace(0, 1, 9)], 0.036)
    m.raw(np.array(P), np.array(N), np.array(T), ROPE, None, lambda p: 0.95 + 0.12 * np.sin(p[:, 0] * 13 + p[:, 1] * 9))
    m.add(U(*[ell(at(u, 1.0), (0.10, 0.075, 0.075)) for u in (-0.8, -0.4, 0.0, 0.4, 0.8)]), CORAL, None, 0.020, 420, lo=(-1.8, -3.0, -0.6), hi=(1.8, 0.2, 0.8))
    m.bake(reach=0.1, strength=0.4).save()


def dg_ringpost():
    """Bollard-topped post for a grapple ring; the ring hangs at (0, 3.15, 0)."""
    m = Model("dg_ringpost")
    lo, hi = (-0.8, -0.02, -0.8), (0.8, 3.9, 0.8)
    m.add(grain(rev((0, 0, 0), [(0, 0), (0.21, 0), (0.21, 0.30), (0.155, 0.38), (0.135, 1.4), (0.130, 2.20), (0.175, 2.26), (0.175, 2.40), (0.10, 2.50), (0, 2.50)], 0.010), 0.006, 20, 0), WOOD, None, 0.024, 620, lo=lo, hi=hi, tone=tone(0.80, 1.12, 0, 2.4))
    m.add(U(tor((0, 0.34, 0), 0.185, 0.024), tor((0, 2.33, 0), 0.180, 0.030), cap((0, 2.45, 0), (0, 2.60, 0), 0.060), lock([(-0.16, 2.62, 0), (0, 2.52, 0), (0.16, 2.62, 0)], [0.04, 0.055, 0.04], n=8)), IRON, None, 0.018, 620, lo=lo, hi=hi)
    m.add(U(tor((0, 3.15, 0), 0.48, 0.095, "z"), *[tor((math.sin(a) * 0.48, 3.15 + math.cos(a) * 0.48, 0), 0.100, 0.022, "x", (0, 0, 0)) for a in (0.0, math.pi)], *[bolt(math.sin(a) * 0.48, 3.15 + math.cos(a) * 0.48, s * 0.095, 0.030) for a in np.linspace(0.4, math.tau + 0.4, 9)[:-1] for s in (-1, 1)]), BRASS_, None, 0.022, 1300, lo=lo, hi=hi)
    m.add(U(*[tor((0, 0.98 + 0.062 * k, 0), 0.150, 0.034) for k in range(6)]), ROPE, None, 0.020, 900, lo=lo, hi=hi)
    m.bake(reach=0.3, ground=0.0).save()


def dg_masttop():
    """The fighting top of a drowned ship: a 3.2 m square platform at y = 0 on its mast."""
    m = Model("dg_masttop")
    lo, hi = (-2.1, -7.2, -2.1), (2.1, 0.5, 2.1)
    pl = [box((-1.40 + 0.40 * k, -0.06 + 0.008 * math.sin(k * 4), 0), (0.193, 0.075, 1.58), 0.018) for k in range(8)]
    m.add(grain(U(*pl), 0.005, 30, 0), WOOD, None, 0.040, 620, lo=lo, hi=hi, tone=clumps(pl, 0.14, 3, 1.05))
    rim = cut(box((0, -0.16, 0), (1.68, 0.17, 1.68), 0.04), box((0, -0.16, 0), (1.56, 0.4, 1.56), 0.02))
    m.add(rim, RED, None, 0.040, 420, lo=lo, hi=hi)
    m.add(U(*[box((s * 1.62, -0.16, t * 1.62), (0.13, 0.20, 0.13), 0.02) for s in (-1, 1) for t in (-1, 1)], *[box((s * 1.70, -0.16, z), (0.035, 0.12, 0.06), 0.01) for s in (-1, 1) for z in (-0.8, 0, 0.8)]), IRON, None, 0.030, 700, lo=lo, hi=hi)
    br = U(*[box((x, -0.36, 0), (0.12, 0.14, 1.50), 0.02) for x in (-0.55, 0.55)], *[box((0, -0.52, z), (1.50, 0.10, 0.12), 0.02) for z in (-0.6, 0.6)], *[cap((sx * 1.30, -0.48, sz * 1.30), (sx * 0.42, -2.4, sz * 0.42), 0.095, 0.110) for sx in (-1, 1) for sz in (-1, 1)])
    m.add(br, DWOOD, None, 0.040, 1100, lo=lo, hi=hi)
    mast = rev((0, 0, 0), [(0, -7.1), (0.74, -7.1), (0.66, -0.40), (0, -0.40)], 0.02).plus(lambda p: 0.018 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 8) + 0.01 * np.sin(p[:, 1] * 5))
    m.add(grain(mast, 0.010, 12, 0), WOOD, None, 0.050, 620, lo=lo, hi=hi, tone=lambda p: 0.98 - 0.30 * sm(-3.0, -7.0, p[:, 1]))
    m.add(U(*[rev((0, y, 0), [(0.5, -0.12), (0.735, -0.12), (0.735, 0.12), (0.5, 0.12)], 0.01) for y in (-2.6, -4.4, -6.2)]), IRON, None, 0.034, 620, lo=lo, hi=hi)
    m.add(U(*[tor((0, -3.2 - 0.075 * k, 0), 0.72, 0.045) for k in range(7)]), ROPE, None, 0.030, 1100, lo=lo, hi=hi)
    m.bake(reach=0.5).save()


def dg_mast():
    """More of the same mast, 7 tall, with its lower end lost in the dark."""
    m = Model("dg_mast")
    lo, hi = (-1.2, -0.05, -1.2), (1.2, 7.1, 1.2)
    mast = rev((0, 0, 0), [(0, 0), (0.80, 0), (0.74, 7.0), (0, 7.0)], 0.02).plus(lambda p: 0.018 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 8))
    m.add(grain(mast, 0.010, 12, 0), WOOD, None, 0.056, 420, lo=lo, hi=hi, tone=lambda p: 0.45 + 0.30 * sm(0.0, 7.0, p[:, 1]))
    m.add(U(*[rev((0, y, 0), [(0.5, -0.12), (0.83, -0.12), (0.83, 0.12), (0.5, 0.12)], 0.01) for y in (1.5, 3.5, 5.5)]), IRON, None, 0.040, 420, lo=lo, hi=hi)
    m.bake(reach=0.4).save()


def dg_crates():
    """Two crates and a tea chest that nobody has signed for."""
    m = Model("dg_crates")
    lo, hi = (-1.2, -0.02, -0.8), (1.2, 1.7, 0.8)
    def crate(c, h, yaw):
        f = [box((0, y * h * 0.5, 0), (h, h * 0.235, h * 0.95), 0.010) for y in (-1.5, -0.5, 0.5, 1.5)]
        e = [box((sx * h, 0, sz * h * 0.95), (0.055, h, 0.055), 0.010) for sx in (-1, 1) for sz in (-1, 1)] + [box((0, sy * h * 0.94, sz * h), (h, 0.055, 0.035), 0.010) for sy in (-1, 1) for sz in (-1, 1)] + [box((sx * h, sy * h * 0.94, 0), (0.035, 0.055, h), 0.010) for sy in (-1, 1) for sx in (-1, 1)] + [cap((-h * 0.85, -h * 0.85, sz * h), (h * 0.85, h * 0.85, sz * h), 0.040) for sz in (-1, 1)]
        return U(*f).rot((0, yaw, 0)).move(c), U(*e).rot((0, yaw, 0)).move(c)
    a, ae = crate((-0.50, 0.46, 0.06), 0.45, 6)
    b, be = crate((0.52, 0.37, 0.0), 0.36, -14)
    c, ce = crate((-0.38, 1.22, 0.10), 0.29, 28)
    m.add(grain(U(a, b, c), 0.004, 34), WOOD, None, 0.026, 900, lo=lo, hi=hi, tone=lambda p: 0.90 + 0.08 * np.sin(np.floor(p[:, 1] * 4.6) * 2.1))
    m.add(U(ae, be, ce), DWOOD, None, 0.024, 2100, lo=lo, hi=hi, tone=flat(1.25))
    m.bake(reach=0.35, ground=0.0).save()


def dg_shipbow():
    """The bow of something that didn't make it, standing up out of the dark water. 5 tall."""
    m = Model("dg_shipbow")
    lo, hi = (-2.2, -0.05, -2.6), (2.2, 5.6, 2.2)
    def hull(g):
        def fn(p):
            y = np.clip(p[:, 1] / 5.0, 0, 1.1)
            zf = -0.7 - 1.35 * y ** 1.4
            u = np.clip((p[:, 2] - zf) / 3.2, 0, 1)
            half = (0.25 + 1.45 * y ** 0.6) * np.sqrt(u) + g
            return np.maximum(np.maximum((np.abs(p[:, 0]) - half) * 0.70, (zf - g - p[:, 2]) * 0.8), np.maximum(p[:, 1] - 4.7 - 0.35 * np.clip(-p[:, 2], 0, 2) + 0.35 * np.sin(p[:, 0] * 5 + p[:, 2] * 4) * 0.4, p[:, 2] - 1.3 - 0.4 * np.sin(p[:, 1] * 3.3 + 1)))
        return F(fn)
    shell = cut(hull(0.0).plus(lambda p: 0.022 * (np.abs(np.sin(p[:, 1] * 7.5)) < 0.10)), hull(-0.16).move((0, 0.1, 0.12)))
    m.add(shell, WOOD, None, 0.056, 2300, lo=lo, hi=hi, tone=lambda p: 0.55 + 0.50 * sm(0.0, 4.0, p[:, 1]) + 0.05 * np.sin(np.floor(p[:, 1] * 2.39) * 2.3))
    m.add(cut(both(hull(0.05), F(lambda p: np.abs(p[:, 1] - 3.9 - 0.30 * np.clip(-p[:, 2], 0, 2)) - 0.16)), hull(-0.05)), RED, None, 0.050, 620, lo=lo, hi=hi)
    m.add(lock([(0, 0, -0.75), (0, 2.0, -1.10), (0, 4.0, -1.75), (0, 5.3, -2.35)], [0.13, 0.12, 0.13, 0.10], n=16), DWOOD, None, 0.040, 320, lo=lo, hi=hi)
    m.bake(reach=0.6, ground=0.0).save()


def dg_door_h():
    """A bulkhead door made of three other doors, barred, with a rope for a handle."""
    m = Model("dg_door_h")
    lo, hi = (-2.1, -0.02, -0.6), (2.1, 4.1, 0.05)
    ys = np.linspace(0, 4, 10)
    pl = [box((0, (a + b) / 2, -0.10), (1.96, (b - a) / 2 - 0.008, 0.10), 0.020) for a, b in zip(ys, ys[1:])]
    m.add(grain(U(*pl), 0.006, 28, 1), WOOD, None, 0.036, 700, lo=lo, hi=hi, tone=clumps(pl, 0.16, 8, 1.0))
    m.add(both(U(*pl[4:6]).grow(0.006), F(lambda p: p[:, 2] + 0.05)), RED, None, 0.034, 260, lo=lo, hi=hi)
    fr = [box((s * 1.72, 2.0, -0.23), (0.20, 1.98, 0.055), 0.02) for s in (-1, 1)] + [box((0, y, -0.23), (1.56, 0.17, 0.050), 0.02) for y in (0.30, 3.68)]
    di = [cap((s * 1.45, 0.45, -0.22), (s * 0.48, 1.62, -0.22), 0.11) for s in (-1, 1)] + [cap((s * 1.45, 3.55, -0.22), (s * 0.48, 2.38, -0.22), 0.11) for s in (-1, 1)]
    m.add(grain(U(*fr, *di), 0.006, 24, 0), DWOOD, None, 0.034, 900, lo=lo, hi=hi, tone=flat(1.2))
    m.add(U(*[bolt(s * 1.72, y, -0.29, 0.050) for s in (-1, 1) for y in (0.30, 1.0, 2.0, 3.0, 3.68)]), IRON, None, 0.020, 420, lo=lo, hi=hi, tone=flat(1.3))
    _lockplate(m, -0.27, r=0.40)
    m.add(lock([(0.62, 2.35, -0.24), (0.70, 2.10, -0.36), (0.70, 1.80, -0.36), (0.62, 1.60, -0.24)], [0.045] * 4, n=16), ROPE, None, 0.022, 260, lo=lo, hi=hi)
    _both_sides(m)
    m.bake(reach=0.25, ground=0.0).save()


CAST = [f for n, f in list(globals().items()) if n.startswith("dg_") and callable(f)]

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            try:
                globals()[name]()
            except Exception as e:
                print("Error in %s: %r" % (name, e))
    else:
        for f in CAST:
            f()
    print("DUNGEON DONE")
