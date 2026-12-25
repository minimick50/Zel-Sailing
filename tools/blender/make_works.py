# What people put up on an isle once it's their own again.
#   blender -b --python make_works.py -- --only wk_oven,wk_bath
# Slots as in make_isles.py. Things stand on y = 0 and face -z.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_places import *


class Long(Place):
    """For anything that goes up, or down, further than the rest of the kit."""

    def add(self, f, pal, bone=None, vox=0.012, tris=800, **more):
        lo, hi = bounds(f, (-2.6, -5.2, -2.6), (2.6, 13.4, 2.6), 0.12)
        lo, hi = bounds(f, lo, hi, max(0.04, float((hi - lo).max()) / 90))
        return Model.add(self, f, pal, bone, vox, tris, lo=lo, hi=hi, **more)


def wk_museum():
    """An open-fronted shed for things other people left behind. The roof is made of their awnings."""
    m = Place("wk_museum")
    slab = [rock_((x, -0.35, z), (0.62, 0.42, 0.55), 40 + i, 0.05) for i, (x, z) in enumerate((x, z) for x in np.linspace(-3.0, 3.0, 6) for z in (-1.05, 0.0, 1.05))]
    m.add(U(*slab), STONE, None, 0.060, 900, tone=clumps(slab, 0.1, 4, 1.0), crease=34)
    fl = planks(-3.5, 3.5, 17, 0.06, -1.55, 1.50, 0.07, 6)
    m.add(grain(U(*fl), 0.004, 14.0, 2), WOOD, None, 0.036, 1700, tone=clumps(fl, 0.14, 5, 0.94))
    ps = [post((x, 0.0, -1.38), (x, 2.92, -1.38), 0.085, 0.07, i) for i, x in enumerate((-3.35, -1.15, 1.15, 3.35))] + [post((x, 0.0, 1.40), (x, 2.30, 1.40), 0.085, 0.07, i + 5) for i, x in enumerate((-3.35, 3.35))]
    bars = [cap((-3.5, 2.90, -1.38), (3.5, 2.90, -1.38), 0.062), cap((-3.5, 2.28, 1.40), (3.5, 2.28, 1.40), 0.062)] + [cap((s * 3.35, 2.90, -1.38), (s * 3.35, 2.28, 1.40), 0.055) for s in (-1, 1)] + [cap((x + d * 0.42, 2.88, -1.38), (x, 2.42, -1.38), 0.034) for x in (-1.15, 1.15) for d in (-1, 1)]
    m.add(U(*ps, *bars), DWOOD, None, 0.036, 1700, tone=clumps(ps + bars, 0.1, 1, 1.15))
    back = [box((x, 1.18, 1.44), (0.205, 1.10, 0.030), 0.012, (0, 0, (i * 37 % 5 - 2) * 0.5)) for i, x in enumerate(np.linspace(-3.12, 3.12, 16))]
    side = [box((s * 3.38, 0.98, z), (0.028, 0.90, 0.20), 0.012) for s in (-1, 1) for z in (0.42, 0.84, 1.24)]
    m.add(grain(U(*back, *side), 0.004, 12.0, 1), WOOD, None, 0.034, 2400, tone=clumps(back + side, 0.16, 7, 0.84), crease=30)
    sh = [box((0, 0.74, 0.18), (3.16, 0.030, 0.30), 0.010), box((0, 1.30, 0.98), (3.16, 0.030, 0.28), 0.010)] + [box((x, y / 2, z), (0.045, y / 2, 0.24), 0.010) for y, z in ((0.72, 0.18), (1.28, 0.98)) for x in (-3.0, -1.0, 1.0, 3.0)] + [box((0, 1.14, 0.71), (3.16, 0.07, 0.014), 0.005), box((0, 0.58, -0.11), (3.16, 0.07, 0.014), 0.005)]
    m.add(grain(U(*sh), 0.003, 16.0, 0), WOOD, None, 0.028, 1500, tone=clumps(sh, 0.06, 2, 1.12))
    m.add(U(*[box((-2.8 + 0.8 * k, y, z), (0.14, 0.045, 0.006), 0.003) for k in range(8) for y, z in ((1.14, 0.694), (0.58, -0.126))]), WHITE_, None, 0.012, 500)
    cols = {RED: [], WHITE_: [], PAINT: []}
    order = (RED, WHITE_, PAINT, WHITE_, RED, WHITE_, RED, PAINT, WHITE_, RED, WHITE_, PAINT)
    for i, c in enumerate(order):
        x = -3.46 + 6.92 * (i + 0.5) / 12
        cols[c] += [box((x, 2.64, -0.02), (0.280, 0.018, 1.66), 0.006, (12.4, 0, 0)).plus(lambda p: 0.05 * np.cos(p[:, 2] * 1.1) ** 2 - 0.02), box((x, 2.86, -1.66), (0.280, 0.10, 0.013), 0.005), cyl((x, 2.77, -1.66), 0.280, 0.013, 0.005, "z") & below(2.80)]
    for c, fs in cols.items():
        m.add(U(*fs), c, None, 0.030, 1100, tone=clumps(fs, 0.05, c, 1.0))
    m.add(U(box((0, 3.24, -1.50), (1.55, 0.21, 0.035), 0.03), *[cap((s * 1.2, 2.95, -1.45), (s * 1.2, 3.20, -1.48), 0.024) for s in (-1, 1)]), DWOOD, None, 0.026, 380, tone=flat(1.25))
    tin = both(cyl((2.72, 0.82, -1.10), 0.105, 0.13, 0.012), F(lambda p: -cyl((2.72, 0.95, -1.10), 0.088, 0.05, 0.0)(p)))
    m.add(U(tin, cap((2.72, 0.0, -1.10), (2.72, 0.70, -1.10), 0.045), cyl((2.72, 0.02, -1.10), 0.17, 0.03, 0.01)), BRASS_, None, 0.014, 460)
    done(m, 0.7)


def wk_oven():
    """A brick oven with a shop in front of it. The chimney's got a loaf-shaped weathervane."""
    m = Place("wk_oven")
    dome = ell((0, 0.95, 0.72), (1.22, 1.18, 1.05)) & above(0.0)
    mouth = U(cyl((0, 1.00, -0.32), 0.36, 0.55, 0.02, "z"), box((0, 0.84, -0.32), (0.36, 0.17, 0.55), 0.02))
    skin = cut(U(dome, cyl((0, 0.20, 0.72), 1.30, 0.26, 0.06), k=0.06), mouth, 0.02)

    def brick(p):
        a = np.arctan2(p[:, 0], p[:, 2] - 0.72)
        row = np.floor(p[:, 1] / 0.155)
        u = np.abs(((a * 1.25 / 0.30 + 0.5 * (row % 2)) % 1.0) - 0.5) * 0.30
        v = np.abs((p[:, 1] / 0.155 % 1.0) - 0.5) * 0.155
        return 0.016 * np.clip(1.0 - np.minimum(0.150 - u, 0.0775 - v) / 0.014, 0, 1)
    m.add(skin.plus(brick), CORAL, None, 0.026, 6000, tone=lambda p: 0.72 + 0.16 * np.sin(np.floor(p[:, 1] / 0.155) * 7.0 + np.floor(np.arctan2(p[:, 0], p[:, 2] - 0.72) * 4.1) * 3.0), crease=30)
    m.add(cut(tor((0, 1.00, -0.30), 0.44, 0.085, "z") & above(0.96), mouth, 0.0) | U(*[box((s * 0.44, 0.80, -0.30), (0.085, 0.16, 0.085), 0.02) for s in (-1, 1)]), STONE, None, 0.026, 520, tone=flat(1.1))
    m.add(ell((0, 0.80, 0.12), (0.30, 0.12, 0.30)), GLOW, None, 0.030, 200, tone=flat(1.0))
    lay = [box((s * 0.36 + (0.0 if k % 2 else 0.05 * s), 2.02 + 0.19 * k, 1.05 + 0.0 * s), (0.17, 0.088, 0.34), 0.025, (0, (k * 5) % 7 - 3, 0)) for k in range(7) for s in (-0.5, 0.5)]
    m.add(U(*lay, box((0, 3.34, 1.05), (0.46, 0.05, 0.46), 0.02)), CORAL, None, 0.030, 1000, tone=clumps(lay, 0.16, 3, 0.70), crease=30)
    m.add(U(cap((0, 3.36, 1.05), (0, 4.05, 1.05), 0.020), cap((-0.34, 3.78, 1.05), (0.34, 3.78, 1.05), 0.013)), IRON, None, 0.014, 260)
    loaf = ell((0, 4.12, 1.05), (0.30, 0.13, 0.11))
    m.add(cut(loaf, U(*[box((x, 4.25, 1.05), (0.016, 0.05, 0.14), 0.0, (0, 0, 28)) for x in (-0.14, 0.0, 0.14)]), 0.012), STRAW, None, 0.014, 420, tone=flat(0.85))
    # The shop: a counter, and what's on it.
    top = planks(-1.75, 1.75, 5, 0.0, -0.30, 0.30, 0.06, 4)
    top = [f.rot((0, 0, 0)).move((0, 0.92, -1.22)) for f in top]
    front_ = [box((x, 0.45, -1.42), (0.168, 0.44, 0.024), 0.010) for x in np.linspace(-1.55, 1.55, 10)] + [box((s * 1.66, 0.45, -1.20), (0.03, 0.44, 0.22), 0.010) for s in (-1, 1)]
    m.add(grain(U(*top, *front_), 0.003, 16.0, 1), WOOD, None, 0.026, 1700, tone=clumps(top + front_, 0.14, 2, 1.0))
    ps = [post((s * 1.72, 0, -1.55), (s * 1.72, 2.28, -1.55), 0.05, 0.042, s) for s in (-1, 1)] + [cap((-1.80, 2.26, -1.55), (1.80, 2.26, -1.55), 0.038)] + [cap((s * 1.72, 2.26, -1.55), (s * 1.05, 2.05, 0.2), 0.030) for s in (-1, 1)]
    m.add(U(*ps), DWOOD, None, 0.024, 700, tone=flat(1.15))
    for col, keep in ((BRASS_, 0), (WHITE_, 1)):
        parts = []
        for i in range(10):
            if i % 2 == keep:
                x = -1.80 + 3.60 * (i + 0.5) / 10
                parts += [box((x, 2.26, -1.02), (0.176, 0.016, 0.72), 0.006, (-13.0, 0, 0)), box((x, 2.03, -1.72), (0.176, 0.085, 0.014), 0.005), cyl((x, 1.955, -1.72), 0.176, 0.014, 0.005, "z") & below(1.97)]
        m.add(U(*parts), col, None, 0.024, 800, tone=clumps(parts, 0.05, 2, 1.0))
    rolls = [ell((-1.35 + 0.17 * k, 1.03 + (0.09 if j else 0.0), -1.30 + 0.19 * j + 0.02 * (k % 2)), (0.095, 0.070, 0.095)) for k in range(5) for j in (0, 1)]
    cobs = [cut(ell((0.02 + 0.40 * k, 1.05, -1.20), (0.18, 0.13, 0.18)), U(box((0.02 + 0.40 * k, 1.18, -1.20), (0.15, 0.03, 0.010), 0.0), box((0.02 + 0.40 * k, 1.18, -1.20), (0.010, 0.03, 0.15), 0.0)), 0.012) for k in range(2)]
    longs = [cut(cap((0.92 + 0.13 * k, 1.02, -1.46), (0.98 + 0.13 * k, 1.03, -0.98), 0.055), U(*[box((0.95 + 0.13 * k, 1.08, z), (0.05, 0.016, 0.010), 0.0, (0, 35, 0)) for z in (-1.38, -1.25, -1.12)]), 0.008) for k in range(4)]
    m.add(U(*rolls, *cobs, *longs), STRAW, None, 0.015, 2400, tone=clumps(rolls + cobs + longs, 0.16, 5, 0.86))
    sacks = [lock([(-1.55 + 0.42 * k, 0.05, -0.55 + 0.1 * k), (-1.55 + 0.42 * k, 0.30, -0.55 + 0.1 * k), (-1.52 + 0.42 * k, 0.54, -0.55 + 0.1 * k), (-1.52 + 0.42 * k, 0.66, -0.53 + 0.1 * k)], [0.20, 0.23, 0.13, 0.075], n=9) for k in (0,)] + [lock([(1.52, 0.05, -0.45), (1.52, 0.28, -0.45), (1.50, 0.50, -0.45), (1.50, 0.60, -0.43)], [0.19, 0.22, 0.12, 0.07], n=9)]
    m.add(U(*sacks), WHITE_, None, 0.024, 520, tone=flat(0.86))
    done(m, 0.8)


def wk_sling():
    """Two trestles and an axle. The bit that goes round is separate, and so, shortly, are you."""
    m = Place("wk_sling")
    w = []
    for s in (-1, 1):
        w += [post((s * 0.78, 0, -1.35), (s * 0.66, 2.36, 0.0), 0.095, 0.075, s), post((s * 0.78, 0, 1.35), (s * 0.66, 2.36, 0.0), 0.095, 0.075, s + 3), cap((s * 0.76, 0.72, -0.95), (s * 0.76, 0.72, 0.95), 0.055), box((s * 0.80, 0.08, 0), (0.12, 0.09, 1.70), 0.025)]
    w += [cap((-0.80, 0.10, z), (0.80, 0.10, z), 0.075) for z in (-1.45, 1.45)] + [cap((-0.76, 0.72, -0.95), (0.76, 0.72, -0.95), 0.045)]
    m.add(U(*w), WOOD, None, 0.036, 2000, tone=clumps(w, 0.12, 1, 1.0))
    m.add(U(cap((-0.92, 2.36, 0), (0.92, 2.36, 0), 0.052), *[cyl((s * 0.68, 2.36, 0), 0.135, 0.075, 0.015, "x") for s in (-1, 1)], *[tor((s * 0.76, 0.72, -0.4), 0.075, 0.016, "x") for s in (-1, 1)]), IRON, None, 0.022, 700)
    lash = [tor((s * 0.67, 2.18 + 0.05 * k, 0.0), 0.150, 0.020, "y", squash=(1, 1)) for s in (-1, 1) for k in range(3)]
    m.add(U(*lash), STRAW, None, 0.018, 700, tone=flat(0.95))
    done(m, 0.6)


def wk_slingarm():
    """Pivot at 0. The seat's at the back, on +z, with a cushion. Somebody embroidered it."""
    m = Place("wk_slingarm")
    arm = [post((0, 0, -1.15), (0, 0, 3.15), 0.115, 0.078, 2)]
    m.add(U(*arm), WOOD, None, 0.030, 700)
    m.add(U(rough(rev((0, -0.62, -1.15), [(0, -0.42), (0.34, -0.42), (0.42, -0.10), (0.34, 0.26), (0, 0.32)], 0.03), 0.012, 8.0)), STONE, None, 0.032, 620, crease=34)
    m.add(U(*[tor((0, -0.62, -1.15), 0.385, 0.022, "x"), tor((0, -0.62, -1.15), 0.385, 0.022, "z"), cap((0, 0, -1.15), (0, -0.30, -1.15), 0.030)], *[tor((0, 0, z), 0.118, 0.020, "z") for z in (-0.9, -0.2, 0.2, 1.2, 2.2)]), IRON, None, 0.018, 900)
    bowl = both(ell((0, 0.06, 3.15), (0.52, 0.34, 0.52)).shell(0.035), below(0.14))
    m.add(bowl, DWOOD, None, 0.026, 900, tone=flat(1.2))
    m.add(ell((0, -0.10, 3.15), (0.36, 0.085, 0.36)), RED, None, 0.022, 260)
    done(m, 0.4)


def wk_gullpost():
    """Fifteen pigeonholes and not a pigeon to be seen."""
    m = Place("wk_gullpost")
    st = [post((s * 0.55, -0.2, 0.05), (s * 0.55, 1.10, 0.05), 0.075, 0.065, s) for s in (-1, 1)] + [cap((s * 0.55, 0.62, 0.05), (0, 1.02, 0.05), 0.035) for s in (-1, 1)]
    m.add(U(*st), DWOOD, None, 0.026, 520, tone=flat(1.15))
    case = [box((0, 1.10 + 0.31 * k, 0.05), (0.92, 0.022, 0.25), 0.007) for k in range(4)] + [box((-0.90 + 0.36 * k, 1.565, 0.05), (0.020, 0.475, 0.25), 0.007) for k in range(6)] + [box((0, 1.565, 0.29), (0.90, 0.47, 0.014), 0.005)]
    m.add(grain(U(*case), 0.002, 18.0, 0), WOOD, None, 0.020, 1700, tone=clumps(case, 0.07, 4, 1.06))
    ro = [box((s * 0.28 * 2.0, 2.20, 0.02), (0.63, 0.026, 0.42), 0.010, (0, 0, -s * 20)) for s in (-1, 1)]
    m.add(U(*ro), PAINT, None, 0.022, 420, tone=flat(1.05))
    m.add(U(ext((0, 2.04, 0.02), [(-1.0, 0.0), (1.0, 0.0), (0, 0.32)], 0.24, 0.0)), WOOD, None, 0.030, 200, tone=flat(0.9))
    g = np.random.default_rng(5)
    let, wax = [], []
    for r in range(3):
        for c in range(5):
            for k in range(int(g.integers(0, 4))):
                x, y = -0.72 + 0.36 * c + g.uniform(-0.05, 0.05), 1.145 + 0.31 * r + 0.026 * k
                let.append(box((x, y, -0.08 + g.uniform(-0.03, 0.03)), (0.105, 0.010, 0.13), 0.004, (0, g.uniform(-14, 14), 0)))
    m.add(U(*let), WHITE_, None, 0.012, 900, tone=clumps(let, 0.1, 6, 0.98))
    perch = [cap((-1.20, 1.98, -0.10), (1.20, 1.98, -0.10), 0.026), cap((0.55, 2.30, 0.02), (0.55, 2.78, 0.02), 0.022), cap((0.30, 2.76, 0.02), (0.80, 2.76, 0.02), 0.020)]
    m.add(U(*perch), DWOOD, None, 0.016, 420, tone=flat(1.3))
    bag = lock([(-1.02, 0.02, -0.12), (-1.04, 0.26, -0.12), (-1.0, 0.50, -0.10), (-1.0, 0.62, -0.10)], [0.21, 0.25, 0.16, 0.12], n=9)
    m.add(bag, STRAW, None, 0.022, 340, tone=flat(0.82))
    m.add(U(*[box((-1.0 + dx, 0.70, -0.10 + dz), (0.09, 0.07, 0.008), 0.003, (0, 60 * i, 14 * i - 14)) for i, (dx, dz) in enumerate(((-0.04, 0.0), (0.05, 0.05), (0.02, -0.06)))]), WHITE_, None, 0.012, 160)
    m.add(U(rev((1.0, 1.10, -0.02), [(0, 0.03), (0.10, 0.0), (0.075, 0.06), (0.045, 0.16), (0, 0.18)], 0.004), tor((1.0, 1.30, -0.02), 0.025, 0.007, "z"), cap((0.92, 1.36, -0.02), (1.02, 1.36, -0.02), 0.011)), BRASS_, None, 0.012, 260)
    done(m, 0.4)


def wk_clerk():
    """A skittle. Cast iron, bowler hat, ledger under the arm, and nothing at all behind the eyes."""
    m = Place("wk_clerk")
    m.add(rev((0, 0, 0), [(0, 0), (0.20, 0), (0.235, 0.05), (0.250, 0.26), (0.225, 0.46), (0.150, 0.66), (0.105, 0.74), (0.105, 0.78), (0, 0.80)], 0.004), RED, None, 0.018, 700)
    m.add(ell((0, 0.90, 0), (0.158, 0.165, 0.158)), CORAL, None, 0.016, 420, tone=flat(1.0))
    m.add(U(tor((0, 0.98, 0), 0.165, 0.022), rev((0, 0.97, 0), [(0, 0), (0.160, 0), (0.155, 0.10), (0.105, 0.165), (0, 0.18)], 0.004)), INK, None, 0.014, 520, tone=flat(2.2))
    m.add(U(*[cyl((s * 0.060, 0.905, -0.150), 0.034, 0.010, 0.003, "z") for s in (-1, 1)], box((0, 0.845, -0.160), (0.045, 0.008, 0.012), 0.003), *[ell((0, 0.30 + 0.12 * k, -0.245 + 0.018 * k * k * 0.5), 0.017) for k in range(3)]), INK, None, 0.008, 420)
    m.add(both(rev((0, 0.655, 0), [(0.10, 0.0), (0.160, 0.0), (0.128, 0.09), (0.10, 0.09)], 0.004), below(0.76)), WHITE_, None, 0.011, 360)
    m.add(U(ext((0, 0.60, -0.180), [(-0.055, 0.045), (0.055, 0.045), (0.0, 0.0)], 0.010, 0.003), ext((0, 0.58, -0.185), [(-0.03, 0.03), (0.03, 0.03), (0.045, -0.12), (0, -0.17), (-0.045, -0.12)], 0.008, 0.003, rot=(-9, 0, 0))), BRASS_, None, 0.009, 220)
    m.add(box((0.225, 0.42, -0.02), (0.035, 0.12, 0.09), 0.008, (0, 0, -8)), PAINT, None, 0.012, 140, tone=flat(1.2))
    done(m, 0.25)


def wk_globe():
    """The Professor's globe, the Professor's desk, and the Professor's other glasses, which are on the globe."""
    m = Place("wk_globe")
    G = (-0.95, 1.12, 0.10)
    ball = ell(G, 0.68)
    lands = [(-1.45, 1.35, -0.40, 0.30), (-0.70, 1.55, -0.38, 0.26), (-0.55, 0.95, -0.42, 0.24), (-1.10, 0.85, -0.52, 0.22), (-0.95, 1.72, 0.1, 0.24), (-0.32, 1.25, 0.2, 0.30), (-1.55, 0.95, 0.25, 0.28), (-0.9, 1.2, 0.76, 0.34)]
    blob = U(*[ell((x, y, z), r) for x, y, z, r in lands], k=0.08).plus(lambda p: 0.035 * np.sin(p[:, 0] * 19) * np.sin(p[:, 1] * 17 + p[:, 2] * 13))
    m.add(ball, PAINT, None, 0.028, 1000, tone=flat(1.15))
    m.add(both(ell(G, 0.692), blob, 0.004), STRAW, None, 0.018, 1500, tone=flat(0.95))
    m.add(U(tor(G, 0.78, 0.026, "z", rot=(0, 0, 0)), tor(G, 0.80, 0.030, "y"), *[ell((G[0] + math.sin(0.4) * s * 0.74, G[1] + math.cos(0.4) * s * 0.74, G[2]), 0.045) for s in (-1, 1)]), BRASS_, None, 0.018, 1000)
    legs = [lock([(G[0] + math.cos(a) * 0.80, 1.10, G[2] + math.sin(a) * 0.80), (G[0] + math.cos(a) * 0.70, 0.70, G[2] + math.sin(a) * 0.70), (G[0] + math.cos(a) * 0.30, 0.34, G[2] + math.sin(a) * 0.30), (G[0] + math.cos(a) * 0.62, 0.0, G[2] + math.sin(a) * 0.62)], [0.040, 0.055, 0.055, 0.045], n=12) for a in np.linspace(0.6, 0.6 + math.tau, 5)[:-1]]
    m.add(U(*legs, cyl((G[0], 0.32, G[2]), 0.20, 0.035, 0.012)), DWOOD, None, 0.022, 1000, tone=flat(1.2))
    # The glasses.
    m.add(U(*[tor((G[0] + s * 0.105 - 0.05, G[1] + 0.12, G[2] - 0.70), 0.075, 0.010, "z") for s in (-1, 1)], cap((G[0] - 0.08, G[1] + 0.13, G[2] - 0.71), (G[0] - 0.02, G[1] + 0.13, G[2] - 0.71), 0.008)), IRON, None, 0.008, 420)
    top = [box((0.95, 0.80, 0.0), (0.82, 0.030, 0.46), 0.014)] + [box((0.95 + s * 0.62, 0.40, 0), (0.17, 0.39, 0.40), 0.014) for s in (-1, 1)] + [box((0.95, 0.56, 0.38), (0.46, 0.22, 0.014), 0.005)]
    m.add(grain(U(*top), 0.003, 15.0, 0), WOOD, None, 0.024, 700, tone=clumps(top, 0.05, 1, 0.92))
    m.add(U(*[box((0.95 + s * 0.62, 0.20 + 0.22 * k, -0.41), (0.135, 0.085, 0.012), 0.006) for s in (-1, 1) for k in range(3)]), WOOD, None, 0.014, 420, tone=flat(1.12))
    m.add(U(*[ell((0.95 + s * 0.62, 0.20 + 0.22 * k, -0.435), 0.017) for s in (-1, 1) for k in range(3)], cyl((1.52, 0.86, 0.22), 0.075, 0.03, 0.01), cap((1.52, 0.88, 0.22), (1.52, 1.16, 0.22), 0.014)), BRASS_, None, 0.010, 420)
    m.add(both(ell((1.52, 1.22, 0.20), (0.17, 0.13, 0.17)).shell(0.010), below(1.26)), MOSS, None, 0.014, 300, tone=flat(1.1))
    books, cols = [], []
    y = 0.835
    for k, (w, d, h, c) in enumerate(((0.20, 0.15, 0.040, RED), (0.18, 0.14, 0.030, PAINT), (0.19, 0.13, 0.045, STRAW), (0.15, 0.12, 0.028, RED), (0.16, 0.13, 0.036, PAINT))):
        y += h
        cols.append((c, box((0.42, y, 0.10), (w, h, d), 0.008, (0, 13 * (k % 3) - 11, 0))))
        books.append(box((0.415, y, 0.09), (w - 0.012, h - 0.009, d + 0.001), 0.003, (0, 13 * (k % 3) - 11, 0)))
        y += h
    for c in (RED, PAINT, STRAW):
        m.add(U(*[f for k, f in cols if k == c]), c, None, 0.013, 300, tone=flat(0.95))
    page = U(box((0.98 - 0.13, 0.848, -0.12), (0.125, 0.016, 0.17), 0.006, (0, 0, 4)), box((0.98 + 0.13, 0.848, -0.12), (0.125, 0.016, 0.17), 0.006, (0, 0, -4)))
    m.add(U(page, box((1.30, 0.836, 0.04), (0.12, 0.004, 0.16), 0.002, (0, 24, 0))), WHITE_, None, 0.012, 260)
    m.add(U(*[box((0.98 + s * 0.13, 0.867, -0.24 + 0.030 * k), (0.085, 0.002, 0.004), 0.001) for s in (-1, 1) for k in range(8)]), INK, None, 0.0065, 240)
    done(m, 0.5)


def wk_swing():
    """Five metres of frame. It's bolted down. It was bolted down after the first one."""
    m = Place("wk_swing")
    w, H = [], 5.5
    for s in (-1, 1):
        w += [post((s * 1.75, -0.1, -1.85), (s * 1.42, H, 0.0), 0.130, 0.095, s), post((s * 1.75, -0.1, 1.85), (s * 1.42, H, 0.0), 0.130, 0.095, s + 2), cap((s * 1.68, 1.55, -1.30), (s * 1.68, 1.55, 1.30), 0.062), cap((s * 1.58, 3.30, -0.72), (s * 1.58, 3.30, 0.72), 0.052)]
        w += [box((s * 1.76, 0.06, 0), (0.15, 0.10, 2.25), 0.03)]
    w += [cap((-1.85, H + 0.02, 0), (1.85, H + 0.02, 0), 0.120)]
    m.add(U(*w), WOOD, None, 0.050, 2600, tone=clumps(w, 0.12, 3, 1.0))
    m.add(U(*[cyl((s * 0.46, H + 0.02, 0), 0.165, 0.055, 0.015, "x") for s in (-1, 1)], *[cyl((s * 1.42, H + 0.02, 0), 0.160, 0.075, 0.015, "x") for s in (-1, 1)], *[ell((s * 1.76, 0.18, z), 0.050) for s in (-1, 1) for z in (-1.9, -0.8, 0.8, 1.9)]), IRON, None, 0.026, 900)
    lash = [tor((s * 1.44, H - 0.20 - 0.055 * k, 0), 0.165, 0.024, "y") for s in (-1, 1) for k in range(4)]
    m.add(U(*lash), STRAW, None, 0.024, 900)
    fl = [ext((s * 1.42, H + 0.40, 0), [(0, -0.26), (0, 0.26), (0.62 * s, 0.0)], 0.012, 0.004) for s in (-1, 1)] + [cap((s * 1.42, H + 0.02, 0), (s * 1.42, H + 0.72, 0), 0.020) for s in (-1, 1)]
    m.add(U(*fl), RED, None, 0.024, 300)
    done(m, 0.8)


def wk_swingseat():
    """Hangs from 0, four and a half metres of iron bar. Rope would have been kinder."""
    m = Long("wk_swingseat")
    L = 4.6
    m.add(U(*[cap((s * 0.46, 0, 0), (s * 0.40, -L, 0), 0.030) for s in (-1, 1)], cap((-0.42, -L + 0.0, 0), (0.42, -L, 0), 0.030), *[tor((s * 0.46, 0, 0), 0.085, 0.024, "x") for s in (-1, 1)], cap((-0.42, -L + 0.95, 0.0), (0.42, -L + 0.95, 0.0), 0.020)), IRON, None, 0.024, 900)
    m.add(grain(U(box((0, -L + 0.03, 0), (0.44, 0.030, 0.20), 0.014)), 0.003, 20.0, 0), WOOD, None, 0.018, 260)
    m.add(ell((0, -L + 0.085, 0), (0.34, 0.040, 0.17)), RED, None, 0.018, 200)
    done(m, 0.3)


def wk_mast():
    """Ten metres of tower, a bit of a floor, and a great many insulators, though nobody's said from what."""
    m = Long("wk_mast")
    H, w = 9.6, []
    r0, r1 = 1.30, 0.62
    for sx in (-1, 1):
        for sz in (-1, 1):
            w.append(post((sx * r0, -0.4, sz * r0), (sx * r1, H, sz * r1), 0.135, 0.090, sx * 2 + sz))
    ys = (0.4, 2.7, 5.0, 7.2, 9.0)
    rr = [r0 + (r1 - r0) * (y + 0.4) / (H + 0.4) for y in ys]
    for y, r in zip(ys, rr):
        w += [cap((-r, y, s * r), (r, y, s * r), 0.055) for s in (-1, 1)] + [cap((s * r, y, -r), (s * r, y, r), 0.055) for s in (-1, 1)]
    for k in range(4):
        a, b, ra, rb = ys[k], ys[k + 1], rr[k], rr[k + 1]
        d = 1 if k % 2 else -1
        w += [cap((-d * ra, a, s * ra), (d * rb, b, s * rb), 0.038) for s in (-1, 1)] + [cap((s * ra, a, -d * ra), (s * rb, b, d * rb), 0.038) for s in (-1, 1)]
    w += [post((0, H - 0.5, 0), (0, H + 3.0, 0), 0.10, 0.075, 1), cap((-1.35, H + 2.45, 0), (1.35, H + 2.45, 0), 0.070), cap((0, H + 2.45, -1.35), (0, H + 2.45, 1.35), 0.070)]
    m.add(U(*w), WOOD, None, 0.060, 4200, tone=clumps(w, 0.12, 5, 1.0))
    fl = planks(-1.25, 1.25, 9, H, -1.25, 1.25, 0.08, 7)
    m.add(grain(U(*fl), 0.004, 12.0, 2), DWOOD, None, 0.036, 800, tone=clumps(fl, 0.1, 3, 1.3))
    pots = [rev((x, H + 2.50, z), [(0, 0), (0.055, 0), (0.085, 0.04), (0.055, 0.075), (0.085, 0.11), (0.050, 0.15), (0, 0.17)], 0.004) for x, z in ((-1.25, 0), (-0.7, 0), (0.7, 0), (1.25, 0), (0, -1.25), (0, -0.7), (0, 0.7), (0, 1.25))]
    m.add(U(*pots), WHITE_, None, 0.018, 1000)
    lad = [cap((s * 0.24, 0, -r0 - 0.28), (s * 0.24, H + 0.9, -r1 - 0.20), 0.040) for s in (-1, 1)] + [cap((-0.24, y, -r0 - 0.28 + (r0 - r1 + 0.08) * y / (H + 0.9)), (0.24, y, -r0 - 0.28 + (r0 - r1 + 0.08) * y / (H + 0.9)), 0.028) for y in np.arange(0.35, H + 0.7, 0.42)]
    m.add(U(*lad), WOOD, None, 0.030, 1400, tone=flat(1.12))
    m.add(ell((0, H + 3.16, 0), (0.13, 0.16, 0.13)), GLOW, None, 0.026, 160, tone=flat(1.0))
    done(m, 1.0)


def wk_chair():
    """Hangs off a wire at 0. A wheel, four bits of string, half a barrel."""
    m = Place("wk_chair")
    m.add(U(*[both(cyl((0, 0.03, z), 0.12, 0.030, 0.006, "x"), F(lambda p, z=z: -tor((0, 0.03, z), 0.125, 0.022, "x")(p))) for z in (-0.20, 0.20)]), BRASS_, None, 0.012, 560)
    m.add(U(box((0.055, -0.02, 0), (0.010, 0.10, 0.30), 0.006), box((-0.055, -0.02, 0), (0.010, 0.10, 0.30), 0.006), *[cap((-0.065, 0.03, z), (0.065, 0.03, z), 0.018) for z in (-0.20, 0.20)], cap((0, -0.10, 0), (0, -0.30, 0), 0.022), tor((0, -0.36, 0), 0.06, 0.018, "z")), IRON, None, 0.012, 560)
    m.add(U(*[cap((0, -0.38, 0), (sx * 0.40, -1.62, sz * 0.36), 0.014) for sx in (-1, 1) for sz in (-1, 1)]), STRAW, None, 0.014, 420)
    tub = both(rev((0, -2.18, 0), [(0, 0), (0.40, 0), (0.50, 0.28), (0.49, 0.58), (0.44, 0.58), (0.45, 0.28), (0.36, 0.05), (0, 0.05)], 0.006), F(lambda p: -box((0, -1.62, -0.45), (0.27, 0.20, 0.30), 0.04)(p)))
    m.add(tub.plus(lambda p: 0.010 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 8.0)) ** 8), WOOD, None, 0.018, 1300, tone=lambda p: 0.95 + 0.10 * np.sin(np.floor(np.arctan2(p[:, 0], p[:, 2]) * 2.546) * 5.0))
    m.add(U(tor((0, -2.02, 0), 0.462, 0.016), tor((0, -1.86, 0), 0.502, 0.016)), IRON, None, 0.012, 420)
    m.add(ell((0, -2.08, 0), (0.30, 0.055, 0.30)), RED, None, 0.018, 200)
    done(m, 0.3)


def wk_bath():
    """A round bath with a step, a spout, and somewhere to put a towel. The spout's a toad. He's enjoying it."""
    m = Place("wk_bath")
    R = 2.45
    ring = []
    for y, seed, off in ((0.20, 1, 0.0), (0.56, 2, 0.13)):
        n = 22
        for i in range(n):
            a = math.tau * (i + 0.5) / n + off
            ring.append(rock_((math.sin(a) * R, y, math.cos(a) * R), (R * math.pi / n * 0.96, 0.19, 0.24), seed * 50 + i, 0.05, (0, math.degrees(a), 0)))
    m.add(U(*ring), STONE, None, 0.044, 3600, tone=clumps(ring, 0.14, 3, 1.0), crease=34)
    cope = both(rev((0, 0.76, 0), [(R - 0.31, 0), (R + 0.33, 0), (R + 0.33, 0.075), (R - 0.31, 0.075)], 0.02), F(lambda p: 1e-9 - 1.0 + 0 * p[:, 0])).plus(lambda p: 0.020 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 8.0)) ** 24)
    m.add(cope, STONE, None, 0.036, 1500, tone=lambda p: 1.22 + 0.06 * np.sin(np.floor(np.arctan2(p[:, 0], p[:, 2]) * 2.546) * 7.0))
    m.add(cyl((0, 0.10, 0), R - 0.15, 0.10, 0.02), DSTONE, None, 0.060, 420, tone=flat(1.0))
    st = [rock_((x, 0.16 + 0.18 * k, -R - 0.62 + 0.30 * k), (0.42, 0.19, 0.24), 200 + 10 * k + i, 0.04) for k in range(2) for i, x in enumerate((-0.42, 0.42))]
    m.add(U(*st), STONE, None, 0.036, 520, tone=clumps(st, 0.1, 2, 1.08), crease=34)
    # The toad.
    T = np.array((0, 1.10, R - 0.02))
    body = U(ell(T + (0, 0.14, 0.05), (0.42, 0.34, 0.40)), ell(T + (0, 0.36, -0.20), (0.33, 0.22, 0.27)), *[ell(T + (s * 0.20, 0.56, -0.22), (0.105, 0.105, 0.105)) for s in (-1, 1)], *[lock([tuple(T + (s * 0.33, 0.10, 0.0)), tuple(T + (s * 0.46, -0.06, -0.18)), tuple(T + (s * 0.36, -0.24, -0.36))], [0.11, 0.085, 0.07], n=8) for s in (-1, 1)], k=0.07)
    lips = cyl(tuple(T + (0, 0.30, -0.42)), 0.105, 0.09, 0.02, "z")
    m.add(cut(U(body, lips, k=0.05), cyl(tuple(T + (0, 0.30, -0.50)), 0.070, 0.14, 0.0, "z"), 0.01).plus(lambda p: 0.006 * np.sin(p[:, 0] * 31) * np.sin(p[:, 1] * 29) * np.sin(p[:, 2] * 27)), MOSS, None, 0.026, 2200, tone=flat(1.0))
    m.add(U(*[both(ell(tuple(T + (s * 0.20, 0.58, -0.25)), 0.098), F(lambda p: p[:, 2] - (T[2] - 0.27)), 0.0) for s in (-1, 1)]), BRASS_, None, 0.014, 340)
    m.add(U(*[box(tuple(T + (s * 0.20, 0.575, -0.345)), (0.060, 0.012, 0.014), 0.005) for s in (-1, 1)]), INK, None, 0.008, 140)
    # The rail.
    rl = [post((-R - 0.75, 0, -0.75), (-R - 0.75, 1.30, -0.75), 0.05, 0.04, 1), post((-R - 0.75, 0, 0.75), (-R - 0.75, 1.30, 0.75), 0.05, 0.04, 2), cap((-R - 0.75, 1.26, -0.85), (-R - 0.75, 1.26, 0.85), 0.032)]
    m.add(U(*rl), DWOOD, None, 0.024, 420, tone=flat(1.2))
    for c, z in ((RED, -0.38), (WHITE_, 0.30)):
        m.add(U(box((-R - 0.71, 0.92, z), (0.014, 0.36, 0.26), 0.008), box((-R - 0.80, 1.02, z), (0.014, 0.25, 0.26), 0.008), box((-R - 0.755, 1.285, z), (0.056, 0.014, 0.26), 0.010)).plus(lambda p: 0.010 * np.sin(p[:, 2] * 24)), c, None, 0.018, 420)
    done(m, 0.6)


def wk_raft():
    """Somewhere for the other team to stand."""
    m = Place("wk_raft")
    fl = planks(-1.7, 1.7, 10, 0.42, -2.3, 2.3, 0.10, 21)
    m.add(grain(U(*fl), 0.005, 11.0, 2), WOOD, None, 0.040, 1500, tone=clumps(fl, 0.14, 1, 1.0))
    bl = [rev((x, 0.10, z), [(0, -0.72), (0.25, -0.72), (0.31, -0.35), (0.33, 0), (0.31, 0.35), (0.25, 0.72), (0, 0.72)], 0.01, (90, 0, 0)) for x in (-1.25, 0.0, 1.25) for z in (-1.35, 1.35)]
    m.add(U(*bl), DWOOD, None, 0.036, 1400, tone=clumps(bl, 0.12, 2, 1.25))
    m.add(U(*[tor((x, 0.10, z + d), 0.325, 0.020, "z") for x in (-1.25, 0.0, 1.25) for z in (-1.35, 1.35) for d in (-0.33, 0.33)]), IRON, None, 0.022, 1400)
    b = [cap((-1.75, 0.34, z), (1.75, 0.34, z), 0.065) for z in (-2.0, -0.7, 0.7, 2.0)]
    m.add(U(*b), DWOOD, None, 0.030, 520)
    done(m, 0.5)


def wk_punt():
    """A market stall that isn't on anything you could be asked to pay ground rent for."""
    m = Place("wk_punt")
    hull = both(ell((0, 0.55, 0), (1.12, 0.95, 3.0)), below(0.42))
    inside = both(ell((0, 0.60, 0), (0.98, 0.72, 2.78)), above(0.10))
    m.add(cut(hull, inside, 0.02), DWOOD, None, 0.040, 1800, tone=flat(1.15))
    m.add(cut(both(ell((0, 0.55, 0), (1.17, 0.95, 3.06)), band(0.36, 0.45)), ell((0, 0.55, 0), (1.03, 0.9, 2.86))), PAINT, None, 0.026, 900)
    fl = planks(-0.92, 0.92, 7, 0.16, -2.2, 2.2, 0.04, 8)
    m.add(U(*fl), WOOD, None, 0.030, 700, tone=clumps(fl, 0.12, 3, 0.95))
    # Two hoops and a cloth over them.
    hoops = [lock([(-0.98, 0.40, z), (-0.98, 1.30, z), (-0.62, 1.95, z), (0, 2.18, z), (0.62, 1.95, z), (0.98, 1.30, z), (0.98, 0.40, z)], [0.034, 0.034], n=26) for z in (0.10, 2.0)]
    m.add(U(*hoops), WOOD, None, 0.024, 900)

    def tilt(p):
        a = np.hypot(p[:, 0] / 1.06, np.maximum(p[:, 1] - 1.22, 0) / 1.03)
        d = np.abs(a - 1.0) - 0.026
        return np.maximum(np.maximum(d, np.abs(p[:, 2] - 1.05) - 1.10), 1.05 - p[:, 1])
    m.add(F(tilt).plus(lambda p: 0.008 * np.sin(p[:, 2] * 9.0) * np.cos(p[:, 0] * 2.0)), RED, None, 0.030, 1500, tone=lambda p: np.where(np.floor((p[:, 2] + 0.05) / 0.275) % 2 == 0, 1.0, 1.55))
    # The counter goes along the side you come up to.
    ct = [box((-0.80, 0.80, 0.2), (0.24, 0.026, 1.45), 0.010), *[box((-0.80, 0.46, z), (0.20, 0.32, 0.028), 0.008) for z in (-1.15, 0.2, 1.55)]]
    m.add(grain(U(*ct), 0.003, 14.0, 2), WOOD, None, 0.024, 520, tone=flat(1.12))
    m.add(U(*[cap((0, 2.14, z), (0, 1.90, z), 0.010) for z in (0.4, 1.7)], *[tor((0, 1.88, z), 0.050, 0.010, "y") for z in (0.4, 1.7)], *[tor((0, 1.62, z), 0.055, 0.012, "y") for z in (0.4, 1.7)]), IRON, None, 0.010, 520)
    m.add(U(*[ell((0, 1.75, z), (0.10, 0.125, 0.10)) for z in (0.4, 1.7)], ell((0, 1.36, -2.62), (0.12, 0.15, 0.12))), GLOW, None, 0.018, 420, tone=flat(1.0))
    m.add(U(cap((0, 0.42, -2.70), (0, 1.62, -2.70), 0.030), cap((0, 1.60, -2.72), (0, 1.60, -2.58), 0.018)), DWOOD, None, 0.018, 220)
    done(m, 0.5)


def wk_scope():
    """The Long Look. It's as long as a boat, it took six people to carry, and one of them was looking through it."""
    m = Place("wk_scope")
    A, tilt_ = np.array((0, 2.25, 0)), 11.0
    r = (tilt_, 0, 0)

    def P(z, y=0.0, x=0.0):
        return tuple(A + turn((x, y, z), r))
    tube = [rev(P(-1.55), [(0, -1.35), (0.36, -1.35), (0.36, 1.35), (0, 1.35)], 0.01, (90 + tilt_, 0, 0)), rev(P(0.95), [(0, -1.15), (0.275, -1.15), (0.275, 1.15), (0, 1.15)], 0.01, (90 + tilt_, 0, 0)), rev(P(2.55), [(0, -0.50), (0.19, -0.50), (0.19, 0.50), (0, 0.50)], 0.01, (90 + tilt_, 0, 0))]
    hole = rev(P(-2.86), [(0, -0.20), (0.30, -0.20), (0.30, 0.20), (0, 0.20)], 0.0, (90 + tilt_, 0, 0))
    m.add(cut(U(*tube), hole, 0.0), BRASS_, None, 0.034, 2400, tone=tone(0.92, 1.08, 1.6, 2.8))
    m.add(U(*[tor(P(z), R, 0.040, "z", rot=r) for z, R in ((-2.88, 0.37), (-1.55, 0.37), (-0.22, 0.37), (0.95, 0.285), (2.08, 0.285), (3.04, 0.20))]), WOOD, None, 0.024, 1500, tone=flat(0.80))
    m.add(rev(P(-2.74), [(0, -0.02), (0.31, -0.02), (0.31, 0.02), (0, 0.02)], 0.004, (90 + tilt_, 0, 0)), PAINT, None, 0.022, 260, tone=flat(1.7))
    m.add(U(rev(P(3.20), [(0, -0.12), (0.10, -0.12), (0.15, 0.10), (0.10, 0.12), (0, 0.06)], 0.01, (90 + tilt_, 0, 0))), INK, None, 0.018, 260, tone=flat(1.6))
    leg = [post((math.sin(a) * 1.05, -0.1, math.cos(a) * 1.05), (math.sin(a) * 0.20, 1.72, math.cos(a) * 0.20), 0.095, 0.070, i) for i, a in enumerate((0.0, 2.2, 4.08))] + [cyl((0, 1.74, 0), 0.30, 0.09, 0.03)] + [cap((math.sin(a) * 0.72, 0.62, math.cos(a) * 0.72), (math.sin(b) * 0.72, 0.62, math.cos(b) * 0.72), 0.036) for a, b in ((0.0, 2.2), (2.2, 4.08), (4.08, 6.283))]
    m.add(U(*leg), DWOOD, None, 0.032, 1100, tone=clumps(leg, 0.08, 2, 1.25))
    m.add(U(*[box((s * 0.42, 2.04, 0), (0.045, 0.30, 0.10), 0.02) for s in (-1, 1)], box((0, 1.86, 0), (0.44, 0.045, 0.14), 0.02), cap((-0.52, 2.25, 0), (0.52, 2.25, 0), 0.050), *[tor((s * 0.56, 2.25, 0), 0.12, 0.022, "x") for s in (-1, 1)]), IRON, None, 0.022, 900)
    stool = [cyl((0, 0.98, 3.05), 0.26, 0.04, 0.02), post((0, 0, 3.05), (0, 0.96, 3.05), 0.06, 0.05, 1), cyl((0, 0.04, 3.05), 0.30, 0.05, 0.02), tor((0, 0.42, 3.05), 0.20, 0.022)]
    m.add(U(*stool), WOOD, None, 0.024, 620)
    small = [rev(P(1.0, 0.42), [(0, -0.42), (0.055, -0.42), (0.055, 0.42), (0, 0.42)], 0.004, (90 + tilt_, 0, 0)), *[cap(P(z, 0.24), P(z, 0.42), 0.020) for z in (0.72, 1.28)]]
    m.add(U(*small), BRASS_, None, 0.016, 420)
    done(m, 0.6)


def wk_crane():
    """A post, a jib, and a box to stand on while you waste your money. The claw's separate."""
    m = Place("wk_crane")
    w = [post((0, -0.2, 0.3), (0, 4.9, 0.3), 0.20, 0.15, 1), post((0, 4.35, 0.75), (0, 5.10, -5.3), 0.125, 0.090, 2), cap((0, 2.6, 0.2), (0, 4.75, -2.3), 0.075)] + [cap((s * 0.9, 0.02, 0.3), (0, 1.3, 0.3), 0.075) for s in (-1, 1)] + [cap((0, 0.02, 1.25), (0, 1.3, 0.35), 0.075)]
    m.add(U(*w), WOOD, None, 0.044, 1900, tone=clumps(w, 0.12, 3, 1.0))
    m.add(U(tor((0, 2.6, 0.3), 0.20, 0.035), tor((0, 4.55, 0.3), 0.185, 0.035), *[cyl((0, 4.98 + 0.035 * k, -5.0 + 0.0 * k), 0.16, 0.045, 0.01, "x") for k in (0,)], cap((-0.13, 5.0, -5.0), (0.13, 5.0, -5.0), 0.035), cyl((0, 1.55, 0.75), 0.24, 0.20, 0.02, "x"), cap((-0.42, 1.55, 0.75), (0.42, 1.55, 0.75), 0.032), cap((0.42, 1.55, 0.75), (0.42, 1.20, 0.75), 0.026), cap((0.42, 1.20, 0.75), (0.60, 1.20, 0.75), 0.026)), IRON, None, 0.026, 1300)
    m.add(U(*[tor((0.02 * k - 0.12, 1.55, 0.75), 0.255, 0.022, "x") for k in (0, 2, 4, 6, 8, 10, 12)], cap((0, 1.80, 0.72), (0, 5.10, 0.32), 0.018), cap((0, 5.12, 0.32), (0, 5.17, -5.0), 0.018)), STRAW, None, 0.020, 1300)
    bx = [box((0.95, 0.42, 0.62), (0.34, 0.42, 0.30), 0.03), *[cap((0.80 + 0.26 * k, 0.84, 0.52), (0.78 + 0.28 * k, 1.12, 0.40), 0.020) for k in range(2)]]
    m.add(U(*bx), DWOOD, None, 0.028, 520, tone=flat(1.3))
    m.add(U(*[ell((0.78 + 0.28 * k, 1.15, 0.39), 0.045) for k in range(2)]), RED, None, 0.016, 180)
    m.add(U(box((0.95, 0.50, 0.305), (0.24, 0.15, 0.012), 0.004)), WHITE_, None, 0.014, 100)
    done(m, 0.6)


def wk_claw():
    """Three fingers and no conscience."""
    m = Place("wk_claw")
    m.add(U(rev((0, -0.40, 0), [(0, 0), (0.17, 0.02), (0.22, 0.14), (0.15, 0.30), (0.05, 0.38), (0, 0.38)], 0.006), cap((0, -0.05, 0), (0, 0.02, 0), 0.028), tor((0, 0.06, 0), 0.055, 0.016, "z")), BRASS_, None, 0.018, 620)
    fs = []
    for i in range(3):
        a = math.tau * i / 3
        s, c = math.sin(a), math.cos(a)
        fs += [lock([(s * 0.14, -0.30, c * 0.14), (s * 0.46, -0.44, c * 0.46), (s * 0.52, -0.78, c * 0.52), (s * 0.30, -1.06, c * 0.30), (s * 0.10, -1.14, c * 0.10)], [0.045, 0.048, 0.044, 0.036, 0.014], n=16), ell((s * 0.47, -0.46, c * 0.47), 0.066)]
    m.add(U(*fs), IRON, None, 0.018, 1500, tone=flat(1.25))
    done(m, 0.3)


def wk_rostrum():
    """Where the Speaker stands. The Speaker's had a go at the corner of it."""
    m = Place("wk_rostrum")
    st = [rock_((x, 0.13, z), (0.52, 0.17, 0.42), 70 + i, 0.05) for i, (x, z) in enumerate((x, z) for x in (-0.5, 0.5) for z in (-0.42, 0.42))]
    m.add(U(*st), STONE, None, 0.034, 620, tone=clumps(st, 0.1, 2, 1.0), crease=34)
    bx = [box((0, 0.78, -0.42), (0.56, 0.48, 0.045), 0.014), *[box((s * 0.56, 0.70, -0.10), (0.040, 0.40, 0.30), 0.014) for s in (-1, 1)], box((0, 1.29, -0.42), (0.64, 0.035, 0.12), 0.014), *[box((s * 0.28, 0.76, -0.475), (0.20, 0.32, 0.016), 0.012) for s in (-1, 1)]]
    bite = U(*[ell((0.64 - 0.05 * k, 1.33, -0.52 + 0.07 * k), 0.075) for k in range(3)])
    m.add(cut(grain(U(*bx), 0.003, 15.0, 1), bite, 0.01), WOOD, None, 0.022, 1300, tone=clumps(bx, 0.08, 4, 0.95))
    m.add(U(rev((-0.42, 1.33, -0.42), [(0, 0.03), (0.095, 0.0), (0.075, 0.05), (0.045, 0.14), (0, 0.155)], 0.004), cap((-0.42, 1.48, -0.42), (-0.42, 1.58, -0.42), 0.016), *[ell((s * 0.28, 0.76, -0.50), (0.09, 0.09, 0.02)) for s in (-1, 1)]), BRASS_, None, 0.013, 420)
    m.add(U(box((0.05, 1.335, -0.42), (0.16, 0.010, 0.10), 0.004, (0, 8, 0))), WHITE_, None, 0.013, 100)
    ps = [post((s * 0.95, 0, 0.55), (s * 0.95, 2.9, 0.55), 0.055, 0.045, s) for s in (-1, 1)] + [cap((-1.02, 2.80, 0.55), (1.02, 2.80, 0.55), 0.036)]
    m.add(U(*ps), DWOOD, None, 0.026, 520, tone=flat(1.2))
    m.add(box((0, 2.05, 0.55), (0.84, 0.70, 0.024), 0.008).warp(lambda p: p + np.stack([0 * p[:, 0], 0 * p[:, 0], 0.03 * np.sin(p[:, 0] * 7)], 1)), MOSS, None, 0.026, 620, tone=flat(1.0))
    # A goat's head, sort of, on the banner.
    hd = U(ell((0, 1.98, 0.525), (0.17, 0.26, 0.045)), *[ell((s * 0.21, 2.10, 0.525), (0.11, 0.045, 0.040), (0, 0, -s * 18)) for s in (-1, 1)], *[lock([(s * 0.08, 2.20, 0.525), (s * 0.20, 2.42, 0.525), (s * 0.38, 2.44, 0.525)], [0.040, 0.014], n=9) for s in (-1, 1)], ell((0, 1.72, 0.525), (0.05, 0.10, 0.035)))
    m.add(hd, WHITE_, None, 0.016, 620)
    done(m, 0.5)


def wk_pew():
    """A bench for three goats, or one goat who's thought about it."""
    m = Place("wk_pew")
    b = [box((0, 0.40, z), (1.45, 0.035, 0.115), 0.012) for z in (-0.13, 0.13)] + [box((0, 0.84, 0.32), (1.45, 0.13, 0.026), 0.012, (-8, 0, 0))] + [box((s * 1.18, 0.20, 0.02), (0.055, 0.20, 0.22), 0.014) for s in (-1, 1)] + [box((s * 1.18, 0.60, 0.27), (0.045, 0.36, 0.035), 0.012, (-8, 0, 0)) for s in (-1, 1)]
    nib = U(*[ell((1.46, 0.90, 0.31 + 0.02 * k), 0.07) for k in range(2)], ell((-1.44, 0.42, -0.2), 0.07))
    m.add(cut(grain(U(*b), 0.003, 14.0, 0), nib, 0.01), WOOD, None, 0.024, 900, tone=clumps(b, 0.12, 6, 1.0))
    done(m, 0.4)


def wk_tray():
    """A tea tray. Property of Redsail Isles & Holdings, it says, underneath, going past."""
    m = Place("wk_tray")
    m.add(both(both(rev((0, 0, 0), [(0, 0.0), (0.46, 0.0), (0.56, 0.10), (0.54, 0.12), (0.45, 0.025), (0, 0.025)], 0.006, squash=(1.0, 1.42)), below(0.2)), above(-0.1)), RED, None, 0.018, 1000)
    m.add(U(tor((0, 0.115, 0), 0.552, 0.014, squash=(1.0, 1.42))), BRASS_, None, 0.012, 620)
    m.add(U(*[lock([(s * 0.52, 0.10, -0.16), (s * 0.63, 0.18, 0.0), (s * 0.52, 0.10, 0.16)], [0.016, 0.018, 0.016], n=10) for s in (-1, 1)]), BRASS_, None, 0.012, 300)
    done(m, 0.2)


def wk_audrey():
    """The fort's biggest gun, sat up on a sledge with a set of steps round the front. Inside there's a cushion."""
    m = Place("wk_audrey")
    A, t = np.array((0, 1.55, 0.2)), 34.0
    r = (t, 0, 0)

    def P(z, y=0.0, x=0.0):
        return tuple(A + turn((x, y, z), r))
    prof = [(0, -1.55), (0.42, -1.50), (0.70, -1.18), (0.78, -0.70), (0.74, 0.20), (0.64, 1.60), (0.60, 2.30), (0.70, 2.42), (0.72, 2.66), (0.50, 2.70), (0.47, 2.60), (0.46, 0.60), (0, 0.55)]
    gun = rev(P(0), prof, 0.01, (-90 + t, 0, 0))
    m.add(gun, IRON, None, 0.038, 3600, tone=flat(1.1))
    m.add(U(*[tor(P(-z), R, 0.045, "z", rot=r) for z, R in ((-1.10, 0.735), (-0.40, 0.780), (0.45, 0.735), (1.30, 0.675), (2.30, 0.635))], ell(P(1.68), 0.17), *[cyl(P(-0.15, 0, s * 0.86), 0.17, 0.17, 0.02, "x") for s in (-1, 1)]), BRASS_, None, 0.028, 2000)
    m.add(ell(P(-0.75), (0.42, 0.12, 0.42), r), RED, None, 0.028, 260)
    w = []
    for s in (-1, 1):
        w += [ext((s * 0.98, 0, 0), [(-1.85, 0.05), (1.75, 0.05), (1.75, 0.42), (0.85, 1.28), (-0.45, 1.62), (-0.85, 1.36), (-1.10, 0.62), (-1.85, 0.45)], 0.105, 0.03, "x")]
    w += [box((0, 0.24, z), (0.92, 0.12, 0.13), 0.03) for z in (-1.45, -0.4, 0.7, 1.55)]
    m.add(grain(U(*w), 0.005, 9.0, 2), WOOD, None, 0.044, 1700, tone=clumps(w, 0.1, 3, 0.92), crease=30)
    whl = [U(cyl((s * 1.20, 0.34, z), 0.34, 0.085, 0.02, "x")) for s in (-1, 1) for z in (-1.15, 1.10)]
    m.add(U(*whl), DWOOD, None, 0.030, 900, tone=flat(1.2))
    m.add(U(*[tor((s * 1.20, 0.34, z), 0.335, 0.030, "x") for s in (-1, 1) for z in (-1.15, 1.10)], *[cyl((s * 1.27, 0.34, z), 0.075, 0.06, 0.015, "x") for s in (-1, 1) for z in (-1.15, 1.10)], *[box((s * 1.0, 1.50, -0.12), (0.12, 0.030, 0.30), 0.012, (-14, 0, 0)) for s in (-1, 1)]), IRON, None, 0.026, 1500)
    # The steps.
    step = [box((0, 0.24 + 0.34 * k, -3.35 + 0.30 * k), (0.52, 0.030, 0.17), 0.010) for k in range(6)] + [box((s * 0.52, 0.95, -2.72), (0.030, 0.11, 1.28), 0.012, (-48.5, 0, 0)) for s in (-1, 1)] + [post((s * 0.46, 0, -1.95), (s * 0.46, 1.90, -1.90), 0.045, 0.04, s) for s in (-1, 1)]
    m.add(U(*step), WOOD, None, 0.028, 1100, tone=clumps(step, 0.12, 5, 1.15))
    m.add(U(box(P(-0.9, 0.80), (0.34, 0.012, 0.16), 0.006, r)), WHITE_, None, 0.018, 100)
    done(m, 0.7)


def tw_piano():
    """A grand, on a raft that isn't. The lid's up. It's always been up. Nobody's got the stick out."""
    m = Place("tw_piano")
    shape = [(-0.78, -0.62), (0.78, -0.62), (0.78, 0.30), (0.62, 0.62), (0.22, 0.80), (0.02, 1.22), (-0.30, 1.52), (-0.60, 1.50), (-0.78, 1.20)]
    rim = cut(ext((0, 0.86, 0), shape, 0.15, 0.02, "y"), ext((0, 0.92, 0), [(x * 0.93, z * 0.94 + 0.03) for x, z in shape], 0.14, 0.0, "y"), 0.0)
    m.add(U(rim, ext((0, 0.74, 0), shape, 0.025, 0.01, "y"), box((0, 0.80, -0.76), (0.78, 0.055, 0.17), 0.015), *[box((s * 0.74, 0.90, -0.74), (0.05, 0.07, 0.18), 0.02) for s in (-1, 1)]), INK, None, 0.022, 1900, tone=flat(2.6), crease=30)
    m.add(ext((0, 0.93, 0), [(x * 0.92, z * 0.93 + 0.03) for x, z in shape], 0.022, 0.0, "y"), BRASS_, None, 0.022, 420)
    m.add(U(*[cap((-0.66 + 0.105 * k, 0.945, -0.40), (-0.66 + 0.085 * k, 0.965, 1.25 - 0.10 * k), 0.010) for k in range(12)]), WHITE_, None, 0.010, 700)
    lid = ext((0, 0, 0), [(x + 0.78, z) for x, z in shape], 0.018, 0.008, "y").rot((0, 0, 52)).move((-0.80, 1.02, 0))
    m.add(U(lid, cap((0.34, 0.96, 0.10), (0.02, 1.98, 0.10), 0.014)), INK, None, 0.024, 900, tone=flat(2.9), crease=30)
    keys = [box((-0.68 + 0.0556 * (k + 0.5), 0.875, -0.78), (0.0255, 0.014, 0.135), 0.003) for k in range(24) if k not in (9, 17)]
    m.add(U(*keys), WHITE_, None, 0.012, 900)
    m.add(U(*[box((-0.68 + 0.0556 * (k + 1), 0.896, -0.735), (0.012, 0.014, 0.085), 0.003) for k in range(23) if k % 7 not in (2, 6)]), INK, None, 0.011, 560)
    legs = [rev((x, 0, z), [(0, 0.05), (0.055, 0.05), (0.045, 0.16), (0.085, 0.34), (0.060, 0.62), (0.095, 0.74), (0, 0.74)], 0.004) for x, z in ((-0.62, -0.55), (0.62, -0.55), (-0.32, 1.18))]
    m.add(U(*legs, *[cap((-0.08 + 0.08 * k, 0.12, -0.62), (-0.08 + 0.08 * k, 0.12, -0.80), 0.014) for k in range(3)], box((0, 0.42, -0.50), (0.12, 0.32, 0.03), 0.01)), INK, None, 0.018, 1000, tone=flat(2.6))
    m.add(U(*[ell((x, 0.045, z), 0.045) for x, z in ((-0.62, -0.55), (0.62, -0.55), (-0.32, 1.18))], box((0, 1.12, -0.50), (0.34, 0.13, 0.010), 0.005, (12, 0, 0))), BRASS_, None, 0.012, 420)
    m.add(U(box((-0.10, 1.13, -0.53), (0.11, 0.13, 0.011), 0.003, (12, 0, 3)), box((0.13, 1.13, -0.53), (0.11, 0.13, 0.011), 0.003, (12, 0, -3))), WHITE_, None, 0.011, 160)
    st = [cyl((0, 0.46, -1.32), 0.21, 0.035, 0.02), post((0, 0.0, -1.32), (0, 0.44, -1.32), 0.045, 0.035, 1), *[cap((0, 0.16, -1.32), (math.sin(a) * 0.22, 0.02, -1.32 + math.cos(a) * 0.22), 0.022) for a in (0.3, 2.4, 4.5)]]
    m.add(U(*st), DWOOD, None, 0.018, 420)
    m.add(cyl((0, 0.505, -1.32), 0.195, 0.025, 0.02), RED, None, 0.016, 200)
    done(m, 0.5)


def tw_barge():
    """The rent, on its way to somebody who doesn't need it. Three chests, a tarpaulin, and a ring at each end."""
    m = Place("tw_barge")
    hull = both(ext((0, 0.10, 0), [(-1.45, -2.75), (1.45, -2.75), (1.62, -2.1), (1.62, 2.1), (1.45, 2.75), (-1.45, 2.75), (-1.62, 2.1), (-1.62, -2.1)], 0.55, 0.06, "y"), above(-0.40))
    m.add(grain(cut(hull, box((0, 0.72, 0), (1.36, 0.42, 2.42), 0.03), 0.01), 0.005, 9.0, 2), DWOOD, None, 0.044, 1500, tone=flat(1.15), crease=30)
    m.add(U(*[box((s * 1.60, 0.50, 0), (0.045, 0.08, 2.20), 0.02) for s in (-1, 1)], *[box((0, 0.50, s * 2.72), (1.42, 0.08, 0.045), 0.02) for s in (-1, 1)]), RED, None, 0.028, 560)
    fl = planks(-1.34, 1.34, 8, 0.32, -2.38, 2.38, 0.05, 11)
    m.add(U(*fl), WOOD, None, 0.036, 700, tone=clumps(fl, 0.12, 3, 0.9))
    ch = []
    for x, z, a in ((-0.55, -1.35, 8), (0.62, -0.95, -14), (-0.25, 0.10, 4)):
        ch += [box((x, 0.62, z), (0.48, 0.27, 0.32), 0.03, (0, a, 0)), both(cyl((x, 0.88, z), 0.32, 0.48, 0.02, "x", rot=(0, a, 0)), above(0.87))]
    m.add(grain(U(*ch), 0.004, 12.0, 0), WOOD, None, 0.028, 1400, tone=clumps(ch, 0.1, 6, 1.05), crease=30)
    m.add(U(*[U(tor((x + 0.30 * d * math.cos(math.radians(a)), 0.86, z - 0.30 * d * math.sin(math.radians(a))), 0.335, 0.022, "x", rot=(0, a, 0)) & above(0.80), box((x, 0.80, z - 0.34), (0.07, 0.08, 0.02), 0.008, (0, a, 0))) for x, z, a in ((-0.55, -1.35, 8), (0.62, -0.95, -14), (-0.25, 0.10, 4)) for d in (-1, 1)]), BRASS_, None, 0.018, 900)
    sk = [lock([(x, 0.36, z), (x, 0.62, z), (x + 0.03, 0.86, z), (x + 0.03, 0.96, z)], [0.25, 0.28, 0.15, 0.09], n=9) for x, z in ((0.75, 0.55), (0.30, 1.05), (-0.80, 0.95), (0.95, 1.25))]
    m.add(U(*sk), STRAW, None, 0.028, 900, tone=clumps(sk, 0.1, 2, 0.82))
    tarp = box((0.1, 0.98, 1.72), (1.18, 0.030, 0.62), 0.02).plus(lambda p: -0.18 * np.cos(p[:, 0] * 1.35) * np.cos((p[:, 2] - 1.72) * 1.6) + 0.10)
    m.add(tarp, RED, None, 0.030, 620)
    m.add(U(*[tor((0, 0.62, s * 2.92), 0.16, 0.036, "z") for s in (-1, 1)], *[cap((0, 0.48, s * 2.70), (0, 0.48, s * 2.94), 0.05) for s in (-1, 1)]), IRON, None, 0.020, 520)
    m.add(U(cap((1.30, 0.40, -2.35), (1.30, 2.5, -2.35), 0.035)), WOOD, None, 0.022, 160)
    done(m, 0.6)


def tw_tug():
    """What pulls the rent: more chimney than boat, with a paddle on each side and an opinion of itself."""
    m = Place("tw_tug")
    hull = both(both(ell((0, 0.95, 0), (1.55, 1.55, 4.2)), below(0.95)), above(-0.55))
    m.add(cut(hull, box((0, 1.10, 0.3), (1.12, 0.42, 3.0), 0.1), 0.02), IRON, None, 0.050, 1800, tone=flat(1.35))
    m.add(cut(both(ell((0, 0.95, 0), (1.62, 1.55, 4.28)), band(0.86, 1.02)), ell((0, 0.95, 0), (1.42, 1.5, 4.0))), RED, None, 0.034, 900)
    fl = planks(-1.15, 1.15, 8, 0.70, -2.9, 3.1, 0.05, 5)
    m.add(both(U(*fl), ell((0, 0.9, 0), (1.45, 1.4, 4.0))), WOOD, None, 0.040, 700, tone=clumps(fl, 0.12, 2, 0.95))
    # Wheelhouse, with a roof that's too big for it.
    wh = cut(box((0, 1.62, -0.55), (0.72, 0.90, 0.66), 0.03), U(box((0, 1.95, -1.25), (0.50, 0.28, 0.2), 0.02), *[box((s * 0.75, 1.95, -0.55), (0.2, 0.28, 0.40), 0.02) for s in (-1, 1)], box((0, 1.60, -0.55), (0.62, 0.80, 0.56), 0.0)), 0.005)
    m.add(wh, WHITE_, None, 0.034, 1500, crease=30, tone=flat(0.96))
    m.add(U(box((0, 2.58, -0.55), (0.90, 0.045, 0.86), 0.03), box((0, 2.66, -0.55), (0.66, 0.05, 0.62), 0.03)), RED, None, 0.030, 420)
    fun = rev((0, 0.70, 1.05), [(0.0, 0), (0.42, 0), (0.36, 0.5), (0.33, 2.7), (0.44, 2.82), (0.44, 3.02), (0.32, 3.02), (0.27, 2.7), (0.0, 2.6)], 0.01, (-5, 0, 0))
    m.add(fun, INK, None, 0.036, 1100, tone=flat(2.4))
    m.add(rev((0, 2.55, 1.21), [(0.345, 0), (0.385, 0), (0.385, 0.42), (0.345, 0.42)], 0.008, (-5, 0, 0)), RED, None, 0.028, 420)
    for s in (-1, 1):
        box_ = both(cyl((s * 1.78, 0.72, 0.45), 1.02, 0.30, 0.03, "x"), above(0.62))
        m.add(cut(box_, cyl((s * 1.78, 0.72, 0.45), 0.92, 0.24, 0.0, "x"), 0.0), RED, None, 0.036, 700)
        m.add(ext((s * 2.09, 0.98, 0.45), [(0.50 * math.cos(a), 0.40 * math.sin(a)) for a in np.linspace(0.15, math.pi - 0.15, 9)], 0.012, 0.004, "x"), BRASS_, None, 0.022, 260)
    m.add(U(tor((0, 1.02, 3.75), 0.18, 0.040, "z"), cap((0, 0.82, 3.35), (0, 0.86, 3.76), 0.055), rev((0.0, 2.72, -1.05), [(0, 0.02), (0.11, 0), (0.085, 0.06), (0.05, 0.16), (0, 0.18)], 0.004), *[cap((s * 1.15, 1.0, z), (s * 1.15, 1.42, z), 0.024) for s in (-1, 1) for z in (-1.9, 2.0, 2.8)], *[cap((s * 1.15, 1.40, 1.9), (s * 1.12, 1.40, 2.9), 0.022) for s in (-1, 1)]), BRASS_, None, 0.022, 900)
    done(m, 0.7)


def tw_wheel():
    """A paddle wheel, about its middle."""
    m = Place("tw_wheel")
    fs = [box((0, math.sin(a) * 0.72, math.cos(a) * 0.72), (0.21, 0.14, 0.018), 0.006, (-math.degrees(a) + 90, 0, 0)) for a in np.linspace(0, math.tau, 11)[:-1]]
    m.add(U(*fs), WOOD, None, 0.024, 700)
    sp = [cap((s * 0.17, 0, 0), (s * 0.17, math.sin(a) * 0.78, math.cos(a) * 0.78), 0.018) for s in (-1, 1) for a in np.linspace(0, math.tau, 11)[:-1]]
    m.add(U(*sp, *[tor((s * 0.17, 0, 0), 0.60, 0.018, "x") for s in (-1, 1)], cyl((0, 0, 0), 0.10, 0.23, 0.01, "x")), IRON, None, 0.020, 1300)
    done(m, 0.3)


ALL = [wk_museum, wk_oven, wk_sling, wk_slingarm, wk_gullpost, wk_clerk, wk_globe, wk_swing, wk_swingseat, wk_mast, wk_chair, wk_bath, wk_raft, wk_punt, wk_scope, wk_crane, wk_claw, wk_rostrum, wk_pew, wk_tray, wk_audrey, tw_piano, tw_barge, tw_tug, tw_wheel]

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in ALL:
            f()
    print("WORKS DONE")
